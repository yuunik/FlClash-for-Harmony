#include "napi/native_api.h"

#include <dlfcn.h>

#include <chrono>
#include <condition_variable>
#include <cstdint>
#include <memory>
#include <mutex>
#include <string>
#include <thread>
#include <unordered_map>

namespace {

using FlClashProtectFn = int (*)(int fd);
using FlClashInitFn = int (*)(const char *homeDir);
using FlClashSetProtectFn = void (*)(FlClashProtectFn fn);
using FlClashInvokeFn = char *(*)(const char *method, const char *payload);
using FlClashStartTunFn = int (*)(int fd, const char *configJson);
using FlClashStopTunFn = void (*)();
using FlClashFreeStringFn = void (*)(char *ptr);
using FlClashGetLastErrorFn = char *(*)();

struct CoreLibrary {
  void *handle = nullptr;
  FlClashInitFn init = nullptr;
  FlClashSetProtectFn setProtect = nullptr;
  FlClashInvokeFn invoke = nullptr;
  FlClashStartTunFn startTun = nullptr;
  FlClashStopTunFn stopTun = nullptr;
  FlClashFreeStringFn freeString = nullptr;
  FlClashGetLastErrorFn getLastError = nullptr;
};

struct ProtectWaiter {
  int fd = -1;
  bool done = false;
  bool ok = false;
};

struct ProtectCallData {
  uint64_t reqId = 0;
  int fd = -1;
};

struct AsyncInvokeContext {
  napi_async_work work = nullptr;
  napi_deferred deferred = nullptr;
  std::string method;
  std::string payload;
  std::string result;
};

CoreLibrary gCore;
std::string gLoadError;
std::once_flag gLoadOnce;

std::mutex gProtectMu;
std::condition_variable gProtectCv;
napi_threadsafe_function gProtectTsfn = nullptr;
std::thread::id gJsThreadId;
uint64_t gNextProtectId = 1;
std::unordered_map<uint64_t, std::shared_ptr<ProtectWaiter>> gProtectWaiters;

extern "C" int CProtectSocketBridge(int fd);

void LoadCoreLibrary() {
  std::call_once(gLoadOnce, []() {
    void *handle = dlopen("libflclash_core.so", RTLD_NOW | RTLD_LOCAL);
    if (handle == nullptr) {
      const char *err = dlerror();
      gLoadError = err != nullptr ? err : "dlopen returned null";
      return;
    }
    auto invoke = reinterpret_cast<FlClashInvokeFn>(dlsym(handle, "FlClashInvoke"));
    auto freeString =
        reinterpret_cast<FlClashFreeStringFn>(dlsym(handle, "FlClashFreeString"));
    if (invoke == nullptr || freeString == nullptr) {
      const char *err = dlerror();
      gLoadError = err != nullptr ? err : "missing FlClashInvoke/FlClashFreeString";
      dlclose(handle);
      return;
    }
    gCore.handle = handle;
    gCore.init = reinterpret_cast<FlClashInitFn>(dlsym(handle, "FlClashInit"));
    gCore.setProtect = reinterpret_cast<FlClashSetProtectFn>(
        dlsym(handle, "FlClashSetProtectCallback"));
    gCore.invoke = invoke;
    gCore.startTun =
        reinterpret_cast<FlClashStartTunFn>(dlsym(handle, "FlClashStartTun"));
    gCore.stopTun =
        reinterpret_cast<FlClashStopTunFn>(dlsym(handle, "FlClashStopTun"));
    gCore.freeString = freeString;
    gCore.getLastError = reinterpret_cast<FlClashGetLastErrorFn>(
        dlsym(handle, "FlClashGetLastError"));
    if (gCore.getLastError == nullptr && gLoadError.empty()) {
      gLoadError = "核心库缺少 FlClashGetLastError 符号，请重新构建 libflclash_core.so";
    }
    if (gCore.setProtect == nullptr && gLoadError.empty()) {
      gLoadError = "核心库缺少 FlClashSetProtectCallback 符号，请重新构建 libflclash_core.so";
    }
    if (gCore.setProtect != nullptr) {
      gCore.setProtect(&CProtectSocketBridge);
    }
  });
}

bool CoreApiComplete() {
  return gCore.handle != nullptr && gCore.init != nullptr &&
         gCore.invoke != nullptr && gCore.freeString != nullptr &&
         gCore.setProtect != nullptr && gCore.startTun != nullptr &&
         gCore.stopTun != nullptr && gCore.getLastError != nullptr;
}

void CallJsProtect(napi_env env, napi_value jsCallback, void * /*context*/,
                   void *data) {
  std::unique_ptr<ProtectCallData> call(static_cast<ProtectCallData *>(data));
  if (env == nullptr || jsCallback == nullptr) {
    std::lock_guard<std::mutex> lock(gProtectMu);
    auto it = gProtectWaiters.find(call->reqId);
    if (it != gProtectWaiters.end()) {
      it->second->done = true;
      it->second->ok = false;
      gProtectWaiters.erase(it);
    }
    gProtectCv.notify_all();
    return;
  }

  napi_value undefined = nullptr;
  napi_get_undefined(env, &undefined);
  napi_value argv[2] = {nullptr, nullptr};
  napi_create_double(env, static_cast<double>(call->reqId), &argv[0]);
  napi_create_int32(env, call->fd, &argv[1]);

  napi_value ret = nullptr;
  napi_status st = napi_call_function(env, undefined, jsCallback, 2, argv, &ret);
  if (st != napi_ok) {
    std::lock_guard<std::mutex> lock(gProtectMu);
    auto it = gProtectWaiters.find(call->reqId);
    if (it != gProtectWaiters.end()) {
      it->second->done = true;
      it->second->ok = false;
      gProtectWaiters.erase(it);
    }
    gProtectCv.notify_all();
  }
}

extern "C" int CProtectSocketBridge(int fd) {
  if (fd < 0) {
    return 0;
  }
  napi_threadsafe_function tsfn = nullptr;
  uint64_t reqId = 0;
  auto waiter = std::make_shared<ProtectWaiter>();
  waiter->fd = fd;

  {
    std::lock_guard<std::mutex> lock(gProtectMu);
    if (gProtectTsfn == nullptr) {
      return 1;
    }
    if (std::this_thread::get_id() == gJsThreadId) {
      tsfn = gProtectTsfn;
      reqId = gNextProtectId++;
      auto *fireAndForget = new ProtectCallData{reqId, fd};
      napi_call_threadsafe_function(tsfn, fireAndForget, napi_tsfn_nonblocking);
      return 1;
    }
    tsfn = gProtectTsfn;
    reqId = gNextProtectId++;
    gProtectWaiters[reqId] = waiter;
  }

  auto *call = new ProtectCallData{reqId, fd};
  if (napi_call_threadsafe_function(tsfn, call, napi_tsfn_nonblocking) != napi_ok) {
    delete call;
    std::lock_guard<std::mutex> lock(gProtectMu);
    gProtectWaiters.erase(reqId);
    return 0;
  }

  std::unique_lock<std::mutex> lock(gProtectMu);
  gProtectCv.wait_for(lock, std::chrono::milliseconds(1500),
                      [&waiter]() { return waiter->done; });
  if (!waiter->done) {
    gProtectWaiters.erase(reqId);
    return 0;
  }
  return waiter->ok ? 1 : 0;
}

std::string ReadUtf8(napi_env env, napi_value value) {
  size_t length = 0;
  if (napi_get_value_string_utf8(env, value, nullptr, 0, &length) != napi_ok ||
      length == 0) {
    return std::string();
  }
  std::string result(length, '\0');
  size_t copied = 0;
  napi_get_value_string_utf8(env, value, &result[0], length + 1, &copied);
  result.resize(copied);
  return result;
}

napi_value CreateUtf8(napi_env env, const std::string &text) {
  napi_value result = nullptr;
  napi_create_string_utf8(env, text.c_str(), text.size(), &result);
  return result;
}

napi_value CreateBool(napi_env env, bool value) {
  napi_value result = nullptr;
  napi_get_boolean(env, value, &result);
  return result;
}

std::string InvokeCore(const std::string &method, const std::string &payload) {
  LoadCoreLibrary();
  if (gCore.invoke == nullptr || gCore.freeString == nullptr) {
    if (method == "getVersion" && !gLoadError.empty()) {
      return "Go core load error: " + gLoadError;
    }
    return std::string();
  }
  char *raw = gCore.invoke(method.c_str(), payload.c_str());
  if (raw == nullptr) {
    return std::string();
  }
  std::string result(raw);
  gCore.freeString(raw);
  return result;
}

napi_value InvokeMethod(napi_env env, napi_callback_info info) {
  size_t argumentCount = 2;
  napi_value arguments[2] = {nullptr, nullptr};
  napi_get_cb_info(env, info, &argumentCount, arguments, nullptr, nullptr);

  std::string method;
  std::string payload;
  if (argumentCount >= 1 && arguments[0] != nullptr) {
    method = ReadUtf8(env, arguments[0]);
  }
  if (argumentCount >= 2 && arguments[1] != nullptr) {
    payload = ReadUtf8(env, arguments[1]);
  }

  return CreateUtf8(env, InvokeCore(method, payload));
}

void ExecuteAsyncInvoke(napi_env /*env*/, void *data) {
  auto *ctx = static_cast<AsyncInvokeContext *>(data);
  ctx->result = InvokeCore(ctx->method, ctx->payload);
}

void CompleteAsyncInvoke(napi_env env, napi_status /*status*/, void *data) {
  std::unique_ptr<AsyncInvokeContext> ctx(static_cast<AsyncInvokeContext *>(data));
  napi_value out = CreateUtf8(env, ctx->result);
  napi_resolve_deferred(env, ctx->deferred, out);
  if (ctx->work != nullptr) {
    napi_delete_async_work(env, ctx->work);
  }
}

napi_value InvokeMethodAsync(napi_env env, napi_callback_info info) {
  size_t argumentCount = 2;
  napi_value arguments[2] = {nullptr, nullptr};
  napi_get_cb_info(env, info, &argumentCount, arguments, nullptr, nullptr);

  auto *ctx = new AsyncInvokeContext();
  if (argumentCount >= 1 && arguments[0] != nullptr) {
    ctx->method = ReadUtf8(env, arguments[0]);
  }
  if (argumentCount >= 2 && arguments[1] != nullptr) {
    ctx->payload = ReadUtf8(env, arguments[1]);
  }

  napi_value promise = nullptr;
  napi_create_promise(env, &ctx->deferred, &promise);
  napi_value resourceName = CreateUtf8(env, "FlClashInvokeAsync");
  napi_create_async_work(env, nullptr, resourceName, ExecuteAsyncInvoke,
                         CompleteAsyncInvoke, ctx, &ctx->work);
  napi_queue_async_work(env, ctx->work);
  return promise;
}

napi_value InitCore(napi_env env, napi_callback_info info) {
  size_t argumentCount = 1;
  napi_value arguments[1] = {nullptr};
  napi_get_cb_info(env, info, &argumentCount, arguments, nullptr, nullptr);

  std::string homeDir;
  if (argumentCount >= 1 && arguments[0] != nullptr) {
    homeDir = ReadUtf8(env, arguments[0]);
  }

  LoadCoreLibrary();
  if (gCore.init == nullptr) {
    return CreateBool(env, false);
  }
  return CreateBool(env, gCore.init(homeDir.c_str()) != 0);
}

napi_value SetSocketProtector(napi_env env, napi_callback_info info) {
  size_t argumentCount = 1;
  napi_value arguments[1] = {nullptr};
  napi_get_cb_info(env, info, &argumentCount, arguments, nullptr, nullptr);

  LoadCoreLibrary();

  napi_threadsafe_function oldTsfn = nullptr;
  {
    std::lock_guard<std::mutex> lock(gProtectMu);
    oldTsfn = gProtectTsfn;
    gProtectTsfn = nullptr;
    gJsThreadId = std::this_thread::get_id();
    for (auto &pair : gProtectWaiters) {
      pair.second->done = true;
      pair.second->ok = false;
    }
    gProtectWaiters.clear();
  }
  gProtectCv.notify_all();
  if (oldTsfn != nullptr) {
    napi_release_threadsafe_function(oldTsfn, napi_tsfn_abort);
  }

  if (argumentCount < 1 || arguments[0] == nullptr) {
    return CreateBool(env, true);
  }
  napi_valuetype type = napi_undefined;
  napi_typeof(env, arguments[0], &type);
  if (type != napi_function) {
    return CreateBool(env, true);
  }

  napi_value resourceName = CreateUtf8(env, "FlClashSocketProtector");
  napi_threadsafe_function tsfn = nullptr;
  if (napi_create_threadsafe_function(env, arguments[0], nullptr, resourceName, 0,
                                      1, nullptr, nullptr, nullptr, CallJsProtect,
                                      &tsfn) != napi_ok) {
    return CreateBool(env, false);
  }
  napi_unref_threadsafe_function(env, tsfn);

  {
    std::lock_guard<std::mutex> lock(gProtectMu);
    gProtectTsfn = tsfn;
  }
  return CreateBool(env, true);
}

napi_value CompleteProtect(napi_env env, napi_callback_info info) {
  size_t argumentCount = 2;
  napi_value arguments[2] = {nullptr, nullptr};
  napi_get_cb_info(env, info, &argumentCount, arguments, nullptr, nullptr);

  double reqIdDouble = 0;
  bool ok = false;
  if (argumentCount >= 1 && arguments[0] != nullptr) {
    napi_get_value_double(env, arguments[0], &reqIdDouble);
  }
  if (argumentCount >= 2 && arguments[1] != nullptr) {
    napi_get_value_bool(env, arguments[1], &ok);
  }
  uint64_t reqId = static_cast<uint64_t>(reqIdDouble);

  {
    std::lock_guard<std::mutex> lock(gProtectMu);
    auto it = gProtectWaiters.find(reqId);
    if (it != gProtectWaiters.end()) {
      it->second->done = true;
      it->second->ok = ok;
      gProtectWaiters.erase(it);
    }
  }
  gProtectCv.notify_all();

  napi_value undefined = nullptr;
  napi_get_undefined(env, &undefined);
  return undefined;
}

napi_value StartTun(napi_env env, napi_callback_info info) {
  size_t argumentCount = 2;
  napi_value arguments[2] = {nullptr, nullptr};
  napi_get_cb_info(env, info, &argumentCount, arguments, nullptr, nullptr);

  int32_t fd = -1;
  std::string configJson;
  if (argumentCount >= 1 && arguments[0] != nullptr) {
    napi_get_value_int32(env, arguments[0], &fd);
  }
  if (argumentCount >= 2 && arguments[1] != nullptr) {
    configJson = ReadUtf8(env, arguments[1]);
  }

  LoadCoreLibrary();
  if (gCore.startTun == nullptr || fd < 0) {
    return CreateBool(env, false);
  }
  return CreateBool(env, gCore.startTun(fd, configJson.c_str()) != 0);
}

napi_value StopTun(napi_env env, napi_callback_info info) {
  (void)info;
  LoadCoreLibrary();
  if (gCore.stopTun != nullptr) {
    gCore.stopTun();
  }
  napi_value result = nullptr;
  napi_get_undefined(env, &result);
  return result;
}

napi_value IsCoreLoaded(napi_env env, napi_callback_info info) {
  (void)info;
  LoadCoreLibrary();
  return CreateBool(env, CoreApiComplete());
}

napi_value GetLastError(napi_env env, napi_callback_info info) {
  (void)info;
  LoadCoreLibrary();
  if (gCore.getLastError != nullptr && gCore.freeString != nullptr) {
    char *raw = gCore.getLastError();
    if (raw == nullptr) {
      return CreateUtf8(env, "");
    }
    std::string result(raw);
    gCore.freeString(raw);
    return CreateUtf8(env, result);
  }
  return CreateUtf8(env, gLoadError);
}

napi_value Init(napi_env env, napi_value exports) {
  napi_property_descriptor descriptors[] = {
      {"invokeMethod", nullptr, InvokeMethod, nullptr, nullptr, nullptr,
       napi_default_method, nullptr},
      {"invokeMethodAsync", nullptr, InvokeMethodAsync, nullptr, nullptr,
       nullptr, napi_default_method, nullptr},
      {"initCore", nullptr, InitCore, nullptr, nullptr, nullptr,
       napi_default_method, nullptr},
      {"setSocketProtector", nullptr, SetSocketProtector, nullptr, nullptr,
       nullptr, napi_default_method, nullptr},
      {"completeProtect", nullptr, CompleteProtect, nullptr, nullptr, nullptr,
       napi_default_method, nullptr},
      {"startTun", nullptr, StartTun, nullptr, nullptr, nullptr,
       napi_default_method, nullptr},
      {"stopTun", nullptr, StopTun, nullptr, nullptr, nullptr,
       napi_default_method, nullptr},
      {"isCoreLoaded", nullptr, IsCoreLoaded, nullptr, nullptr, nullptr,
       napi_default_method, nullptr},
      {"getLastError", nullptr, GetLastError, nullptr, nullptr, nullptr,
       napi_default_method, nullptr},
  };
  napi_define_properties(env, exports,
                         sizeof(descriptors) / sizeof(descriptors[0]),
                         descriptors);
  return exports;
}

napi_module nativeModule = {
    .nm_version = 1,
    .nm_flags = 0,
    .nm_filename = nullptr,
    .nm_register_func = Init,
    .nm_modname = "flclashcore",
    .nm_priv = nullptr,
    .reserved = {0},
};

}  // namespace

extern "C" __attribute__((constructor)) void RegisterFlClashCoreModule() {
  napi_module_register(&nativeModule);
}
