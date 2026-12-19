import { FlGlyph, GlyphName } from '../common/FlGlyphs';
import { FlTheme, ThemePalette } from '../common/FlTheme';
import { AppSettings, ProfileInfo } from '../model/Models';
import { t } from '../common/I18n';
import { AppStateStore } from '../store/AppStateStore';
import {
  copyTextToClipboard,
  formatBytes,
  formatRelativeTime,
  NullStatusView,
  readTextFromClipboard,
  SelectionBadge,
  showToast,
  sourceTypeLabel,
} from './UiHelpers';

type AddTabMode = 'url' | 'text';

@Component
export struct ProfilesView {
  private store: AppStateStore = AppStateStore.getInstance();

  @Prop profiles: ProfileInfo[] = [];
  @Prop importing: boolean = false;
  @Prop settings: AppSettings;
  @Prop palette: ThemePalette = FlTheme.palette(false);
  @Prop bottomInset: number = 104;
  @Link showAddSheet: boolean;

  onEditProfile: (profileId: string) => void = () => {};

  @State private addTab: AddTabMode = 'url';
  @State private urlInput: string = '';
  @State private nameInput: string = '';
  @State private yamlInput: string = '';
  @State private showActionSheet: boolean = false;
  @State private targetProfile: ProfileInfo | undefined = undefined;

  private sourceGlyph(sourceType: string): GlyphName {
    if (sourceType === 'url') {
      return GlyphName.CloudDownload;
    }
    if (sourceType === 'text') {
      return GlyphName.Code;
    }
    return GlyphName.Profiles;
  }

  private async submitUrlImport(): Promise<void> {
    if (this.urlInput.trim().length === 0) {
      showToast(this.getUIContext(), t('toast.invalidUrl'), 1800);
      return;
    }
    const ok = await this.store.importProfileFromUrl(this.urlInput, this.nameInput);
    if (ok) {
      this.urlInput = '';
      this.nameInput = '';
      this.showAddSheet = false;
    }
  }

  private submitTextImport(): void {
    if (this.yamlInput.trim().length === 0) {
      showToast(this.getUIContext(), t('toast.emptyConfig'), 1800);
      return;
    }
    const ok = this.store.importProfileFromText(this.yamlInput, this.nameInput);
    if (ok) {
      this.yamlInput = '';
      this.nameInput = '';
      this.showAddSheet = false;
    }
  }

  private async importFromClipboardSmart(): Promise<void> {
    const clip = await readTextFromClipboard();
    if (clip.length === 0) {
      showToast(this.getUIContext(), t('toast.clipboardEmpty'), 1800);
      return;
    }
    if (clip.startsWith('http://') || clip.startsWith('https://')) {
      const ok = await this.store.importProfileFromUrl(clip, '');
      if (ok) {
        this.showAddSheet = false;
      }
      return;
    }
    const ok = this.store.importProfileFromText(clip, t('profiles.clipboardName'));
    if (ok) {
      this.showAddSheet = false;
    }
  }

