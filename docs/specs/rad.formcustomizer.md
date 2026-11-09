# Specification: form durumu katılımcıları ve `TRadFormCustomizer`

Durum: **onaylandı ve uygulandı** (2026-11-03; sıfırlama: kayıt sil + yeniden aç). Elle doğrulama
(ERPPlus'ta canlı formda sürükleme, inspector, DPI) kullanıcıda. Önceki iş: `rad.formstate.md` (store, depolar, editör).
Plan: kullanıcının onayladığı plan (kullanıcıya özel · TMS taşıma · cxRTTIInspector · grid/layout
sağlayıcıları · formu varsayılana döndür · üç düzeltme).

## Bağlam

İki ihtiyaç:

1. Son kullanıcı çalışan formda görsel değişiklik yapabilmeli: kontrolü taşıma/boyutlandırma ve özellik
   düzenleme. Yalnız geliştiricinin izin verdiği bileşen ve özellikleri görür. Değişiklik **kullanıcıya
   özeldir**.
2. `TRadPropertiesStore` tek bileşene bağlı kalmamalı: yeni tasarımlar aynı kayda tek kalıpla veri
   yazabilmeli (customizer, grid düzeni, layout düzeni, ileride başkaları).

Şirket geneli düzen (`TRadScriptDesigner`, `rad.script.designer.md`) yerinde kalır. Bu iş onun **üstüne**
kullanıcı katmanı ekler.

### Ölçülen / kaynakta doğrulanan durum

- `ApplyDoc` `Version` uyuşmazsa `custom`'ı da atlıyor (`rad.formstate.component.pas` ApplyDoc). Sonuç:
  geliştirici sürümü artırınca `TRadActionList` kısayolları da kaybolur. Yorumdaki gerekçe ("eski
  yerleşim artık uymaz") yalnız yerleşim ve özellikler için doğru.
- Store, `IRadStateful` bileşene yalnız kendi alt sözlüğünü verir; ppi gelmez (ApplyCustom).
- Store her kayıtta `Items` yollarının **güncel** değerini yazar (CaptureProps). İzin listesini
  `Items` yapmak her kullanıcıda tüm izinli özellikleri dondururdu; bu yüzden customizer fark saklar.
- Katman sırası bugün ters: store `OnCreate`'te yükler, host `DoCreate` sonunda `TRadScripting.Bagla`
  çağırır, `Attach` → `ApplyOverrides` şirket düzenini kullanıcınınkinin üstüne yazar
  (`rad.script.hooks.pas` Attach; `rad-script` SKILL.md host kalıbı).
- TMS `TAdvFormDesigner`: `OnEditBehaviour` `*Runtime` dışı bir değer döndürürse kontrole `csDesigning`
  açılır (`FormDesigner.pas`:5046). `TRadScriptDesigner` bu olayı vermiyor; canlı formdaki tüm
  kontrollere `csDesigning` açılıyor.
- TMS `TDesignerUndoStack` geri almayı formu DFM'den yeniden yükleyerek yapar (`idemain.pas`:9650):
  canlı ERP formunda kullanılamaz.
- `TcxRTTIInspector`: `FilterPropertyEx` tam yolu verir (`Font.Size`); üst satır (`Font`) reddedilirse
  alt satırlar hiç oluşmaz (cxOI:4109). Satır yolu `Properties.Caption`'dan kurulur (cxOI:3930);
  başlığı değiştirmek yeniden kurulumda odağı bozar. Diyalogla yapılan düzenleme `OnPropertyChanged`
  tetiklemez (cxOI:4251). Tek nesne inceler.
- cxGrid `RestoreFromStream(AStream, AChildrenCreating = True, ...)`: varsayılan, akışta olup formda
  olmayan sütunları **yaratır** (`cxGridCustomView.pas`:2077). `StoreToStream` seçenekleri:
  `gsoUseFilter, gsoUseSummary, gsoUseDataViewState, ...` (:75).

### Kaynak araması (rad-skill-finder kuralı)

- Yerel skill kütüphaneleri (kit, workspace, `~/.agents/skills`, `~/.claude/skills`): "runtime design",
  "object inspector|RTTIInspector", "grab handle|IDesignerHook", "form designer|JvDesign" → ilgili 0 sonuç.
- Web: hazır Claude skill/MCP yok. Açık kaynak aday `havlicekp/form-designer` (yalnız Delphi 10.3'te
  test edilmiş); JVCL `JvDesignSurface` (MPL, `IDesignerHook` ile `csDesigning` açar). Kurulu ve repoda
  kullanılan TMS `TAdvFormDesigner` tercih edildi (kullanıcı kararı).

## Kararlar

1. **İki katılım biçimi, bir kayıt.**
   - *Bileşen katılımcısı*: `IRadStateful` (değişmez). Yalnız store'un `Items`'ında yolsuz öğe olarak
     katılır; seçimi store yapar (2026-11-09: `Store.Attach` ve customizer'ın `Store` özelliği kaldırıldı).
     Bileşen adı bölüm adıdır. Bölümü `custom.<ad>`.
   - *Global sağlayıcı*: `IRadStateProvider`, `rad.formstate.dev` bağlanınca kendini kaydeder
     (`TRadStateProviders`), her store için çağrılır; `TRadAppStorage.SaveGrids/SaveLayouts` kapatır.
     Bölümü `ext.<ad>`.
2. **Sürüm kapısı bölüm başına.** `Store.Version` yalnız `form` ve `props`'u kapılar. Her `custom.<ad>`
   ve `ext.<ad>`'ın sürümü kökteki `sections` haritasında (`"custom/<ad>": n`) tutulur; katılımcı kendi
   sürümünü bildirir, uyuşmazsa yalnız o bölüm atlanır. Haritada olmayan = 0 (eski kayıtlar). Sürüm
   bölümün içine yazılmaz: katılımcının verisine karışır (ör. `TRadActionList.LoadFromJson` her anahtarı
   eylem adı sayar).
3. **Formu varsayılana döndür = kaydı sil + formu yeniden aç.** Anında uygulama, host'un `OnCreate`'te
   kodla verdiği değerleri DFM değeriyle ezerdi. Yeniden açılan form DFM → şirket düzeni → host kodu
   sırasını kendiliğinden kurar; her katılımcı için doğru ve ek kod gerektirmez. Customizer içindeki
   **tek kontrol / tek özellik** sıfırlama anında yapılır (oturum başı değeri bilinir).
4. **Customizer yalnız fark saklar**, izinli yol listesiyle uygular (izinsiz anahtar elle eklense de
   uygulanmaz). Taşınabilirlik izinli yollardan türetilir: `Left`/`Top` → taşınır, `Width`/`Height` →
   boyutlanır.
5. **Katman sırası**: DFM → şirket düzeni (`duzen.json`) → kullanıcı farkı → script `Form_AfterCreate`.
   `ApplyOverrides` sonunda `TRadFormCustomizer.Reapply(AForm)`.
6. **TMS bağımlılığı RadKon'a girmez.** Customizer bileşeni ve sağlayıcılar RadKon'da; düzenleme oturumu
   `RadScriptTmsDesign`'da, `initialization`'da kendini customizer'ın sınıf değişkenine kaydeder.
   Oturum kayıtlı değilse `Customize` anlamlı bir hata verir.
7. **RadKon runtime/design ayrımı**: `RadKon` çalışma paketi, `RadKonD` tasarım paketi.

## Birimler

| Birim | Paket | İçerik |
|---|---|---|
| `src/core/rad.formstate.core.pas` | RadKon | + `IRadStateProvider`, bölüm sürümü yardımcıları |
| `src/component/rad.formstate.component.pas` | RadKon | + `Attach/Detach`, sağlayıcı döngüsü, bölüm sürümleri, `ResetSaved`; `TRadStateItem` bildirim genellemesi; `TRadStoredValue.ValueType` setter'ı |
| `src/component/rad.formstate.customizer.pas` | RadKon | `TRadFormCustomizer` |
| `src/component/rad.formstate.dev.pas` | RadKon | `TRadGridStateProvider`, `TRadLayoutStateProvider` |
| `src/component/rad.formstate.pas` | RadKon | giriş birimi: + alias'lar, `RegisterProvider`, `ResetForm` |
| `src/vendor/tms/rad.formstate.customize.session.pas` | RadScriptTmsDesign | düzenleme oturumu (`TAdvFormDesigner` + inspector) |
| `src/vendor/tms/rad.formstate.customize.tools.pas/.dfm` | RadScriptTmsDesign | araç penceresi (DFM) |
| `src/vendor/tms/rad.script.hooks.pas` | RadScriptTms | `ApplyOverrides` sonunda `Reapply` |
| `src/vendor/tms/rad.script.design.pas` | RadScriptTmsDesign | `OnEditBehaviour` düzeltmesi |
| `src/packages/RadKonD.dpk` | — | `Rad.Register`, `Rad.Editor*`; requires `RadKon`, `designide`, `dclcxLibraryRS37` |

## Doküman şeması (eklenenler)

```json
{
  "schema": 1, "version": 3, "ppi": 96, "form": {}, "props": {}, "values": {},
  "sections": { "custom/Customizer1": 1, "ext/cxgrid": 1, "ext/dxlayout": 1 },
  "bases": { "ext/cxgrid": 2864213095, "ext/dxlayout": 918273645 },
  "custom": {
    "ActionList1": { "...": "..." },
    "Customizer1": { "ppi": 96,
                     "diff": { "btnKaydet": { "Caption": "Kaydet*", "Left": 120 },
                               "edtAd":     { "Font.Size": 11, "Color": 15790320 } } }
  },
  "ext": {
    "cxgrid": { "tvSatirlar": "<base64>" },
    "dxlayout": { "lytMain": "<base64>" }
  }
}
```

- `sections` store tarafından yazılır/okunur; katılımcı görmez. Sürümü 0 olan bölüm haritaya yazılmaz.
- Boş bölüm (katılımcı hiçbir şey yazmadı) kaydedilmez.

## API

```pascal
IRadStateProvider = interface
  function Name: RawUtf8;
  function Version: Integer;
  function Wants(AOwner: TComponent): Boolean;
  procedure Save(AOwner: TComponent; const ADoc: IDocDict);
  procedure Load(AOwner: TComponent; const ADoc: IDocDict);
end;

IRadStateVersion = interface      // isteğe bağlı; IRadStateful bileşen sürüm bildirmek isterse
  function StateVersion: Integer;
end;

TRadPropertiesStore
  procedure Attach(AComponent: TComponent);   // adlı ve IRadStateful olmalı; FreeNotification ile izlenir
  procedure Detach(AComponent: TComponent);
  procedure ResetSaved;           // kaydı siler, bu oturumun kapanış kaydını engeller
  class procedure RegisterProvider(const AProvider: IRadStateProvider);

TRadFormCustomizer = class(TComponent, IRadStateful, IRadStateVersion)
published
  property Allowed: TRadStateItems;   // bileşen + nokta yollu özellikler
  property Captions: TStrings;        // 'Font.Size=Yazı boyutu'; boşsa yerleşik Türkçe, o da yoksa yol
  property GridStep: Integer default 8;
  property OnChanged: TNotifyEvent;   // oturum kaydedince
public
  procedure Customize;                // oturumu açar (kayıtlı oturum yoksa ERadFormState)
  procedure ResetPath(AComponent: TComponent; const APath: string);
  procedure ResetAll;
  function IsAllowed(AComponent: TComponent; const APath: string): Boolean;
  function CaptionOf(const APath: string): string;
  class procedure Reapply(AOwner: TComponent); static;   // sahibin tüm customizer'larını yeniden uygular
end;
```

## Davranış

### Store
- **Yükleme**: (1) `values`; (2) sürüm uyuyorsa `form`, `props`; (3) her `custom.<ad>`: katılımcının
  sürümü kayıttakiyle aynıysa `LoadState`; (4) her kayıtlı sağlayıcı: `Wants` ise ve sürüm aynıysa `Load`.
- **Kayıt**: her katılımcının `SaveState`'i ve `Wants` diyen her sağlayıcının `Save`'i; boş bölüm
  yazılmaz.
- Bir katılımcının istisnası diğerlerini durdurmaz: hata `Errors`'a ve loga.
- `ResetSaved`: depodan kaydı siler ve bu oturumun kapanış kaydını engeller.
- `TRadFormState.ResetForm(AForm)`: sahibin bütün store'larında `ResetSaved`, sonra
  `class var TRadFormState.Reopen: TProc<TCustomForm>` (host atar: formu kapatıp aynı parametrelerle
  yeniden açar). Atanmamışsa form kapatılır ve kullanıcıya "form yeniden açıldığında varsayılan
  görünüm gelir" mesajı verilir (resourcestring).

### Customizer
- `Loaded` (çalışma anı): hiçbir store `Items`'ında listelemiyorsa uyarı loglanır ve customizer yalnız
  oturum içinde çalışır (değişiklikler saklanmaz).
- `LoadState`: `diff`'i okur, izinli yollarla ve kendi ppi'siyle ölçekleyerek uygular.
- `SaveState`: `{"ppi":..,"diff":..}`.
- `Reapply`: son yüklenen farkı yeniden uygular (şirket düzeninden sonra çağrılır).
- **Oturum**:
  - Açılışta: her izinli yolun değeri yakalanır (oturum başı); oturum boyunca seçilen kontrolün
    değişiklik öncesi değerleri geri alma yığınına itilir.
  - `TAdvFormDesigner` `OnEditBehaviour`: izinli yolu olmayan → `ebProtected` + `pmUnselect`;
    dxLayout içi ya da geometri izni yok → `ebLockedRuntime`; taşınabilir → `ebDefaultRuntime`.
    `MultiSelect := False`, `SnapToGrid := True`, `GridStep`. Boyut izni yoksa `OnCustomizeGrabs` boyut
    tutamaçlarını gizler; `OnMoveSizeControl` izinsiz geometri değişimini geri alır. Delete,
    Ctrl+C/V/X engellenir.
  - Seçim → inspector `InspectedObject`. Inspector `FilterPropertyEx` izinli yolu ve öneklerini kabul
    eder; önek satırları salt okunur; başlık `OnDrawRowHeader` ile Türkçe.
  - Kaydet: fark = eski fark + oturum başına göre değişen izinli yollar (varsayılanla kıyaslanmaz);
    `TRadPropertiesStore.SaveFor(Self)`. Vazgeç: oturum başı değerleri. Geri al: yığından. Varsayılana dön (seçili/tümü):
    anahtarları siler, oturum öncesi varsayılanı uygular, şirket düzenini (varsa) yeniden uygular.
- Araç penceresi DFM'de: üstte seçili bileşenin Türkçe adı, ortada inspector, altta düğmeler; form
  üzerinde yüzer, ana formu örtmez, son konumu kendi store'unda saklanır.

### Sağlayıcılar

- **Tasarım parmak izi** (`IRadStateDesignBound`): store, ilk `Load`'da (uygulamadan önce, store ömründe
  bir kez) böyle bir sağlayıcının `Save` çıktısının crc32c'sini alır ve kayda `bases` haritasına yazar.
  Yüklemede kayıttaki parmak izi bugünkü tasarımınkiyle aynı değilse bölüm uygulanmaz: geliştirici gridi
  ya da layout'u değiştirdiyse eski kullanıcı düzeni yeni tasarımın üstüne yazılmaz. Grid ve layout
  sağlayıcıları bunu kullanır; diğer sağlayıcılar etkilenmez.
- **cxgrid**: sahibin adlı her `TcxCustomGridView`'ı; `StoreToStream(S, [])` (filtre, özet, veri
  durumu yok: sütun sırası, genişlik, görünürlük, sıralama, gruplama); yüklerken
  `RestoreFromStream(S, False, False, [])` — formda olmayan sütun **yaratılmaz**, olan silinmez.
- **dxlayout**: sahibin adlı her `TdxLayoutControl`'ü; `SaveToStream`/`LoadFromStream`. Kullanıcı
  layout'un kendi Customization kipini açtığında değişen düzen saklanır. Şirket `.layout` kaynağı varsa
  o önce uygulanır (binder), kullanıcınınki store yüklemesinde değil `Reapply`'da sonra.
  *Not*: bu sağlayıcının sırası customizer ile aynı sorunu taşır; `Reapply` sağlayıcıları da kapsar.

## Entry Unit and Setup Call

- **Giriş birimi**: `rad.formstate` (değişmez).
- **Re-export**: + `TRadFormCustomizer`, `IRadStateProvider`, `IRadStateVersion`,
  `TRadGridStateProvider`, `TRadLayoutStateProvider`.
- **Kurulum** (2026-11-09): kod yok. Ana DataModule'de `TRadAppStorage` (girişten sonra `User`),
  formda `TRadPropertiesStore` ve `Items`'ında özelleştirici. Sağlayıcılar kendiliğinden kayıtlıdır.

```pascal
uses rad.formstate;
DmAna.AppStorage1.User := Oturum.UserName;
...
TRadFormState.Reopen := procedure(F: TCustomForm) begin ... end;  // host: formu yeniden aç
TRadFormState.ResetForm(Self);     // "formu varsayılana döndür" komutu
Customizer1.Customize;             // "formu düzenle" komutu (RadScriptTmsDesign yüklü olmalı)
```

- **Kabul**: host yalnız `rad.formstate` ekleyerek yukarıdakilerin hepsini çağırabilir; test ile kanıtlanır.

## Kabul ölçütleri (EARS)

1. **WHEN** store `Version` artırılmış bir kaydı yükler **THE SYSTEM SHALL** `form`/`props`'u atlayıp
   `values`, `custom` ve `ext` bölümlerini kendi sürümleri uyuyorsa uygulamak.
2. **WHEN** bir katılımcının sürümü kayıttakinden farklıysa **THE SYSTEM SHALL** yalnız o bölümü atlamak.
3. **WHEN** `ResetForm` çağrılır **THE SYSTEM SHALL** kaydı silmek, o oturumun kapanışında kaydetmemek ve
   formu `Reopen` ile yeniden açmak (atanmamışsa kapatıp kullanıcıyı bilgilendirmek).
4. **WHEN** kayıtta izin listesinde olmayan bir yol varsa **THE SYSTEM SHALL** onu uygulamamak.
5. **WHEN** geliştirici DFM'de kullanıcının dokunmadığı bir özelliği değiştirir **THE SYSTEM SHALL** yeni
   değeri göstermek.
6. **WHEN** form farklı ppi'de açılır **THE SYSTEM SHALL** kayıtlı `Left/Top/Width/Height`'ı ölçeklemek.
7. **WHEN** şirket düzeni ve kullanıcı farkı aynı özelliği değiştirir **THE SYSTEM SHALL** kullanıcı
   değerini uygulamak.
8. **WHILE** düzenleme oturumu açıkken **THE SYSTEM SHALL** hiçbir kontrole `csDesigning` açmamak ve
   izinli yolu olmayan kontrolü seçtirmemek.
9. **WHEN** grid düzeni yüklenir **THE SYSTEM SHALL** formda olmayan sütun yaratmamak.
10. **IF** bir katılımcı yüklemede istisna atarsa **THEN THE SYSTEM SHALL** diğer katılımcılara devam
    etmek ve hatayı `Errors`'a yazmak.

## İşlevsel olmayan

- Sağlayıcı döngüsü 300 yollu ölçüm formunda yüklemeye en çok 5 ms
  eklemeli (ölçülecek; bugün ~15 ms Win32).
- cxGrid kayıt boyutu ölçülür ve spec'e yazılır.
- Bütün testler Win32 + Win64; her yeni test önce mutasyonla kırmızıya çevrilir.

## Aşamalar

1. ✅ RadKon/RadKonD ayrımı; dört paket derlendi (08f525a).
2. ✅ Katılımcı sistemi, bölüm sürümleri, `ResetSaved`/`ResetForm`, ValueType setter. VCL testleri
   23/23 Win32 + Win64 (yeni 7); altı mutasyon (sürüm kapısı, sağlayıcı sürümü, istisna yalıtımı,
   `ResetSaved` kapısı, `Attach` bildirimi, ValueType çevirisi) her biri ayrı testi kırmızıya çevirdi.
3. ✅ cxGrid ve dxLayout sağlayıcıları (`rad.formstate.dev`, ortak taban `TRadStreamStateProvider`).
   Testler 4/4 (VCL runner'da 27/27) Win32 + Win64; 3 sütunlu grid kaydı 1.715 bayt; parmak izi kontrolü
   ve layout geri yüklemesi mutasyonla kırmızıya çevrildi. Not: kodla `CreateItemForControl` üst grup
   verilmezse öğe kök gruba girmez.
4. ✅ Customizer çekirdeği (`rad.formstate.customizer`) ve `Reapply` kancası. `LoadState`'in ikinci çağrısı
   "yeniden uygula" demektir: şirket düzeninin ezdiği yolların değeri o yolun sıfırlama varsayılanı olur
   (sıfırlama DFM değerine değil şirket değerine döner). Yükleme sonrası fark bileşenlerden yeniden okunur,
   kayıtlı değerler hep güncel ppi'dedir. Kanca facade'ı değil `TRadPropertiesStore.ReapplyOwner`'ı
   çağırır: facade tüm depo vendor'larını (UniDAC) içeri çekiyor, script test projeleri derlenmedi.
   Testler 8/8 (runner 35/35) Win32 + Win64; beş mutasyon her biri ayrı testi kırdı. Script testleri
   (Hooks 34, Facade 24, FacadeVcl 7, DesignVcl 35, Ide 18) yeşil; HooksTest'teki `TRadScriptJobs`/
   `TChannelBus` sızıntısı bu değişiklikten önce de vardı (kanca geri alınarak ölçüldü).
5. ✅ TMS oturumu (`rad.formstate.customize.session`) ve araç penceresi (`.tools.pas/.dfm`, interposer
   `TcxRTTIInspector`: `FilterPropertyEx` izinli yol + önekleri, `DoEditing` önek satırını düzenletmez —
   böylece düğme, çift tık ve Ctrl+Enter ile nesne diyaloğu da açılmaz —, `DoDrawRowHeader` Türkçe başlık).
   - Prob (`src/test/scratch/rad_formcustom/CustomizeProbe.dpr`, canlı form + `TcxTextEdit`): `*Runtime`
     davranışlarında hiçbir kontrole `csDesigning` açılmıyor; tık VCL ve DevExpress editörünü seçiyor;
     korunan ve kilitli (`ebLockedRuntime`) düğmenin `OnClick`'i çalışmıyor; **gerçek fare** sürüklemesi
     kontrolü taşıyor (`-realmouse` ile, kullanıcının imlecini oynattığı için isteğe bağlı). Gönderilmiş
     mesajla sürükleme taşımıyor: TMS sürüklerken gerçek imleci okuyor.
   - Oturum testleri 19/19 Win32 + Win64 (`CustomizeSessionTest.dpr`); dört mutasyon (`*Runtime` yerine
     `ebDefault`, varsayılana dönen yolun farktan çıkması, geri alma yığını, Vazgeç) her biri kırmızı.
   - `Commit` artık varsayılana dönen yolu farktan çıkarır: oturumdaki "sıfırla" Kaydet'le kalıcı olur,
     Vazgeç'le geri alınır.
   - **`TRadScriptDesigner` csDesigning "hatası" yokmuş**: form kipinde `ProtectedInverse` + boş liste
     her kontrolü korunan yapıyor, TMS korunanları `csDesigning` döngüsünde atlıyor. Düzeltmeden önce
     yazılan test (`DesignVclTest` S01c) yeşil geldi; kod değişmedi, test gerileme koruması olarak kaldı.
   - `DesignVclTest` sızıntısı (`TList`×2, `TcxStreamObjectData`): DevExpress `TdxLayoutControl.
     LoadFromStream` bozuk akışta istisna yolunda bırakıyor (bozuk kaynak çıkarılınca kayboluyor).
     Vendor hatası; bizde yalnız bozuk veriyle olur.
6. ✅ Tasarım anı: `TRadStateEditorModel.CreateFor(ARoot, AItems, AForStore)`; customizer kipinde yalnız
   kontroller listelenir, değerler/seçenekler sekmeleri ve hazır seçimler gizlenir. `RadKonD`:
   `TRadFormCustomizer` kaydı, "Kullanıcı İzinleri..." bileşen editörü ve `Allowed` özellik editörü.
   Editör testleri 19/19 Win32 + Win64; `Apply`'ın store'a dokunmaması mutasyonla doğrulandı. İlk
   tasarımdaki `AExclude` parametresi kaldırıldı: mutasyon onun hiçbir şeyi değiştirmediğini gösterdi
   (store sınıfıyla, customizer görsel olmadığı için zaten dışarıda).
7. ✅ Kurallar ve store bağı (2026-11-03, kullanıcı isteği: yüzlerce bileşenli formda tek tek seçim
   hataya açık; bir formda şifreli ve şifresiz iki store olabilir).
   - `rad.formstate.rules`: satır başına kural. `Sınıf[, Sınıf]: yol[, yol]` açar (sınıf adı
     kalıtımla eşleşir, bileşen adı ya da `*` da olur); `-Hedef`, `-Hedef.yol`, `-Hedef: yol` kapatır.
     Kapatan satır her zaman kazanır, `Allowed`'a da. `Font` gibi nesne özelliği yazılabilir
     yapraklara açılır (derinlik 3; `TFont`'ta `Height`/`Charset`/`Orientation`/`Pitch`/`Quality`
     atlanır, `Size` yeter); olmayan özellik sessizce atlanır. TypInfo kullanır: tasarım anı önizlemesi
     de çalıştırıyor, mORMot RTTI VMT'ye yama yapar.
   - Sıra: `TRadFormState.CustomizeRules` (uygulama geneli, açılışta) → customizer `Rules` → `Allowed`
     (tek bileşen istisnası) → kapatan satırlar → `Name` çıkar. Kurallar yalnız `TControl`'lere
     uygulanır; `Allowed` her bileşene. Sonuç bileşen başına önbelleklenir; `Rules`/`Allowed`/genel
     kural değişince ve her `Customize`'da yeniden hesaplanır (çalışma anında eklenen kontroller).
   - Hazır set `RAD_CUSTOMIZE_APPEARANCE`: konum/boyut, ipucu, yazı, renk, etiket/düğme/grup başlığı,
     cx editlerde `Style.Color`/`Style.Font`. Bilerek dışarıda: bir edit'in `Text`'i (veri, görünüm
     değil; veri bağlı kontrolde veritabanı değerini ezer), `Visible`/`Enabled` (kullanıcı gerekli
     düğmeyi gizleyebilir). Türe göre kural (`TCaption`) reddedildi: `TEdit.Text` de `TCaption`.
   - `Store` yayınlandı: customizer'ın değişiklikleri o store'un kaydına (şifresi, yeri) gider; boşsa
     sahibin ilk store'u (eski davranış). **2026-11-09'da kaldırıldı:** store `Items`'ında seçer.
   - Editör: "Kurallar" sekmesi (ilk sekme), canlı önizleme ("N bileşende M özellik", hatalı satırlar),
     "Hazır görünüm kuralları" düğmesi. Önizleme customizer ile aynı çekirdeği (`PathsFor`) çalıştırır;
     uygulama geneli kurallar tasarım anında bilinmediği için önizlemede yoktur. `LoadFromStore`
     listede olup geri yüklenemeyen yolu (eski sürümün kaydettiği `Edit1.Name`) atar.
   - `PermissionMode = rpAllowedOnly` (kullanıcı isteği: "yalnız seçtiklerim görünsün"): açan
     kurallar yok sayılır, kapatanlar ve `Name` çıkarma kalır. Varsayılan `rpRulesAndAllowed`.
   - Oturum kapanışı: form kendi sonunu pencereleri yok edildikten sonra bildirdiği için o anda
     designer kapatılmaz; araç penceresinin X'i oturumu bitirir (değişiklik varsa sorar).
   - Testler: kural 6, editör +2; VCL 44/44, editör 22/22, oturum 19/19 Win32 + Win64. Altı mutasyon
     (yasak, kalıtım, font süzgeci, DFM `Store` bağı, kural değişince yenileme, `Name` temizliği)
     her biri en az bir testi kırdı.

## Riskler

- TMS sürüklemesi DevExpress'li canlı formda hiç ölçülmedi; tıklama `*Runtime` kipinde kontrole
  ulaşmıyorsa aşama 5 yeniden planlanır.
- Bir yol hem store `Items`'ında hem customizer izin listesinde olursa iki kayıt çakışır: yükleme
  sırasında uyarı loglanır, customizer kazanır (sonra uygulanır).
- RadKonD ayrımı IDE kurulumunu değiştirir: önce eski RadKon kaldırılır, sonra RadKon ve RadKonD.
- Customizer'daki tek özellik sıfırlaması oturum başı değerini uygular; host o özelliği `OnCreate`'te
  kodla değiştiriyorsa oturum başı değeri zaten host'un değeridir, sorun yok.

## Kapsam dışı

- Kontrol ekleme/silme, olay bağlama (şirket tasarımcısının işi).
- Çoklu seçim (inspector tek nesne).
- dxLayout içinde customizer ile taşıma (layout'un kendi kipi kullanılır).
