param(
  [string]$SdkHome = $env:DEVECO_SDK_HOME,
  [string]$GoBin = 'go',
  [string]$GoOs = 'openharmony',
  [string]$BuildTags = 'ohos,with_gvisor'
)

$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$coreDir = Join-Path $repoRoot 'core'
$clashMetaDir = Join-Path $coreDir 'Clash.Meta'
$outDir = Join-Path $repoRoot 'ohos\entry\libs\arm64-v8a'
$outSo = Join-Path $outDir 'libflclash_core.so'

if (-not (Get-Command $GoBin -ErrorAction SilentlyContinue)) {
  Write-Error "Go toolchain not found ('$GoBin'). Install Go (or an OpenHarmony Go toolchain) and pass -GoBin if not on PATH."
}

$targets = & $GoBin tool dist list
if ($targets -notcontains "$GoOs/arm64") {
  Write-Error "'$GoBin' cannot target $GoOs/arm64. Pass -GoBin pointing at the HarmonyOS Go fork: stock Go emits initial-exec TLS, which musl rejects when libflclash_core.so is dlopen'ed."
}

if (-not (Test-Path (Join-Path $clashMetaDir 'go.mod'))) {
  Write-Error "core/Clash.Meta submodule is empty. Clone/init https://github.com/chen08209/Clash.Meta (branch FlClash) into core/Clash.Meta first."
}

if ([string]::IsNullOrWhiteSpace($SdkHome)) {
  Write-Error 'DEVECO_SDK_HOME is not set. Pass -SdkHome "<DevEco Studio>/sdk".'
}

$clang = Join-Path $SdkHome 'default\openharmony\native\llvm\bin\clang.exe'
if (-not (Test-Path $clang)) {
  Write-Error "OHOS clang not found under $SdkHome"
}

$sysroot = Join-Path $SdkHome 'default\openharmony\native\sysroot'
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

# Wrap clang in a space-free .cmd so Go cgo never splits paths containing spaces.
$wrapper = Join-Path $env:TEMP 'flclash-ohos-arm64-clang.cmd'
$wrapperBody = "@echo off`r`n`"$clang`" --target=aarch64-linux-ohos --sysroot=`"$sysroot`" -D__MUSL__ %*`r`n"
Set-Content -Path $wrapper -Value $wrapperBody -Encoding ASCII

$env:CGO_ENABLED = '1'
$env:GOOS = $GoOs
$env:GOARCH = 'arm64'
$env:CC = $wrapper
$env:CGO_CFLAGS = '-fPIC'
$env:CGO_LDFLAGS = ''

Push-Location $coreDir
try {
  Write-Host "Building $outSo with GOOS=$GoOs GOARCH=arm64 tags=$BuildTags ..."
  & $GoBin build -buildmode=c-shared -tags $BuildTags -ldflags '-s -w' -o $outSo ./ohos
  if ($LASTEXITCODE -ne 0) {
    exit $LASTEXITCODE
  }
  $outHeader = Join-Path $outDir 'libflclash_core.h'
  if (Test-Path $outHeader) {
    Remove-Item -Force $outHeader
  }
  $readelf = Join-Path $SdkHome 'default\openharmony\native\llvm\bin\llvm-readelf.exe'
  if (Test-Path $readelf) {
    $tprel = & $readelf -r $outSo | Select-String 'R_AARCH64_TLS_TPREL'
    if ($tprel) {
      Write-Error "$outSo contains initial-exec TLS relocations and will fail to dlopen on HarmonyOS. Rebuild with the HarmonyOS Go fork."
    }
  }
  Write-Host "Done: $outSo"
} finally {
  Pop-Location
}