  @Builder
  private AddProfileSheetBuilder(): void {
    Scroll() {
      Column({ space: 14 }) {
        Row({ space: 10 }) {
          Column({ space: 6 }) {
            Stack({ alignContent: Alignment.Center }) {
              FlGlyph({ name: GlyphName.Profiles, glyphSize: 20, color: this.palette.primary })
            }
            .width(40)
            .height(40)
            .borderRadius(14)
            .backgroundColor(this.palette.primarySoft)
            Text(t('profiles.pickFile'))
              .fontSize(13)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.palette.onSurface)
          }
          .layoutWeight(1)
          .padding({ top: 14, bottom: 14 })
          .backgroundColor(this.palette.card)
          .systemMaterial(FlTheme.cardMaterial(this.settings.liquidGlass))
          .borderRadius(20)
          .onClick(() => {
            this.showAddSheet = false;
            this.store.importProfileFromFile();
          })

          Column({ space: 6 }) {
            Stack({ alignContent: Alignment.Center }) {
              FlGlyph({ name: GlyphName.Copy, glyphSize: 20, color: this.palette.primary })
            }
            .width(40)
            .height(40)
            .borderRadius(14)
            .backgroundColor(this.palette.primarySoft)
            Text(t('profiles.importClipboard'))
              .fontSize(13)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.palette.onSurface)
          }
          .layoutWeight(1)
          .padding({ top: 14, bottom: 14 })
          .backgroundColor(this.palette.card)
          .systemMaterial(FlTheme.cardMaterial(this.settings.liquidGlass))
          .borderRadius(20)
          .onClick(() => {
            this.importFromClipboardSmart();
          })
        }
        .width('100%')

        Row({ space: 6 }) {
          Text(t('profiles.tabUrl'))
            .fontSize(13)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.addTab === 'url' ? this.palette.onPrimary : this.palette.onSurface)
            .textAlign(TextAlign.Center)
            .layoutWeight(1)
            .height(38)
            .backgroundColor(this.addTab === 'url' ? this.palette.primary : this.palette.card)
            .borderRadius(14)
            .onClick(() => {
              this.addTab = 'url';
            })

          Text(t('profiles.tabText'))
            .fontSize(13)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.addTab === 'text' ? this.palette.onPrimary : this.palette.onSurface)
            .textAlign(TextAlign.Center)
            .layoutWeight(1)
            .height(38)
            .backgroundColor(this.addTab === 'text' ? this.palette.primary : this.palette.card)
            .borderRadius(14)
            .onClick(() => {
              this.addTab = 'text';
            })
        }
        .width('100%')

        if (this.addTab === 'url') {
          Column({ space: 12 }) {
            Row({ space: 8 }) {
              TextInput({ placeholder: 'https://example.com/subscribe', text: this.urlInput })
                .layoutWeight(1)
                .height(44)
                .fontSize(14)
                .fontColor(this.palette.onSurface)
                .placeholderColor(this.palette.onSurfaceVariant)
                .backgroundColor(this.palette.block)
                .borderRadius(14)
                .onChange((v: string) => {
                  this.urlInput = v;
                })
              Text(t('common.paste'))
                .fontSize(13)
                .fontWeight(FontWeight.Medium)
                .fontColor(this.palette.primary)
                .padding({ left: 12, right: 12, top: 11, bottom: 11 })
                .backgroundColor(this.palette.primarySoft)
                .borderRadius(14)
                .onClick(() => {
                  readTextFromClipboard().then((clip: string) => {
                    if (clip.length > 0) {
                      this.urlInput = clip;
                    }
                  });
                })
            }
            .width('100%')

            TextInput({ placeholder: t('profiles.namePlaceholder'), text: this.nameInput })
              .width('100%')
              .height(44)
              .fontSize(14)
              .fontColor(this.palette.onSurface)
              .placeholderColor(this.palette.onSurfaceVariant)
              .backgroundColor(this.palette.block)
              .borderRadius(14)
              .onChange((v: string) => {
                this.nameInput = v;
              })

            Row({ space: 8 }) {
              if (this.importing) {
                LoadingProgress().width(18).height(18).color(this.palette.onPrimary)
              }
              Text(this.importing ? t('profiles.downloading') : t('profiles.downloadEnable'))
                .fontSize(15)
                .fontWeight(FontWeight.Medium)
                .fontColor(this.palette.onPrimary)
            }
            .width('100%')
            .height(46)
            .justifyContent(FlexAlign.Center)
            .backgroundColor(this.palette.primary)
            .borderRadius(FlTheme.radiusPill)
            .opacity(this.importing ? 0.7 : 1)
            .onClick(() => {
              if (!this.importing) {
                this.submitUrlImport();
              }
            })
          }
          .width('100%')
          .padding(16)
          .backgroundColor(this.palette.card)
          .systemMaterial(FlTheme.cardMaterial(this.settings.liquidGlass))
          .borderRadius(22)
        } else {
          Column({ space: 12 }) {
            TextInput({ placeholder: t('profiles.namePlaceholder2'), text: this.nameInput })
              .width('100%')
              .height(44)
              .fontSize(14)
              .fontColor(this.palette.onSurface)
              .placeholderColor(this.palette.onSurfaceVariant)
              .backgroundColor(this.palette.block)
              .borderRadius(14)
              .onChange((v: string) => {
                this.nameInput = v;
              })

            TextArea({ placeholder: t('profiles.yamlPlaceholder'), text: this.yamlInput })
              .width('100%')
              .height(150)
              .fontSize(13)
              .fontColor(this.palette.onSurface)
              .placeholderColor(this.palette.onSurfaceVariant)
              .backgroundColor(this.palette.block)
              .borderRadius(14)
              .onChange((v: string) => {
                this.yamlInput = v;
              })

            Text(t('profiles.saveLoad'))
              .fontSize(15)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.palette.onPrimary)
              .textAlign(TextAlign.Center)
              .width('100%')
              .height(46)
              .backgroundColor(this.palette.primary)
              .borderRadius(FlTheme.radiusPill)
              .onClick(() => {
                this.submitTextImport();
              })
          }
          .width('100%')
          .padding(16)
          .backgroundColor(this.palette.card)
          .systemMaterial(FlTheme.cardMaterial(this.settings.liquidGlass))
          .borderRadius(22)
        }
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 8, bottom: 28 })
    }
    .width('100%')
  }

  @Builder
  private ActionRow(glyph: GlyphName, label: string, tint: string, onTap: () => void): void {
    Row({ space: 12 }) {
      FlGlyph({ name: glyph, glyphSize: 20, color: tint })
      Text(label)
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor(tint)
        .layoutWeight(1)
      FlGlyph({ name: GlyphName.ChevronForward, glyphSize: 16, color: this.palette.onSurfaceVariant })
    }
    .width('100%')
    .height(52)
    .padding({ left: 16, right: 16 })
    .onClick(() => {
      onTap();
    })
  }

  @Builder
  private ProfileActionSheetBuilder(): void {
    Column({ space: 12 }) {
      if (this.targetProfile !== undefined) {
        Column() {
          if (!this.targetProfile.current) {
            this.ActionRow(GlyphName.CheckCircle, t('profiles.setActive'), this.palette.primary, () => {
              const id = this.targetProfile!.id;
              this.showActionSheet = false;
              this.store.selectProfile(id);
            })
            Divider().color(this.palette.divider).margin({ left: 48 })
          }

          this.ActionRow(GlyphName.Edit, t('profiles.editYaml'), this.palette.onSurface, () => {
            const id = this.targetProfile!.id;
            this.showActionSheet = false;
            this.onEditProfile(id);
          })

          if (this.targetProfile.sourceType === 'url') {
            Divider().color(this.palette.divider).margin({ left: 48 })
            this.ActionRow(GlyphName.Sync, t('profiles.updateNow'), this.palette.onSurface, () => {
              const id = this.targetProfile!.id;
              this.showActionSheet = false;
              this.store.updateProfile(id);
            })

            Divider().color(this.palette.divider).margin({ left: 48 })
            this.ActionRow(GlyphName.Copy, t('profiles.copyUrl'), this.palette.onSurface, () => {
              const url = this.targetProfile!.url;
              this.showActionSheet = false;
              copyTextToClipboard(this.getUIContext(), url, t('profiles.urlCopied'));
            })
          }

          Divider().color(this.palette.divider).margin({ left: 48 })
          this.ActionRow(GlyphName.Delete, t('profiles.delete'), this.palette.error, () => {
            const id = this.targetProfile!.id;
            this.showActionSheet = false;
            this.store.deleteProfile(id);
          })
        }
        .width('100%')
        .backgroundColor(this.palette.card)
        .systemMaterial(FlTheme.cardMaterial(this.settings.liquidGlass))
        .borderRadius(FlTheme.radiusListGroup)
      }
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 8, bottom: 28 })
  }

  @Builder
  private ProfileCardItem(profile: ProfileInfo): void {
    Column({ space: 12 }) {
      Row({ space: 12 }) {
        Stack({ alignContent: Alignment.Center }) {
          FlGlyph({
            name: this.sourceGlyph(profile.sourceType),
            glyphSize: 22,
            color: profile.current ? this.palette.primary : this.palette.onSurfaceVariant,
          })
        }
        .width(44)
        .height(44)
        .borderRadius(15)
        .backgroundColor(profile.current ? this.palette.primarySoft : this.palette.block)

        Column({ space: 4 }) {
          Text(profile.name)
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.palette.onSurface)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Text(`${sourceTypeLabel(profile.sourceType)} · ${formatBytes(profile.sizeBytes)} · ${formatRelativeTime(profile.updatedAt)}`)
            .fontSize(12)
            .fontColor(this.palette.onSurfaceVariant)
            .maxLines(1)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        if (profile.current) {
          SelectionBadge({
            badgeSize: 22,
            color: this.palette.primary,
            fgColor: this.palette.onPrimary,
          })
        }

        if (profile.sourceType === 'url') {
          Stack({ alignContent: Alignment.Center }) {
            FlGlyph({ name: GlyphName.Sync, glyphSize: 16, color: this.palette.onSurfaceVariant })
          }
          .width(34)
          .height(34)
          .borderRadius(17)
          .backgroundColor(this.palette.block)
          .onClick(() => {
            if (!this.importing) {
              this.store.updateProfile(profile.id);
            }
          })
        }

        Stack({ alignContent: Alignment.Center }) {
          FlGlyph({ name: GlyphName.More, glyphSize: 16, color: this.palette.onSurfaceVariant })
        }
        .width(34)
        .height(34)
        .borderRadius(17)
        .backgroundColor(this.palette.block)
        .onClick(() => {
          this.targetProfile = profile;
          this.showActionSheet = true;
        })
      }
      .width('100%')

      if (profile.url.length > 0) {
        Text(profile.url)
          .fontSize(11)
          .fontColor(this.palette.onSurfaceVariant)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
          .padding({ left: 10, right: 10, top: 6, bottom: 6 })
          .backgroundColor(this.palette.block)
          .borderRadius(10)
      }
    }
    .width('100%')
    .padding(16)
    .backgroundColor(this.palette.card)
    .systemMaterial(FlTheme.cardMaterial(this.settings.liquidGlass))
    .borderRadius(24)
    .shadow({ radius: 14, color: this.palette.shadowColor, offsetX: 0, offsetY: 4 })
    .onClick(() => {
      if (!profile.current) {
        this.store.selectProfile(profile.id);
      }
    })
  }

  build() {
    Stack() {
      Column() {
        if (this.profiles.length === 0) {
          NullStatusView({
            glyph: GlyphName.Profiles,
            title: t('profiles.emptyTitle'),
            subtitle: t('profiles.emptySubtitle'),
            actionLabel: t('profiles.add'),
            palette: this.palette,
            onAction: () => {
              this.showAddSheet = true;
            },
          })
        } else {
          List({ space: 12 }) {
            ForEach(
              this.profiles,
              (item: ProfileInfo) => {
                ListItem() {
                  this.ProfileCardItem(item)
                }
              },
              (item: ProfileInfo) => `${item.id}_${item.current}_${item.updatedAt}_${item.name}`,
            )
          }
          .width('100%')
          .height('100%')
          .padding({ left: 16, right: 16, top: 8, bottom: this.bottomInset })
          .scrollBar(BarState.Off)
          .edgeEffect(EdgeEffect.Spring)
        }
      }
      .width('100%')
      .height('100%')
      .bindSheet($$this.showAddSheet, this.AddProfileSheetBuilder(), {
        detents: [SheetSize.MEDIUM, SheetSize.LARGE],
        backgroundColor: FlTheme.glassEnabled(this.settings.liquidGlass) ? Color.Transparent : this.palette.page,
        systemMaterial: FlTheme.sheetMaterial(this.settings.liquidGlass),
        dragBar: true,
        showClose: true,
        title: { title: t('profiles.add') },
      })
    }
    .width('100%')
    .height('100%')
    .bindSheet($$this.showActionSheet, this.ProfileActionSheetBuilder(), {
      detents: [SheetSize.MEDIUM],
      backgroundColor: FlTheme.glassEnabled(this.settings.liquidGlass) ? Color.Transparent : this.palette.page,
      systemMaterial: FlTheme.sheetMaterial(this.settings.liquidGlass),
      dragBar: true,
      showClose: true,
      title: { title: this.targetProfile?.name ?? t('profiles.actionsTitle') },
    })
  }
}
