# Changelog

All notable changes to RAD Library AI Spec-Kit are documented here.

## Mandatory: record every file that was added, removed or renamed

**Any commit that adds, deletes or renames a file under `.agents/rules/`,
`.agents/commands/`, `.agents/skills/`, `tools/`, or any root-level document
must name that file here, in the same commit.** Not "updated the rules" —
the actual path, and one clause saying what it is for.

Three things in this kit read the file inventory and go wrong silently when
it drifts: `docs/proje-haritasi.md` states what exists and how many, and the
count gate in `tools/verify-kit.ps1` compares those claims against disk;
`tools/generate-ai-configs.ps1` produces one copy or link per source file, so
a file nobody recorded is a file nobody notices going stale; and anyone
auditing this kit later reconstructs what happened from this file plus
`git log`.

A change that only edits the *contents* of an existing file needs no
inventory line — describe the behavior that changed instead. The rule is
about files appearing, disappearing or moving, because those are the changes
that break something else in the kit.

## [Unreleased]

### Fixed — toplu kaydetme listesinde uzantısız birim

- `Rad.Ide.TopluKaydet`: listedeki `md.crm`, `md.pas` olarak aranıyor ve "dosya yok" diye atlanıyordu. Artık yalnız `.pas` ve
  `.dfm` uzantı sayılır. Atlanan satır aranan tam yolu yazar. Kural IDE'siz `TRadKaydetListesi.BirimYolu`'nda
  (`Rad.Editor.Tools`), testi `rad_radmenu`'de. Komutun değişmesi için `RadKonD` paketi yeniden kurulmalı.

### Added — `TDev.AdliRenk`

- `help.Dev`: adlı rengin (`TdxNamedColorKind`) etkin skindeki `TColor` değeri. `AdliRenkMetni` artık bunu kullanır.

### Added — `TDev.PopupGoster` bir bölgenin yanında açılabiliyor

- `help.Dev`: `PopupGoster(APanel, AYer, ABolge, AKapaninca)` aşırı yüklemesi. Popup denetimin tamamına değil, içindeki
  bölgeye (navigatör düğmesi, hücre) bağlanır; bölge formun sağ yarısındaysa sağa hizalanır. Eski çağrı değişmedi.

### Fixed — "Masaüstüne gönder" çoklu seçimde yalnız bir simge gönderiyordu

- Menü sayfasında seçilen kısayolların hepsi gider; ağacın masaüstü dalına sürüklemek ve "Boyut" da artık seçimin
  tamamına uygulanır. Hepsi tek "Geri al" adımıdır. Menü yazısı: "Seçilen N öğeyi masaüstüne gönder".
- `TRADDesktopView`: `ActionItems`, `SendTargets`, `PlaceShortcuts`, `ResizeItems`. `TRADCommandDragObject`:
  `CreateIds`, `IdsIn`. `OnSendToDesktop` imzası aynı; kendi işleyicisini yazan `SendTargets(Item)` okumalı.

### Changed — RESTRequest4D dışarıdan gelir, Toast kapalı

- `src/vendor/restrequest4d/` silindi (`LICENSE` ve yedi `RESTRequest4D*.pas`). Birimler artık IDE library
  path'indeki RESTRequest4Delphi kaynağından gelir ve `RadKon`'a örtük girer (W1033); `contains`'ten çıkarıldı.
  `ACKNOWLEDGMENTS` buna göre güncellendi (MIT bildirimi ikilide kalır).
- `rad`: Toast4D bağımlılığı kapatıldı; `Toast.Error`, `Info`, `Success` ve `Warning` şimdilik hiçbir şey göstermez.

### Fixed — RadKon derlenmiyordu (E2621)

- `RadKon.dpk`/`.dproj`: DevExpress ve UniDAC VCL `requires` satırları geri eklendi. Onlarsız 342 DevExpress birimi
  pakete örtük giriyor, export tablosu 65536 sınırını aşıyordu (`E2621`). Var olmayan göreli mORMot `ui` arama yolu
  silindi. RadKon Win32/Win64; RadKonD Win32; RadScriptTms ve RadScriptTmsDesign Win32/Win64 derleniyor.
### 2026-12-23, RadReports: functions callable from a report design

- `IRadReports.AddFunction(declaration, handler, category, description)` registers a host function for every report of the service (`OnUserFunction`, FastReport 2027.1.0); the designer lists it. First user: ERPPlus `Simge(kod)`, the currency's symbol. A design that calls it needs a program built with this version.
- CSV and text exports are written as UTF-8 with BOM: the ANSI code page has no `₺`, which came out as `?`.

### Changed — modal pencere sekme almaz

- `Help.vcl`: `TFormHelper._Modal` açtığı `TRadFormBase` formunda `ShowInTabs := False` yapar; sekme çubuğu modal
  pencereye sekme açmaz (test kancası formu modal açmadığından işaret `fsModal`'a bırakılmaz).
- `Help.vcl`: `TFormHelper._ShowModal`, `_Modal`'ın çekirdeği: var olan formu modal gösterir (sekmesiz, test
  kancasından geçer), serbest bırakmaz. Önceden kurulması gereken form (akıcı kurulumlu liste) bunu kullanır.

### Fixed — sekme kapanınca odak açan forma döner

- `rad.tms.formtabs`: etkin sekmenin formu kapanınca (ya da sekmeden çıkınca) odak, ondan önce etkin olan forma döner.
  TMS etkin sekme silinince sıradakini seçer (`TOfficeTabCollection.Delete` -> `SelectNextSequentialTab`) ve sekme
  çubuğu onun formunu öne getiriyordu: modal bir pencere kapanınca odak sekme çubuğunda yanındaki forma gidiyordu.
  `TRadFormTabs` artık etkinleşme sırasını tutar; silme sessiz yapılır.

### Added — biçimli uyarı ve bilgi metni

- `help.Dev`: `TDev.UyariMetni` (kalın, aktif skin'in Danger rengi, BBCode) ve `TDev.BilgiMetni` ("Başlık: değer",
  başlık kalın). Değer `[NOPARSE]` içinde; layout öğesi başlığı, düğme ve mesaj kutusu bu biçimi çizer.

### Added — telefon, IBAN, VKN/TCKN

- Eklendi: `src/core/rad.numara.pas` (VCL'siz): `TRadTelefon` (E.164 rakama çevirme, ulusal numaraya verilen ülke
  kodu, gösterim), `TRadIban` (sade biçim, dörderli gösterim; geçerliliği veritabanındadır), `TRadVergiNo` (VKN GİB
  ve TCKN kontrol haneleri), `TRadNumara.Rakamlar`.
- Eklendi: `src/component/rad.dev.numara.pas`, RadKon paketinde: `TRadNumaraEditProperties` (odak dışında
  `rad.numara` ile biçimli gösterir, saklanan değere dokunmaz) ve `TRadNumaraRepositoryItem` (`Rad.Register`'da
  "Rad Numara"). Paketin IDE'de yeniden derlenip kurulması gerekir.
- `Entegre.Banka`'nın IBAN temizliği `TRadIban.Sade`'yi kullanır.

### Added — IDE toplu kaydetme komutu

- Eklendi: `src/packages/Rad.Ide.TopluKaydet.pas` (Open Tools API, `TRadTopluKaydet.Calistir`), RadKonD paketinde.
  RadMenü'de **Listedeki birimleri IDE ile kaydet** (`Rad.Editor`). Sağ tık RadMenü'sünde görünmez, çünkü seçimle
  çalışmaz.
- Silindi: `src/packages/RadIdeKaydet.dpk`, `RadIdeKaydet.dproj`, `RadIdeKaydet.res`. Komut önce bu ayrı paketteydi
  (e415d54) ve Tools menüsünün ilk öğesiydi; sahibin isteğiyle RadKonD'ye taşındı. Kurulu `RadIdeKaydet.bpl` IDE'den
  kaldırılmalı. Aynı birim iki pakette olursa IDE ikincisini yüklemez.
- Komutun davranışı: Etkin projenin git kökündeki `analysis/ide-kaydet.txt` listesini okur (satır başına bir birim, `+` yalnız
  bağlam için açık tutulur, `#` yorum). Önce bütün birimleri açar, sonra her birimi tasarımcıya kaydettirir
  (`MarkModified` + `Save`) ve yalnız kendi açtıklarını ters sırayla kapatır.
  Kaydetmediği durumlar şunlar: birim IDE'de açık ve kaydedilmemiş değişikliği varsa, ya da açılırken bir pencere
  çıktıysa. Pencereyi bir WH_CBT kancası yakalar ve metnini rapora yazar. Atlanan birim kapanırken IDE dosyayı yazmışsa,
  açmadan önceki baytlar geri yazılır. Rapor `analysis/ide-kaydet.rapor.txt` dosyasına ve Messages penceresine gider.
  Doğrulama RAD Studio 37.0 (Delphi 13.2) `ToolsAPI.pas` ile yapıldı. Geçici bir ERPPlus kopyasında araç kaydı, elle
  tasarımcı kaydıyla bayt bayt aynı çıktı (`doviz.kur.k`). Okuma hatalı form ve kaydedilmemiş değişikliği olan açık birim
  atlandı, dosyalarına dokunulmadı.

### Fixed — SQL literal üretimi (ERPPlus gece analizi radlib-core F-4, F-5)

- `Help.DB.FieldToSqlStr`: tamsayı dalı değeri `VarAsType(varInt64)` ile sayıya çevirir (`'1 or 1=1'` artık SQL'e
  girmez, istisna verir); `ftCurrency/ftBCD/ftFMTBcd`, `ftBoolean`, `ftGuid`, `ftTimeStamp` ve `ftExtended` literal
  üretir; desteklenmeyen tip `EArgumentException` verir. Eskiden bu tipler boş metin dönüyor, `kolon =` gibi geçersiz
  SQL çıkıyordu. Asıl yol yine `rad.sqlfilter` parametreleri.
- `Help.uni.TUniMacroHelper._AddStr`: değer `QuotedStr` ile tırnaklanır (içteki tırnak ikilenir); `deprecated`, çünkü
  değer SQL metnine girer. Çağıranı yok.
- Testler: `rad.db.filter.Tests` 4 yeni (sayısal olmayan tamsayı, BCD, boolean, desteklenmeyen tip).

### Added — RadReports tek anahtarlık varsayılan

- `IRadReports.LoadDefaults(klasör, anahtar)`: ikinci parametre verilince yalnız o anahtarın dosyaları (`<anahtar>.fr3`, `<anahtar>@<tasarım>.fr3`) yüklenir; boşsa eskisi gibi klasörün tamamı. ERPPlus ilk basışta yalnız o raporun varsayılanını yükler (`mdERP.Rapor`). Test: `LoadDefaults_AnahtarVerilinceYalnizOnu`.
- `.agents/skills/fastreport-vcl/references/pitfalls.md` 11. madde: bantta `DataSet=""` bandı adı boş ilk köprüye bağlar (üç kopya aynı).


### Changed — FastReport VCL skill

- Eklendi: `.agents/skills/fastreport-vcl/references/api.md`, `references/pitfalls.md`, `references/radreports.md`. FastReport VCL skill'i (`.agents/skills/fastreport-vcl/`) kurulu 2027.1.0 kaynağından yeniden yazıldı: kısa `SKILL.md` + `references/api.md` (kaynakta okunan üyeler, varsayılanlar), `references/pitfalls.md` (köprü önce şablon sonra, BCD → `Double`, sessiz çalıştırma, tasarımcı globali, script yetkisi), `references/radreports.md` (rad-library RadReports özeti). Eski sürümdeki FireDAC örneği ve kaldırılmış katman modeli çıkarıldı. Üç kopya aynı (ERPPlus, rad-library, delphi-library-expert; yalnız giriş paragrafı farklı).
- `src/share/rad.reports.md`: kurulu FastReport sürümü 2027.1.0. `TODO.md` RAD-21: RadReports `BCDToCurrency` kararı.

### Fixed — navigator fare izlemesi

- `help.Dev` `TDev.ReleaseNavigatorTracking(AOwner)`: TreeList/VerticalGrid'in yerleşik navigator'ının fare izlemesini
  bitirir. DevExpress 26.2.3 `TcxCustomNavigatorSiteViewInfo` `MouseMove`'da `BeginMouseTracking` çağırır, yok edilirken
  `EndMouseTracking` çağırmaz (`cxInplaceContainer`); fare navigator'ın üstündeyken form kapanınca izleme zamanlayıcısı
  serbest bırakılmış nesneyi çağırıyordu (`EAccessViolation`, `TcxNavigatorViewInfo.GetButtonCount`). Uygulamaların
  taban formu `BeforeDestruction`'da çağırır.

### Added — stil kataloğu

- `src/component/rad.stilkatalog.pas` (`TRadStilKatalogu`, RadKon paketinde): stil deposunun stillerine açıklama, grup
  ve "değiştirilebilir" verir; stilin DFM'deki asıl durumunu (adlandırılmış renk dahil) `Loaded`'da tutar, kullanıcı
  değerlerini (`TRadStilDegerleri`, '#RRGGBB') üstüne yazar ve `Boya` ile skin boyamasından sonra yeniden uygular.
  `AdliRenk`/`AdliRenkBul`: adlandırılmış rengi aktif skin paletinden çözer.

### Changed — dm.dev

- `Tdm_dev.OnStillerBoyandi`: skin boyamasından sonra çağrılır. Adlandırılmış yazı rengi (`TextColorType = NamedColor`)
  de boyanır. **Kaldırıldı:** `StilYaziRengi` ve `TStilYaziRengi` (açık/koyu zemin çiftleri); yerine DFM'de adlandırılmış
  renk. Tek kullanıcı ERPPlus `md.erp` idi, aynı değişiklikte taşındı.

### Fixed — pencere kancası kendi yok edilişinden sonra alanına dokunuyordu

- `TWinControlHook.OncekiYordam` (Help.vcl): eski pencere yordamını çağırır, çağrı sürerken kanca yok edildiyse
  False döner (`Destroy` yığındaki çağrı çerçevelerine bildirir, iç içe mesajlar dahil). `TRadFormTabLink.DoWndProc`
  ve `TFormEventBridge.DoWndProc` bunu kullanır: form `CM_RELEASE`'te kendini ve sahibi olduğu kancayı serbest
  bırakınca artık `FTabs`/`FControl` okunmuyor. Önce serbest belleği okuyordu; bellek işletim sistemine dönmüşse
  erişim ihlali (ERPPlus YAP-169; test ERPPlus `formtabs.kanca.Tests`).

### Added — ağaçtaki masaüstüne sürükle-bırak

- `TRadDeskMenuTree`: komut düğümü ve sayfa kısayolu ağacın masaüstü dalına bırakılınca masaüstüne kısayol olur.
  Ağaç `OnDragOver`/`OnDragDrop`/`OnMoveTo`'yu zincirler; `OnMoveTo` cxTreeList'in bırakma sonrası düğüm
  taşımasını iptal eder. Boş masaüstünün kökü de görünür.
- `TRADDesktopView`: kısayol döşemesi sayfa dışına sürüklenince VCL sürüklemesine döner (`DoStartDrag`); görünüm
  kendi döşemesini geri bırakınca yeni kısayol yapmaz.
- `TRADCommandDragObject.CreateId` ve `IdIn(Commands)`: menü öğesi olmadan komut kimliği taşır.

### Changed — menü ağacı kapalı açılır

- İlk `Doldur`'da bütün gruplar kapalı (önce kök gruplar ve masaüstü kökü açıktı).

### Added — `TRadSearchBox.BarItem`: ribbon/araç çubuğu arama kutusu

- `TRadSearchBox` artık bir `TcxBarEditItem`'a da bağlanır (`BarItem`, `Edit` ile birbirini dışlar). Ribbon sekme
  alanındaki kontrol kabına konan `TcxButtonEdit` kendi yüksekliği ve zeminiyle oturmuyordu (ERPPlus, 2026-12-18).
  Öğenin olayları bağlanır; metin ve konum o anki yerinde editörden (`ActiveEdit`) okunur; Enter/Esc kutuda
  kullanıldığında araç çubuğu düzenlemeden çıkmaz. Ayrıntı: `docs/specs/rad.search.md` karar 9.
- Test: `rad.commands.Tests` 3 yeni (bağlama/geri verme, öğe önce yok edilince, odak ve Esc sırası);
  `RunDesktopVclTests` Win32 ve Win64 96/96.

### Changed — Breaking: `IPermission.Get` artık tahmin etmiyor

- `Get(x, True)` listede olmayan her adı verilmiş sayıyordu, çünkü küme yalnız verilenleri tutar ve "reddedildi"
  diyemez. Yeni `TRadPermissions.SilentError` (varsayılan `False`): yetkiler hiç yüklenmediyse ya da ad listede yok ve
  varsayılan `True` ise `ERadPermission` fırlatır; listede yok ve varsayılan `False` ise False döner. `True` iken her
  durumda varsayılanı döner (eski davranış). Yeni `IPermission.IsLoaded`.
- **Geçiş:** `TRadQuerySetting.LoadPermission` `<kapsam>.add/.edit/.delete`'i `True` varsayılanla sorar. Host ya bu
  adları yetki listesine koyar ya da açılışta `TRadPermissions.SilentError := True` yazar. Hiç yetkisi olmayan
  kullanıcı için `Data.FromJson('[]')` çağrılmalı.
- `ERadPermission` `Permission.Edit`'ten `rad.permission`'a taşındı; eski ad takma ad olarak duruyor.

### Fixed

- Masaüstü görünüm diyaloğunda iki açılır kutu aynı `TabOrder`'ı taşıyordu; Tab tuşu "İkon"u atlayıp en sona
  bırakıyordu.
- Arama listesi (`TRadSearchPopup`) ekranın sağ kenarına yakın kutuda monitörün dışına taşıyordu; artık yatayda da
  çalışma alanında kalıyor.
- Kısayol düzenleyicideki İngilizce başlıklar Türkçeleşti: "Name" → "Komut", "Key" → "Kısayol", "Reset" → "Geri al".
- Silindi: `src/test/RunTests.dpr`, `src/test/RunTests.dproj`, `src/test/RunTests.res`, `src/test/run_tests.bat`,
  `src/test/build_run_log.txt`, `src/test/dunitx-results.xml`, `src/test/test_results.xml`. Koşucu 37 eksik DUnitX
  yoluna bağlıydı ve derlenmiyordu; testlerinin hepsi `src/test/scratch` altındaki koşucularda.
- `IPermission.IsExists`, `Get` ve `Add(..., False)` verilmiş bir yetkiyi hiç bulmuyor ve silmiyordu. Ad, mORMot'un
  tipsiz `FindHashed` parametresine RawUtf8'e çevrilmeden gidiyordu. Yeni test: `src/test/unit/rad.permission.Tests.pas`
  (çekirdek koşucusunda).
- `TSmartCache.AddOrSet`, var olan bir record, dizi veya NaN değerini güncellerken sonsuz döngüye giriyordu.
  "Okunduğundan beri değişmedi" denetimi artık değer eşitliğine değil anlık görüntüye bakıyor.
- `FieldToSqlStr` ayın son gününde `EConvertError` veriyordu: `rad.db` BETWEEN üst sınırına bir gün eklerken günü
  tarihe değil gün alanına ekliyordu. Bu yüzden üst sınırı ay sonu olan bir tarih filtresi hiç çalışmıyordu.
- Rapor parametreleri (`IRadReport.Param`) FastReport'a 2 ondalığa yuvarlanmış gidiyordu (`34.1285` → `34.13`);
  FmtBcd değerler de sayı yerine metin olarak gidiyordu. Biçimleyici artık `TRadReportParam.Expr` (yeni, public).
- `TRadDBCheckListBox.AValues` ataması veritabanına hiç yazılmıyordu: kayıt Edit kipine girmiyor, `Post` değeri
  atıyordu. `TRadDBCheckComboBox`'taki aynı hatanın çözümü (`SetEditMode`) liste kutusuna da uygulandı.
- `TRADDesktopView.DoResetLayout` sonrası hover ve basılı öğe serbest bırakılmış düzeni gösteriyordu; bir sonraki
  boyama ya da ipucu silinmiş belleği okuyordu (c4daa36'nın `Reloaded` için kapattığı açığın aynısı).
- Script paket yöneticisi Yeni, Sil ya da İçe aktar ile listeyi yenilerken IDE'de açık paketi serbest bırakıyordu;
  IDE silinmiş nesneyle çalışıyor, yönetici kapanınca IDE açık kalıyordu. Paket artık IDE kapanana dek tutuluyor.
- `TRadWorkers.Cancel` ve `Clear`, `WaitJob` bekleyenini uyandırmıyordu; `WaitJob(INFINITE)` sonsuza dek askıda
  kalıyordu. İkisi de artık bekleyeni uyandırıyor; çalışmayacak bir iş için `WaitJob` `False` döner.
- `TRadTask.Wait`, kuyruktaki son ilerleme bildirimi çalışmadan görevi serbest bırakıyordu; bildirim silinmiş
  görevle çalışıyordu (RLC-07, testte 20 turun 20'sinde). Wait artık önce kuyruğu işliyor.
- `TRadPermission` `psDfm` kipinde `Edit` ve `Show` ile alandan okuyup DFM'deki tanımları eziyordu. Artık yalnız
  `psDatabase` iken alandan tazeliyor.
- `rad.searchexpr` arama kutusu yalnız PostgreSQL'de çalışan SQL üretiyordu (`ILIKE`, `cast(... as text)`). Artık
  `IRadSqlFilter.GetDialect`'e göre MSSQL, MySQL ve Firebird biçimini yazıyor.
- Script paket yöneticisi sıralı/filtreli grid'de yanlış kaydı düzenliyordu: görünür satır indeksi veri indeksi gibi
  kullanılıyordu (`Controller` → `DataController.FocusedRecordIndex`).
- `TRadDbFilter` BETWEEN: tarih alanında üst sınıra bir sonraki günün kayıtları da giriyordu; üst sınırı boş
  NOT BETWEEN tersine dönüyordu. Yeni test: `src/test/unit/rad.db.filter.Tests.pas`.
- KP (`rad.scripting.kp`) olay/zaman görevleri ana bağlantıyı başka iş parçacığından paylaşıyordu ve `Msg` worker
  iş parçacığında pencere açıp asılıyordu. Her görev artık kendi bağlantısını açar, `Msg` loga yazar.
- `TRadCustomFieldsFrame.Rebuild` yükleme hatasında grupları iki kez serbest bırakıyordu.
- `TRadCustomFieldStore.SaveLayout` silme ile eklemeyi ayrı yapıyordu; ekleme patlayınca kullanıcının düzeni
  kayboluyordu. İkisi artık tek transaction'da.
- `TRadTask` `Before` içinde iptal edilince `OnCancel` ve `OnFinally` çalışmıyordu; böyle bir alt görev `WhenAll`'u
  sonsuza dek bekletiyordu.
- `TRADDesktopView` fare basılıyken Delete'e izin veriyordu; bırakış serbest bırakılmış öğeyi okuyordu.
- `TRadPropertiesStore` aynı formdaki ilgisiz bir `TRadAppStorage` serbest kalınca ona kayıt yapıyor, sonra asıl
  depoya kaydetmiyordu.
- `TRadConfig`: okunamayan dosyadan sonra bir daha kaydetmiyordu (`fsoDisableSaveIfNeeded` kalkmıyordu); kayıt artık
  geçici dosya + atomik değiştirme ile yazılıyor; getter'lardaki çıplak `except`'ler `EVariantError`/`ESynVariant`'a
  daraltıldı ve loglanıyor.
- `TChannelBus`: `SubscriberCount` ve `RunInterceptors` kanal/abone değişirken serbest bırakılmış belleği okuyordu.
- e-Belge: UTF-8 olmayan HTTP hata sayfası `EEncodingError` ile durumu `Uncertain` yapıyordu (artık HTTP durumu
  korunuyor); `TUblInvoice.Clear` dört isteğe bağlı para birimi kodunu sıfırlamıyordu.
- Raporlar: bir veri kümesinin hatası sonrakilerin denetimlerini kapalı bırakıyordu; `TMenuBinder` öğesi silinince
  popup silinmiş nesneyi çağırıyordu; dışa aktarma diyaloğu iş çalışmadan hedef dosyayı siliyordu.
- `Entegre.Banka` IBAN ve işlem kimliklerini 30 karakterde kesiyordu.
- `Help.uni.pas` ve `rad.utils.pas`'taki bozuk (U+FFFD) Türkçe yorumlar git geçmişinden kurtarıldı; kullanılmayan
  `mormot.ui.controls` `rad.utils`'ten çıkarıldı; BOM'suz 11 prob dosyası UTF-8 BOM'a çevrildi.
- Testler: `rad.date.Tests` çekirdek koşucuya eklendi (hiç çalışmıyordu); `[TestCase]` → `[NamedTestCase]` (yerel
  DUnitX); `EsZamanliSetDataGetDataHataVermez` testindeki serbest bırakılmış göreve yazma düzeltildi.

- **Removed `tools/register.bat`.** Kits are no longer registered: a folder under the hub's `kits_root` with
  `AGENTS.md` and `settings.json` is a kit. `local-machine-registry.md` updated to match.

- Added Antigravity CLI support: every `.agents/rules/*.md` now declares a `trigger` (replacing `alwaysApply`; `globs` is a comma-separated string).

### Added — "Masaüstüne gönder"

- `TRadDeskMenuTree.GonderOgesi` (ağacın sağ tık menüsündeki öğe), `MasaustuneGonder`, `MasaustuneGonderVar`: odaktaki
  komutu masaüstüne kısayol olarak koyar. Sayfa açıkken masaüstü gizli olduğu için sürüklemek mümkün değildi.
- `TRADDesktopView.PlaceShortcut`, `OnSendToDesktop`, `CanSendToDesktop`, `SendToDesktop`; kısayol menüsünde
  "Masaüstüne gönder" (menü ağacı `Sayfa`'ya bağlar). `TRadDeskGrid.FreeCell`: ilk boş hücre, diğer simgeler itilmez.
  Aynı komut ikinci kez eklenmez.
- `rad.desktop` `gsIcon`'u da dışa verir.

### Fixed — farenin geri tuşu "Range check error" veriyordu

- `tools/verify-kit.ps1`: the placeholder check no longer reads `CHANGELOG.md` and `docs/*-analysis.md`.
- `WM_APPCOMMAND`'ın komutu `HiWord(Message.LParam)` yerine `Message.LParamHi` ile okunur. Fareden gelen mesajda
  üst sözcüğün 15. biti (FAPPCOMMAND_MOUSE) açık, `LParam` Win32'de negatif; `{$R+}` ile derlenen ERPPlus'ta
  `HiWord`'ün `DWORD` parametresine geçerken `ERangeError` atıyordu. Testler artık gerçek fare değerini ($8001)
  gönderir; önce kırmızıydı. Tuzak `.agents/rules/delphi-conventions.md`'ye eklendi.

### Fixed — menü sayfası değişince erişim ihlali

- `TRADDesktopView.Reloaded` fare altındaki döşemeyi sıfırlar. Sayfa yeniden kurulunca (menü grubu değişince) eski
  döşemeler serbest kalıyor, fare altı onlardan birini göstermeye devam ediyordu; sonraki boyama ERPPlus'ta
  "Access violation ... Read of address FFFFFFFF" verdi (map: `System.@UStrEqual`). Test
  `Sayfa_YenidenKurulunceFareAltiSifirlanir` önce kırmızı.

### Changed — Geri artık üst menüye gider; gezinme geçmişi ve İleri kaldırıldı

- Kullanıcı kararı: `TRadDeskMenuTree.Geri` gösterilen yerin ağaçtaki üst menüsüne, en üstte masaüstüne gider.
  `Ileri`, `IleriVar`, `Yukari`, `IleriDugmesi` ve geçmiş kaldırıldı; `GeriVar` "üst yer var mı" demek.
- `TRADDesktopView.OnNavigate`/`TRadDeskNavigation` yerine `OnBack: TNotifyEvent` (Backspace, Alt+Sol, Alt+Yukarı,
  farenin geri tuşu). Hepsi yayımlanmamış sürümdeydi.
- Test: `rad.desktop.menutree.Tests` 33/33, `RunDesktopTests` 44/44, `RunDesktopVclTests` 89/89; Win32 ve Win64.

### Fixed — menü sayfasının son düzenlemesi kapanışta kayboluyordu

- `TRADDesktopView` yok edilirken bekleyen sayfa kaydını yazar. Sayfa görünümünün form store'u yok; `SaveDelayMs`
  dolmadan form kapanırsa son düzenleme kayboluyordu. Test `Sayfa_KapanistaBekleyenKayitYazilir` önce kırmızı.

### Added — gezinme tuşları ve fare yan tuşları

- `TRADDesktopView.OnNavigate` (`TRadDeskNavigation`: `dnBack`, `dnForward`, `dnUp`): Alt+Sol/Sağ/Yukarı, Backspace
  ve fare geri/ileri tuşu (`WM_APPCOMMAND`).
- `TRadDeskMenuTree.Yukari` ve Explorer tuşları ağaçta da, iki görünümde de: Alt+Sol ve Backspace geri, Alt+Sağ ileri,
  Alt+Yukarı üst grup, fare yan tuşları. Ağaç görünümlerin `OnNavigate`'ini bağlar.
- Test: `rad.desktop.menutree.Tests` 3 yeni (34/34), `RunDesktopTests` 44/44, `RunDesktopVclTests` 89/89; Win32 ve
  Win64. RadKon Win32/Win64 derlendi.

### Changed — menü sayfası masaüstünü her yerleşimde gizler

- `TRadDeskMenuTree`, `Masaustu` ile `Sayfa`'nın `Visible`'ını artık `Parent`'larına bakmadan değiştirir. Eskiden
  yalnız aynı `Parent`'ta değiştiriyordu: ERPPlus'ta sayfa `alClient` bir panele taşınınca panel masaüstünü örttü
  ve masaüstü boş göründü. Test `Sayfa_AyriPaneldeDeMasaustuGizlenir` (31/31, Win32 ve Win64).

### Added — menü ağacında geri/ileri ve adres çubuğu

- `TRadDeskMenuTree.Geri/Ileri/GeriVar/IleriVar`: Explorer gibi gezinme geçmişi (en çok 50). Kayıt gösterilen yer
  (menü grubu ya da masaüstü) değişince yazılır; yaprak yeni kayıt değildir. Ağaçta Alt+Sol/Alt+Sağ.
- `GeriDugmesi`/`IleriDugmesi` (`TcxButton`): tıklamayı ve `Enabled`'ı ağaç yönetir.
- `Adres` (`TdxBreadcrumbEdit`): kök masaüstü, altında adı olan menü grupları; ağaçla iki yönlü eşlenir, adresten
  gezinme de geçmişe yazılır, her `Doldur`'da yeniden kurulur.
- Test: `rad.desktop.menutree.Tests` 6 yeni (30/30), Win32 ve Win64. RadKon Win32/Win64 derlendi.

### Added — ayara bağlı menü sayfaları

- `TRadDeskMenuTree.Sayfa` (ikinci bir `TRADDesktopView`): ağaçta seçilen menü grubunun çocukları döşeme olarak
  görünür, alt menü klasör (`dkPage`), komut kısayol; klasör döşemesi ağaçta o menüyü seçer (Windows Gezgini gibi).
  Yaprak seçilince üst grubun sayfası açılır, döşemesi seçili gelir. Masaüstü düğümü masaüstünü geri getirir.
- `TRADDesktopView.ShowPage/PageKey/OnOpenPage`: sayfanın şirket ve kullanıcı katmanı
  `desktop\pages\<Name>` altında; menüden üretilen döşemeler en alttaki katman. Sayfada "Görünüm" menüsü yok.
- `TRadDeskStore`: kapsam parametresi, `PageScope`, `LoadUser/SaveUser/DeleteUser`. `TRadDeskItemKind`'a `dkPage`
  (JSON `page`), `TRadDeskSettings.MenuPages` (varsayılan açık, JSON `menuPages`) ve görünüm diyaloğunda "Menü
  sayfaları". `rad.desktop` `dkPage` ve `TRadDeskSettings`'i dışa verir.
- Test: `rad.desktop.menutree.Tests` 7 yeni (24/24), `TDesktopStoreTests.PageScope_LayersApartFromTheDesktop`
  (görünüm 89/89), core 44/44; Win32 ve Win64. RadKon Win32/Win64 derlendi.

### Added — menü ağacında kullanıcının masaüstü

- `TRadDeskMenuTree.Masaustu` (`TRADDesktopView`) verilince masaüstü ağacın ilk kök düğümü olur; başlığı
  `MasaustuBasligi` (boşsa `Application.Title`). Kutu ve klasörler alt düğüm, kısayol, dosya ve panolar yaprak;
  sıra ekrandaki yerdir (satır, sonra sütun). Widget, eksik ve yetkisiz kısayol, boş grup gösterilmez.
  Çift tıklama ya da Enter `ExecuteItem` ile çalıştırır.
- `TRADDesktopView.AddLayoutListener/RemoveLayoutListener`: her düzen değişikliğinde ve `LoadState`'te haber
  verir; ağaç bununla kendini yeniden kurar (sıraya alınarak: bırakma anında ağaç sürüklemenin kaynağıdır).
  `ResolveItem` artık public.
- Ağaca bırakma yok: `OnDragOver` atanınca `TcxTreeListController.DragDrop`, kaynağı ağacın kendisi olan
  sürükleme nesnesinde düğümü ağaç içinde taşıyor (cxTL.pas kaynağından). Masaüstüne bırakma aynen sürüyor.
- Test: `rad.desktop.menutree.Tests` 5 yeni (17/17 Win32 ve Win64).

### Added — grid satırlarını koşula göre seçme

- `help.Dev`: `TcxCustomGridTableViewhelper._Sec(AKosul: TFunc<TcxCustomGridRecord, Boolean>)` koşulu tutan veri
  satırlarını seçer, önceki seçimi temizler, seçilen sayıyı döner. Normal modda görünen satırlar odak kımıldamadan,
  grid mode'da grid gezilerek (`GoToFirst`/`GoToNext`, `ASyncSelection = False`) seçilir; çoklu seçim kapalıysa
  `EInvalidOperation`. ERPPlus Win32 ile derlendi; ERPPlus Birimler Aktar penceresinde ekranda denendi (2026-12-03).

### Added — EDM fatura gönderim örneği

- `src/samples/ebelge/EdmFaturaGonder.dpr` + `build_and_run.bat`: `CheckUser` ile PK etiketi, fatura kurma,
  `Send` (gönderildi / belirsiz / reddedildi), `Status`, `Render` ile PDF. EDM test ortamında çalıştı
  (`SNF2026000000086`). Kılavuzdaki `TRadEBelge` bölümünden bağlantılı.

### Changed — EDM e-Arşiv e-postası kalıcı olarak desteklenmiyor

- EDM bu özelliği sunmuyor (kullanıcı onayı). `Email` dolu e-Arşiv `Send` yine `Unsupported`; ileti artık
  "doğrulanmadı" yerine e-postayı host'un göndermesi gerektiğini söylüyor.

### Fixed — EDM gelen kutusu `END_DATE` (canlı ölçüm)

- `EndDate` boşken `END_DATE` yazılmıyordu; EDM bunu açık uçlu sayıp 11098 ile reddediyordu. `StartDate` verilip
  `EndDate` boşsa artık bugün gönderilir. EDM gelen kutusu canlıda çalıştı: 20 fatura uyarısız, `MarkRead`
  READ/UNREAD. EDM aralık sınırı ölçüldü: 59 gün kabul, 60 gün ret. 112/112.
- EDM e-Arşiv `Cancel` canlıda çalıştı: `SEND - SUCCEED` durumundaki fatura iptal edildi, durum `CANCELLED -
  SUCCEED` (`esCancelled`). İşlenmekte olan (`PACKAGE - PROCESSING`) fatura 11049 almaya devam ediyor.

### Fixed — İzibiz e-Arşiv 10003, durum 10008 ve 201 (canlı ölçüm)

- e-Arşiv 10003'ün sebebi bulundu: İzibiz `AdditionalDocumentReference` içinde `DocumentTypeCode = SendingType`
  (KAGIT/ELEKTRONIK) ister; aynı belge bu referansla kabul edildi. Sağlayıcı referans yoksa istek göndermeden
  `Rejected` döner. e-Arşiv `Send`, `Status`, `Render`, `Cancel` canlıda çalıştı.
- e-Arşiv durumunda 10008 artık `NotFound` değil (kuyruktaki kabul edilmiş fatura için döndü; `NotFound` yeniden
  gönderime yol açardı). Durum 201 (`İPTAL`) `esCancelled`.
- İmza (`SIGN - FAILED`) İzibiz'in kendi örnek e-Faturasında da oluyor: hesap ya da test ortamı kaynaklı. 112/112.

### Fixed — İzibiz numara yer tutucusu ve seri öneki kontrolü (canlı ölçüm)

- İzibiz yer tutucusu `<önek><yıl>000000001` serinin ilk gerçek numarasıyla aynıydı; ilk faturanın numarası "yankı"
  sanılıp atılıyordu (ölçüldü: `AKN2026000000001`). Yer tutucu artık sıra numarası 0. Regresyon testi.
- `SeriesPrefix` yerel kontrolü rakamı reddediyordu; GİB deseni `[A-Z0-9]{3}` (kullanıcının e-Arşiv serisi `AK2`).
- `RunEBelgeLive.exe <s> run <e-Fatura önek> [<e-Arşiv önek>]`, `resend <dosya> [<önek>] [keepsig]`. 111/111.

### Changed (Breaking) — `TUblInvoice.BillingReference`

- Liste artık `TObjectList<TUblBillingReference>` (yeni class, `rad.ebelge.ubl`; giriş biriminde takma ad).
  Gerçek bir iade faturası tek `cac:BillingReference` içinde `InvoiceDocumentReference` ile `AdditionalDocumentReference`'ı
  birlikte taşıyor; eski model ikincisini atıyordu. **Geçiş:** `LInv.BillingReference.Add(LRef)` yerine
  `LBill := TUblBillingReference.Create; LInv.BillingReference.Add(LBill);` ve alanlar
  `LBill.InvoiceDocumentReference.ID := ...` ile.

### Added — UBL modeli: gerçek gelen faturalardaki yedi eleman daha

- `TUblInvoice.TaxCurrencyCode`, `PricingCurrencyCode`, `PaymentCurrencyCode`, `PaymentAlternativeCurrencyCode`;
  `TUblAddress.CountryCode`; `TUblMonetaryTotal.PayableRoundingAmount` (`CalculateTotals` ve `Validate` ödenecek tutara
  ekler). İzibiz test kutusundaki 40 gerçek faturanın 40'ı uyarısız. 110/110.
- `build.bat`: GİB örneklerinin kâhini (`expected.tsv`) her koşuda yeniden üretilir; önce yalnız `prepare_samples.ps1`
  üretiyordu ve Python tarafı değişince test eski kâhine karşı koşuyordu.
- İzibiz: `ERROR_TYPE` 10013 "seri ön eki ... bulunamadı" artık `Settings`; `RunEBelgeLive.exe <s> run <önek>`,
  `inbox <gün>` ve `resend <dosya>` (imzalanmış bir faturayı yeni ETTN ile yeniden gönderir). Ölçüm: İzibiz'in daha
  önce imzaladığı belge de test hesabında `SIGN - FAILED` veriyor; imza hatası belgeden değil hesaptan/ortamdan.

### Added — UBL modeli: gerçek gelen faturalardaki beş eleman

- `TUblContact.Note`, `TUblPaymentMeans.PaymentDueDate`, `TUblAllowanceCharge.SequenceNumeric`,
  `TUblInvoice.TaxExchangeRate`, `TUblInvoiceLine.OrderLineReference`: okunur ve XSD sırasıyla yazılır. Önceden
  okuyucu bunları uyarıyla atıyordu; İzibiz test kutusundaki 20 gerçek fatura artık uyarısız okunuyor. Kurgu
  faturası ve Python beklenen dökümü yeni alanları kapsıyor; `ToXml_TaxExchangeRate_PassesXsdAndRereadsSame`. 109/109.
- `RunEBelgeLive.exe <saglayici> reread` (ağsız yeniden okuma); bilinmeyen mod artık istek göndermeden durur.

### Added — e-Belge: gelen e-Fatura (Faz 7'nin ilk işi)

- `rad.ebelge.core`: `eoInbox`, `TEBelgeInboxQuery`, `TEBelgeIncoming`; `IEBelgeProvider` ve `TRadEBelge`'ye `Inbox`
  ve `MarkRead`. Ortak `ReadIncoming`; `Zip`/`Unzip` İzibiz biriminden çekirdeğe taşındı. Giriş biriminde takma adlar
  ve `TEBelgeInboxResult`, `TEBelgeBoolResult`.
- `rad.ebelge.edm`, `rad.ebelge.izibiz`: `GetInvoice` (`DIRECTION=IN`) ve `MarkInvoice`.
- Testler: üç yeni ağsız test (108/108 Win32 ve Win64); `RunEBelgeLive.exe <edm|izibiz> inbox` canlı modu.
- İzibiz test ortamı: 20 gelen fatura alındı, 20'si `TUblInvoice`'a aktarıldı, `MarkRead` ölçüldü. Okuyucunun
  tanımadığı üç UBL-TR elemanı bulundu (`faz4-provider.md` 13.5). EDM test ortamı kapalıydı, ölçülmedi.

### Added — e-Belge Faz 6: İzibiz provider

- `src/core/rad.ebelge.izibiz.pas` — `TEBelgeIzibiz`: AuthenticationWS, EFaturaOIB, EIArchiveWS; `'izibiz'` adıyla
  kaydolur, giriş birimi `rad.ebelge` ve RadKon bağlar. HTTP 200 gövdesindeki `ERROR_TYPE` ve sıfır olmayan
  `RETURN_CODE` hata sayılır; e-Arşiv içeriği ZIP; 2005 (genel iş hatası) metniyle sınıflanır; numara için önek
  zorunlu (`SendProblem`); şablonsuz belgede `XSLT_NAME = CUSTOMER_DEFAULT`.
- `rad.ebelge.core`: `TEBelgeProvider.SoapCall(AUrl, ...)` aşırı yüklemesi ve korumalı `TransportCode`.
- `src/test/unit/rad.ebelge.izibiz.Tests.pas` — 17 ağsız test: zarflar İzibiz XSD'lerine karşı (negatif kontrollü),
  adresler, hata yolları, durum eşlemesi, ZIP, maskeleme. 105/105 Win32 ve Win64. `TFakeHttp` boş `SOAPAction`'da
  istek elemanı adına göre yanıtlar.
- `src/test/scratch/rad_ebelge/ebelge_wsdl_schemas.py`: `izibiz` modu (ayrı `?xsd=N` dosyalarını servis başına
  hazırlar); `build.bat` çalıştırır.
- Yeniden adlandırıldı: `src/test/scratch/rad_ebelge/RunEBelgeEdmLive.dpr` → `RunEBelgeLive.dpr` ve
  `run_edm_live.bat` → `run_live.bat` — canlı koşu iki entegratöre genelleşti (`run_live.bat <edm|izibiz>`).
- İzibiz test ortamı (kullanıcı izniyle): e-Fatura `CheckUser`, `Send`, `Status`, `Render` çalıştı; soru 5
  `Duplicate`, soru 6 `NotFound` (ADR-8.3 tutuyor), soru 9 kısmen. Açık: test hesabında imza `SIGN - FAILED`,
  e-Arşiv 10003. Ayrıntı: `faz4-provider.md` 13.4.

### Added — e-Belge Faz 5: EDM provider ve ortak çekirdek (ağsız kısım)

- `src/core/rad.ebelge.core.pas` — e-Belge tipleri, `IEBelgeProvider`, `TEBelgeProvider` (kilit, tembel giriş,
  oturum düşünce tek yeniden giriş, SOAP çağrısı, Fault sınıflaması, maskeli `OnTrace`), `IEBelgeHttp` /
  `TEBelgeHttp` (RESTRequest4D), `TCustomRadEBelge` ve oturum önbelleği.
- `src/core/rad.ebelge.edm.pas` — `TEBelgeEdm`: EDM `EFaturaEDM.svc`, beş işlem, `'edm'` adıyla kaydolur.
- `src/component/rad.ebelge.pas` — `TRadEBelge` (yayımlayan alt sınıf) ve Faz 5 tiplerinin takma adları;
  `Rad.Register.pas` onu `RadKon` paletine kaydeder.
- `src/vendor/restrequest4d/` — RESTRequest4Delphi'nin Delphi istemci yolunun yedi birimi ve `LICENSE`
  (upstream `6f42c43`, MIT, değiştirilmeden); `ACKNOWLEDGMENTS.md` / `.tr-TR.md`'ye satır. RadKon `RESTComponents`
  ister ve bu dokuz birimi içerir.
- `rad.core`: `TResult<T>.ErrorCode`, `Failure(AErrorMsg, AErrorCode)` ve `SetFailure(AErrorMsg, AErrorCode)`
  aşırı yüklemeleri. Geriye uyumlu; kodsuz çağrılar, `Success` ve `FromException` kodu temizler.
- `rad.ebelge.ubl`: `TUblWriter.BeginDocument(ARoot, ANamespaces)` (varsayılan ad alanısız kök, SOAP zarfı) ve
  `TUblWriter.Open(AName, AAttrs)` (öznitelikli kap).
- `rad.ebelge.invoice`: `TUblWriteOptions` ve `TUblInvoice.ToXml(AOptions)`: numara yer tutucusu ve imzalayanın
  yer tutucu `cac:Signature` bloğu; model değişmez.
- `src/test/unit/rad.ebelge.edm.Tests.pas` — 28 ağsız test: zarflar EDM WSDL şemasına karşı (MSXML6, bilinen
  sapma listesiyle), sahte `IEBelgeHttp` ile yanıt çevirisi, bileşen önbelleği. 88/88 Win32 ve Win64.
- `src/test/scratch/rad_ebelge/RunEBelgeEdmLive.dpr` ve `run_edm_live.bat` — EDM test ortamına elle çalıştırılan
  canlı koşu; hesap `src/Bilgiler/test.json`'dan (git dışı), istek/yanıt maskeli olarak git dışı
  `src/test/data/ebelge/responses/`'a. Sonuç: `CheckUser`, e-Fatura ve e-Arşiv `Send`, `Status`, PDF/HTML/XML
  `Render` çalıştı; aynı ETTN ikinci gönderim 11048 `Duplicate`, bilinmeyen ETTN 11017 `NotFound` (ADR-8.3
  tutuyor). e-Arşiv `Cancel` test ortamında fatura işlenmediği için ölçülemedi (11049).
- Ölçümle: `TEBelgeProvider.SendProblem` (istek ve giriş öncesi provider kuralı); EDM e-Fatura'da boş
  `ReceiverAlias` `Rejected` (EDM 11059), e-Arşiv'de alıcı etiketi gönderilmez, etiket türü `UNIT`'ten, ayardaki
  adresin `?...` kısmı atılır.
- `src/test/scratch/rad_ebelge/RunEBelgeHttpProbe.dpr` ve `ebelge_http_probe.py` — `TEBelgeHttp`'nin giden
  baytlarını yerel dinleyiciyle ölçer: tek `Content-Type`, tırnaklı `SOAPAction`, değişmeyen gövde, HTTP 500
  yanıt olarak, ret ve zaman aşımı `Status 0`.
- `src/test/scratch/rad_ebelge/ebelge_wsdl_schemas.py` — WSDL'in gömülü şemalarını MSXML'in yükleyebileceği XSD
  dosyalarına ayırır (git dışı `src/test/data/ebelge/wsdl/edm/`); `build.bat` her koşuda çalıştırır.
- Ayrıntı ve açık kalan: `faz4-provider.md` 13.3.

### Fixed — `rad.core.pas` yorumundaki kayıp karakterler

- `TResult<T>.Failure`'ın yorumundaki dört U+FFFD karakteri Türkçe harflerine döndü (kalır, değilse,
  sıfırlanabilir).

### Changed — kit kuralı: `class var` bloğu

- `.agents/rules/delphi-conventions.md`: `class var` aynı görünürlük bölümünde ardından gelen alanları da sınıf
  değişkeni yapar; kendi bölümünde yazılır. Faz 5'te iki provider tek kilidi paylaşıp iki kez serbest bıraktı.

### Changed — e-Belge `Validate`: birim kodu

- `TUblInvoice.Validate` birim kodunu denetler: kalem miktarında boş `unitCode` hata (şematron
  `InvoicedQuantityCheck`; yazıcı boş özniteliği yazmadığı için fatura reddedilir), kalem miktarında ve sevkiyat
  ağırlıklarında listede olmayan kod uyarı (liste değişir). Faz 3'ün şematron deneyinde geçersiz birim kodunu
  yalnız şematron yakalamıştı.
- `TUblCodes.UnitCodes`: şematronun `UnitCodeList`'i (2152 kod, e-Fatura Paketi 24.08.2026).

### Added — e-Belge Faz 3: şematron testi

- `src/test/scratch/rad_ebelge/ebelge_schematron.py` — GİB şematronunu Saxon-HE 12.9 + SchXslt 1.10.1 ile
  derler ve özgün ve yeniden yazılan faturalara uygular: yeniden yazılan örnek yeni bulgu eklemez, elle
  kurulan fatura sıfır bulgu verir. Üç yama derleme kopyasında: `queryBinding="xslt2"`, desen dışındaki 9 genel
  kural kendi deseninde (SchXslt onları sessizce atıyordu), e-Arşiv için `type='earchive'`. `build.bat` her test
  koşusundan sonra çalıştırır.
- `src/test/scratch/rad_ebelge/get_schematron_tools.ps1` — üç jar'ı Maven Central'dan indirir, sabitlenmiş SHA-1
  ile doğrular (kullanıcı onayı); `src/test/data/ebelge/tools/` git dışı.
- `prepare_samples.ps1` şematron kaynağını `src/test/data/ebelge/schematron/src/`'ye kopyalar (git dışı).
- Elle kurulan test faturasına numara verildi: boş `ID` şematronun numara desenine takılıyor.
- `docs/specs/e-belge/faz3-ubl-yazma.md` Bölüm 6 ölçümlerle yeniden yazıldı; karar belgesi açık soru 4 yanıtlandı.

### Added — e-Belge Faz 3: UBL yazmanın ölçümü

- `docs/specs/e-belge/faz3-ubl-yazma.md` — Faz 3 ölçümleri: MSXML6 şema setini yüklüyor (açık soru 2),
  yazıcı düzeltmeleri, kırmızı kanıtı, şematronun beklenen sonuç tanımı (çalıştırılmadı: XSLT 2.0 motoru yok,
  indirme onaylanmadı).
- `src/core/rad.ebelge.xsd.pas` — `TUblSchema.Validate`: faturayı GİB'in UBL-TR XSD'sine karşı MSXML6 ile
  denetler (ADR-6.3); boş `ext:ExtensionContent`'e imza yer tutucusu koyar. Giriş birimine girmez (COM).
  `RadKon` paketi içerir.
- `TUblInvoice.LoadFromXml(const AXml: TBytes)` overload'u (kullanıcı onayı); `UTF8String` sürümü ona
  delege eder. `TUblReader.Open`'a da `TBytes` overload'u.
- `TUblWriter.KeepNext`: sonraki kap veri taşımasa da yazılır.
- `src/test/scratch/rad_ebelge/ebelge_compare.py` — testin yazdığı faturaların Python dökümünü özgün
  örneklerin dökümüyle (elle kurulan fatura için modelin dökümüyle) karşılaştırır; `build.bat` her test
  koşusundan sonra çalıştırır.
- `rad.ebelge.invoice.Tests`: `TUblWriteTests` (35 örneğin gidiş-dönüşü ve XSD'si, elle kurulan fatura ve
  örneklerde olmayan beş alan, `TUblSchema` hata yolları) ve `TBytes` okuma testleri. Win32/Win64 56/56.
- `prepare_samples.ps1` GİB'in `xsdrt` klasörünü `src/test/data/ebelge/xsd/`'ye kopyalar; `xsd/` ve testin
  yazdığı `written/` git dışı (`src/test/data/ebelge/.gitignore`).

### Fixed — e-Belge yazıcı (Faz 3 ölçümü)

- Listeye eklenmiş ama veri taşımayan kalem yazılmıyordu: GİB örneklerinin 22'sinde sıfır tutarlı
  `cac:AllowanceCharge` ve `ISTISNA-1/2`'de `<cbc:ID/>` taşıyan `cac:PartyIdentification` gidiş-dönüşte
  kayboluyordu (ikincisi XSD'yi de bozuyordu). Liste kalemleri artık her zaman yazılır.
- Yazılan parçanın XSD'de zorunlu alt kabı boşsa düşüyordu (`ISTISNA-1/2`'de `cac:TaxScheme`, çıktı XSD'den
  geçmiyordu). `Country`, `TaxCategory`, `TaxScheme` ve `DigitalSignatureAttachment/ExternalReference`
  artık üst parça yazıldığında her zaman yazılır.

### Added — e-Belge Faz 2: UBL okumanın ölçümü

- `src/test/unit/rad.ebelge.invoice.Tests.pas` — DUnitX: GİB'in 35 fatura örneği (UBL-TR 1.2.1 paketinin 28
  `Invoice` örneği + e-Fatura paketinin 7 faturası; `_ZARF` ve iyi biçimli olmayan `7_UYGULAMA_YANITI_IADE.xml`
  hariç) uyarısız okunur ve modelin düz dökümü bağımsız dökümle alan alan eşleşir; okuyucu birim testleri
  (boşluk, `currencyID`, bozuk sayı, bilinmeyen eleman, bozuk XML, yanlış kök, `DefaultDOMVendor`).
- `src/test/scratch/rad_ebelge/RunEBelgeTests.dpr` — DUnitX koşucusu; `build.bat` artık iki projeyi Win32 ve
  Win64'te `-$Q+ -$R+` ile derleyip çalıştırır.
- `src/test/scratch/rad_ebelge/ebelge_expected.py` — bağımsız beklenen-değer üreticisi (Python ElementTree,
  spec Bölüm 6'nın UBL yollarından).
- `src/test/scratch/rad_ebelge/prepare_samples.ps1` — GİB örneklerini `src/test/data/ebelge/gib`'e kopyalar ve
  beklenen dökümü üretir.
- `src/test/data/ebelge/.gitignore` — örnekler ve döküm git dışı: GİB yeniden dağıtım izni vermiyor.

### Changed — e-Belge okuyucu

- `TUblReader` her tutarın `currencyID`'sini belge para birimiyle karşılaştırır; farklıysa değeri okur ve
  uyarı listesine yazar (Faz 1'de sessizce belge para birimine iniyordu).

### Added — e-Belge Faz 1: UBL-TR modeli ve Invoice

- `docs/specs/e-belge/faz1-ubl-model.md` (Faz 1 spec). Faz 0'da f8a5d6c ile eklenmiş ama burada kaydı
  olmayanlar: `docs/specs/e-belge/karar-belgesi.md` (kararlar), `docs/diagrams/ebelge-mimari.svg` (mimari diyagram).
- `src/core/rad.ebelge.ubl.pas` — dar UBL yazıcı (`TUblWriter`, veri taşımayan parçayı yazmaz) ve okuyucu
  (`TUblReader`, gömülü OmniXML, ad alanı URI ile), ortak parçalar, kod listeleri, `TUblMath.Round2`.
- `src/core/rad.ebelge.invoice.pas` — `TUblInvoice` (e-Fatura ve e-Arşiv), `CalculateTotals`, `Validate`,
  akıcı `AddLine`/`AddAllowance`/`AddTax`.
- `src/component/rad.ebelge.pas` — giriş birimi; kurulum çağrısı yok.
- `RadKon` paketi üç birimi içerir ve `xmlrtl` ister.
- `src/test/scratch/rad_ebelge/` — Win32/Win64 derleme kanıtı (`build.bat`, `RunEBelgeBuild.dpr`); test değil.

### Changed — formlar, sekmeler, yardımcılar

- `TRadFormTabs.HideInactive`: modal ya da sekmesiz pencere diğer formları gizletmez (modalın sahibi gizlenince
  modal kapanınca geri gelmiyordu). Bağlandığında zaten etkin olan form diğerlerini gizler.
- `Help.vcl`: `TRadFormBase` `TdxForm`'dan türer; yeni `TRadFormBaseMDI` (MDI çocukta sistem menüsü yok, büyütme
  kutusu var); yeni `TFormHelper._Active`, `TFormFactory.GetForm` dönen formu etkinleştirir.
- `rad.utils`: `TRadFluent` üreticisi `src/core/rad.utils.fluent.inc` dosyasına taşındı (davranış aynı); yeni
  `TRadConvert.CurrencyFormat` simgedeki biçim karakterlerini literal yazar (SRC-17), `TStr.ToFloat`.
- `help.Dev`: `TcxVerticalGrid._Add`, `TcxEditorRow._SetName` yardımcıları.
- `rad.desktop.menutree`: menü ağacında `HotTrack` kapatıldı.
- `src/asset/permissions.json`, `permissions.schema.json`, `PERMISSIONS.md` — yetki ağacı ve düzenleme kuralları.
- `src/test/scratch/rad_bindtable/` — `Help.DB` `TBindTable` testi.
- `src/vendor/ArrayHelper.pas` — ArrayHelper 1.3 (Willi Commer); `Entegre.Banka` kullanır. Lisans başlıkta yalnız "GNU": GPL/LGPL doğrulanmadı (ACKNOWLEDGMENTS).

### Added — açık bankacılık sağlayıcıları (`Entegre.Banka`)

- `src/core/Entegre.Banka.pas` — sağlayıcı kayıt defteri (`TBankaEntegrasyon`), ortak temel (`TBankaProvider`), ayar
  (`TBankaSetting`: `{"username", "password", "params"}`), hareket kaydı (`TBankTransaction`, tutar `Currency`) ve
  `ParseTutar` (noktalı/virgüllü tutar; çözemezse `EBankaProviderError`, sessizce 0 dönmez).
- `src/core/Entegre.Banka.ObiFin.pas` — ObiFin sağlayıcısı; `initialization`'da kendini kaydeder.
- `src/core/Entegre.Banka.FinClody.pas` — FinCloudy sağlayıcısı; `initialization`'da kendini kaydeder.
- Notlar: mORMot `IDocDict`'te eksik anahtarı `A[]`/`O[]`/`I[]` ile okumak istisna fırlatır, alanlar `Get`/`Exists`
  ile sorulur. Bu birimlerin uygulama bölümünde `mormot.core.base` `Trim`/`UpperCase`'i `RawUtf8` sürümüyle
  gölgelediği için RTL çağrıları `System.SysUtils.` ile nitelenir. Testleri ERPPlus `src/test/KP/Entegre.Banka.Tests.pas`.
- `TBankaEntegrasyon.Getir(sağlayıcı, ayar, başlangıç, bitiş)`: hareketleri sağlayıcının pencere boyuyla
  (`TBankaProviderInfo.PencereGun`; ObiFin 30 gün, FinCloudy 0 = bugüne kadar) çeker, aynı `TransactionID`'yi bir kez
  döndürür, aralık dışını atar; her hata başarısız sonuç olarak döner. DB'ye dokunmaz.
- `TBankaIslemTuru`'nun sonuna `bitDiger` (`DIGER`, "Diğer"). ObiFin ve FinCloudy tanımadıkları türdeki hareketi
  **atlıyordu**; artık `bitDiger` olarak döndürür (`TBankaProviderObiFin.Tur`, `TBankaProviderFinClody.Tur`).

### Added — `TRadEventHandler.Query` ve scroll olayları

- `rad.db` `TRadEventHandler.Query: TRadQuery` (published): handler çalışma anında kendini o sorgunun `Setting.EventHandlers` listesine ekler (zaten varsa eklemez), `Query` değişince ya da handler free olunca kendini siler. Sorgu başka bir formda olabilir, handler'ı bilmesi gerekmez. IDE'de hiçbir şey eklenmez (karşı formun DFM'si değişmez).
- `TRadEventHandlers.AddHandler`, `RemoveHandler`, `IndexOfHandler`.
- `TRadDSEventKind`'e `evBeforeScroll`, `evAfterScroll` (listenin sonuna; mevcut sıra numaraları değişmedi).

### Changed — `GlobalEvent` scroll'da da çağrılır

- Bağlantının `GlobalEvent`'i artık her kayıt hareketinde `evBeforeScroll`/`evAfterScroll` ile çağrılır. Olay türüne bakmadan iş yapan bir host işleyicisi `while not Eof do Next`, `Each`, `_ToList` döngülerinde satır başına çalışır; işleyicide `AEvent`'e bakın.
- Aynı handler'ı ikinci bir öğeye elle atamak (`Item.Handler := H`) artık `EArgumentException` fırlatır. DFM yüklenirken fırlatmaz: eski DFM'lerdeki çiftler yüklenir, olay handler'a bir kez gider.

### Fixed — `TRadQuery` olay işleyici listesi

- Handler sorgudan önce free olursa öğe silinmiş nesneyi tutuyor, sonraki olayda AV oluyordu. Sorgu öğenin handler'ını `FreeNotification` ile izler ve handler free olunca öğeyi siler; sorgu önce free olursa handler'ın `Query`'si nil olur.
- Handler'ı boş öğe `DoEvent`'te AV veriyordu; artık atlanır.
- `OnEvent` içinde başka bir handler free edilince sonraki handler atlanıyordu (liste indeksle geziliyordu, ölçüm: `1K` yerine `1K3`). Dağıtım önce handler'ların anlık kopyasını alır, her çağrıdan önce listede olup olmadığına bakar. Aynı handler'ı tutan iki öğe olayı iki kez çağırıyordu; artık bir kez.
- Testler: `src/test/unit/rad.db.eventhandler.Tests.pas` (22 test, 6'sı canlı PG), koşucu `src/test/scratch/rad_eventhandler/` (`build_and_run.bat [Win32|Win64]`, `test-db.env`'i yükler). Win32 + Win64 yeşil.

### Fixed — masaüstü menü ağacı menü sırasını izler

- `rad.desktop.menutree`: ağaç, bağlandığı `TcxTreeList` sütununun sıralamasına göre (ERPPlus DFM'inde `SortOrder = soAscending`) düğümleri alfabetik diziyordu. `Doldur` `ClearSorting` çağırır, `Bagla` `OptionsBehavior.Sorting`'i kapatır. Test: `Doldur_SiraliSutundaBileMenuSirasi`.

### Fixed — Codex src raporu (analysis/result/src): ömür, eşzamanlılık ve veri bütünlüğü

Her madde önce kırmızı bir testle ölçüldü (Win32 + Win64), sonra düzeltildi.

- `rad.script.jobs` (SRC-03): `Refresh`/`Stop` çalışan script'in paketini serbest bırakıyordu; eski kodda test 2 `EAccessViolation` üretti. Her `Start` paketleri referans sayılı bir nesle verir; closure'lar ve çalışan script nesli tutar. Yeni `WaitIdle(ms)`; `Destroy` çalışanları bekler. `TRadScriptingKp.Kapat` bağlamı yalnız iş bitince serbest bırakır.
- `rad.thread` `TRadTask` (SRC-04, SRC-07): COM temizliği tamamlanma sinyalinden önce (Wait sonrası serbest belleğe yazma); tek kullanımlık kapı `Before`'dan önce alınır ve bitişte açılmaz (`OnFinally`'den yeniden başlatma serbest kalan nesnede ikinci iş açıyordu).
- `rad.worker` (SRC-05, SRC-06): `SetMaxWorkers` eski motoru serbest bırakmaz (gönderim kilit dışında ona gidiyor, `Free` kuyruğu düşürüyordu); `WaitJob` bitmiş işte `True`, iptal/bilinmeyende hemen `False`, `PostMainThread` işlerini de bekler, birden çok bekleyeni uyandırır, zaman aşımında kaydını siler.
- `rad.db` (SRC-01, SRC-02, SRC-14, yeni bulgu):
  - `CloneConnection` `AssignConnect` ile kaynağın oturumunu PAYLAŞIYORDU (canlı ölçüm: `pg_backend_pid` aynı); bütün async işler ana bağlantıyı başka bir iş parçacığından kullanıyordu. Artık ayarları kopyalanmış ayrı bir oturum.
  - `TRadQuery.ExecAsync` hata yolunda bağlantıyı iki kez serbest bırakıyordu ("Invalid pointer operation") ve parametreleri göndermiyordu.
  - `OpenAsync` klonu sızdırıyordu ve bağlı kontrolleri arka plandan sürüyordu: kontroller kapalı açılır, klon sorguya ait, ikinci çağrı reddedilir, `AsCn` kaynak bağlantıyı döner.
  - `TRadUnitOfWork.RegisterDataSet` başka bağlantıdaki veri kümesini reddeder.
- `rad.eventbus` (SRC-22 ve yeni bulgu): her `Publish` teslimat closure'larını sızdırıyordu (aynı çerçevede iki closure, kendine referans; 5000 yayında 480 KB). Debounce abone başına tek zamanlayıcı kullanır (eskiden yayın başına uyuyan görev: 400 yayında +56 thread).
- `rad.reports` (SRC-15): imleç geri getirme hatası kalan veri kümelerinin kontrollerini kapalı bırakıp sonra AV'ye yol açıyordu; her veri kümesi kendi temizliğinde, imleç hatası loglanır.
- `rad.formstate.store` (SRC-08, SRC-09): dosya adı bire bir kodlanır (`%XX`); `Ops:EU`/`Ops_EU`, `ali.`/`ali`, `CON`/`_CON` aynı dosyaya düşüyordu. Bu karakterleri içeren eski anahtarların kaydı bir kez okunmaz. Her yazar kendi geçici dosyasını kullanır.
- `rad.config` (SRC-10, SRC-11): biçim seçenekleri önceki dosyadan taşınmaz; okunamayan dosya yazma hedefi olmaz.
- `rad.desktop.core` (SRC-12): `FromJson` yanlış türdeki `groups`/`removed`/`settings`'te `False` döner, düzeni korur.

### Changed — testler

- Yeni koşucular: `src/test/scratch/rad_units` (help.date, help.str, rad.cmd, rad.eventbus, rad.thread, rad.utils, yeni rad.worker testleri; 215 test) ve `src/test/scratch/rad_reports` (rad.reports + canlı PG; 70 test). Bu testler yalnız derlenmeyen `src/test/RunTests.dpr`'de kayıtlıydı, hiç çalışmıyordu (SRC-20). Yeni `src/test/scratch/rad_dbasync` (canlı PG async/UoW sözleşmesi).
- DUnitX'in yeni `TestCase` sözleşmesi: 52 test `NamedTestCase`'e çevrildi; bir test `EFluentCodeGen` bekliyor.
- `rad.reports.db.Tests`: şema yolu exe'den yukarı aranır; rapor bölümünün sonu rapor_surum'dan sonraki ilk nesne (Rad-DB araya `fn_kasa_bakiye` ekleyince betik "kasa nesnesi mevcut değil" penceresi açıyordu). Koşucu `Application.OnException` kurar.
- `src/test/RunTests.dpr` ve `run_tests.bat` başarısız testi süreç koduna yansıtır (SRC-21); giriş yolları hâlâ eski makineye bağlı, derlenmiyor.

### Removed — yalnız Claude Code ve Codex (sahip kararı 2026-11-20)

Claude Code ve Codex dışındaki yapay zekâ araçları artık desteklenmiyor; dosyaları silindi.

- `.cursor/rules/*.mdc` (17 dosya: `analysis-output`, `component-patterns`, `component-usage-guide`,
  `delphi-conventions`, `design-patterns`, `helper-patterns`, `kit-settings`, `library-packaging`,
  `local-machine-registry`, `memory-exceptions`, `performance-patterns`, `refactoring`, `solid-patterns`,
  `sync-workflow`, `tdd-patterns`, `threading-patterns`, `vendor-integration`) — üretilmiş Cursor kural kopyaları.
- `.cursorignore` — Cursor dizinleme dışlaması; Codex ve Claude Code için hiçbir şey korumuyordu.
- `GEMINI.md`, `.gemini/rules/project-rules.md` — Gemini/Antigravity giriş noktası ve özeti.
- `.github/copilot-instructions.md` — Copilot ön-istemi.
- `.kiro/steering/frameworks.md`, `product.md`, `structure.md`, `tech.md` — Kiro bağlamı.

### Changed — iki aracı anlatan belgeler

- `tools/generate-ai-configs.ps1` artık `.cursor/rules` üretmiyor; hedefleri `.claude/rules`, `.claude/commands` ve
  `.claude/skills` linkleri. `tools/verify-kit.ps1`: Cursor uzantı denetimi kaldırıldı.
- `sync-workflow.md`, `analysis-output.md`, `AGENTS.md` (başlık ve "AI Context Policy" tablosu), `.claude/CLAUDE.md`,
  README'ler, `CONTRIBUTING*`, `docs/ai-ignore-strategy.md`, `docs/proje-haritasi.md`, `rad-prompt-studio`'nun analiz
  istemi ve `rad-repo-scaffold` skill'i (`SKILL.md` açıklaması, `references/structure-catalog.md`) iki aracı anlatıyor.
  Codex'in okuduğu yerler resmî belgeden doğrulandı (learn.chatgpt.com, openai/codex rust-v0.165.0): `AGENTS.md` Git
  kökünden çalışma klasörüne, skill'ler `.agents/skills/`; depo düzeyinde ignore dosyası yok (`deny_read` yalnız
  kullanıcı/yönetici yapılandırmasında). `structure-catalog.md` artık Claude Code'un `.agents/skills/`'i doğrudan
  okuduğunu söylemiyor.
- Üretilmiş kopyalar (`.claude/rules`, `.claude/CLAUDE.md` dışı) üreticiyle yeniden üretildi; aşağıdaki girdide anılan
  `source-command-*` alias klasörleri artık yok, üretici bir şey silmedi.

### Fixed — üretici kullanıcı dosyalarını siliyordu, doğrulama dosya yazıyordu, alias döngüsü

- `tools/generate-ai-configs.ps1`:
  - Kaynak skill filtresi: `.` ile başlayan klasör (rad-skill-finder karantinası), `SKILL.md`'siz klasör ve `SKILL.md`'si üretici işaretini taşıyan klasör (üretilmiş bir sarmalayıcıdan türemiş alias) skill sayılmaz. Bir komut→skill göç aracı (büyük olasılıkla Codex CLI) sarmalayıcıları `.agents/skills/source-command-*` klasörlerine çevirmiş, üretici bunları yeniden sarmalamış, üç nesilde 83 klasör birikmişti. Yeni `-ListSkills` listeyi basar.
  - Sahiplik: her üretilmiş kural/komut kopyasının sonunda `AUTO-GENERATED from .agents/` yorumu var; yalnız işaretli dosya silinir. `.claude/skills` altında yalnız link ve `.rad-generated-copy` taşıyan yedek kopya silinir ya da değiştirilir. Elle konmuş dosya/klasör yerinde kalır, CONFLICT olarak listelenir, çıkış kodu 1. Eskiden aynı adlı gerçek klasörü ve işaretsiz her komut dosyasını uyarısız siliyordu.
- `tools/verify-kit.ps1` artık salt okunur: üreticiyi çalışma kopyasında değil geçici bir kopyada çalıştırıp sonucu karşılaştırıyor (eskiden "doğrula" demek üreticiyi yerinde çalıştırıp dosya siliyordu; git'e de ihtiyaç kalmadı). Skill link kontrolü giriş adının yanında link hedefini ve `SKILL.md` varlığını da denetliyor; kaynaksız girişler uyarı. Frontmatter ve sayı kontrolleri yalnız kaynak skill'lere bakıyor. `.claude/skills` hiç yoksa (temiz CI klonu) uyarı.
- `.agents/rules/sync-workflow.md` (sahiplik, kaynak skill, salt okunur doğrulama) ve `docs/proje-haritasi.md` güncellendi.
- Üretilmiş kopyalar bu değişiklikle yeniden üretilmedi: üreticiyi çalıştırmak izlenmeyen 57 alias sarmalayıcısını ve linkini siler, bu yüzden kullanıcı onayı bekliyor. O zamana kadar `verify-kit.ps1` sapma bildirir.

### Changed — kurallar: birim yerleşimi serbest (kullanıcı kararı 2026-11-20)

- "Çekirdek yalnız RTL + mORMot2'ye bağlıdır, diğer vendor'lar `src/vendor/` altında yalıtılır" kuralı kaldırıldı. Kod buna hiç uymuyordu (`src/core/` altında `help.Dev`, `help.dev.skin`, `Help.uni`, `rad.tms`; RadKon DevExpress, UniDAC, JCL/JVCL, TMS, Dext, SVGIconImageList gerektiriyor), ve kural sonraki oturumlara çalışan kodu taşımayı ya da kuralları yok saymayı öğretiyordu. Yeni ilke: birim hangi klasöre uyuyorsa oraya konur; hangi pakete girebileceğini `uses` listesi belirler.
- Değişen metinler: `.agents/rules/vendor-integration.md` (yeniden yazıldı), `library-packaging.md`, `component-patterns.md`, `delphi-conventions.md` ("Few units" içindeki katman sınırı maddesi); `devexpress-components`, `unidac-data-access`, `tms-vcl-ui`, `fastreport-vcl`, `jedi-integration`, `mormot2-integration` skill girişleri; `AGENTS.md`, `.claude/CLAUDE.md`, `.github/copilot-instructions.md`, `.gemini/rules/project-rules.md` (yanlış klasör listesi de düzeltildi), `.kiro/steering/product.md`, `frameworks.md`, `README.md`, `README.tr-TR.md` ("bağımlılıksız çekirdek" cümlesi kaldırıldı), `src/README.md`, `docs/proje-haritasi.md`. `.claude/rules` ve `.cursor/rules` kopyaları kaynakla birebir.

### Added — dm.dev: stil renkleri skin'e göre

- `dm.dev`: `StyleRepository`'deki adlandırılmış renkli stiller (`@Danger` ...) skin paletinden yeniden boyanır (`AdliStilleriTopla`/`AdliStilleriBoya`; grid ve TreeList adlandırılmış rengi paletsiz, DevExpress'in sabit tablosundan okuyordu). Yeni `Tdm_dev.StilYaziRengi(stil, açık, koyu)`: stilin yazı rengini skin içerik zeminin parlaklığına göre seçer, skin değişince yeniler (`TSkinRenk.OnChanged`). `dm.dev.pas` ANSI'den UTF-8 BOM'a çevrildi.

### Fixed — TRadUnitOfWork dış işlemi bitirmez; Run eklendi

- `rad.db`: `TRadUnitOfWork.Commit` açık bir işleme katıldığında o işlemi koşulsuz commit ediyor, hatada geri alıyordu (testin ya da çağıranın işlemi bitiyordu). Artık yalnız kendi başlattığı işlemi commit/rollback eder; açık işleme savepoint ile katılır, hatada yalnız kendi işini geri alır. `Rollback` bağlantının işlemine dokunmaz: önbellekli sorguların bekleyen değişikliklerini iptal edip kayıtlı işleri bırakır.
- `rad.db`: yeni `TRadUnitOfWork.Run(AProc)`: bir kod bloğunu aynı işlem sınırında çalıştırır (iç içe çağrılabilir); parametreli SQL yazan servisler işlem sınırını buradan alır.
- Yeni test `src/test/unit/rad.db.unitofwork.Tests.pas` (10 test, `RAD_TEST_PGPWD` ile gerçek PostgreSQL, geçici tablo) ve çalıştırıcı `src/test/scratch/rad_unitofwork/` (`RunUnitOfWorkTests.dpr`, `build_and_run.bat`).

### Fixed — TRadSvgImageList koleksiyonu adla bulur

- `rad.svgimagelist`: sanal liste öğesinin SVG'si koleksiyonda önce `CollectionName` ile aranır (`KoleksiyonIndeksi`). Önceden kayıtlı `CollectionIndex` kullanılıyordu; koleksiyonun sırası değişip sanal liste henüz onarılmadan (yüklemede) liste bir an başka ikonu alabiliyordu. Ad koleksiyonda yoksa boş resim. Testler `KoleksiyonSirasiDegisince_AyniNumaraAyniIkon`, `SanalListeNumarasiEskiyse_AdlaDogruIkon`.

### Added — TRadSvgImageList

- Yeni `src/component/rad.svgimagelist.pas`: `TRadSvgImageList` (`TcxImageList`), `Source` olarak bağlanan `TSVGIconVirtualImageList`'ten aynı sırayla SVG `TdxSmartImage` öğeleriyle dolar; DevExpress `SVGOptions` ve skin paleti bu listede çalışır. Adlar `Keywords`'te, `GetIndexByName` ile; görüntüler DFM'e yazılmaz. `TRadSvgImageList.AdlariCoz(AOwner)` eylem/menü/`TSVGIconImage` numaralarını `ImageName`'den yeniden hesaplar.
- `RadKon.dpk`/`.dproj`: birim eklendi, `requires`'a `SVGIconImageList`. `Rad.Register.pas`: paletin "RadKon" sekmesine `TRadSvgImageList`.
- Yeni test `src/test/unit/rad.svgimagelist.Tests.pas` (7 test) ve çalıştırıcı `src/test/scratch/rad_svgimagelist/` (`RunSvgImageListTests.dpr`, `build_and_run.bat`).
- `docs/kullanim-kilavuzu.md`: "TRadSvgImageList" bölümü.

### Added — masaüstü: ikon boyutu, SVG ikonlar, büyük kısayol

- `rad.desktop.core`: `TRadDeskSettings.IconSize` (JSON `iconSize`, yalnız `RAD_DESK_ICON_SIZES` = 16/24/32/48, başka değer 0'a düşer), `RAD_DESK_ICON_DEFAULT` (32). Kısayol ve dosya kutucukları artık `Size`'a uyar (`TileSpan`); yeni `TRadDeskGrid.IconCells` masaüstündeki tek ikonun hücrelerini kutucuğundan alır.
- `rad.desktop.view`: yayımlanmış `IconSize` (32). `TcxImageList`'teki SVG'ler `TdxImageDrawer.DrawImage` ile hedef boyutta çizilir, bitmap'ler kendi boyunda kalır. Büyük kısayolda ikon iki kat.
- `rad.desktop.appearance` (DFM): Genel sayfasında "Kutucuk boyutu"nun yanına "İkon" seçimi.
- `rad.desktop.dialogs`: "Boyut" menüsü kısayol ve dosyalarda da görünür.

### Fixed — masaüstü

- Ikonlar ImageList'in kendi boyunda (16 px) çiziliyordu; SVG listesi olan uygulamada kısayollar küçücük kalıyordu.
- `SaveSnapshot` pencerenin görünür bölgesine bağlıydı: ekran kilitli ya da pencere örtülüyken eski görüntüyü kaydediyordu (demo çekiminde dokuz görüntü aynı çıktı). Artık bütün görünümü kendisi çizer.
- Satır sarılan yazıda sığmayan son satırın üst yarısı çiziliyordu. Artık yalnız tam satırlar çizilir; çoğu (yaklaşık %75'i) sığan son satır eskisi gibi gösterilir.

### Fixed — form sekmeleri: modal pencere sahibini gizlemiyor

- `rad.tms.formtabs`: `HideInactive` açıkken modal pencere (`fsModal`) ve sekmesi olmayan pencere (bekleme formu, ileti kutusu) etkinleşince diğer sekmeli formlar artık gizlenmiyor (`CanHideOthers`). Önceden modalın sahibi gizleniyor, modal kapanınca ekrana dönmüyordu. Sondaya 56–59 eklendi (`src/test/scratch/rad_formtabs`, Win32 ve Win64 59/59).
- `rad.tms.formtabs`: sekmeye bağlandığı anda zaten etkin olan form (DFM'inde `fsMDIChild` + `Visible`: `Create` içinde etkinleşir, sekmeye sonra bağlanır) artık o an etkinleşmiş sayılıyor; `HideInactive` diğer formları gizliyor. Önceden normal formdan ilk kez açılan MDI form normal formun arkasında kalıyordu (ERPPlus döviz kurları). Sonda 60–67: MDI çocuk çerçeve etkin değilken de kendini etkin saydığı için kendi `SetFocus`'u bir şey yapmaz; çerçeve odak alınca etkinleşir (`TFormHelper._Active` bunu kullanır). Win32 ve Win64 67/67.

### Added — masaüstü: hizalama yönü ve yalnız seçilenleri hizalama

- `rad.desktop.core`: `TRadDeskIconOrder` (`ioTopDown`, `ioLeftRight`); `TRadDeskGrid.ArrangeIcons` yeni `AOrder` parametresi (varsayılan `ioTopDown`, eski çağrılar aynı çalışır).
- `rad.desktop.view`: `AlignIcons(AOrder, ASelectedOnly)` (varsayılanlar eski davranış), `SelectedIconCount`.
- `rad.desktop.dialogs` (DFM): "Simgeleri hizala" alt menü oldu: "Yukarıdan aşağıya", "Soldan sağa", "Seçilenleri yukarıdan aşağıya", "Seçilenleri soldan sağa". Öğe menüsüne "Seçilenleri hizala".
- `rad.desktop`: `TRadDeskIconOrder`, `ioTopDown`, `ioLeftRight` dışa verildi.

### Added — masaüstü: geri al, çoklu seçim, sık kullanılanlar, simgeleri hizala

- `rad.desktop.view`:
  - Geri al / yinele: `Undo`, `Redo`, `CanUndo`, `CanRedo`, `ClearUndo`; Ctrl+Z, Ctrl+Y, Ctrl+Shift+Z. Her `Changed` düzenin JSON'unu 20 adımlık yığına koyar. "Varsayılana dön" de geri alınabilir.
  - Çoklu seçim: Ctrl+tık, boş masaüstünden çerçeve (`dmLasso`, `LassoRect`), Ctrl+A, Esc. `IsSelected`, `SelectedItems`, `SelectItems`, `SelectAll`, `RemoveItems`. Seçili kutucuklar birlikte sürüklenir; hayalette sayı görünür.
  - `AddFrequent`: `TRADCommands.Frequent`'ten "Sık kullanılanlar" kutusu.
  - `AlignIcons`, çekirdekte saf mantığıyla `TRadDeskGrid.ArrangeIcons`.
  - `TRadDeskFiles.Portable`, `Expand`, `ExplorerArgs`, `Reveal`; `TRADDesktopView.RevealItem`, sanal `RevealFile`. Profil altındaki dosya yolları `%USERPROFILE%` ile saklanır.
- `rad.desktop.dialogs` (DFM): masaüstü menüsüne "Sık kullanılanlar grubu ekle", "Geri al", "Yinele", "Simgeleri hizala"; öğe menüsüne "Dosyanın konumunu aç"; birden çok öğe seçiliyken "Seçilen N öğeyi kaldır".

### Fixed — masaüstü

- Tek başına duran bir ikonun öğesi kaldırılınca boş, görünmez ikon grubu ızgarada yer kaplamaya devam ediyordu. Artık boş ikon grupları silinir.

### Added — masaüstü: dosya kısayolları, çift tıklamayla açma

- `rad.desktop.core`: `TRadDeskItemKind` sonuna `dkFile` eklendi (JSON `"file"`, `Target` = yol, 1x1 kutucuk). `TRadDeskSettings.SingleClick` (JSON `singleClick`, varsayılan False).
- `rad.desktop.view`:
  - Yeni `TRadDeskFiles`: dosya durumu ve Windows ikonu önbelleği, `CaptionOf`, `Open` (`ShellExecuteEx`). Ağ yolları diskte aranmaz.
  - `TRADDesktopView`: `AllowFiles` (published, True), `AddFiles`, `AddLooseFiles`, `DropFiles`, sanal `OpenFile`.
  - Gezgin'den sürükle-bırak (`WM_DROPFILES`). Yönetici olarak çalışan uygulamaya da bırakılabilsin diye pencereye `ChangeWindowMessageFilterEx` izni verilir.
  - İpucu, dosya kısayolunun tam yolunu da gösterir.
  - `AddShortcuts`/`AddLooseShortcuts` ve dosya karşılıkları ortak `AddItems`/`AddLooseItems` çekirdeğini kullanır. Menü ağacından ve Gezgin'den bırakma ortak `DropTargets`'tan geçer.
- `rad.desktop.dialogs` (DFM): masaüstü menüsünde "Masaüstüne dosya ekle...", grup menüsünde "Dosya ekle...", `TFileOpenDialog` (çoklu seçim). Dosya kısayolunda "Boyut" menüsü görünmez.
- `rad.desktop.appearance` (DFM): Genel sayfasına "Tek tıklamayla aç".
- `rad.desktop`: `dkFile` ve `TRadDeskFiles` dışa verildi.

### Changed — masaüstü öğeleri çift tıklamayla açılır

- Kısayol, dosya, widget ve klasör grubu artık Windows masaüstündeki gibi çift tıklamayla açılır; tek tıklama yalnız seçer. Eski davranış için Görünüm → "Tek tıklamayla aç".
- Düzeltme: tek tıklama kipinde alışkanlıkla yapılan çift tıklama komutu iki kez çalıştırıyordu (test eski kodda `1` yerine `2` çalıştırma ölçtü). Artık ikinci basış yok sayılır.

### Added — masaüstü: düz duvar kağıdı, yazı ayarları, renk seçicide skin renkleri

- `rad.desktop.core`: `TRadDeskBackKind` sonuna `bkThemeFlat` eklendi: temanın duvar kağıdı renginin tek ve düz hâli, geçiş ya da parıltı yok. Sona eklendiği için kayıtlı `Ord` değerleri değişmedi.
- `TRadDeskSettings` yeni alanlar (layout JSON'unda saklanır; eski kayıtlar varsayılanla yüklenir):
  - `FontName`, `FontSize`: 9-24, 0 = 12. Diğer bütün yazılar bununla aynı oranda büyür.
  - `CaptionBold`, `CaptionPlate`.
  - Sabitler: `RAD_DESK_FONT_DEFAULT`, `RAD_DESK_FONT_MIN`, `RAD_DESK_FONT_MAX`.
- `rad.desktop.appearance` (DFM): Genel sayfasına "Tema (düz renk)" arka plan seçeneği ile Yazı tipi (`TcxFontNameComboBox`), Yazı boyutu, Kalın ve "Kısayol yazısına zemin" eklendi.
- `rad.desktop.theme`:
  - Yeni `TRadDeskDraw.TextBounds` ve `TRadDeskDraw.Luma`.
  - `TRadDeskSkin.FillGallery` artık galerinin iki satırını da dolduruyor. Tema satırında içerik, yazı, grup kutusu başlığı, duvar kağıdı, seçim ve beş adlandırılmış renk var. Standart satırda aktif paletin birbirinden belirgin farklı renkleri var. Önceden standart satır DevExpress'in sabit renkleriydi.

### Fixed — duvar kağıdındaki kısayol yazısı okunmuyordu

- `rad.desktop.view`: yazının altındaki gölge her zaman siyahtı (`$C0000000`, 1 piksel kaydırılmış). Açık duvar kağıdında koyu gri yazının altında harfleri çift gösteriyordu. Artık gölge yazının tersi: koyu yazıya açık, açık yazıya koyu.
- İsteğe bağlı zemin (`CaptionPlate`) gölgenin yerine geçer.
- Testler:
  - Yeni: `Settings_FontAndFlatWall_RoundTripAndClamped`, `Wall_ThemeFlat_OneColourOfTheTheme`, `Fonts_SizeScalesText_UnknownFontFallsBack`, `Gallery_SkinColoursInBothRows`, `Appearance_FontAndFlatWall_LoadRead`.
  - Win32 ve Win64'te `RunDesktopTests` 39/39, `RunDesktopVclTests` 74/74.
  - Demo ekran görüntüsü eklendi: `17_duz_duvar_yazi.png`.

### Changed — skin temasında grup renkleri ve odak halkası nötr

- `rad.desktop.theme`: kendi rengi olmayan bir grubun kutucukları ve odak halkası artık tek bir nötr gri. Açık skinde bu yazı rengi, koyu skinde içerik renginin açılmış hâli.
  - Etkilenenler: widget zemini, dashboard dolgusu, simgesi olmayan kısayolun baş harfi ve grup çubuğu.
  - Önceden ilk grup rengi ve odak halkası `@Primary`'ydi; "Blackberry Shake" paletinde kutucuklar pembe görünüyordu (kullanıcı kararı).
- Kullanıcının bir gruba verdiği renk korunuyor. Artış, düşüş ve bozuk renkleri skinin `@Success`/`@Danger`/`@Warning` renkleri olarak kalıyor.
- Test: `SkinTheme_SurfacesAreTheSkinsOwn_NoAccentTint` artık grup renklerini ve odak halkasını da kontrol ediyor.
  - Eski kodda kalıyor: WXI'de odak `FF0067C0`.
  - `RunDesktopVclTests` Win32 ve Win64'te 70/70.

### Added — menü ağacından masaüstüne sürükle-bırak; store'suz masaüstü için uyarı

- `rad.desktop.menutree`: adı olan, etkin bir komut düğümü sürüklenebilir. `Bagla` ağacın `DragMode`'unu `dmAutomatic` yapar ve `OnBeginDragNode`/`OnStartDrag`'ı zincirler; `Coz` geri verir.
  - Yeni `CanDrag(Node)` ve `DragObjectOf(Node)`.
  - Ağaç yabancı sürükleme nesnesini kendi üstüne kabul etmiyor; menü düğümleri yer değiştirmez.
- `rad.commands`: yeni `TRADCommandDragObject` (`Item: TMenuItem`), `rad.desktop`'ta da dışa verilir. Yeni `TRADCommands.IdOf(MenuItem)` arama ve sayaçla aynı `menu:ÖğeAdı` kimliğini verir.
- `rad.desktop.view`: `DragOver`/`DragDrop` menü öğesini kısayol yapar. Kutu ya da klasörün üstüne bırakılırsa oraya eklenir, boş yere bırakılırsa tek başına bir kısayol olur. `Locked` bırakmayı da kapatır.
  - Daha önce bu özellik hiç yoktu; bozulmuş bir şey değil.
- `rad.desktop.view`: hiçbir `TRadPropertiesStore` görünümü listelemiyorsa `Loaded` TSynLog'a uyarı yazar; `TRadFormCustomizer` de aynısını yapar. ERPPlus'ta masaüstü formu store'suz yeniden yazılınca düzen değişiklikleri sessizce kaydedilmiyordu.
- Testler:
  - Yeni: `IdOf_MenuCommand_GroupUnnamedAndForeignGiveEmpty`, `DropMenuItem_OnGroupAndDesktop_AddsShortcut`, `Surukle_YalnizAdliKomutDugumu`, `Coz_SuruklemeAyariniGeriVerir`.
  - Win32 ve Win64'te `RunDesktopVclTests` 70/70, `RunMenuTreeTests` 11/11.
  - Ağaçtan masaüstüne gerçek bir fare sürüklemesiyle bir kez denendi (silinen bir deneme programıyla): kısayol `menu:miCari` oluştu, ağaç değişmedi.

### Fixed — masaüstü programın skinini izliyor, pembe tonlar kalktı

- `rad.desktop.theme`: `TRadDeskSkin.Theme` artık skinin ana rengini (`@Primary`) duvar kağıdına, parıltılara, üzerine gelme ve bırakma renklerine karıştırmıyor.
  - Sebep: TheBezier'in "Blackberry Shake" paletinde `@Primary` = `$F95959`; bu karışım masaüstünü pembe yapıyordu.
  - Duvar kağıdı artık cxGroupBox gövdesinin çizilen rengi.
  - Kutu başlık şeridi ve yazısı, cxGroupBox başlığının çizilen rengi. WXI'de boyayıcının `DefaultHeaderColor`'ı `$AFAFAF` veriyor, ekranda görünen ise `$FAFAFA`.
  - Üzerine gelme ve basma, yazı renginin saydam hâli.
  - `@Primary` yalnız odak ve ilk grup rengi olarak kalıyor.
- Görünüm penceresi: "Hazır renkler" listesinden uygulamaya bağlı her skin için çıkan "Tema: …" seçenekleri kaldırıldı (kullanıcı kararı).
- **Breaking:** `TRadDeskSkin.SkinNames` ve `TRadDeskSkin.ThemeOfSkin` kaldırıldı; yalnız bu seçenekler kullanıyordu. Yerine `TRadDeskSkin.Theme` kullanılır.
- Not: daha önce "Özel" seçilip kaydedilmiş bir palet eski renklerini korur. Görünüm → Renkler → "Programın teması" → Uygula ile yenilenir.
- Test: `rad.desktop.view.Tests` içinde yeni `SkinTheme_SurfacesAreTheSkinsOwn_NoAccentTint`. WXI ve Office2019Black'te yüzeylerin gri olduğunu ve şeridin `$FAFAFA` olduğunu doğrular. Eski kodda kalıyor (WXI duvarı `FFEBF3FA`).
  - `RunDesktopVclTests` Win32 ve Win64'te 68/68 geçiyor (`-$Q+ -$R+`).

### Fixed — test betikleri Toast4D'yi buluyor

- `rad.pas`'ı derleyen dokuz `src/test/scratch/*/build_and_run.bat` betiğine (`EXTRAU` kullananlar) `TOAST` değişkeni eklendi. Varsayılanı kurulu Toast4D kaynağıdır ve `-U`'ya `EXTRAU`'dan ayrı eklenir.
- Toast4D bulunamazsa betik çıkış kodu 6 ile durur. Önceden `rad` Toast facade'ını aldığından (38b7fe8) beri, yol elle verilmezse bu testler `F2613 Unit 'Toast4D' not found` ile derlenmiyordu.

### Fixed — `TSkinRenk`: doğru skin renkleri ve skin değişince yeniden uygulama

- `Help.Dev`: `TSkinRenk` renkleri artık skin renk adlarından değil, aktif boyayıcıdan (`RootLookAndFeel.Painter`) alıyor. Önceki adlar yanlıştı: başlık dolgusu için bir kenar rengi (`ContainerBorderColor`) okunuyordu.
- `HeaderFill`, cxGroupBox başlığının gerçekten çizilen rengi oldu. Boyayıcının `DefaultHeaderColor`'ı WXI'de `$AFAFAF` veriyor, ekrandaki başlık ise `$FAFAFA`.
- Yeni `Focus` / `FocusText` alanları eklendi. `dm.dev.SkinRenkUygula` odaktaki editörü bunlarla boyar. Değer arama vurgusu çiftidir; seçim rengi kullanılmadı, çünkü editör içindeki metin seçimini görünmez yapar.
- Dinleyici yeniden `Yenile`'yi çağırıyor, `Init` de renkleri dolduruyor. Çalışma kopyasında ikisi de devre dışıydı, bu yüzden `SkinRenkUygula` hiç çalışmıyordu.
- Ölçüm: dinleyici skin, palet ve `BeginUpdate`/`EndUpdate` değişimlerinde, boyayıcı güncellendikten sonra tetikleniyor.
- `help.dev.skin` (yeni dosya, `src/core/help.dev.skin.pas`): `TdxSkinInfoHelp` (Help.Dev'de `TdxSkinHelp`) ve renk keşif aracı `TSkinColorViewer`.
  - `SkinElementTextColor` ile `SkinElementPixel`'in gövdeleri yer değiştirmişti; düzeltildi.
  - Dosya cp1254'ten UTF-8 BOM'a çevrildi.
- Test: `src/test/scratch/rad_dev_repolisteners/SkinRenkTest.dpr`, Win32 ve Win64'te 18/18. Üç eski hâl geri konunca kalan test sayısı: boş dinleyici 9, `DefaultHeaderColor` 1, ters gövdeler 1.

### Added — `TRadModalKanca` (arayüz testleri için modal kancası)

- `Help.vcl`: `TRadModalKanca.Kanca: TFunc<TCustomForm, TModalResult>`. Atanmışsa `TFormHelper._Modal` formu `ShowModal` ile açmaz; `Show` edip kancaya verir, dönen değeri `ModalResult` sayar, sonra gizler. Uygulamada daima `nil`; davranış değişmez. ERPPlus `src/test/ERPUI` (`Test.Ekran`) atar. `ShowModal`'ı doğrudan çağıran kod kapsanmaz.

### Added — `TRadFieldCascade.AFills` ve ortak alan eşleme editörü

- `rad.db`: `TRadFieldCascade.AFills` (`TRadFieldFillItem`: `KeyField`, `LookupSource`, `LookupKey`, `Fields`). Anahtar alan
  düzenlenince lookup kaydındaki alanlar kayda yazılır (para_birimi -> simge, kusurat); bulunamazsa ya da boşaltılırsa
  silinir. `DataSet.Lookup` kullanır, lookup imleci oynamaz. Editörden bağımsız: Rad, Lite, satıcı lookup'u, grid, kod.
- `rad.db`: `TRadFieldPairs` (`type string`, `'hedef=kaynak;...'`), `TRadFieldPairList.Parse/ToText`,
  `IRadFieldPairsContext`. Tasarım editörü tipe kayıtlı; bu tipi yayımlayan her bileşende açılır.
- Yeni dosya: `src/packages/Rad.Editor.FieldPairs.pas` + `.dfm` (RadKonD): hedef/kaynak alan combobox'lı cxGrid editörü.
  `Rad.Editor.pas`: `TRadFieldPairsProperty`.
- `TRadFieldCascade.FieldEdited` küçük metotlara bölündü (`ClearChains`, `ApplyFills`, `Fill`, `WriteFill`); zincir
  davranışı aynı (`FieldCascadeTest` 18/18).
- Yeni test: `src/test/scratch/rad_dev_repolisteners/FieldFillTest.dpr` (30 kontrol, editör formu dahil), Win32 + Win64.

### Added — Lite combo editörleri (`Rad.Dev`)

- `TRadComboBoxLite`, `TRadDBComboBoxLite`, `TRadLookupComboBoxLite`, `TRadDBLookupComboBoxLite`: satıcının combo /
  lookup combo'su, `Properties`'te `Buttons`, `Images`, `OnButtonClick` published. Properties sınıfları
  (`TRadComboBoxPropertiesLite`, `TRadLookupComboBoxPropertiesLite`) grid kolonları için kayıtlı; repository'leri
  (`TRadComboBoxRepositoryLite`, `TRadLookupComboBoxRepositoryLite`) `Rad.Register`'da kayıtlı.
- `Images` ve `OnButtonClick` satıcı sınıfında published değil; onlarsız eklenen düğme tasarımcıda tıklanamaz.
- Yeni test: `src/test/scratch/rad_dev_repolisteners/LiteButtonsTest.dpr` (published üyeler, DFM gidiş-dönüşü,
  repository). Düzeltmeden önce 4/23 kaldı; Win32 ve Win64'te 23/23.

### Breaking — form durumu `TRadAppStorage` ile sadeleşti; masaüstünün `Kur`'u kalktı

Kullanıcı kararı (JVCL `TJvFormStorage.AppStorage` modeli): kurulum çağrısı yok, iki bileşen var.

- Yeni `TRadAppStorage` (`rad.formstate.store`, RadKon'da kayıtlı): bütün okuma, yazma ve silme burada.
  `Folder` (boşsa `%LOCALAPPDATA%\<exe>\state`), `User`, `SaveGrids`, `SaveLayouts`, `OnLoad/OnSave/OnDelete`
  (anahtar + `PRawByteString`; atanırsa işi host yapar, veritabanı dahil). İlk oluşturulan `Default` olur.
- `TRadPropertiesStore`: yeni `AppStorage` (boşsa `Default`), `Storage`, `StoreOf`, `SaveFor`. Kaldırılan:
  `StorageType`, `StorageRoot`, `Encrypted`, `Attach/Detach` ve bütün sınıf düzeyi kurulum
  (`Configure`, `SetDatabase`, `Shutdown`, `Repository`, `Prefetch`, `Scope`, `RegisterProvider`).
  Depo formlardan önce yok edilirse açık formlar o anda kaydedilir (`Kapat`'ın yerini alır).
- Katılımcıları store seçer: `TRadFormCustomizer.Store` kalktı, özelleştirici ve masaüstü store'un
  `Items`'ında yolsuz listelenir. Yeni işaret arabirimi `IRadStateAlways` (kayıt yokken de `LoadState`).
- `TRadFormState`'te yalnız `ResetForm`, `Reapply`, `Reopen`, `CustomizeRules` kaldı.
- Grid/layout sağlayıcıları `rad.formstate.dev` bağlanınca kendini kaydeder (`TRadStateProviders`).
- Kaldırılan sınıflar: `IRadStateStore`, `TRadFileStateStore`, `TRadCallbackStateStore`, `TRadStateRepository`,
  `TRadStateEnvelope`, `TRadStorageRoot`, `TRadStorageType`. Silinen dosyalar:
  `src/vendor/unidac/rad.formstate.uni.pas` (`TRadUniStateStore`, RadKon'dan çıktı),
  `src/test/scratch/rad_formstate/FormStateDbTests.pas`, `RunFormStateDbTests.dpr`.
  Yeni test yardımcısı: `src/test/scratch/rad_formstate/FormStateTestHelper.pas`.
- Şifreleme kalktı. Eski şifreli kayıt okunamaz; form tasarım görünümüyle açılır, `Errors`'a satır düşer.
- Masaüstü: `TRADDesktopView` bir `IRadStateful`; kullanıcı düzeni formun kaydında, şirket düzeni
  `desktop\base`'de (`TRadDeskStore(AStorage)`: `LoadBase`, `Combine`, `SaveBase`, `LoadOldUser`).
  Görünümde yeni: `RegisterWidget`, `SaveNow`, `SaveDelayMs`; `DoResetLayout/DoSaveAsBase` işi kendisi yapar.
  `TRadDesktop`'tan `Kur`, `EkleWidget`, `Kaydet`, `Sifirla`, `VarsayilanYap`, `Kapat`, `Hazir`, `View`,
  `Widgets`, `Store` kaldırıldı; `MenuAgaci` kaldı. `OnResetLayout/OnSaveAsBase` kalktı.
- Eski DFM'ler açılır: `StorageType`, `StorageRoot`, `Encrypted`, özelleştiricinin `Store`'u ve
  görünümün `OnResetLayout/OnSaveAsBase` satırları okunup yok sayılır.
- Bulunan hata (yeni testle): boş anahtar `Folder` dışında bir dosya adı üretip istisna veriyordu; artık `_.state`.
- **Geçiş (ERPPlus):** ana DataModule'e `TRadAppStorage` bırakın, girişten sonra `User` atayın, DB için
  üç olayı yazın; `TRadFormState.Kur/SetDatabase/Kapat` ve `TRadDesktop.Kur/EkleWidget/Kapat` çağrılarını
  silin; özelleştiriciyi ve masaüstünü formun store'unun `Items`'ına ekleyin. Eski masaüstü kullanıcı
  kaydı (`desktop\user.<ad>`) bir kez okunup forma taşınır.
- `share/rules/single-entry-facade.md` "tek kurulum çağrısı" ister; burada kurulum DFM bileşenidir.
  Kuralın amacı (host N yere dokunmasın) karşılanıyor, kural dosyası değişmedi.
- Testler (Win32 + Win64): form durumu 35 + 50 + 22, özelleştirici oturumu 28, masaüstü 67 + 38; Win32:
  script hooks 34, design 36, facade 7, scripting 7, menü ağacı 9, arama 22, masaüstü script 5, demo derlenir.
  RadKon, RadKonD, RadScriptTms, RadScriptTmsDesign Win32 derlenir. "Depo formlardan önce gider"
  testi kayıt kapatılınca kırmızı yandı.

### Fixed — `_ReOpen` hata verince bağlı kontrolleri kapalı bırakıyordu

- `Help.uni` `TCustomDADataSet._ReOpen(...)`: `Open` (ya da fazla değer verilince `Params.Items[i]`) hata
  verirse `EnableControls` çağrılmıyordu; bağlı grid sorgu kapanana kadar güncellenmiyordu. Artık
  `try..finally` ile her durumda geri açılır.
- Yeni test: `src/test/scratch/rad_uniquery/` (`ReOpenTest.dpr`, `build_and_run.bat [Win32|Win64]`),
  veritabanı gerekmez. Düzeltmeden önce 2/4 kaldı; Win32 ve Win64'te 4/4, `-$Q+ -$R+`.

### Fixed — Kısayollar editörü numerik `/` tuşunu `.` gösteriyordu

- `Kisayol.Edit`: Ctrl+Num / ile Ctrl+. listede ikisi de "Ctrl+." görünüyordu (`ShortCutToText` tuş adını
  genişletilmiş tuş biti olmadan sorar; Türkçe Q'da `VK_DIVIDE` adı `.` çıkar). Yeni
  `TKisayol_Edit.KisayolMetni` (public, static) bu tuşu "Num /" verir, diğerlerinde `ShortCutToText` ile
  aynıdır; liste ve düzenleme kutusu onu kullanır. Kısayol kutusu (`HotKey1`) mevcut Num / kısayolunu
  `HOTKEYF_EXT` ile gösterir. VCL menüleri kendi `ShortCutToText`'iyle çizdiği için orada hâlâ "Ctrl+." görünür.

### Changed — menü ağacı çift tıklamayla çalıştırır

- `rad.desktop.menutree`: `TRadDeskMenuTree` menü öğesini artık tek tıklamada değil çift tıklamada (ya da
  Enter ile) çalıştırır; ağacın `OnClick` yerine `OnDblClick`'ini zincirler. Tek tıklama grubu açıp kapatır.

### Added — skin paletinin renkleri: `TRadDeskSkin.PaletteColors`

- `rad.desktop.theme`: `TRadDeskSkin.PaletteColors` (aktif skin ya da verilen painter) aktif paletin
  bütün renklerini ad ve `TColor` olarak döner (WXI'de `'Primary Background 0'`, `'Red'`...; adlar skin'e
  göre değişir). Yeni kayıt tipi
  `TRadDeskSkinColor`; giriş birimi `rad.desktop` ikisini de dışa verir. Skin yoksa ya da raster skin'de
  boş dizi. Skin verisine DevExpress'in kendi örneğindeki yoldan (`GetPainterData`) ulaşır.
- Test `PaletteColors_NoSkinEmpty_WXIMatchesPalette` (`rad.desktop.view.Tests`): skin yokken boş, WXI'de
  her renk paletin aynı adla çözdüğü renge eşit. Önce zorla kırmızı, sonra Win32 ve Win64 65/65.
  RadKon paketi derlendi, DevExpress birimi örtük içe aktarılmadı.
- `docs/kullanim-kilavuzu.md`: yeni `TRadDeskSkin` bölümü.

### Fixed — `Help.DB` JSON metin değerleri

- `TDataSetHelper._ToJSONObject` / `_ToJSONArray` (ve iç içe veri kümeleri) metin alanlarını tırnaksız
  yazıyordu: `{"ad":abc}`. `WriteFieldJson` `AddJsonEscapeString` kullanıyordu; bu yöntem yalnız kaçışlar,
  tırnak eklemez (`mormot.core.json`). Çıktıyı PostgreSQL `jsonb` reddediyor, mORMot'un kendi ayrıştırıcısı
  ise kabul ediyordu, bu yüzden fark edilmedi. Artık `"abc"`.
- Yeni test `src/test/scratch/rad_helpdb_json/` (`HelpDbJsonTest.dpr`, `build_and_run.bat`): metin, sayı,
  boş metin, dışlanan alan, `_FromJson` ile geri okuma. Önce kırmızı (2 hata), sonra Win32 ve Win64 6/6.
- Bilinen, düzeltilmedi: `SetFieldFromJsonValue` `ftFloat`/`ftBCD`/`ftFMTBcd` alanlarını
  `Iso8601ToDateTime` ile, yani tarih olarak çözüyor; `WriteFieldJson` BCD'yi `Double`'a çevirerek yazıyor.

### Breaking — komut kataloğu bileşen oldu (`docs/specs/rad.commands.md`)

- Kaldırıldı: `TRadDesktop.Ekle`, `EkleAksiyonlar`, `EkleMenu`, `Izin`, `TRadDesktop.Commands`;
  `TRadSearch` (`Kur`, `Kapat`, `Motor`, `Bagla`) ve `TRadSearchSetup`; `TRadSearchBox.Bagla/Coz`;
  `TRadDeskActionSource`, `TRadDeskMenuSource`. `TRADDesktopView.Commands` artık `TRADCommands`
  tipinde ve yayımlanmış.
- Geçiş (ERPPlus): ana forma bir `TRADCommands` bırakın, `Sources`'a eylem listelerini ve ana menüyü
  ekleyin, yetki kontrolünü `OnAllow`'a taşıyın, `DesktopView.Commands`'ı ona bağlayın. Arama kutusu
  için bir `TRadSearchBox` bırakın (`Edit`, `Commands`, `Images`); sayaçlar `Commands.Usage.Assign` ve
  `Commands.OnUsageChange`, `AppCounts` yerine `CountUsage := False`, `TRadSearch.Motor` yerine
  `Commands.Engine`. `TRadDesktop.Kur/EkleWidget/Kapat` değişmedi. Önek verilmeyen öğeler eskisi gibi
  `act:` ve `menu:` kullanır: kayıtlı kısayollar ve sayaçlar aynı kimliklerle çalışır.
- `rad.search` artık `TRadSearch` adında bir sınıf tanımlamıyor; aynı ad `rad.searchexpr`'de de vardı
  ve iki birimi birden kullanan kodda hangisinin geçerli olduğu `uses` sırasına bağlıydı.

### Added

- `TFormHelper._Singleton(AFormStyle, AOwner)` (`Help.vcl`): formu tek örnek olarak açar; açıksa öne
  getirir (küçültülmüşse normale döndürür), yoksa yaratır. Ayrı bir `Screen.Forms` taraması değil:
  `TFormFactory.Get<T>` ile aynı sözlüğü ve anahtarı kullanır, yani aynı örneği paylaşır ve aynı sözleşmeyi
  (AutoFree, fabrika olayları) uygular. `GlobalFormFactory` kurulmamışsa açık hata verir. Bunun için
  `Get<T>`/`New<T>` gövdeleri sınıf referansıyla çalışan `TFormFactory.GetForm`/`NewForm`'a taşındı; generic
  sürümler onlara yönleniyor. Kılavuzda yeni bölüm "Form yaratma: TFormHelper ve TFormFactory". Testler
  `src/test/scratch/rad_formfactory` 23-30 (önce kırmızı: `E2003 _Singleton`).
- `docs/kullanim-kilavuzu.md` — bütün bileşen ve sistemlerin kullanım kılavuzu (birim, paket, kurulum,
  üyeler, tuzaklar, spesifikasyon bağlantısı) ve kodda bulunan, düzeltilmemiş hataların listesi;
  başka oturumlar kaynak araştırmadan kullanabilsin diye. `AGENTS.md`, `.claude/CLAUDE.md`,
  `.github/copilot-instructions.md`, `.gemini/rules/project-rules.md` ona yönlendiriyor.
- `.agents/rules/component-usage-guide.md` — yeni kullanıcı kuralı: bileşeni kullanmadan önce
  kılavuzu oku; bileşen eklenince ya da kullanımı değişince bölümünü aynı commit'te güncelle.
- `src/component/rad.commands.pas` — `TRADCommands`: komut kataloğu formda bir bileşen. `Sources`
  koleksiyonu (ActionList, Menu, Prefix), `OnAllow` (Resolve, Execute ve listede sorulur), `OnExecuted`,
  `Search`/`Frequent` (arama motoru bileşende; cari/stok kaynakları `Engine`'e), masaüstü ve arama
  kutusunca paylaşılan tek kullanım sayacı (`Usage`, `OnUsageChange`, `CountUsage`), `Invalidate` ve
  değişiklik dinleyicileri. `rad.desktop.sources.pas`'ın eylem/menü kaynağı buraya taşındı
  (`TRadCommandSource`; bir önekte birden çok liste ve menü). Tasarım paketinde kayıtlı.
- `TRadSearchBox` forma bırakılabilir: `Edit`, `Commands`, `Images`, `FrequentCaption`, `FrequentCount`
  yayımlanmış; olaylar yalnız çalışma zamanında bağlanır, `Edit := nil` edit'in kendi olaylarını geri verir.
  Tasarım paketinde kayıtlı.
- `src/test/unit/rad.commands.Tests.pas` — 11 test (`RunDesktopVclTests`): koleksiyondan katalog, önek
  birleşmesi, silinen liste, yetki, ortak sayaç, DFM akışı, arama kutusunun olayları bağlayıp geri vermesi.
- Demo formu `TRADCommands` ve arama kutusunu DFM'den yükler.

### Fixed (kullanım kılavuzu yazılırken bulunanlar)

- `TRadConnection.ExecBatch` (iki overload) boştu, hiçbir şey çalıştırmıyordu. Artık cümleleri tek
  transaction'da çalıştırıyor, parametreleri sırayla bağlıyor, hatada hepsini geri alıp hatayı yeniden
  fırlatıyor. Gövde, anonim metodun açık diziyi yakalayamaması (E2555) yüzünden yoruma alınmıştı;
  diziler önce kopyalanıyor. Canlı test: `src/test/scratch/rad_sqlfilter/ExecBatchLiveTest.dpr`
  (SQL Server, Win32 + Win64).
- `TRadApp.Folders.App` hep boş dönüyordu (`TFolders.GetStr` `Result`'a değer atamıyordu). Atansa da
  exe'nin klasörünü değil, sonuna `\` eklenmiş exe dosya yolunu verecekti. Artık exe'nin klasörünü
  veriyor.
- `RadCommitEditors` / `RadCancelEditors` (rad.rtl) hiçbir yerde atanmıyordu. Bu yüzden
  `TRadDataSetPost`, cxGrid'de açık duran satır içi editörün değerini kaydetmeden Post ediyordu.
  Kancaları artık `Help.Dev` atıyor. Yeni metotlar: `TDev.CommitEdit`, `TDev.CancelEdit`.
  Test: `src/test/scratch/rad_dev_repolisteners/EditorHooksTest.dpr` (gerçek cxGrid, Win32 + Win64,
  değişiklikten önceki durum da ölçülüyor). Ayrıca `rad_sqlfilter/build_and_run.bat` mORMot'un
  db/orm/ui klasörlerini arama yoluna ekliyor.
- `rad.dev` birim başlığında `SearchDelay` varsayılanı 0 yazıyordu; gerçek değer 500.
  `TRadPermission.Data`'nın yorumu "DB'den yüklenir" diyordu; bileşen bunu yapmıyor. Karar
  (kullanıcı, 2026-11-06): verilen yetkileri host kendi yetki sisteminden `Data.FromJson`/`Data.Add` ile
  yükler; kütüphane ikinci bir yetki tablosu tutmaz.

### Removed

- `src/component/rad.desktop.sources.pas` → `rad.commands.pas`; `src/component/rad.search.popup.pas` →
  `rad.search.pas` ("Few units": giriş birimi gerçek birim oldu). `rad.search.match` ayrı kalır, çünkü
  `rad.desktop.core` da kullanıyor.

- `src/component/rad.desktop.theme.pas` — `rad.desktop.paint`, `.skin`, `.palette` ve `.picture` birleşimi (yeni kural "Few units"). `TRadDeskSkin.Theme(APainter)`, `SkinNames`, `ThemeOfSkin`: aktif olmayan bir DevExpress temasının renkleri de, temayı değiştirmeden okunur. `TRadDeskPalette.ToValues/FromValues`: şablonların sade biçimi.
- Görünüm penceresine "Renkler" sekmesi: hazır renkler (Programın teması, Koyu, Açık, uygulamaya bağlı her DevExpress teması, kayıtlı şablonlar) + "Uygula"; "Şablon olarak kaydet..." / "Şablonu sil". Şablonlar kullanıcıya özel, layout'ta `{"Ad":[renkler...,opaklık]}` biçiminde (`TRadDeskSettings.Templates`). Bir renk değişince tema "Özel"e geçer.
- `.agents/rules/delphi-conventions.md` — yeni bölüm "Few units: merge small helpers" (kullanıcı kuralı): küçük yardımcı ana sınıfa ya da ana sınıfın birimine, bir sistemin küçük yardımcı birimleri konu başına tek birime; ayrı kalanlar DFM'li formlar, başka sistemin kullandığı birimler, katman/üretici sınırları.
- `src/component/rad.desktop.palette.pas` — `TRadDeskPalette`: ERP masaüstünün bütün renkleri özellik olarak (25 rol: duvar kağıdı üst/alt/2 parıltı/masaüstü yazısı; kutu zemini, kenarı, başlık şeridi, başlık yazısı, gölge; yazı, ikincil yazı; üzerine gelme, odak, yükseliş, düşüş, bozuk kısayol; 8 grup rengi) ve `GroupOpacity`. `clDefault` rengi temaya bırakır; saydamlık her rolde temanınki kalır, başlık şeridi ve iki yazı rengi seçilince düz. Tek rol tablosu özellikleri, JSON'u ve düzenleyici satırlarını besler.
- `src/component/rad.desktop.paletteedit.pas`, `.dfm` — `TRadDeskPaletteForm` "Masaüstü renkleri": `TcxVerticalGrid`'de her rol için bir `TdxColorEdit` satırı (galeride temanın renkleri), kutu opaklığı, "Temadan başlat"; değişiklikler canlı önizlenir.
- `TRADDesktopView.Palette` (yayımlanmış) ve `ThemeKind = tkCustom`: geliştirici formda kendi paletini verir. Kullanıcı Görünüm penceresinde "Özel" + "Renkler..." ile kendi paletini kurar (`TRadDeskSettings.Palette`, layout'ta iç içe `palette` nesnesi, `theme: 3`); ilk seçişte o anki görünümden başlar; kullanıcınınki geliştiricininkinin üstüne uygulanır. `RAD_DESK_THEME_CUSTOM`, `TRadDeskTheme.TitleBand/GroupTitle/WallText`.
- `src/component/rad.desktop.color.pas`, `.dfm` — `TRadDeskColorForm` "Grup rengi" penceresi: DevExpress Office renk galerisi; ilk sıra o anki temanın renkleri (içerik, yazı, @Primary, @Success, @Warning, @Danger, @Question, mor, pembe, turkuaz) ve tonları, altta standart renkler, "Otomatik" ve "Diğer renkler..." (`TdxGlobalColorDialog`). Tema renklerinden biri seçilirse ad olarak saklanır ve temayla değişir. Grup menüsündeki renk alt menüsünün yerini aldı. `RadKon` paketine eklendi.
- `src/component/rad.desktop.skin.pas` — `TRadDeskSkin` (DevExpress tema renklerini `@Primary`, `@Success`, `@Warning`, `@Danger`, `@Question` adıyla çözer; `#RRGGBB`, `clRed`; `clDefault` temaya bırakır), `TRadDeskSkin.Theme` (masaüstü temasını etkin temadan kurar) ve `TRadDeskSkinWatcher` (tema/palet değişikliğini dinler). `RadKon` paketine eklendi.
- ERP masaüstü DevExpress temasına uyar: `ThemeKind = tkSkin` ya da Görünüm penceresinde "Programın temasına uy". Tema değişince masaüstü kendiliğinden yeniden çizilir. Grup rengi menüsünde "Otomatik", beş tema rengi ve sabit renkler var; tema renkleri o anki temanın renkleriyle gösterilir.
- `TRadDeskGroup.ColorName` ve `TRadDeskWidgetData.ColorName` (script: `W.ColorName := '@Danger'`): renk ad olarak saklanır, kullanıcının temasını izler. JSON anahtarı `colorName`; eski kayıtlar değişmeden açılır.
- Testler: renk adının kaydı ve kopyası, widget imzası, tema yokken DevExpress yedek renkleri, WXI paleti, tema değişince masaüstünün ve grup renginin kendiliğinden güncellenmesi (dinleyici kapatılınca iki test kırmızı), zamanlayıcının yenilemesi. VCL testleri artık uygulama hatasını kayda geçiriyor, hata kutusu açıp takılmıyor.

- `src/component/rad.desktop.menutree.pas` — `TRadDeskMenuTree`: ana menüyü `TcxTreeList`'e aktarır; tıklama/Enter öğeyi çalıştırır, `Suz` menü aramasının eşleştiricisiyle süzer, `Doldur` açık grupları ve seçili satırı korur, serbest kalan menü öğesinin düğümünü siler. `rad.desktop` giriş biriminden `TRadDesktop.MenuAgaci` ile kurulur; `RadKon` paketine eklendi.
- `src/test/unit/rad.desktop.menutree.Tests.pas`, `src/test/scratch/rad_desktop/RunMenuTreeTests.dpr` — menü ağacının 9 testi.
- `docs/specs/rad.search.md` — menü/kayıt araması: eşleştirme kuralları ve puan tablosu, kararlar (repository item yerine denetleyici, yalnız dizin önbelleği), 2. aşama (cari/stok) açık işleri.
- `src/core/rad.search.match.pas` — Türkçe harf katlama (`ş/s`, `İ/ı/i`...), kelime ve baş harf (`yisf`), beş kademeli puan.
- `src/core/rad.search.core.pas` — `IRadSearchProvider`, `TRadSearchEngine` (gruplu, puan/kullanım/uzunluk sıralı sonuç, sık kullanılanlar), `TRadSearchUsage`, `TRadDeskCommands` üzerinden komut kaynağı.
- `src/component/rad.search.popup.pas` — `TRadSearchBox`: bir `TcxCustomTextEdit`'i arama kutusuna çevirir (olayları zincirler); `TRadSearchPopup`: odak almayan, skin renkli, ikonlu iki satırlı açılır liste.
- `src/component/rad.search.pas` — facade: `TRadSearch.Kur`/`Kapat`/`Bagla`/`Motor`. Dört birim `RadKon` paketine eklendi.
- `src/test/unit/rad.search.match.Tests.pas`, `src/test/scratch/rad_desktop/RunSearchTests.dpr` — 22 DUnitX testi (`build_and_run.bat Win32 RunSearchTests`).
- `docs/specs/rad.desktop.md` — ERP masaüstü spec'i: gruplar (kutu/klasör), kısayol/widget/dashboard kutucukları, hücre ızgarası (piksel saklanmaz), şirket + kullanıcı katmanı, RDS'de sade efektler, EARS ölçütleri. Kullanıcı "sormadan bitir" dediği için açık kararlar önerilen varsayılanlarla kapatıldı ve spec'te işaretli.
- `src/core/rad.desktop.core.pas` — masaüstü modeli: `TRadDeskLayout`/`TRadDeskGroup`/`TRadDeskItem`, JSON gidiş-dönüş, `MergeBase` (kullanıcının kaldırdıkları geri gelmez), `TRadDeskGrid` (first-fit yerleşim, aşağı iterek çakışma çözme, sıkıştırma), `TRadDeskNav` (45° koniyle ok tuşu komşusu, Türkçe I/İ/ı katlamalı yazarak bulma).
- `src/core/rad.desktop.commands.pas` — `önek:ad` komut kimlikleri, `IRadDeskCommandSource`, her çözümde ve çalıştırmadan hemen önce yetki; `ICmds` için başlık/kategori veren `TRadDeskCmdSource`.
- `src/core/rad.desktop.widgets.pas` — `TRadDeskWidgetData`, `IRadDeskWidgetProvider`, `SafeFetch` (sağlayıcı hatası yalnız kendi kutucuğunda), hazır `clock`.
- `src/core/rad.desktop.store.pas` — `TRadStateRepository` üstünde `desktop\base` ve `desktop\user.<ad>` kayıtları.
- `src/component/rad.desktop.view.pas`, `rad.desktop.paint.pas` — `TRADDesktopView`: RTL GDI+ ile önbellekli sahne (duvar kağıdı, buzlu cam gruplar, gölge), hover/odak/sürükleme katmanı, kutu ve klasör grupları, sürükle-bırak, ızgaraya oturtma, boyutlandırma, katlama, klavye, tekerlek kaydırma, uzak oturumda sade efekt.
- `src/component/rad.desktop.dialogs.pas` + `.dfm`, `rad.desktop.picker.pas` + `.dfm` — sağ tık menüleri ve aranabilir "Kısayol ekle" seçicisi (DFM'de).
- `src/component/rad.desktop.sources.pas` — `TActionList` (`act:`) ve `TMenu` (`menu:`) komut kaynakları.
- `src/component/rad.desktop.pas` — giriş birimi: alias'lar ve `TRadDesktop.Kur/Ekle/EkleAksiyonlar/EkleMenu/EkleWidget/Izin/Kaydet/Sifirla/VarsayilanYap/Kapat`; kayıt 1,5 sn geciktirmeli, yıkıcıda değil.
- `src/vendor/tms/rad.desktop.script.pas` — `kutuphane` script'lerindeki `<Kod>_Yenile(W)` yordamları `script:<Kod>` widget'ı olur; 3 sn süre sınırı.
- `src/test/unit/rad.desktop.core.Tests.pas`, `rad.desktop.view.Tests.pas`, `src/test/scratch/rad_desktop/` (`RunDesktopTests`, `RunDesktopVclTests`, `RunDesktopScriptTests`, `DesktopDemo` + `-shot` ekran görüntüsü modu, `build_and_run.bat`) — 32 + 24 + 5 test, Win32 + Win64.
- `RadKon`'a masaüstü birimleri, `RadScriptTms`'e `rad.desktop.script` eklendi; `Rad.Register` `TRADDesktopView`'u kaydeder.
- `src/component/rad.desktop.picture.pas` — duvar kağıdı yükleme: jpg/png/bmp/gif/tif/webp `TWICImage` ile, `.svg` DevExpress `TdxSmartImage` ile (hedef boyutta vektör çizilir); okunamayan dosya `nil`, tema çizilir. Yerleşim: doldur/sığdır/uzat/ortala/döşe.
- `src/component/rad.desktop.appearance.pas` + `.dfm` — "Görünüm ve arka plan" penceresi: kutucuk boyutu, tema, arka plan (tema/düz renk/geçiş/resim), iki renk, resim, yerleşim, karartma; canlı önizleme, Vazgeç eskiyi geri koyar.
- Masaüstü: gruba gerek olmadan masaüstüne doğrudan kısayol (`gsIcon`); kısayolu kısayolun üstüne bırakmak klasör yapar. Sürüklenen grup/kısayol imleci piksel piksel izleyen yarı saydam, gölgeli bir kopya olur; yalnız hedef ızgaraya oturur ve yalnız değişen bölge yeniden çizilir. Uzun başlıklar önce küçülür, sığmazsa tam adı ipucunda. Kullanıcının görünüm ayarları (`TRadDeskSettings`) düzenle birlikte saklanır. Arka plan sabit tohumlu dithering ve 3 geçişli kutu blur ile çizilir (bantlaşma yok).

- `docs/specs/rad.formstate.md` — form/DataModule durum saklama sistemi spec'i (onaylandı; thread yok): JSON şeması, anahtar ve Scope, dosya/callback/UniDAC depoları, şifreleme zarfı, senkron `Prefetch`, tasarım editörü, EARS ölçütleri, ölçümler ve A0-A6 aşamaları.
- `src/core/rad.formstate.core.pas` — form durum sisteminin çekirdeği (RTL + mORMot): `TRadStateKey`, `TRadStatePaths` (nokta yollu published özellik okuma/yazma; getter'lı sınıf, set, enum, `TStrings`, koleksiyon indeksi; yol başına hata yalıtımı; ppi ölçeği), `TRadStateDoc` (`schema`/`version`/`ppi`), `IRadStateful`.
- `src/test/unit/rad.formstate.core.Tests.pas`, `src/test/scratch/rad_formstate/RunFormStateTests.dpr`, `build_and_run.bat` — DUnitX, 20/20 Win32 + Win64; DUnitX git kaynağından derlenir.
- `.agents/skills/mormot2-integration/references/verified-api-traps.md`: üç yeni tuzak (ölçüldü, Win32): VCL nesnelerinde tek özellik okuma/yazma (`ObjectToJson`, `GetInstanceByPath`, `GetValueText`, `PropertyFromJson`, `DocVariantToObject` sessizce yanlış çalışır; çalışan yol eklendi), `mFastExtended` tırnaksız anahtar üretir, `d.D[key] := child` kopya saklar.
- `src/core/rad.formstate.store.pas` — form durum depoları: `IRadStateStore`, `TRadFileStateStore` (kayıt başına `.state` dosyası, geçici dosya + `MoveFileEx`, Windows dosya adı temizleme ve kök dışı yol reddi), `TRadCallbackStateStore` (host fonksiyonları `class var DoLoad/DoSave/DoDelete/DoLoadScope`), `TRadStateEnvelope` (düz JSON ya da `RADS` + algoritma etiketi + `IRadCipher`), `TRadStateRepository` (önbellek, senkron `Prefetch`, `savedAt` hariç hash ile yazma atlama).
- `src/test/unit/rad.formstate.store.Tests.pas` — 25 test; `RunFormStateTests` toplam 45/45 Win32 + Win64.
- `.agents/skills/mormot2-integration/references/verified-api-traps.md`: `DocDict(TDocVariantData)` zayıf referanstır, yerel kayıttan `DocDictCopy` gerekir (ölçüldü); `UpperCase` de mORMot gölgeleme listesinde.
- `src/component/rad.formstate.component.pas` — `TRadPropertiesStore` (form ve DataModule; `Items` bileşen + nokta yollu özellikler, `StoredValues` + `StoredValue[]` ve tipli okuyucular, `Options`, `Version`, `StorageName`, `OnLoad`/`OnSave(Sender, ABefore)`, `OnGetKey`). Sahip başına tek gizli kanca: yükleme kullanıcının `OnCreate`'inden önce, kayıt `OnCloseQuery`/`OnDestroy`'da; yerleşim `OnCreate`'te `poDesigned` ile (VCL `OnShow`'dan sonra ortalıyor). Runtime'da oluşturulan store forma kanca takmaz.
- `src/component/rad.formstate.pas` — giriş birimi: alias'lar ve `TRadFormState.Kur/Kapat/Prefetch/SetScope/FileStore/CallbackStore`. `Kapat` açık formları kaydeder.
- `src/test/scratch/rad_formstate/RunFormStateVclTests.dpr`, `FormStateVclTests.pas`, `FormStateTestA/Two/Dm/Plain.pas` + `.dfm` — DFM'li VCL testleri, 13/13 Win32 + Win64; 300 yollu ölçüm (yükleme Win32 ~15 ms, Win64 ~12 ms; kayıt ~1 ms).
- `src/vendor/unidac/rad.formstate.uni.pas` — `TRadUniStateStore`: host bağlantısında tablo deposu (`UPDATE`, değişmezse `INSERT`; `ftBlob` yük; geniş anahtar parametreleri; tablo adı doğrulaması) ve `CreateTableSql` (PostgreSQL, SQL Server, Firebird). `PostgreSQL`/`Firebird` bağlantısında `UseUnicode` yoksa uyarı loglar. Giriş birimine `TRadFormState.DbStore`, `RadKon`'a birim eklendi.
- `src/test/scratch/rad_formstate/RunFormStateDbTests.dpr`, `FormStateDbTests.pas` — canlı testler: PostgreSQL ve SQL Server Win32 + Win64, Firebird Win32; 20/20.
- `.agents/skills/unidac-data-access/SKILL.md`: PostgreSQL'de `UseUnicode` yokken Türkçe ve Unicode parametreler kayıplı saklanır (ölçüldü); gidiş-dönüş testi bunu göstermez.
- `src/packages/Rad.Editor.FormState.Model.pas`, `Rad.Editor.FormState.pas` + `.dfm` — `TRadPropertiesStore` tasarım editörü: bileşen/özellik ağacı (`TcxTreeList`, üç durumlu onay, arama paneli, "özelliğe göre grupla", "yalnız seçililer"), tür ve mevcut değer sütunları, geri yüklenemeyen yolları kapalı gösterme, sıralanabilir kayıt listesi, "sayfa/sekme" ve "splitter boyutları" hazır seçimleri, Değerler ve Seçenekler sekmeleri; store'a yalnız Tamam'da yazar. Model `TypInfo` kullanır (tasarım anında mORMot `Rtti` yok). `Rad.Editor`: "Durum Editörü..." bileşen editörü ve `Items` özellik editörü; `RadKon`'a iki birim eklendi.
- `src/test/scratch/rad_formstate/RunFormStateEditorTests.dpr`, `FormStateEditorTests.pas` — IDE'siz editör testleri (model + DFM'li form), 13/13 Win32 + Win64.
- `rad.rtl`: `TRadActionList` `IRadStateful` uygular (kısayollar mevcut `ToJson`/`LoadFromJson` biçimiyle, `TRadPropertiesStore`'un `custom` bölümüne); editör bu tür bileşenler için yolsuz "(durum)" satırı gösterir. `src/README.md`: form durumu bölümü.
- Form durumu ayarları: `TRadStorageRoot` (`srLocalAppData`, `srExeFolder`) ve klasör adı (varsayılan `RAD_STATE_FOLDER = 'state'`, boşsa kökün kendisi) — `TRadFileStateStore.Create(ABase, AFolder)`/`RootOf`, `TRadFormState.FileStore(srExeFolder, 'ayar')`. `TRadStoredValue.ValueType` (`svtVariant`, `svtString`, `svtInteger`, `svtFloat`, `svtDateTime`, `svtBoolean`): `StoredValue[]` bildirilen türü döndürür; çevrilemeyen değerde tasarım varsayılanına, o da yoksa türün boş değerine düşer, istisna atmaz. `TRadStoredValue.Convert` metni değişmez ve yerel sayı, ISO 8601 ve yerel tarih olarak çözer. Editörün Değerler sekmesi `TcxTreeList` oldu (Ad / Tür / Varsayılan değer); türe uymayan ya da tekrar eden ad Tamam'ı engeller. Testler: 46 + 16 + 17 + 20, Win32 + Win64; dört mutasyon ayrı ayrı kırmızı.
- Form durumu global katılımcı sistemi (`docs/specs/rad.formcustomizer.md`): `IRadStateProvider` (uygulama başına kaydedilen sağlayıcı, `ext.<ad>` bölümü; `TRadFormState.RegisterProvider`, `Kapat` temizler), `IRadStateVersion` (isteğe bağlı bölüm sürümü), `TRadPropertiesStore.Attach/Detach` (`Items`'a girmeden `IRadStateful` katılımı), `ResetSaved` ve `TRadFormState.ResetForm` + host kancası `TRadFormState.Reopen` (kayıt sil + formu yeniden aç). Bir katılımcının istisnası diğerlerini durdurmaz, `Errors`'a yazılır. Boş bölüm kaydedilmez.
- `src/component/rad.formstate.dev.pas` — DevExpress sağlayıcıları: `TRadGridStateProvider` (`cxgrid`: adlı her grid view'ın sütun sırası/genişliği/görünürlüğü/sıralaması/gruplaması; geri yükleme sütun yaratmaz/silmez) ve `TRadLayoutStateProvider` (`dxlayout`: adlı her layout control). `IRadStateDesignBound` ile tasarım parmak izi: geliştirici bileşeni değiştirince kullanıcının eski düzeni uygulanmaz. RadKon'a eklendi; testler `src/test/scratch/rad_formstate/FormStateDevTests.pas`.
- `src/component/rad.formstate.customizer.pas` — `TRadFormCustomizer`: kullanıcıya özel görsel değişiklik için izin listesi (`Allowed`: bileşen + nokta yollu özellikler), Türkçe başlıklar (`Captions` + yerleşik), sahibin store'una kendiliğinden katılım, yalnız farkı saklama, ppi ölçeği, `Commit`/`ResetPath`/`ResetAll`, `Customize` (oturum TMS paketinden kaydolur). `TRadPropertiesStore.Reapply`/`ReapplyOwner`, `TRadFormState.Reapply`; `rad.script.hooks.ApplyOverrides` sonunda kullanıcı katmanını şirket düzeninin üstüne geri koyar. `TRadStateItem` bildirimi her `TComponent` sahibi için çalışır. Testler `FormStateTestCustom.pas/.dfm`, `FormStateCustomizerTests.pas`.
- `src/vendor/tms/rad.formstate.customize.session.pas`, `rad.formstate.customize.tools.pas/.dfm` — `TRadFormCustomizer` düzenleme oturumu (`RadScriptTmsDesign`): canlı formda TMS `TAdvFormDesigner`, yalnız izinli kontroller seçilebilir, `*Runtime` davranışlarla `csDesigning` açılmaz, geometri izni yoksa taşıma/boyut engellenir, Delete/Kopyala/Yapıştır ve sağ tık menüsü kapalı; araç penceresinde filtreli Türkçe DevExpress inspector, Geri al (Ctrl+Z), Seçiliyi/Tümünü sıfırla, Formu varsayılana döndür, Vazgeç, Kaydet. `src/test/scratch/rad_formcustom/` — `CustomizeProbe.dpr` (canlı form ölçümü) ve `CustomizeSessionTest.dpr` (19/19 Win32 + Win64).
- Tasarım anı: `TRadFormCustomizer` paletteki RadKon sayfasına kaydedildi; "Kullanıcı İzinleri..." bileşen editörü ve `Allowed` özellik editörü mevcut ağaç editörünü customizer kipinde açar (yalnız kontroller; değer/seçenek sekmeleri ve hazır seçimler gizli). `TRadStateEditorModel.CreateFor(ARoot, AItems, AForStore)` modeli store'dan ayırır. `src/README.md`: katılımcılar ve customizer bölümü.
- `.agents/rules/delphi-conventions.md`: "Public functions live in static classes" kuralı. `.agents/rules/helper-patterns.md`, `AGENTS.md` ve üç kimlik dosyası buna göre güncellendi. `Self` (E2003), `virtual` (E2376) ve `of object` olay ataması (E2009) `static` ile derlenmediği için istisnadır (Delphi 37.0 Win32'de ölçüldü).
- `src/test/scratch/rad_fluentgen` eski adların sarmalayıcı olarak çalıştığını da denetler.
- `rad.utils`: `fgoIncludeInherited` — atalardan gelen public üyeleri de üretir (`TObject`, `TPersistent`, `TInterfacedObject` hariç; varsayılanda kapalı). Her ad için en türemiş sınıftaki bildirim alınır: override tek üye olur, gizlenmiş overload ve property üretilmez. `CountFluentMembers` çıktının boyutunu önceden verir.
- `src/packages/Rad.Editor.FluentOptions.pas`, `.dfm` — RadMenü'nün üretimden önce açtığı seçenek formu: seçili sınıfları üye sayılarıyla listeler, kalıtılan üyeleri sorar (kapalı başlar). Tasarım DFM'de, form komut çalışınca oluşturulur. `RadKon.dpk/.dproj` bu birime bağlandı.
- `src/test/scratch/rad_fluentgen/FluentGenTest.dpr`, `FluentGenFixture.pas`, `build_and_run.bat` — `GenerateFluentUnit` tuzak sınıfları ve birleştirme hedefleri; Win32/Win64'te üretilen her birimi ayrıca derler.
- `rad.utils`: `CFluentUnitDefaultOptions` — `CFluentGenDefaultOptions` + `fgoQualifiedTypeNames`.
- **RadMenü**: `Rad.Editor` IDE ana menüsüne Tools'tan sonra üst düzey bir menü ekler (`INTAServices`; bileşen editörü kaydı yok, mevcut editörler etkilenmez, menü `finalization`'da kalkar). İlk araç **Seçili Komponenti Fluent'e Çevir**: seçili bileşenlerin sınıfları için `GenerateFluentUnit` çalıştırır, kayıt yolunu sorar, dosya varsa bölgeleri birleştirir, sonucu editörde açar. Sağ tık menüsünde de `TSelectionEditor` ile bir RadMenü alt menüsü var; ana menüdeki araçları kopyalar, yeni araç iki yerde birden görünür (form ve frame kökünde gizli). Menü servisi öğenin sahipliğini devralsa da paket kaldırılınca öğe temizlenir. Form/frame kökü çevrilemez. Sınıf kaynağı IDE'nin Browsing/Search yollarında aranır.
- `src/packages/Rad.Editor.Tools.pas` — RadMenü'nün IDE'siz kısmı (`TRadToolMenu`, `RadFluentSelection`, `RadFluentDefaultFileName`, `RadFluentFindSource`, `RadFluentLibraryPath`, `RadFluentWriteUnit`); `DesignIntf`/`ToolsAPI` kullanmaz. `RadKon.dpk/.dproj` bu birime bağlandı.
- `src/test/scratch/rad_radmenu/RadMenuToolsTest.dpr`, `build_and_run.bat` — Win32/Win64 konsol testi; üretilen birimi de derler, map dosyasında IDE birimi arar.
- `Help.Dev`: `_EditGetValue`/`_EditSetValue` — editör değerini dilden bağımsız saklar ve geri yazar (`TcxCheckComboBox` JSON dizisi, tarih ISO metni).
- `Help.Dev`: `_EditToFilter(F, alan, editör)` — editör değerini türüne göre `IRadSqlFilter` koşuluna çevirir (metin `Contains`, `TcxCheckComboBox` `InList`, diğerleri `Equal`).
- `src/test/scratch/rad_sqlfilter/FilterEditTest.dpr` — `_EditToFilter` testi.
- `Help.Dev`: `_ActiveEdit` — odaktaki DevExpress editörü (odak editörün iç denetimindedir, `ActiveControl is TcxCustomEdit` her zaman False'tur).
- `Help.uni`: `_UseFilter(F)` ve `_OpenFilter(F)` — filtrenin bütün akışı tek çağrıda, her UniDAC dataset'inde (`TUniQuery`, `TRadQuery`, `TUniTable`). Geliştiricinin `WHERE`, `ORDER BY` ve parametrelerini korur (`SaveSQL`/`RestoreSQL`); `_ApplyFilter` yalnız parametre yazan alt düzey çağrı olarak kalır.
- `rad.sqlfilter`: `RadSqlHasSetOperator(ASql)` — üst düzey `UNION`/`INTERSECT`/`EXCEPT` tespiti; `_UseFilter` böyle bir sorguya koşul yazmayı reddeder (`AddWhere` yalnız ilk kola uygulanırdı).
- `src/test/scratch/rad_sqlfilter/FilterFlowLiveTest.dpr` — `_UseFilter`/`_OpenFilter` canlı testi (oturuma özel geçici tablo).
- `src/share/rad.reports.pas`, `src/share/rad.reports.dfm` — **RadReports**: FastReport VCL tabanlı rapor sistemi, bir bileşen gibi kullanılır. TEK çekirdek birim: `IRadReports` servis (`TRadReports.New(bağlantı, kullanıcı)`) + `IRadReport` iş nesnesi (`Report(key).Data(qry, 'ad').Run`), tipler, dosya adı şablonu, yerel eşitleme, depo, FastReport bileşenleri. Yetki/sahiplik/paylaşım/tür yok (sahibin kararı); bir anahtarın birden çok tasarımı, varsayılan tasarım, SHA ile çakışma kontrolü, silme öncesi yerel yedek, `AddToMenu`/`Actions`, `LoadDefaults` (yalnız eksik). Her iş nesnesinin kendi `TfrxReport` motoru vardır. (Aynı gün içindeki `rapor.dm`/`rapor.yonetim` taslakları bununla değiştirildi.)
- `src/share/rad.reports.manage.pas`, `src/share/rad.reports.manage.dfm` — DevExpress Ribbon yönetim formu (`TRadReportManageForm : TdxRibbonForm`); `IRadReport.Manage` açar.
- `src/share/rad.reports.md` — RadReports notları (kullanım, sözleşme, dersler, testler).
- `src/test/unit/rad.reports.Tests.pas` — veritabanı gerektirmeyen DUnitX testleri (dosya adı, yerel eşitleme, sabitler).
- `src/test/unit/rad.reports.db.Tests.pas` — depo, servis/iş API'si ve yönetim formu testleri (iki iş nesnesinin karışmaması dâhil). Atılabilir bir PostgreSQL veritabanı yaratıp siler; `RAPOR_TEST_PGPWD` yoksa "atlandı" diye geçer. `src/test/RunTests.dpr/.dproj` bunlara bağlandı.
- `rad.searchexpr`: operatör (`>`, `>=`, `=`, `<>` ...), joker (`*`, `?`) ve `..` çevresindeki boşluklar yok sayılır (`> 1`, `0 555 *`, `10 .. 20`); tırnak içi korunur.
- `src/core/rad.searchexpr.pas` — liste "genel arama" kutusunun ifade çözümleyicisi (veritabanından bağımsız): `RadSearchParse` metni terimlere ayırır (boşlukla ayrı terimler, `"tırnak"`, `=`, `>`, `>=`, `<`, `<=`, `<>`/`!=`, aralık `a..b`/`a..`/`..b`), `RadSearchValue` terimi alan türüne göre çevirir (tamsayı yalnız rakam, ondalık `1.234,56`/`1,234.56`/`12.5` ama `12e3` değil, tarih yerel ya da `yyyy-mm-dd`, evet/hayır), `RadSearchApply` koşulu `IRadSqlFilter`'a yazar (metin: içerir, `=` tam eşit; sayı/tarih: karşılaştırma; tarihte `rad.sqlfilter` WholeDay anlamı). Joker: `*` (her şey), `?` (tek karakter), `\*` `\?` `\` düz karakter; `kasa*` başlar, `*5595` biter, `a*b` ortada (PostgreSQL `ILIKE ... ESCAPE '!'`, `%`/`_` kaçırılır). `skDigits` rakam alanı türü (telefon): terimin rakam dışı karakterleri atılır, alan ifadesini geliştirici verir. Test: `src/test/scratch/rad_sqlfilter/SearchExprTest.dpr` (59/59; `build_and_run.bat Win32 SearchExprTest`).
- **`rad.rtl`: `IRadGlobalKey`, `TRadDataSetPost`, `TRadDataSetCancel`, `RadGlobalKeyOf`.**
  Genel (form bağımsız) kısayol anahtarı artık `TRadAction`'a özel değil, arayüz: `TRadActionList`
  (`LoadFromJson/ToJson`) ve `Kisayol.Edit` `RadGlobalKeyOf(act)` ile her eylem türünden okur.
  `TRadDataSetPost/Cancel` standart `TDataSetPost/Cancel`'dir (veri kümesi Edit/Insert durumundaysa
  etkin; `DataSource` boşsa odaktaki veri-bağlı denetimin kaynağı) ve `GlobalKey` taşır; Post/Cancel'dan
  önce `RadCommitEditors`/`RadCancelEditors` kancaları (satır içi düzenleyiciyi kapatmak için, `rad.dev`
  atayacak) çalışır. `Rad.Register` yeni eylemleri `RadKon` paletine ekler. Paket `RadKon` yeniden
  derlenip IDE'ye kurulmalı (çalışan IDE `RadKon.bpl`'yi kilitlediği için komut satırı çıktısı yazamadı;
  kaynaklar hatasız derlendi).
- **`rad.sqlfilter`: `GetOrderByFields`** — `ORDER BY` öneksiz sıralama listesi (`k.ad DESC, b.doviz ASC`), UniDAC
  `SetOrderBy` bu biçimi bekler; `GetOrderBy` artık bunun üstüne kurulur (SqlFilterTest T15g–T15i).
  `rad.dev.customfields`: metin/not alanlarının süzgeci `rcInsensitive` `Contains` (varsayılan mod `rcDatabase` olduğu için).
- `src/component/rad.formstate.rules.pas` — `TRadFormCustomizer` izin kuralları: `Sınıf: özellik, özellik` (kalıtımla eşleşir, nesne özelliği yapraklarına açılır), `-Edit1` / `-Edit1.Color` / `-TPanel: Color` kapatır ve her zaman kazanır; hazır set `RAD_CUSTOMIZE_APPEARANCE`.
- `TRadFormCustomizer.Rules` (forma özel kurallar), `TRadFormState.CustomizeRules` (uygulama geneli, açılışta), yayınlanmış `TRadFormCustomizer.Store` (değişiklikler hangi store'a, dolayısıyla şifreli mi); `Targets`. Tasarım editöründe "Kurallar" sekmesi, canlı önizleme ve hazır kurallar düğmesi.
- `src/test/scratch/rad_formstate/FormStateRulesTests.pas`, `FormStateTestLink.pas/.dfm` — kural ve store bağı testleri.

### Fixed

- `TFormEventBridge` (düz `TForm`, `TFormFactory.Get<T>` ile açılan): form kapanınca fabrikanın
  sözlüğünden düşmüyordu. `TComponent.Destroy` önce serbest bırakma bildirimlerini gönderiyor,
  `TWinControlHook.Notification` `FControl`'u nil yapıyor ve köprü ancak ondan sonra yok ediliyor;
  `Destroy`'daki `Assigned(FControl)` koşulu yüzünden `UnregisterForm` hiç çağrılmıyordu. Ölü kayıt kalınca
  serbest bellek başka bir forma verildiğinde `UnregisterForm` adres karşılaştırmasında önce ölü kaydı bulup
  YANLIŞ anahtarı siliyordu: `TRadFormBase` formunun kaydı sarkan işaretçi oluyor, bir sonraki `Get<T>`
  serbest bırakılmış formu döndürüyordu (ölçüldü). Köprü artık formu ayrı bir alanda (`FForm`, yalnız adres
  karşılaştırması) tutuyor. Testler `rad_formfactory` 31 (önce kırmızı) ve 29 (önce kırmızı, test programı
  çift serbest bırakmada kilitleniyordu); 31/31 yeşil, `rad_formtabs` 55/55 yeşil.
- `TRADDesktopView`: widget zamanlayıcısı `{$Q+}` ile derlenen uygulamada her saniye `EIntOverflow` veriyordu. Yenileme zamanı geçince `Integer(LDue - LNow)` işaretsiz çıkarması eksiye düşüyordu. Kullanıcı bunu kısayol penceresi açıkken art arda gelen hata kutuları olarak gördü. Sayaçlar artık `TThread.GetTickCount64` ile tutuluyor; böylece 49 günde bir sarma ve `LNow + MaxInt` taşması da ortadan kalktı. Klavyeyle arama zamanlayıcısı da 64-bit oldu. Test `Widget_TimerRefreshAfterDue_NoOverflow`: önce kırmızıydı (`EIntOverflow`), şimdi Win32 ve Win64'te yeşil.
- `TRadDeskDraw.Dither`: taşma denetimiyle (`{$Q+}`) derlenen uygulamada (ERPPlus) her duvar kağıdı çiziminde `EIntOverflow` veriyordu; sözde rastgele üretecin 32-bit taşması artık 64-bit aritmetikle yapılıyor, çıktı pikselleri aynı. Masaüstü test derlemesi (`build_and_run.bat`) artık `-$Q+ -$R+` ile derleniyor; eski kodla VCL testleri takıldı, düzeltmeyle 35/36/5 test Win32 ve Win64'te geçiyor.
- `TRADDesktopView`: klavyeyle bağlam menüsü (Shift+F10, Menü tuşu) odakta kutucuk yokken, boş masaüstü dahil, hiçbir şey açmıyordu: tıklama türü `hkNone` kalıyordu. Artık masaüstü menüsü açılıyor. Test `Keyboard_ContextMenu_NoFocus_OpensDesktopMenu` (önce kırmızı: `hkNone`).

### Changed

- Masaüstü birimleri 17'den 11'e indi. Kaldırılan dosyalar: `src/component/rad.desktop.paint.pas`, `rad.desktop.skin.pas`, `rad.desktop.palette.pas`, `rad.desktop.picture.pas` (→ `rad.desktop.theme.pas`); `src/component/rad.desktop.paletteedit.pas/.dfm` (→ Görünüm penceresinin "Renkler" sekmesi); `src/core/rad.desktop.widgets.pas`, `rad.desktop.store.pas` (→ `rad.desktop.core.pas`). Giriş birimi `rad.desktop` bütün tipleri yine dışa verir; bu birimleri doğrudan `uses` eden uygulama `rad.desktop.theme` / `rad.desktop.core`'a geçmeli.
- ERP masaüstü varsayılan olarak programın DevExpress temasına uyar: `TRADDesktopView.ThemeKind` varsayılanı `tkDark` yerine `tkSkin` (yayımlanmış `default` ile kurucu birlikte değişti; DFM'inde `ThemeKind` yazmayan form artık temaya uyar, koyu isteyen `tkDark` vermeli). Görünüm penceresindeki ayrı "Programın temasına uy" seçeneği kalktı; ilk seçenek "Programın teması (varsayılan)". Eski kayıtlardaki `theme: 2` bu seçenek olarak açılır.
- Tema renkleri daha geniş kullanılıyor (açık temalarda kontrast azdı): duvar kağıdı temanın birincil rengiyle tonlanır; cam panel, kenarlık, üzerine gelme ve basma renkleri temadan gelir; açık temada paneller neredeyse opak, gölge daha belirgin. Grup başlık şeridi grubun rengiyle hafifçe boyanır (bütün temalarda).
- Sürüklemede bırakılacak yer mavi dolgu yerine soluk, nötr bir yuva olarak gösterilir; mavi kutu imlecin arkasında takılan ikinci bir gölge gibi görünüyordu.
- Görünüm penceresi ve "Kısayol ekle" DevExpress bileşenleriyle yeniden yapıldı, uygulama temasını izliyor: `TcxComboBox`, `TdxColorEdit` (galeride temanın renkleri) + "Diğer renkler...", `TcxButtonEdit`, `TcxTrackBar`, `TcxButton`; seçici `TcxTreeList` (kategori düğümünü işaretlemek içindeki bütün komutları seçer; Türkçe uyumlu arama korundu). Ad sorma `dxInputQuery`, onay `dxMessageDlg` ile. Sağ tık menüleri standart kaldı: `TdxSkinController.UseSkinsInPopupMenus` (varsayılan True) onları temalıyor. `TRadDeskPickerForm.CheckCommand`/`CheckedIds` ve `TRadDeskAppearanceForm.Load` test ve ekran görüntüsü için açıldı.
- Demo `TdxSkinController` ile WXI temasında açılıyor (ERPPlus gibi); Görünüm ve Grup rengi pencerelerinin ekran görüntüleri eklendi.
- `TRadDeskThemeKind` sona `tkSkin` değerini aldı (DFM uyumlu; varsayılan `tkDark` aynı). `TRadDeskSettings.Theme` artık 2'ye kadar (`RAD_DESK_THEME_SKIN`).
- `TRadDeskWidgetData.Color` (ya da `ColorName`) verilmişse yalnız grafiği değil bütün widget kutucuğunu renklendiriyor; belgede zaten "vurgu rengi" yazıyordu.
- Masaüstü test derlemesi `%DCCX%` ile ek derleyici bayrağı alıyor (ör. `-GD` map dosyası). Demo her hatayı adresiyle `bin\demo_errors.txt`'e yazıyor; `-pick` seçeneği kısayol penceresini birkaç saniye modal açıp kapatıyor.
- `TRadDeskMenuSource.IsShown`/`IsCommand`: menü öğesinin görünürlük ve "çalıştırılabilir yaprak" kuralı herkese açık sınıf yöntemi oldu; arama dizini ve menü ağacı aynı kuralı kullanıyor. `IsShown` öğenin eylemini görünürlüğe bakmadan önce günceller (önceden yalnız yaprak bilgisi okunurken güncelleniyordu), böylece `OnUpdate` ile gizlenen grup da atlanır.
- `TRadConfig.RecordLoad<T>`/`RecordSave<T>`: kilitli, canlı belgede kayıt okuma/yazma. `Json` `d00e92f`'den beri kopya döndürdüğü için `Config.Json.Value._RecordSave` hiçbir şey kaydetmiyordu; tüketiciler bu iki yönteme geçmeli.
- `TRadDeskNav.Fold` artık `TRadSearchMatch.Fold`'u kullanıyor: masaüstünde yazarak bulma `ş/s`, `ğ/g`, `ü/u`, `ö/o`, `ç/c`'yi de aynı sayar. `Fold_TurkishI_AndAccelerator` testi yeni kurala göre güncellendi.
- Form düzenleme oturumu, kullanıcı geri bildirimi (2026-11-03):
  - Bir kontrol seçiliyken form kapanınca süreç `0xC000041D` ile çöküyordu: form, pencereleri (seçim tutamaçları dahil) yok edildikten sonra haber veriyor, oturum da o anda TMS designer'ı kapatmaya çalışıyordu. Artık designer'a dokunulmuyor (form onu kendisi serbest bırakıyor) ve oturum hemen serbest kalıyor; kapanan ana form kuyruğu hiç çalıştırmadığı için kuyruğa bırakılmıyor.
  - Araç penceresinin X'i yalnız pencereyi gizliyordu, form tasarım kipinde kalıyordu. Artık oturumu bitiriyor: değişiklik yoksa Vazgeç gibi, varsa "kaydedilsin mi?" (Evet/Hayır/İptal).
  - `TRadFormCustomizer.PermissionMode` (`rpRulesAndAllowed` varsayılan, `rpAllowedOnly`): yalnız `Allowed`'da seçilenler görünür, açan kurallar (uygulama geneli dahil) yok sayılır, kapatanlar geçerli. Editörde "Yalnız bileşene özel izinler" kutusu, önizleme ona göre.
  - Inspector'da Türkçe karşılığı olmayan satırlar BÜYÜK HARF görünüyordu (`cxOI` `GetRowPropertyPath` yolu büyük harfe çeviriyor); artık satırın kendi adı kalıyor.
  - `CustomizeSessionTest` K1-K4 (X, seçimle form kapanışı) önce kırmızı/çökme, sonra yeşil; `Kontrol` her satırdan sonra `Flush` ediyor, yoksa sert çökme önceki satırları yutuyordu.
- Form düzenleme penceresi: başlık gibi her tuşta yazılan satırlarda her tuş metnin tamamını seçip bir sonraki tuşla siliyordu. Inspector her tuşta `OnPropertyChanged` veriyor (`cxOI` `EditChange`, `ipaAutoUpdate`), oturum da buna inspector'ı yenileyerek cevap veriyordu; yenileme açık editörü yeniden kuruyordu. Artık düzenleme sürerken inspector yenilenmiyor, geri al adımı tuş başına değil düzenleme bitince (`OnEdited`) alınıyor. Gerçek `WM_CHAR` gönderen test (`CustomizeSessionTest` T1-T5) önce kırmızı (`b`, `Etiketa`), sonra yeşil.
- `TRadFormCustomizer.Allowed` artık tek bileşen istisnası; izinler kural + `Allowed` − kapatan satırlar − `Name` olarak hesaplanır. `Name` artık `Loaded`'da `Allowed`'dan silinmiyor, hesapta çıkarılıyor; editör eski kayıtlı `Edit1.Name` satırını açılışta atar ve Tamam'la DFM'den temizler.

- Form durumu: kayıt yeri artık her `TRadPropertiesStore`'un kendi özelliği. `StorageType` (`stDefault` = `Kur`'daki depo, `stLocalAppData`, `stExeFolder`, `stCommonAppData` = %ProgramData%, `stDatabase` = `TRadFormState.SetDatabase(Conn)`), `StorageRoot` (taban altında göreli klasör, boşsa `state`; `..` ve mutlak yol reddedilir), `StorageName` (kayıt adı; boşsa sahip sınıf adı), `Encrypted`. Açılış yalnız varsayılanları verir: `Kur` (stDefault deposu, kullanıcı, anahtar) ve `SetDatabase`. Önceki commit'teki `AddStorage`/`Storage` kaldırıldı.
- **Davranış değişikliği:** `StorageName` artık sınıf adına eklenen bir ek değil, kaydın adının kendisi (`'second'` → `second.state`, önce `TFormTwo.second.state`). `Kur`'a verilen şifre artık yalnız anahtar: yalnız `Encrypted = True` olan store'lar şifreli yazar, diğerleri düz yazar ama eski şifreli kayıtları okur. `Kur` anahtar vermezse `Encrypted` store'lar kütüphaneye gömülü, exe adından türetilen bir anahtar kullanır: dosya metin editöründe okunmaz ama kütüphaneye ve exe adına sahip biri çözebilir (`rad.cipher`'ın "varsayılan anahtar yok" kuralına bilinçli istisna; exe adı ile türetme, farklı uygulamaların birbirinin kaydını açmasını önler). Gerçek koruma `Kur`'un anahtarıdır; anahtar sonradan verilirse gömülü anahtarla yazılmış kayıtlar okunmaz, bir sonraki kayıtta üzerine yazılır. Olmayan veritabanı ya da taban dışı kök: hiçbir şey okunmaz/yazılmaz, sebep `Errors`'a düşer; varsayılana sessizce düşülmez.
- `TRadStorageRoot`'a `srCommonAppData`; `TRadStateRepository.Create`'e `AEncrypt` (varsayılan True, eski davranış).

- **Paket ayrımı:** `RadKon` artık yalnız çalışma paketi (`{$RUNONLY}`; `designide` ve `dclcxLibraryRS37` kalktı); tasarım birimleri (`Rad.Register`, `Rad.Editor`, `Rad.Editor.FormState(.Model)`, `Rad.Editor.Tools`, `Rad.Editor.FluentOptions`) yeni `src/packages/RadKonD.dpk/.dproj/.res`'te (`{$DESIGNONLY}`, requires `RadKon`). Önceden örtük giren `rad.tms.formtabs` RadKon'a açıkça eklendi; yoksa tasarım paketine kayardı. **IDE'de:** eski RadKon kaldırılır, RadKonD kurulur. RadKon, RadKonD, RadScriptTms, RadScriptTmsDesign Win32 derlendi.
- `TRadPropertiesStore`: `Version` artık yalnız yerleşimi (`form`, `props`) kapılar; `custom` ve `ext` bölümleri kökteki `sections` haritasındaki kendi sürümleriyle kapılanır. Önceden sürüm artınca `TRadActionList` kısayolları da kayboluyordu. `TRadStoredValue.ValueType` değişince tasarım `Value`'su yeni türe çevrilir, uymazsa temizlenir.
- `TRadFormCustomizer.Customize` "Form düzenleme oturumu yüklü değil" hatası veriyordu: oturum birimini hiçbir birim `uses` etmediği için uygulamaya bağlanmıyor, kaydı hiç çalışmıyordu. `rad.scripting` artık `rad.formstate.customize.session`'ı `uses` eder ve `TRadFormCustomizeSession`'ı dışa verir; hata mesajı neyin eksik olduğunu söyler. Test: `src/test/scratch/rad_formcustom/CustomizeLinkTest.dpr` (yalnız giriş birimlerini kullanır; oturum kaydı kapatılınca kırmızı).
- `Name` artık izin listesine ya da store'a girmez: editör onu "geri yüklenemez" diye pasif gösterir, `TRadFormCustomizer` çalışma anında eski DFM'lerdeki `Name` girdisini atar. Son kullanıcı bileşeni yeniden adlandırınca kayıtlar ve formun kodu onu bulamıyordu.
- `RadKonD`: `Rad.Editor` paketten düşmüştü (IDE kaydederken `contains` ve `.dproj`'dan çıktı); bileşen/özellik editörleri ve RadMenü kayıt yordamıyla birlikte yüklenmiyordu. Geri eklendi; BPL'de `Rad.Editor.Register` dışa aktarımı doğrulandı. `RadKonD.dproj` dağıtım adları `RadKonD.bpl`. `src/packages/RadCore.groupproj` — dört paketin grup projesi. `RadScriptTms.dproj` ana kaynak (`RadKon.dpk` yazıyordu) ve `RadScriptTmsDesign.dproj` proje adı IDE'de düzeltildi.
- `RadKon`: `TRadPropertiesStore` `rad.formstate.component`'ten kaydedilir; paket `rad.cipher` (önceden örtük) ve dört `rad.formstate` birimini içerir.
- `TRadPropertiesStore.GetInteger/GetDouble/GetDate/GetBoolean`: kayıtlı ve varsayılan değer yokken çağıranın varsayılanı yerine `0` dönüyordu (mORMot `VariantToInteger`/`VariantToDateTime` `Null`'ı `0` sayıp başarı döndürüyor); artık `ADefault`. Metin olarak saklanan sayı da (`'5'`) okunur.
- **Public serbest fonksiyonlar `static` sınıf üyelerine taşındı.** Eski adlar bir minor sürüm boyunca `deprecated` sarmalayıcı olarak kalır, derleyici yeni adı gösterir: `rad.utils` → `TRadFluent` (`GenerateCode`, `GenerateUnit`, `ListRegions`, `PruneRegions`, `CountMembers`) ve `TRadDate` (`EQ`, `LT`, `LE`, `GT`, `GE`, `Fix`, `DayOfMonth`); `rad.cache` → `TSmartCache.New`/`Global`; `rad.eventbus` → `TChannelBus.New`/`Global`; `rad` → `TRadApp.Instance`/`Config`; `rad.cmd` → `TRadCmds.New`; `rad.permission` → `TRadPermissions.New`; `rad.thread` → `TRadCancellation.NewSource`; `rad.date` → `TDtCalendar.IsWorkDay`; `rad.searchexpr` → `TRadSearch`; `rad.sqlfilter` → `TRadSqlFilter.HasSetOperator`; `rad.db` → `TRadDbFilter.ToSql`; `Rad.Dev` → `TRadChain.Audit`; `rad.rtl` → `TRadGlobalKey.KeyOf`; `help.Dev` → `TDev`; `rad.script.dev`/`.uni` → `TRadScriptDev`/`TRadScriptUni.RegisterAll`. `rad.pas` içindeki tarih fonksiyonu kopyaları kaldırıldı, sarmalayıcılar `TRadDate`'e gider. Bu sürümde yeni olan `RadFluent*` adları sarmalayıcısız değişti: `TRadFluentDesign`, `TRadFluentOptionsForm.Ask`.
- `GenerateFluentUnit`: varsayılan seçenek artık `CFluentUnitDefaultOptions`; tip adları nitelenmiş üretilir, çünkü kısa ad `uses` sırasına göre başka tipe bağlanabiliyordu (`TBitmap`: `Vcl.Graphics` / `Winapi.Windows`). `fgoQualifiedTypeNames` artık sarmalanan sınıfın kendi adına da uygulanır. `GenerateFluentCode` çıktısı değişmedi.
- `GenerateFluentUnit` birleştirme: BOM'suz UTF-8 dosyada Türkçe metin kalıcı bozuluyordu, artık baytlar denetlenir. `uses` cümlesi yorumlara, `;` içeren yorumlara ve `UsesTls` gibi alanlara karşı konum korunarak okunur. Yalnız `implementation` tarafında bulunan unit, E2004 vermemesi için interface'e taşınır.
- `GenerateFluentUnit` kaynak tarama: ileri bildirim (`TX = class;`), metasınıf ve gövdesiz sınıf başlık sanılmıyor; iç içe tiplerin üyeleri sınıfa karışmıyor; `end {$IFDEF X} ... {$ENDIF};` sınıf sonu sayılıyor; bilinen sembollere bağlı etkin olmayan `{$IF}` dalları okunmuyor; kaynak `uses` listesinden yalnızca süreçte bağlı unit'ler alınıyor.
- `GenerateFluentUnit` üretim: erişimci gerçek bir metotla çakışınca metot adını korur, erişimci `Prop` soneki alır (`GetTextProp`); `AsInstance`/`New` ile çakışan metot `Method` soneki alır. Ayrılmış sözcükler `&` ile kaçırılır. Generic ve iç içe sınıflar geçerli ada iner (`IGen_System_Integer`). Parametreli overload'lar, parametresiz kardeşleri yüzünden artık düşürülmez.
- `GenerateFluentUnit`: iç içe tip kullanan sınıflarda (`TButton`, `TCustomButton.TButtonStyle`) dış sınıfı unit sanıp `uses`'a yazıyordu, üretilen birim F2613 ile derlenmiyordu. Metin taraması artık yalnız generic argümanlara bakıyor.
- `src/share/rad.reports.pas`: `AddToMenu` alt menüsü açılmıyor, SQL sürekli çalışıyor, ekran titriyordu. Açılır menüde öğenin `OnClick`'ine
  artık bağlanılmaz (liste `OnPopup`'ta yenilenir); `FillMenu` `Clear` yerine önce ekleyip sonra siler, öğe sayısı sıfıra düşmez. Testler:
  `rad.reports.db.Tests` `AddToMenu_SubmenuOpen_DoesNotRebuild`, `AddToMenu_MainMenu_RefreshesOnClick`.
- `src/share/rad.reports.pas`: raporlar veri satırı basmıyordu, tasarımcıda bant veri kümesi boş görünüyordu. Köprüler şablon yüklendikten
  sonra kuruluyordu ve FastReport adı yükleme anında çözüyor. Artık köprüler yüklemeden önce kurulur (`CreateBridges`). Rapor gerçekten
  satır dolaştığı için liste imleci korunur: denetimler kapatılır, hazırlık sonrası ve iş bitince seçili satıra dönülür. Testler:
  `rad.reports.db.Tests` `Export_RendersDataRows_EveryRun`, `Design_LoadedTemplate_BandKeepsDataSet`, `Export_KeepsCursorAndControls`.
- `src/share/rad.reports.pas`: **`IRadReport.Design` özelliği `DesignName` oldu** (getter `GetDesignName`). Aynı adlı `procedure Design`'ı
  gizliyordu; yönetim formunun Tasarla ve Yeni tasarım düğmeleri tasarımcıyı açmadan sessizce dönüyordu. Ayrıca `SaveFromDesigner`
  adlı yeni tasarımı `out` parametresi yüzünden boş anahtarla yazıyordu; düzeltildi. Testler: `rad.reports.db.Tests`
  `ManageForm_DesignButton_OpensDesigner`, `NewNamedDesign_SavedUnderItsKey` (ikisi de düzeltmeden önce kırmızı doğrulandı).
- `src/share/rad.reports.pas`: tasarımcıdan Kaydet, servis yeniden kurulduktan sonra (şirket değişimi) FastReport'un dosya
  diyaloğuna düşüyor ve tasarım veritabanına yazılmıyordu — `TfrxDesigner.Destroy` global `frxDesignerComp`'u koşulsuz `nil`
  yapıyor. Artık her tasarım açılışında ve servis kapanışında global yaşayan servisin bileşenine bağlanır; yeni tasarım boş bir
  sayfayla açılır. Test: `rad.reports.db.Tests` `TwoServices_DesignerHookSurvivesRelease` (düzeltme kapalıyken kırmızı doğrulandı).
- **`rad.dev`: `TRadValueList.Wrap` + `TRadCheckComboBoxProperties.AValueWrap`** (published,
  varsayılan `False`): açıkken `EditValue` baş/son ayraçlı yazılır (`|a|b|`), okuma zaten boş
  parçaları attığı için simetrik. `rad.customfield`'ın çoklu seçim biçimi için. `DoAssign` artık
  `AValueDelimiter`/`AValueWrap`'ı da kopyalıyor (önceden yalnız `RadSetting`+`Items` kopyalanıyor,
  ayraç kaynakta kalıyordu). `CheckComboTest` 43/43 Win32 yeniden koşturuldu.
- `.agents/rules/delphi-conventions.md` — yeni bölüm: `Format` içinde `%0:s` gibi indeksli bir
  belirteçten sonraki indekssiz `%s`'ler sırayı o indeksten devam ettirir (ölçüldü: FK referansı
  yanlış argümanı aldı, üç sunucuda DDL patladı).
- `.agents/skills/unidac-data-access/SKILL.md` — yeni bölüm: Firebird'de bağlantı transaction'ı
  + `AutoCommit` DDL'i anında commit eder; geri alınabilir DDL için ayrı `TUniTransaction` ve sorgu
  düzeyinde `AutoCommit=False` (ölçüldü, `FbDdlProbe`). Her SELECT varsayılan transaction'ı açık
  bırakır, `InTransaction` Firebird'de yanıltıcı.
- `.agents/skills/devexpress-components/SKILL.md` — `TdxLayoutControl` bölümüne üç ölçülmüş not:
  `Parent := Layout` atanan kontrole layout kendiliğinden item açar (`CreateItemForControl` ikinciyi
  reddeder); akış kaydı kontrolün `Name`'ini önek yapar; `SaveToStream` item `Visible`'ını saklamaz.
- **`rad.sqlfilter`: varsayılan harf modu `rcDatabase` (düz işleç).** Önceden `rcInsensitive`'ti:
  metin değerli her `Equal/NotEqual` `lower(alan) = lower(:p)` olarak yazılıyor, `uuid` ve kod
  alanlarında indeksi devre dışı bırakıyordu (`lower(k.id) = lower('{…}')`). Artık `lower/UPPER/ILIKE`
  yalnız `CaseSensitive(False)`, `CaseMode(rcInsensitive)` ya da çağrı başına `rcInsensitive` ile
  yazılır. `CaseMode(rcDefault)` de `rcDatabase`'e döner. `SqlFilterTest.dpr`'de 13 test açık
  `CaseSensitive(False)` ile korundu, üç yeni varsayılan test eklendi (138/138 Win32+Win64);
  `SqlFilterLiveTest.dpr` filtreyi açık duyarsız kurar (canlı sunucularda çalıştırılmadı, derlendi).

### Added

- `src/core/rad.customfield.pas` — **özel alan çekirdeği** (RTL + `rad.sqlfilter`): bir tabloya
  çalışma zamanında alan ekleme modeli. `TRadCustomFieldDef`/`TRadCustomFieldGroupDef` (kategori =
  sekme), 11 tip (`metin, not, tamsayi, ondalik, para, tarih, saat, tarihsaat, evethayir, tekli,
  coklu`), kolon adı üretimi `ozel_N` (tablo başına sayaç, hiç yeniden kullanılmaz, kullanıcı yalnız
  başlığı değiştirir), `TRadCustomFieldDdl` (dört lehçede `ADD COLUMN`/uzunluk genişletme/katalog
  sorguları/üç tanım tablosunun DDL'i — `ozel_alan_grup`, `ozel_alan`, `ozel_alan_duzen`),
  `TRadMultiChoice` (`|k1|k2|` biçimi: `Contains(alan, '|k1|')` kısmi eşleşmez), `IRadCustomFieldStore`
  arayüzü. Değerler **gerçek kolon**: grid/rapor/`rad.sqlfilter`/`TcxDB*` ek kodsuz çalışır.
  Silme = `aktif_mi=false`; tip ve kolon adı kaydedildikten sonra değişmez; uzunluk yalnız genişler.
  `CustomFieldTest` 91/91 Win32+Win64. Spec: `docs/specs/rad.customfield.md`.
- `src/core/Help.uni.pas` — `TRadUniCustomFieldStore` (UniDAC uygulaması; `AddField` = DDL + insert
  tek transaction, Firebird'de ayrı `TUniTransaction`), `TUniConnection._CustomFields`,
  `_CustomFieldColumns(tablo, alias)` (`', c.ozel_1, c.ozel_2'`), `TCustomDADataSet
  ._ApplyCustomFieldMacro('ozel', tablo, alias)` (açık kolon listeli sorgu için `&ozel` makrosu) ve
  `_EnsureCustomFields` (persistent `TField`'lı kapalı dataset'e eksik `ozel_*` alanlarını yaratır).
  `CustomFieldLiveTest`: PostgreSQL 18 / SQL Server / Firebird 5 146/146 Win32, PG+MS 98/98 Win64;
  DDL geri alma üçünde de ölçüldü.
- `src/component/rad.dev.customfields.pas` + `.dfm` — **`TRadCustomFieldsFrame`**: tanımları okur,
  her alan için DB-bağlı DevExpress editörü (`TcxDBTextEdit/Memo/SpinEdit/CalcEdit/CurrencyEdit/
  DateEdit/TimeEdit/CheckBox/ImageComboBox`, çoklu seçim için `TRadDBCheckComboBox` + `AValueWrap`)
  yaratıp `TdxLayoutControl`'de kategori sekmelerine yerleştirir; kullanıcı başına düzen
  (`Customizing`, `SaveLayout/ResetLayout`; görünürlük çerçevenin kendi başlığında taşınır çünkü
  DevExpress akışı saklamaz; sonradan eklenen alan kendi grubunun sonuna gelir), `BeforePost`
  zorunlu alan kontrolü ve `OnNewRecord` varsayılanları (mevcut işleyiciler zincirlenir, ayrılırken
  geri konur), `CanDesign` ile "Ayar" düğmesi → **`TRadCustomFieldDesigner`** (Wolvox düzeni: sol
  kategori, sağ alan; kodla kurulur, DFM yok). `CustomFieldsFrameTest` 58/58 Win32+Win64 (PG).
  Çerçeve tasarım zamanında forma bırakılıp DFM'den akıtılınca (`inline`) `CreateLayout` AV
  veriyordu: DevExpress, sahip zincirinde `csLoading` varken (`IsGlobalLoading`) layout'un kök
  grubunu DFM'den bekleyip yaratmıyor, `Name` ataması nil kökle `CanSetItemName`'de patlıyor
  (ERPPlus `kasa.k.pas`'ta görüldü, `HostDfmProbe` ile iki biçimde yeniden üretildi). Çubuk ve
  layout artık `EnsureUi` ile sahip zinciri yüklemeyi bitirince kurulur (`Loaded`/`CreateWnd`/
  `Rebuild`); `Rebuild` yükleme bitmeden çağrılırsa açık `ERadCustomField`. Probe 2/2.
  **Sonra (aynı gün) statik parça DFM'ye taşındı:** `rad.dev.customfields.dfm` artık
  `lcRadCustomFields` (`TdxLayoutControl`, kök grup `ldTabbed`), `pnlBar` ve dört `TcxButton`'ı
  taşıyor; `EnsureUi`/`Loaded`/`CreateWnd` sarmalaması silindi (kök grup DFM'den geldiği için
  `IsGlobalLoading` tuzağı kalmadı). `Rebuild` layout'u yıkmak yerine `ClearItems` ile editör/item/
  grupları söküyor. Sekme, item ve editörler tanımdan geldiği için hep kodla.
- `src/component/rad.dev.customfielddesigner.pas` + `.dfm` — **`TRadCustomFieldDesigner`** kendi
  birimine taşındı ve tamamen DFM'ye alındı (bir birimde tek `{$R *.dfm}` formu olabilir):
  `lcMain` layout, sol `grpGroups` (liste, ad, sıra, aktif, iki düğme), sağ `grpFields` (liste,
  kolon adı, başlık, tip, uzunluk, ondalık, varsayılan, seçenekler, sıra, üç bayrak, iki düğme),
  altta Tamam. Test erişimi için `EdCaption`/`SaveField` gibi public üyeler korundu;
  `CustomFieldsFrameTest` değişmeden 58/58, `HostDfmProbe` 2/2, paket derlendi.
- `TRadCustomFieldsFrame` **filtre kipi** (`Mode = cfmFilter`, TODO RAD-13'ün ilk yarısı): editörler
  bağsız (`TcxTextEdit/SpinEdit/CalcEdit/CurrencyEdit/DateEdit/TimeEdit/CheckBox/ImageComboBox`,
  çoklu için `TRadCheckComboBox`), `DataSource`/zorunlu/varsayılan kancaları devre dışı, varsayılan
  olarak yalnız `filtrele_mi` işaretli alanlar (`FilterFlaggedOnly`). `ApplyFilter(IRadSqlFilter,
  alias)`: metin/not → `Contains`; tamsayı/ondalık/para/tarih/tarih-saat/saat → iki editör ("…den /
  …e", `ed_ozel_N` + `ed_ozel_N_2`) → `Between` (tek taraf boş olabilir; tarihte `WholeDay`);
  evet/hayır → üç durumlu kutu, gri = koşul yok; tekli → `Equal` ("(tümü)" seçeneği = koşul yok);
  çoklu → seçili kodların `BeginOr…EndOr` içinde `Contains('|kod|')`'u. `ClearFilter`,
  `HasFilterValues`, `EditorToOf`. Düzen kaydı filtre kipinde `tablo:f` anahtarıyla ayrı. Sayı
  editörleri yaratılırken `Clear` ile boşaltılır ('0' doğuyordu; boş = koşul yok). Kodla yaratılan
  çerçevenin DFM'den gelen adı siliniyor: aynı forma düzenleme + filtre çerçevesi konunca
  `EComponentError` veriyordu. `CustomFieldsFrameTest` +30 (PG canlı): 88/88 Win32+Win64.
- `TRadCustomFieldsFrame.DefaultStore` (class var): `Store` atanmamış her çerçeve bunu kullanır;
  uygulama açılışında bir kez atanır, şirket bağlantısı değişince yenilenir, bağlantı kapanmadan nil
  yapılır (depo bağlantıyı tutar). Diyalogda yeni alanın "Filtrele" varsayılanı artık işaretli:
  işaretsiz varsayılan + `FilterFlaggedOnly` birleşince filtre kipi boş kalıyordu (ERPPlus
  `kasa.liste`'de görüldü). `CustomFieldsFrameTest` 91/91 Win32+Win64.
- `src/packages/RadKon.dpk`/`.dproj` — `rad.sqlfilter` (artık açık), `rad.customfield`,
  `rad.dev.customfields` eklendi. MSBuild Win32 Debug geçici klasöre derlendi/linklendi; kurulu
  `RadKon.bpl` IDE açık olduğu için yazılamadı (F2039) — IDE'den yeniden derlenmeli.
- `docs/specs/rad.customfield.md` — spec (EARS ölçütleri + ölçümler).
- `src/core/rad.script.pas` — **script sistemi 2. aşama (RAD-15):** paket/script/parametre/DB adımı/kaynak
  modeli ve doğrulaması, `IRadScriptStore`, `TRadScriptDdl` (5 tablo, 4 lehçe), `TRadScriptPackageFile`
  (`.radpaket` JSON, kaynaklar base64, eksik anahtar varsayılan alır). Cron yazılmadı: `zaman` hedefi
  `rad.date.TDtSchedule` maskesi. `Help.uni.pas`: ortak `TRadUniStoreBase` (Q/Exec/CountOf/TableExists/
  InTransaction/MemoText) çıkarıldı, `TRadUniCustomFieldStore` ona bağlandı, yeni `TRadUniScriptStore`
  (SavePackage tek transaction + alt kayıt senkronu, ImportPackage parametre koruması, ScriptsFor harf
  duyarsız, ApplyPendingDbSteps kaldığı yerden), `TUniConnection._Scripts`. Firebird: blob metin
  parametresi `ftWideMemo`, okuma `MemoText` (UTF-8 bayt yolu yalnız Firebird; PG'de `AsBytes`
  `EEncodingError` verir) — aynı düzeltme özel alan `secenekler` okumasına da uygulandı. Testler
  `src/test/scratch/rad_script/`: `ScriptModelTest` 37/37 Win32+Win64, `ScriptLiveTest` PG/MSSQL/FB
  72/72 Win32, PG+MSSQL 48/48 Win64; `CustomFieldLiveTest` 146/146 regresyon temiz. Paket `RadKon`'a eklendi.
- `.agents/rules/component-patterns.md` — kullanıcı kuralı: görsel tasarım DFM'de, kod yalnız veri güdümlü parçaları kurar.
- `src/vendor/tms/rad.script.engine.pas`, `rad.script.hooks.pas`, `rad.script.jobs.pas` + `src/packages/RadScriptTms.dpk/.dproj/.res`
  — **script sistemi 3. aşama (RAD-15):** `TRadScriptEngine` (TMS Scripter sarmalayıcısı: çoklu script + `uses`,
  script kodlu alt program çağrısı, nesne argümanları `NativeInt`, `OnCompileError` satır/sütun, `OnExecHook`
  zaman aşımı, global derleme kilidi), `TRadNotifyHook` (RTTI olay sarmalayıcı, `Before` `False` iptal,
  `TRadHookChain` ile paketler arası ortak iptal), `TRadScriptBinder.Attach` (sınıf zinciri ata önce,
  kütüphaneler, `<Bileşen>_Before/_After`, `<Bileşen>_<Olay>_Before`, `Form_AfterCreate`, var parametreli
  olay reddi, derleme hatası formu açmayı engellemez), `TRadScriptJobs` (eventbus `olay` + worker `zaman`,
  tetikleme başına motor, yeniden giriş yok). `rad.script`: `ERadScriptCompile/Runtime/Timeout`,
  `IRadScriptStore.LibrariesOf`. Öğrenilen: formun kendi sınıfı TMS'ye tanıtılmaz (kalıtım kopuyor).
  Testler `src/test/scratch/rad_script_hooks/` (`HooksTest` 34/34 Win32+Win64, `Probe`/`Probe2` sondaları);
  `ScriptLiveTest` 78/78 Win32 (S23 `LibrariesOf`).
- `src/vendor/tms/rad.script.facade.pas`, `rad.script.commands.pas`, `rad.script.typedhooks.pas`, `rad.script.dev.pas`,
  `rad.script.uni.pas` — **script sistemi 4. aşama (RAD-15):** `TRadScriptContext` + facade nesneleri (`Db.Sorgu(...)
  .Param(...).Deger/Ac/Calistir`, `BaslaIslem/Onayla/GeriAl` kendi bayrağıyla, `Msg` + `HataMetni`, `Kullanici`,
  `Sirket`, `Param`, `Log`, `Mail`), `komut` türü (`TRadScriptCommands.Attach`), var parametreli olay kancaları
  (`TCloseQueryEvent`, `TcxEditValidateEvent`; DevExpress `Properties` olayları çözülür), UniDAC/DevExpress sınıf
  listeleri (`TUniConnection` parola/bağlantı üyeleri gizli). Motor: `AddOwned`, `PackageIds`, `LastErrorText`,
  `RegisterClassHidden`, `ExportReference`, TMS standart kütüphaneleri; **Create/Free/Destroy her sınıftan silindi**.
  Kanca: `TRadHookBase` tabanı + `RegisterHookClass`, `LoadInto` ortak çekirdek. `rad.script`/`Help.uni`:
  `IRadScriptStore.ParamsOf`. Paket `RadScriptTms` 8 birim. Testler `src/test/scratch/rad_script_facade/`
  (`FacadeTest` 24/24 Win32+Win64 PG canlı, `FacadeVclTest` 7/7 Win32); HooksTest 34/34, ScriptLiveTest 78/78.
- `.agents/skills/rad-script/SKILL.md` — script yazma skill'i (kanca adları, facade, yapılmazlar, 5 örnek, host sözleşmesi).
- `docs/script-api.md` — `TRadScriptEngine.ExportReference` ile üretilen API referansı (FacadeTest her koşuda yeniler).
- `src/vendor/tms/rad.scripting.pas` (RadScriptTmsDesign) ve `src/vendor/tms/rad.scripting.kp.pas` (RadScriptTms) — script
  sisteminin **tek giriş birimleri** (yeni workspace kuralı `share/rules/single-entry-facade.md`, Dext.UI deseni): alt
  `rad.script.*` türleri takma adla dışa verilir (enum değerleri `const` ile), `TRadScripting.Kur(TRadScriptingSetup)` store +
  tanım tabloları + bağlam + facade + UniDAC/DevExpress sınıf kayıtlarını tek çağrıda yapar; `Bagla(Form)` (TBaseForm.DoCreate),
  `KomutlariBagla`, `PaketYoneticisi`, `Tasarla`, `Kapat`. KP: `TRadScriptingKp.Kur(setup, Bus, Workers)` görevleri başlatır,
  `Yenile`, `Kapat`. Host artık dokuz birim yerine bir birim ekler. Test `src/test/scratch/rad_script_ide/ScriptingTest.dpr`
  (PG canlı, 7/7). `.specify/spec-template.md`'ye zorunlu "Entry Unit and Setup Call" bölümü eklendi.
- `src/vendor/tms/rad.script.ide.pas`, `rad.script.packages.pas/.dfm`, `rad.script.newscript.pas/.dfm` — **script sistemi
  6. aşama (RAD-15, son): IDE ve paket yöneticisi.** `TRadScriptIde.Open` TMS `TIDEDialog`'u paketin üstünde açar (script =
  sanal dosya: `OnCheckValidFile/OnLoadFile/OnSaveFile/...` DB'ye, diske dosya yok; `pencere` DFM'si `DesignFormResource` +
  `SaveEvents`), IDE scripter'ı `TRadScriptEngine.CreateFor` ile sarılır (`AdoptScript`; aynı sınıflar/form zinciri/facade/
  palet), `Deneme` menüsü (`Calistir(Olay)` deneme olayıyla; form/komut yalnız derlenir). `TRadScriptPackagesForm`
  (cxGrid, DFM): paket/script/parametre/DB adımı/kaynak, `.radpaket` içe/dışa aktarma, IDE'de aç, Tasarla, satır içi düzenleme;
  `TRadScriptNewScriptForm` türe göre iskelet. `TRadScriptEvent.Fill`, `TRadScriptDesigner.RegisterPaletteInto`.
  `RadScriptTmsDesign` 6 birim, requires `TMSScripter_Memo`. Test `src/test/scratch/rad_script_ide/` IdeTest 18/18;
  regresyonlar yeşil. Form kalıbı (`RegisterFormClass`) uygulanmadı (spec'te gerekçe).
- `docs/specs/rad.script.ide.md` — 6. aşama spec'i (onaylandı ve uygulandı; sapma/ölçüm bölümü eklendi): paket yöneticisi formu (DevExpress, DFM),
  TMS `TIDEDialog` gömülü IDE (paket = proje, script = sanal dosya; `OnLoadFile/OnSaveFile` ile DB), `TRadScriptEngine.CreateFor`
  ile IDE scripter'ına aynı sınıf/facade dünyası, `olay/zaman/kutuphane/pencere` için çalıştırma + hata ayıklama, deneme olayı,
  form script'leri için form kalıbı denemesi.
- `src/core/rad.script.override.pas`, `src/vendor/tms/rad.script.design.pas`, `rad.script.design.bar.pas/.dfm`,
  `rad.script.design.tools.pas/.dfm`, `src/packages/RadScriptTmsDesign.dpk/.dproj/.res` — **script sistemi 5. aşama
  (RAD-15): tasarımcı.** `TRadPropSnapshot` (adlı bileşenlerin yayımlanmış özellikleri, fark, `duzen.json`, uygulama;
  VCL'siz), `TRadScriptDesigner.Start/StartWindow` (TMS `TIDEFormDesigner` + `TIDEInspector` + palet; mevcut formda
  seçim var, taşıma/silme yok; Kaydet = fark + `TdxLayoutControl` akışı → paket; Vazgeç; pencere kipinde DFM → `<kod>.dfm`,
  bilinmeyen olay rutini uyarısı, derleme denemesi). Model: `tur = pencere` (`skWindow`, `{$FORM}` + DFM kaynağı zorunlu),
  `TRadScriptResource.PackageId`, `IRadScriptStore.ResourcesNamed`, `LibrariesOf` pencere dahil. Motor: `TRadScriptForm`,
  `ScriptFormClass`/`LoadFormEvents`, `SetFormResource`, form ata zinciri kayıtlı + `RelinkAncestors`, VCL metotları
  (`Show/Hide/Close/ShowModal/Release/SetFocus/BringToFront/Refresh`) elle tanımlı, `TComponent` yıkım üyeleri gizli.
  Binder: `Attach` önce düzen/yerleşim uygular (script yokken de), `RegisterLayoutClass` (`rad.script.dev` TdxLayoutControl
  kaydeder). `RadScriptTms` requires `TMSScripter_VCL`. Testler `src/test/scratch/rad_script_design/` (OverrideTest 21/21
  Win32+Win64, DesignVclTest 35/35 Win32); ScriptModelTest 43, ScriptLiveTest 87 (PG/MS/FB), HooksTest 34, FacadeTest 24,
  FacadeVclTest 7 yeşil. `docs/script-api.md` yeniden üretildi (TComponent…TRadScriptForm zinciri eklendi).
- `docs/specs/rad.script.designer.md` — 5. aşama spec'i (onaylandı ve uygulandı; sapma/ölçüm bölümü eklendi): mevcut formu özelleştirme
  (`<Sınıf>.duzen.json` özellik farkı + `.layout` kaynağı, `Attach`'te uygulanır), `pencere` türü (script'in
  kendi DFM'li formu, TMS `$FORM` + `DesignFormResource`), TMS tasarımcı/inspector/palet ile DFM'de yazılmış
  tasarım pencereleri, ayrı `RadScriptTmsDesign` paketi, `IRadScriptStore.ResourcesNamed`.
- `docs/specs/rad.script.facade.md` — 4. aşama spec'i: `TRadScriptContext`, facade nesneleri (`Db.Sorgu(...).Param(...).Deger`,
  `Msg`, `Kullanici`, `Sirket`, `Param`, `Log`, `Mail`), `komut` türü (`TRadScriptCommands.Attach`), `TCloseQueryEvent`/
  `TcxEditValidateEvent` adaptörleri, UniDAC/DevExpress sınıf listeleri (parola üyeleri gizli), üretilen API referansı ve
  `rad-script` skill'i; 12 EARS ölçütü; kod yazılmadı.
- `docs/specs/rad.script.hooks.md` — 3. aşama spec'i: `TRadScriptEngine` (TMS sarmalayıcısı, sınıf kaydı, zaman aşımı),
  `TRadNotifyHook`/`TRadScriptBinder.Attach` (kanca adı kuralları, zincir, hata akışı), `TRadScriptJobs` (KP olay/zaman),
  15 EARS ölçütü; kod yazılmadı.
- `docs/specs/rad.script.md` — script sisteminin 2. aşama spec'i (paket/script tabloları, `IRadScriptStore`,
  `.radpaket` dışa/içe aktarma, cron, EARS ölçütleri); onaylı kullanım kararları: İngilizce `_Before/_After`
  kancaları, `_After` hatası geri alınmaz. Kod yazılmadı.
- `docs/specs/rad.script-spike.md` + `src/test/scratch/rad_script_spike/` (`SpikeCore`, `SpikeVcl`,
  `spikeform.dfm`) — **script/eklenti sistemi 1. aşama: motor sondası.** Karar TMS Scripter 8.1
  (Delphi 13 Win32+Win64). Ölçüldü: 501 satır 9 ms derleme, 10.000 alt program çağrısı 101 ms,
  `DefineClassByRTTI` ile DevExpress/`TRadQuery` sınıfları (170 metot/135 özellik) 2 ms'de; overload'da
  son bildirilen kazanıyor, varsayılan parametre zorunlu oluyor; `EventBroker` önce/sonra çalışıyor ama
  temiz iptal yok → kendi RTTI sarmalayıcımız (`TRadNotifyHook`, 25 µs/çağrı) iptal edebiliyor;
  DevExpress var-parametreli olay için elle adaptör çalıştı; DFM'den script formu kuruldu;
  `Halt` komut ortasında AV veriyor, başka thread'den `Halt` güvenilmez → zaman aşımı `OnExecHook`
  + istisna; thread başına ayrı scripter 4/4. Wolvox kaynak incelemesi (PascalScript 1.31, RTTI
  `SetMethodProp` kancası, tek `SCRIPT` blob tablosu, `USER_DB_SQL` migrasyonu) karşılaştırma
  ölçüsü olarak rapora işlendi. Kalıcı birim yazılmadı.
- `src/test/scratch/rad_customfield/` (`CustomFieldTest`, `CustomFieldLiveTest`, `FbDdlProbe`) ve
  `src/test/scratch/rad_customfields_frame/` (`CustomFieldsFrameTest`).
- `src/core/rad.sqlfilter.pas` — **`IRadSqlFilter` / `TRadSqlFilter`**: akıcı WHERE + ORDER BY
  üretici. Değerler hiç SQL metnine yazılmaz, hepsi `:p1..` parametresi (ortak sayaç,
  `ParamPrefix`). `Equal/NotEqual/Greater/GreaterEqual/Less/LessEqual`,
  `Like/NotLike(alan, desen, AEscape, ACase)`, `Contains/NotContains/StartsWith/EndsWith`
  (düz metin), `InList/NotInList`, `Between/NotBetween` (tek taraf `>=`/`<=`),
  `IsNull/IsNotNull`, `Raw('… = ?', [..])`, `BeginOr..EndOr` (tek seviye),
  `AddOrderBy(alan, desc)`, `GetWhere/GetConditions/GetOrderBy/GetSql`, `GetDebugSql`
  (değerler gömülü, yalnız log), `Clear`. `WholeDay` (varsayılan açık): saatsiz tarih
  tüm gün sayılır, yarı açık aralıkla (`Equal` → `>= gün AND < gün+1`, `Greater` →
  `>= gün+1`, `LessEqual` → `< gün+1`); `timestamp`/`datetime2` sütunlarında canlı doğrulandı.
  `rfmSkipEmpty` (varsayılan): boş değer/boş liste/yalnız-joker desen koşul üretmez;
  `rfmStrict`: boş değer hata, boş `IN` `1=0`. `Wildcards('*','?')` ile kullanıcı jokeri,
  `ESCAPE '!'` ile `%`/`_` düz karakter, çift joker = düz joker. Harf duyarlılığı filtre
  geneli + çağrı başına (`rcDefault/rcDatabase/rcSensitive/rcInsensitive`): PostgreSQL
  `ILIKE`/`lower()`, MSSQL/MySQL/Firebird `UPPER()`; `rcSensitive` MSSQL/MySQL'de düz
  işleç (collation'a kalır, ölçüldü: `Turkish_CI_AS` duyarsız kalıyor). Lehçeler
  `sdPostgreSQL/sdMSSQL/sdMySQL/sdFirebird`; MSSQL'de `[` de kaçırılır. Beş açık kaynak
  Delphi ORM/builder'ın (dext, Trysil, mORMot2, CQLBr, DMVC) ortak boşlukları — `IN ()`,
  kaçışsız `LIKE`, "boşsa atla" yokluğu — kapatıldı. Spec: `docs/specs/rad.sqlfilter.md`.
- `src/core/Help.uni.pas` — `TUniConnection._SqlDialect` (ProviderName → lehçe),
  `_NewFilter(mode)`, `TCustomDADataSet._ApplyFilter(filtre)` (parametreleri yazar).
- `docs/specs/rad.sqlfilter.md` — kitin ilk doldurulmuş `.specify` spec'i (EARS ölçütleri,
  lehçe tablosu, ölçümler).
- `src/test/scratch/rad_sqlfilter/` — `SqlFilterTest.dpr` (135 doğrulama, bağlantısız,
  Win32+Win64) ve `SqlFilterLiveTest.dpr` (PostgreSQL 18 `testdb` 42, SQL Server
  `rad_filter_test` 40, Win32+Win64; Firebird 5.0.4 `rad_filter_test.fdb` UTF8 42, yalnız
  Win32 — makinede 64-bit `fbclient.dll` yok). Ölçüm: PostgreSQL
  varsayılan collation'da ve Firebird UTF8'de `UPPER/lower('İ')` `'i'` ile eşleşmiyor
  (`Contains('ad','ismail')` 'İsmail'i bulmuyor); SQL Server `Turkish_CI_AS` buluyor. MySQL
  kurulu değil → lehçe belgeye göre, doğrulanmadı.

- `src/component/rad.dev.pas`, `src/packages/Rad.Register.pas` — **`TRadCheckListBox` /
  `TRadDBCheckListBox`**: `AValueItems` ('Ad=Değer'), `EditValue` `'A;AS'`, `AValues`,
  `AValuesIn(alan)`, `CheckWarning`, `RadSetting` (kontrolün kendi property'si; `TcxCheckListBox`
  bir editör değil kap, `Properties` yok). Değer dikişi `CheckCombo`'dan farklı: DX burada
  sanal metod değil olay çağırıyor (`cxCheckListBox.pas:1332-1361`); `AValueItems` doluyken iki
  olay bağlanır, boşalınca bırakılır, kullanıcının kendi olayı varsa dokunulmaz ve
  `CheckWarning` bildirir. 64+ item `cvfInteger` istisnasını tetiklemez. Testler:
  `RadCheckListTest` (29), `RadCheckListLiveTest` (12, PostgreSQL), mutasyon kontrollü.
  `Mark` ile programatik işaretleme DB kaydını düzenleme moduna ALMAZ (stok da almıyor,
  ölçüldü); gerçek fare tıklaması alır.
- `src/component/rad.dev.pas` — **`TRadValueList`**: `TRadCheckComboBoxProperties`'teki
  'Ad=Değer' ayrıştırma, `EditValue` ↔ değer dizisi, `AValuesIn` ve uyarı mantığı ortak bir
  çekirdeğe taşındı; check combo ve check list box ikisi de onu kullanır. `CheckComboTest`
  (35) hiçbir değişiklik olmadan geçti.
- `src/component/rad.dev.pas` — `TRadCheckComboBoxProperties` da `RadSetting` taşır ve gridin
  inplace editörü `TRadCheckComboBox` olur (`GetContainerClass`); `RadFamiliesTest`'e eklendi (55).
- `src/component/rad.dev.pas`, `src/packages/Rad.Register.pas` — **Dört yeni Rad ailesi,
  hepsi `RadSetting` taşır:** `TRadButtonEdit*`, `TRadImageComboBox*`,
  `TRadExtLookupComboBox*`, `TRadPopupEdit*` (her biri `Properties`, `Repository`,
  `Edit`, `DBEdit`). `GetContainerClass` Rad editörünü döndürür, yani gridin inplace
  editörü Rad sınıfı olur ve sütunun kendi `RadSetting`'i `InternalProperties`'e gelir.
  Editörler `RadKon` paletine, repository'ler DX repository listesine kayıtlı. Testler:
  `rad_dev_repolisteners/RadFamiliesTest` (44; ayrıca `RadSettingLiveTest` D01-D04,
  PostgreSQL), mutasyon kontrollü. Not: `Rad.Register.pas` IDE paketinde derlenmedi.
- `src/component/rad.dev.pas` — **`TcxRadSetting` / `TcxRadDataBinding`**: DevExpress'in
  `Automation`'ı gibi tüketiciye özel bir ayar kümesi (`TcxInterfacedPersistent`).
  `Key` (serbest metin), `Tag`, `Master` (editör/grid kolonu; tip ve dairesel
  denetimli), `Control1..4` (düşme korumalı hedefler), `DataBinding` (bağımsız
  `DataSource` + `DataField`, yalnız okuma) ve yalnız çalışma zamanı `Data`.
  `TRadLookupComboBoxProperties` ve `TRadComboBoxProperties` artık `RadSetting`
  taşır; eski `AComponent1..4`, `AMaster`, `ACascadeField`, `ACascadeTag` ona
  yönlenir ve `stored False`'tur (eski DFM'ler okunur, yeni konuma yazılır).
  Değişim olayı ve `Master` kayıt/bildirimi ertelendi: `TODO.md` RAD-05, RAD-06.
  Testler: `rad_dev_repolisteners/RadSettingTest` (39), `rad_dev_livedb/RadSettingLiveTest`
  (23, PostgreSQL), mutasyon kontrollü.
- `src/component/rad.dev.pas` — **`AEditOnPopup`** (`TRadComboBoxProperties`,
  `TRadLookupComboBoxProperties`, varsayılan `False`): DB'ye bağlı editörde açılır
  liste açılırken dataset'i düzenleme moduna alır. `DataSource.AutoEdit = False` iken
  seçim dataset düzenlenmediği için ilk harekette eski değere dönüyordu (ölçüldü,
  PostgreSQL: `ComboEditModeProbe`); `TDataSource.Edit` `AutoEdit`'i gözettiği için
  doğrudan `DataSet.Edit` çağrılır.
- `src/share/k.setting.pas` (`TfrmSetting`) parlatıldı (dosya eklenmedi): arama kutusunda ipucu ve temizle
  düğmesi, geniş satır başlığı, NavBar'da kategori sayaçları (aramada eşleşen sayı), değiştirilen ayar kalın
  (varsayılandakiler normal), açıklama şeridinde değerin kaynağı (`Varsayılan` / `Değiştirildi (varsayılan: …)`)
  ve "↺ Varsayılana dön" düğmesi (`ResetFocused`), `TRadSettingItem.IsDefault`/`SourceText`/`Source`. Arama
  temizlenince son kayıtlı kategoriye değil, kullanıcının seçtiği NavBar öğesine (yoksa hepsine) dönülür.
- `src/component/rad.tms.formtabs.pas` — `TRadFormTabs` (a `TAdvOfficeTabSet`
  descendant): any `TForm`, MDI or not, becomes a tab; windows stay independent,
  so it works across monitors. The tab's close button closes the form
  (`OnCloseQuery`, `OnClose`); the tab goes when the form hides or dies.
  `HideInactive` (off by default) hides inactive forms, `AutoAttach` attaches
  suitable forms when they activate or when a `TRadFormBase` shows
  (`ShowInTabs`), `OnAcceptForm` overrides the policy. Registered in
  `Rad.Register.pas`; still to do in the IDE: add the unit to `RadKon` and
  `TMSVCLUIPackPkg` to its requires. Replaces `src/core/rad.tms.pas` (untracked,
  untouched). Tests: `src/test/scratch/rad_formtabs` (55 assertions, Win32 and
  Win64), mutation-checked; `FormTabsDfmNormal`/`FormTabsDfmMdi` (.pas/.dfm) are
  the DFM-loaded forms for tests 51-55.
- `src/core/Help.vcl.pas` — `TFormFactory.AddListener`/`RemoveListener`
  (multicast; `RegisterEvent` unchanged) and `TRadFormBase.ShowInTabs`
  (default `True`). Tests: `rad_formfactory` 19-22.
- `src/component/Permission.Edit.pas` — **permission templates now cover the
  repetitive Ekle/Sil/Düzenle case end to end.** The template menu already
  existed; three things were missing. (1) A template applies to **every
  selected node** (`OptionsSelection.MultiSelect` is on in edit mode), falling
  back to the focused node when the selection is empty (Ctrl+click can
  deselect it). Codes that already exist are skipped and counted instead of one
  modal message per node; `ApplyTemplate` returns `TRadTemplateResult`
  (Targets/Added/Skipped/Failed) and the menu shows one summary. (2) **"Şablon
  Olarak Kaydet..."** turns the focused node's children into a template
  (nested children supported, a template with the same id is replaced after
  confirmation) via `SaveAsTemplate`. Children are stored by their own id, so
  the template picks up each target's prefix when applied. (3) A record with
  **no `sablon` key** is seeded with a `crud` template (`ekle`, `sil`, `edit`)
  when opened for editing; an existing empty `sablon` array is respected, so
  deleting every template does not bring it back. `_AddNode` lost its modal
  message and gained `out ACreated`. Red before, green after in
  `rad_permission` 38-57; the seed rule was mutation-checked.
- `src/core/help.Dev.pas` — `TSkinRenk` record and global `SkinRenk`: DevExpress skin
  colors (header, content, selection, search highlight) as plain `TColor`s for
  non-DevExpress components. `TSkinRenk.Init` registers once on
  `RootLookAndFeel` (`AddChangeListener`), so skin and palette changes refresh
  the colors and fire `TSkinRenk.OnChanged`. Missing skin colors fall back to
  system colors, never `nil`. Verified with a console program: WXICompact
  Darkness/Light, TheBezier and no-skin all refreshed.
  `SearchHighlightText` was added; `dm.dev` now assigns the focused-editor color
  (`DefaultEditStyle.StyleFocused`) from `SkinRenk` and refreshes it on skin change
  — the hard-coded yellow in `dm.dev.dfm` was removed.
- `TODO.md` — the repository's own list of pending work (`RAD-NN` numbered):
  Argon2id for `THash`, plaintext config password, undefined function results
  and implicit `UTF8String` casts found by the 2026-10-17 ERPPlus build.
- `src/component/Rad.Dev.pas` — **`TRadCheckComboBox` / `TRadDBCheckComboBox` /
  `TRadCheckComboBoxRepository`: a check combo whose items carry values, with
  no event code.** `AValueItems` takes one `Name=Value` line per item
  (`Alıcı=A`, `Satıcı=S`, `Alıcı ve Satıcı=AS`); the stock `Items` is built from
  it and is no longer streamed (`stored False`), so there is one source. The
  edit value is the checked values joined by `AValueDelimiter` (`A;AS`); the
  editor exposes `AValues: TArray<string>` to read and load the selection,
  `AHasValues`, and `AValuesIn('cari_tip')` → `cari_tip in ('A','AS')` with
  quotes doubled. Why it is built this way: `TcxCheckStatesValueFormat` is a
  subrange, so no new format can be added, and the stock `cvfCaptions` is a
  length-prefixed encoding (`cxCheckBox.pas:633`) unfit for SQL; the item class
  is fixed in the properties constructor (`cxCheckComboBox.pas:1168`), so
  values live beside the items rather than in them. The seam is the two
  virtual `Calculate*` methods (`:246-249`), not the published events — if the
  events are assigned they win, as in the stock class, and the audit says so.
  `EditValueFormat` defaults to `cvfStatesString` here, because `cvfInteger`
  raises at 64 items and treats an empty value as a number. Two more things
  measured: the display delimiter is the stock `Delimiter` (`;`, no space),
  and on the DB editor a value assigned in code did not reach the field
  (`CanPostEditorValue` needs the link in editing+modified state,
  `cxDBEdit.pas:1980`), so `AValues` on `TRadDBCheckComboBox` first calls
  `SetEditMode`. `RadChainAudit` reports duplicate values, a value containing
  the delimiter, the event override, and a bound DB field that is not text or
  too short for all values. Known limit: the grid's filter row creates its own
  stock `TcxCheckComboBox` (`:1725-1757`) and does not see the value mode.
- `src/packages/Rad.Register.pas` — registers the two editors and the
  repository item (design-time, not compiled here).
- `src/test/scratch/rad_dev_repolisteners/CheckComboTest.dpr` — 35 assertions:
  value round trip, case-insensitive parsing in item order, unknown values,
  70 items, fixed lists, stock behaviour with empty `AValueItems`, shared
  repository, DFM round trip (`Items` absent), DB field write, and every audit
  message.

- `src/component/rad.db.pas` — **`TRadFieldCascade`**, a non-visual component
  for the data module: when a field is *edited*, it clears the fields that
  depend on it. One line per chain in `AChains` (`'ulke;sehir;ilce'`): editing
  `ulke` clears `sehir` and `ilce`, editing `sehir` clears `ilce`. It listens to
  the dataset itself through a plain `TDataLink`, so it works the same for a
  form editor, a grid, or code. The VCL separates the two cases the rule
  needs: an edited field arrives as `RecordChanged(Field)`, while navigation
  and refreshes arrive as `RecordChanged(nil)` (`Data.DB.pas:10799-10800`,
  `:10839-10847`). A parameterless event such as `TcxDBDataBinding.OnDataChange`
  cannot tell them apart, which is why the component does not use it.
  Navigation, `Cancel`/`Post` refreshes and re-writing the same value clear
  nothing; clearing a master to Null clears its dependants; `ADataSource` is
  nil'ed when the data source is destroyed. It replaces the per-field
  `OnChange` handlers previously recommended for this job.
- `src/packages/Rad.Register.pas` — registers `TRadFieldCascade` on the RadKon
  palette. Not compiled here (design-time unit).
- `src/test/scratch/rad_dev_repolisteners/FieldCascadeTest.dpr` — 18
  assertions on a `TVirtualTable`, including a change made through a DevExpress
  grid's data controller and a DFM round trip of `AChains`.

- `src/component/Rad.Dev.pas` — **combo lists filled by one event, only when
  needed.** `TRadComboBoxProperties` gains `AEditorId` (a list id the component
  never interprets), `AMasterFields` (the record fields the list depends on,
  `'ulke;sehir'`) and `AOnFill`, plus public `ResetItems` and `FillItems`. When
  the dropdown opens, the component reads the `AMasterFields` values from the
  *asking editor's* record — the form editor's record, or the grid row — and
  calls `AOnFill` with them as same-named `TParams`, but only if they differ
  from the last fill; empty `AMasterFields` means a fixed list filled once. With
  the event on a repository item, one handler in the data module fills every
  list in the application, choosing the query by `AEditorId`. The component runs
  no SQL and holds no connection. Design decisions, made with the user: the SQL
  and a connection property were dropped in favour of the single event; an
  editor button is left to the stock `OnButtonClick` (which fires twice if
  written on both the editor and the repository, `cxEdit.pas:4897-4900`). The
  fill runs in a `DoInitPopup` override, not the published `OnInitPopup`,
  which fires twice with a repository item. A missing field raises `ERadDev`
  naming it; a failing handler leaves the list unfilled so the next opening
  retries. `CascadeWarning` and `RadChainAudit` report `AEditorId` /
  `AMasterFields` without `AOnFill`, and master fields missing from a
  consumer's dataset.
- `src/core/help.Dev.pas` — `_DataSet`, `_Field` and so `_DataSetOf` /
  `_FieldOf` now recognise **every** data-aware editor through its
  `TcxDBEditDataBinding` (the same test `GetcxDBEditDataLink` makes,
  `cxDBEdit.pas:1389`). Only `TcxDBButtonEdit` was recognised before, so a
  `TcxDBComboBox` on a form returned nil.
- `src/test/scratch/rad_dev_repolisteners/ComboFillTest.dpr` — headless, 24
  assertions: parameters from the record, no refill for unchanged values,
  refill on change and after `ResetItems`, a fixed list filled once, one event
  serving two items by `AEditorId`, two consumers of one item each getting
  their own record's list, `ERadDev` for a missing field, retry after a failing
  handler, DFM round trip of the new properties, and the audit messages.
- `src/test/scratch/rad_dev_livedb/ComboFillLiveTest.dpr` — against local
  PostgreSQL, 13 assertions: country → city → district by **name** with one
  handler, on a form and in a grid. It also settled the plan's open question:
  in a grid, a value set in one column of a row reaches the record field at
  once, so the next column's list in the same row already follows it.

- `src/test/scratch/rad_dev_repolisteners/DbNavTest.dpr` — `TRadDBLookupComboBox`
  bound to a record dataset: what record navigation does to a cascade, and what
  happens when `AOnLocate` or `ListSource` is assigned after binding. Headless,
  12 assertions, red-first for both fixes below.
- `src/test/scratch/rad_dev_livedb/DbLookupLiveTest.dpr` — the country → city
  setup recommended to users, against local PostgreSQL: limited server-side
  lists, a `secili_id` parameter keeping the shown key's row in a 15-row list,
  the old city cleared in the record field's `OnChange`, navigation leaving the
  record in browse mode. 11 assertions, Win32 and Win64. It also measured an
  ordering fact worth knowing: a DB editor bound **before** its `AOnLocate` is
  assigned resolves its first text with no handler and caches the empty result;
  in a DFM the events load first, so this bites only code that wires up at run
  time.

- `src/test/scratch/rad_dev_repolisteners/DxAuditTest.dpr` — red-first probe
  for the 2026-09-12 DevExpress audit: `Permission.Edit` lock balance, leak and
  error contract, `help.Dev._Host` outside a grid, `dm.dev` phone validation,
  and pattern-column masters in `Rad.Dev`. Runs headless, 21 assertions.

- `src/test/scratch/rad_dev_repolisteners/PullPopupTest.dpr` — the pull's real
  popup path, which needs a visible window because
  `TcxCustomDropDownEdit.DropDown` returns immediately on an invisible one
  (`cxDropDownEdit.pas:3253`). Nine assertions, green on Win32 and Win64. The
  one that matters is the **ordering proof**: the handler re-filters the list
  at the moment it is called, and after the popup opens that filter is still
  standing with two rows instead of six. Placing the pull before `inherited`
  was until now justified only by reading the vendor source; this measures it.
  Also covers `AFilterOnPopup := False` silencing the automatic path, and a
  grid column as master resolving to the focused row's value with `_Host`
  finding the column.
- `src/test/scratch/rad_dev_repolisteners/DestructorTest.dpr` — the RADDEV-001
  regression, measuring the call order deterministically rather than relying
  on a crash.

- `src/test/scratch/rad_dev_repolisteners/PullTest.dpr` —
  46 assertions covering the new pull direction (event fires exactly once with
  the right source/master/value, re-entrancy guard, `DoAssign` carries the pull
  payload, free-notification nils `AMaster`, `PullWarning` reports each silent
  trap). One assertion is red-first: with the old `DoCascade` gate restored it
  fails, proving the invalidation defect below was real. Green on Win32
  and Win64 (35/35).
- `src/test/scratch/rad_dev_repolisteners/build_and_run.bat` and
  `src/test/scratch/rad_dev_livedb/build_and_run.bat` — these two probe
  directories were the only ones in the kit with no build script, which is a
  large part of why their probes rotted unnoticed. Both take a platform
  argument (`Win32` default, `Win64`) and an optional probe name, and both
  honour `%EXTRAU%` for unit paths this repo does not ship.
- `src/packages/Rad.Editor.pas` — `TRadChainAuditEditor`, a design-time
  component editor registered for `TRadLookupComboBox` and
  `TRadDBLookupComboBox`: right-click → "Zinciri denetle...", which runs
  `RadChainAudit` over the form and shows the result. The runtime one-liner
  covers a developer reading logs; this puts the same answer under the hand of
  whoever is laying the form out, which is where the misconfiguration is
  actually created. It changes nothing, so it does not call
  `Designer.Modified`, and it takes its root from `Owner` rather than the
  `IDesigner` interface — plain VCL, no version surprises.
  **Not compiled here:** `DesignEditors.dcu` is not reachable from this
  toolchain, so this unit is verified by reading only; it builds with the
  package in the IDE.

- `src/component/Rad.Dev.pas` — `AMasterField` and `AAutoFilter`, the pull
  direction's two conveniences. `AMasterField` is the free payload `ACascadeField`
  is for push, and doubles as the parameter/field name the automatic mode uses.
  `AAutoFilter` (`afNone` default, `afParam`, `afFilter`) applies the filter in
  the component for the ordinary "field = master's value" case, so a dependent
  lookup needs no `AOnFilter` at all. Decisions worth knowing: the automatic
  filter runs **before** `AOnFilter`, which still fires and can refine it; an
  empty master **closes** the list dataset, because a city list has no meaning
  before a country is chosen, and closing says that without filter-expression
  tricks; `afFilter` formats integers bare and everything else quoted, so a
  decimal or date master needs `AOnFilter` rather than a silently broken
  expression built with a locale decimal separator. Misconfiguration raises
  `ERadDev` at first popup and is reported by `PullWarning` before that.

- `src/component/Rad.Dev.pas` — `RadChainAudit(ARoot: TComponent): string`
  walks a component tree and collects every `ChainWarning` and `PullWarning`
  it finds, reporting each shared `Properties` instance once. The unit had
  grown three diagnostic queries (`ChainWarning`, `PullWarning`, and the
  settings panel's own `Warnings`) with **no caller anywhere** — a mechanism
  built to surface silent misconfiguration that was itself silent. This stays
  a query rather than an automatic warning, for the reason `ChainWarning`
  already documents: a form mid-DFM-load looks misconfigured for a moment, so
  warning on its own would cry wolf. One `{$IFDEF DEBUG}` line in `FormCreate`
  is now enough to see everything.
- `src/component/Rad.Dev.pas` — `ERadDev`, the unit's first exception class.

### Changed

- `src/component/rad.dev.pas` — **`TRadCheckComboBox` / `TRadCheckListBox`: değer artık
  item'ın kendisinde.** `AValueItems` ('Ad=Değer' listesi, `Items`'ı yeniden kuran ve DFM'e
  yazmayan model) kaldırıldı; tasarımcıda yazılan başlıklar siliniyor, ekranda `t`/`f`
  görünüyordu (ERPPlus `dm.erp.dfm` `Stil_CheckCombo_AktifPasif`). Yeni: `TRadCheckComboBoxItem`
  (`TcxCheckComboBoxItem` + published `Value`) ve `TRadCheckComboBoxItems`; properties'teki
  published `Items` **tabanın `Items`'ını gölgeler** (RTTI ve DFM yalnız bizimkini görür,
  sonda ile doğrulandı) ve tabanın koleksiyonuna indeks bazlı tek yön aynalanır (taban
  private alanla sabit sınıfta kurduğu için, `cxCheckComboBox.pas:1168`). `Value` boşsa değer
  = `Description`; hiçbir item'da `Value` yoksa stok davranış. `Items.AddItem(ad, değer)`,
  `IndexOfValue`, `HasValues`. CheckListBox'ta aynı kalıp: `TRadCheckListBoxItem`
  (`Text`, `Value`, `Enabled`, `ImageIndex`, `Tag`; `State` stok item'da kalır, aynalama
  seçimi bozmaz). `TRadValueList` artık sahipten gelen `Count/Names/Values` callback'leriyle
  çalışır. Testler: `CheckComboTest` 43, `RadCheckListTest` 31, `RadFamiliesTest` 55
  (Win32+Win64), `RadCheckListLiveTest` 12. ERPPlus: `k.kullanicisirket.pas` iki çağrı
  `Items.AddItem`'a, `dm.erp.dfm` item'lara `Value` yazıldı. **Kırıcı:** eski `AValueItems`
  içeren DFM okunamaz (beta, kabul edildi); IDE'deki `RadKon.bpl` yeniden kurulmalı.
- `.agents/rules/delphi-conventions.md`, `.agents/rules/component-patterns.md` —
  two new rules: comments stay short and meaningful (history and measurements
  go to CHANGELOG, commit messages or tests); new components are registered in
  `Rad.Register.pas` and design-time code lives in `Rad.Editor.pas`.
- `src/test/scratch/rad_dev_repolisteners/build_and_run.bat`,
  `src/test/scratch/rad_dev_livedb/build_and_run.bat` — honour `%EXTRAI%` as an
  include path. This is what lets the probes build against the **real** JEDI
  JCL source (its `jcl.inc` is not searched on the unit path) instead of
  hand-written stubs; every probe in both directories now builds and passes
  that way on Win32 and Win64, with Dext at revision `c8c980d2`.

- `src/test/scratch/rad_dev_repolisteners/*.dpr`,
  `src/test/scratch/rad_dev_livedb/LiveLookupTest.dpr` — every probe now
  asserts and exits non-zero on failure instead of printing its expectations
  as prose (RADDEV-008). Writing the assertions immediately exposed **three
  dead measurements** that had been passing by printing: `LiveLookupTest` M1
  searched two characters and M5 searched one, both against the default
  `AMinSearchLength` of 3, so no query ever ran; and `RuntimeTest`'s
  zero-delay case has never produced a search, because that path needs a key
  delivered to a real windowed edit and the probe calls `DoEditKeyPress`
  directly. The first two are fixed; the third is now reported as `[ATLA]` —
  a third outcome, counted separately, never silent, never a false green.

- `src/test/scratch/rad_dev_livedb/LiveLookupTest.dpr` — M5b and M6-M9 measure
  the composition against local PostgreSQL: one query per dropdown opening
  with both parameters set, the master parameter surviving the search's own
  reopen, the search text cleared when the master changes, and a 40-row
  country returning the SQL's 15. M5b measures the hazard the header warns
  about — a handler that reassigns `SQL.Text` destroys the master parameter,
  because the collection is rebuilt from the new text.

- `src/component/Rad.Dev.pas` — `AMaster` now rejects anything that is not a
  `TcxCustomEdit` or a `TcxCustomGridTableItem`. The Object Inspector's
  component dropdown offers every component on the form, and `_ValueOf` reads
  only those two kinds — so picking, say, a button handed `AOnFilter` a `Null`
  master value on every call, producing an empty list with no exception and no
  warning. The symptom ("it behaves as if no country is selected") pointed
  nowhere near the cause. It now raises at assignment time, i.e. in the
  designer.

- `src/component/Rad.Dev.pas` — `DoFilter` counts the times it skips because
  the list dataset was busy, and `PullWarning` reports the count. Skipping is
  correct (it breaks recursion) but its consequence was invisible: the dropdown
  opened showing an unfiltered list and nothing said so.

- `src/component/Rad.Dev.pas` — file encoding repaired. It was UTF-8 except for
  three stray cp1254 bytes (`Oluştur`, in the header comment), which made it
  invalid UTF-8 as a whole: `file` reported "Non-ISO extended-ASCII" and any
  UTF-8 tool either failed on those lines or corrupted them. Converted, and a
  BOM added per this kit's `delphi-encoding` rule.

- `src/component/Rad.Dev.pas` — **the cascade's main direction is inverted.**
  A dependent lookup now declares its own master (`AMaster`) and filters its own
  list when its dropdown opens (`AOnFilter`), instead of the source pushing a
  filter into up to four target slots. The dependent knows what it depends on,
  the way a foreign key does; adding one no longer means editing the source, and
  the query runs only when someone actually opens the list — a four-deep chain
  used to fire three queries nobody was looking at.

  Push is kept, deliberately, but reduced to an **invalidation signal**: pure
  pull cannot fix a stale value, because if nobody ever opens the dependent's
  dropdown nothing pulls, and an inconsistent key reaches the database still
  displaying its old text. `AOnCascade` is not deprecated — it still has jobs
  pull cannot do (refreshing a target that has no popup at all).

  The pull fires from a `DoInitPopup` override on `TRadCustomLookupComboBox`,
  before `inherited`. Measured from the vendor source: `DoInitPopup` runs at
  `cxDropDownEdit.pas:3256`, its `OnInitPopup` calls at `:3150`, and
  `ILookupData.DropDown` only at `:3159` — so a filter applied there affects
  *this* opening, and it lands before `Properties.LockDataChanged`
  (`cxLookupEdit.pas:309`) would have suppressed it. The published
  `OnInitPopup` event was rejected for the seam: it belongs to the application,
  and `DoInitPopup` fires it **twice** when a repository item is present
  (`:3150` and `:3152`) — two filter queries per popup, silently.

- `src/component/Rad.Dev.pas` — `FilterNow` added next to `CascadeNow`. Not
  symmetry for its own sake: `TcxCustomDropDownEdit.DropDown` begins with
  `if not IsWindowVisible(Handle) then Exit` (`cxDropDownEdit.pas:3253`), so
  `DoInitPopup` never runs in an invisible window and the pull path would
  otherwise be unmeasurable without a visible form.

- `src/component/Rad.Dev.pas` — `ResetLocateCache` was only clearing the kit's
  own resolved-key cache. DevExpress keeps a second one, `FLookupList`
  (`cxDBLookupEdit.pas:71`), which `GetDisplayLookupText` both reads and writes
  in its `GridMode` branch — and which closing and reopening the list dataset
  does **not** clear; only `CheckLookupList` (`:419-425`) does. A target whose
  list had just been re-filtered therefore kept showing the old text. New
  `ResetDisplayCache` / `ResetCaches` clear both layers, and every place that
  invalidates a target now uses `ResetCaches`.

- `docs/olcum-listesi.md` — Ö-02 largely closed (all six cascade probes now
  compile on Win32 **and** Win64, four of them running green on both), and Ö-11 /
  Ö-12 added for the pull measurements that need a visible window and a live
  database. Also records that today's runs used **stub units** for `JclBase`,
  `JclSysInfo` and `Dext.Types.UUID`, none of which exist on this machine.

### Fixed

- `src/component/rad.dev.pas` — **Paylaşılan `RepositoryItem` varken tüketicinin kendi
  `Control1..4` zinciri yok sayılıyordu.** Kaskad `ActiveProperties` (item'in) yuvalarından
  okunuyordu; başlık yorumu "zincir yuvaları tüketicinin kendi Properties'inde" diyordu,
  kod diyordu ki item'in. Artık tüketicinin kendi `RadSetting.Controls` zinciri doluysa
  o kazanır, boşsa item'inki (eski davranış). `DoCascade`'e `AChain` parametresi eklendi.
  Testler: `RadSettingTest` R18/R19 (düzeltmeden önce kırmızıydı).
- `src/core/rad.config.pas` — **`TRadConfig` is now a `TSynAutoCreateFields`
  (no interface counting), and its open defects are fixed.** (1) The class
  used to be `TInterfacedObject`: `Ayar := TConfigGenel.Create` followed by a
  chained `SetV` freed the object through the temporary interface. (2) A file
  that fails to load no longer gets overwritten with defaults by `Destroy`: the
  save is disabled and `ERadConfig` is raised (empty files still open). (3)
  `Get` has no default arguments and gains `Integer`/`Boolean` overloads; the
  `TDateTime` one is now `GetDateTime` (a float literal was ambiguous between
  `Double` and `TDateTime`, E2251) — **breaking** for `Get(key, <TDateTime>)`
  callers (none in this repo). (4) `SaveIfNeeded` takes the write lock;
  `SetJson` returns `Self`; `TRadConfig.Config` is freed at
  finalization. `Destroy` no longer saves (`SaveIfNeeded` is explicit; ConfigTest 14, 20). `Json` is a snapshot, writes to it are lost (XMLDoc says so).
  `Root` is published, free keys live under `"Root"` in the file. Tests:
  `src/test/scratch/rad_config` (19 assertions, Win32 and Win64).
- `src/core/Help.vcl.pas` — **`TRadFormBase.ShowInTabs` was `False` for every
  form loaded from a DFM.** `TCustomForm.Create` does not call `CreateNew`, and
  the default was set there, so a form made by `Application.CreateForm` or
  `Create` never got it and `TRadFormTabs` skipped it (no tabs in ERPPlus). The
  stored field is now inverted (`FHideFromTabs`), so zero-init means `True` on
  both creation paths; the `CreateNew` override is gone. Tests:
  `rad_formtabs` 51-55.
- `src/component/Permission.Edit.pas` — **`TRadPermission.SaveToField` never
  committed to the database.** It put the dataset in edit mode and filled the
  field, then called `TcxDBDataBinding.UpdateDataSource`, which only runs
  `TDataLink.UpdateRecord` (`cxDB.pas`, `Data.DB.pas`) and does not `Post`, so
  the record stayed in `dsEdit` and the value was lost. It now posts when it
  opened the edit itself, cancels the edit if `Post` raises (no dangling
  `dsEdit`, the original exception propagates), and raises `ERadPermission`
  when the field cannot be edited. A dataset the caller already put in edit
  mode is still left for the caller to post. Red before, green after in
  `rad_permission` 07-09 and 13-15.
- `src/component/Permission.Edit.pas` — **Ctrl+Down inserted the new node
  above the focused one.** The `act_ins` shortcut called the navigator's
  `Insert`, which attaches before the focused node (`cxTL.pas`, `NBDI_INSERT`
  → `tlamInsert`). New `TcxTreeListHack.InsertAfter` adds it directly after the
  focused node at the same level (as the last child when there is no next
  sibling). The action is now captioned "Alta Ekle" in `Permission.Edit.dfm`.
  Red before, green after in `rad_permission` 29-37.
- `src/test/scratch/rad_permission/PermissionTest.dpr` — rewritten for the
  current `DataBinding` API (it targeted the removed `DataSet`/`TreeField`
  properties and UniDAC's `VirtualTable`, so it no longer compiled and could
  not have caught either bug above). Uses FireDAC `TFDMemTable`; 57 assertions,
  Win32 and Win64 (37 for the two fixes, 20 for the template work below).
- `src/component/Rad.Dev.pas` — **a lookup wired up in code after its data was
  bound stayed blank.** The first text is resolved the moment the editor is
  bound; if `AOnLocate` or `ListSource` arrived afterwards, that first answer
  was an empty string, and the kit's text cache kept serving it. Any
  `Properties` change now clears the kit's cache (a `DoChanged` override), and
  `AOnLocate` got a setter that signals the change. Red before, green after in
  `DbNavTest` S01/S03. The grid-painting saving is unaffected — the locate
  handler runs under `LockUpdate`, and a change while locked never reaches
  `DoChanged` (`cxEdit.pas:11128`); `LiveLookupTest` M4 still resolves the same
  key 50 times with zero handler calls.

- `src/component/Rad.Dev.pas` — **on a DB form, moving to another record
  blanked the dependent editor.** A `TRadDBLookupComboBox` re-assigns its
  `EditValue` from the field on every record change (`cxDBEdit.pas:2279`),
  which reaches `DoEditValueChanged` (`cxEdit.pas:5706-5708`) and so the
  cascade — there was no way to tell navigation from an edit. With
  `AClearTargetsOnCascade` the cascade could run *after* the dependent editor
  had already refreshed itself, leaving it empty while the record still held a
  city (measured, `DbNavTest` D01). The DB editor now uses its own data binding
  that marks `DataChanged`; a data-driven change still invalidates the target
  (cache reset and `AOnCascade` still run, because the target's list was
  filtered for the old master) but no longer clears its value. A change made
  in code or by the user clears as before. Nothing was written to the record
  in either version. `DoCascade` gained an optional `AFromData` parameter.
- `src/component/Rad.Dev.pas`, `CHANGELOG.md` — three DevExpress source
  citations re-checked against the installed 26.1.4 and corrected:
  `cxDropDownEdit.pas:3253` (was cited as 3252), `cxGridCustomTableView.pas:3407`
  (was 3406), and `GetFreeNotificator` at `cxEdit.pas:1375` (was 1639).

- **DevExpress audit (2026-09-12), each reproduced red before fixing and green
  after in `src/test/scratch/rad_dev_repolisteners/DxAuditTest.dpr` (new, 21
  assertions, Win32 + Win64).** Behavior was checked against the DevExpress
  documentation MCP and the installed 26.1.3 source.
  - `src/share/dm.dev.pas` / `.dfm` — **every phone number was rejected.**
    `Edit_tel`'s `OnValidate` set `Error := True` unconditionally, and the
    default `ValidationOptions` is `[evoRaiseException]` (`cxEdit.pas:1521`),
    so a valid number raised an exception whose message was the number
    itself. The handler is removed; the mask still rejects an incomplete
    number on its own (measured).
  - `src/component/Permission.Edit.pas` — `Fix` opened its block with
    `BeforeUpdate`, which is a `CheckChanges` hook, not a lock
    (`cxTL.pas:16496`), and closed it with `EndUpdate`. The lock counter went
    to **-1**, so every later balanced Begin/End pair left the tree unlocked.
    Now `BeginUpdate`.
  - `src/component/Permission.Edit.pas` — `TRadPermission` never freed its
    `TcxDBDataBinding` (a `TPersistent` with no owner). Each instance leaked
    the binding and its `TDataLink` — 56,000 bytes over 500 create/free
    cycles — and left the link registered with the `DataSource`. A destructor
    now frees it.
  - `src/component/Permission.Edit.pas` — `SaveToField` with no `DataSource`
    raised an access violation while building its own error message. It now
    raises `ERadPermission` with the unit's existing resourcestrings (they were
    declared but unused), and **an empty dataset is now refused** instead of
    letting `TDataSet.Edit` silently insert a new row. `ReLoad` no longer
    dereferences a nil document.
  - `src/core/help.Dev.pas` — `_GridItem` (and therefore `_Host`,
    `_CaptionOf`, `_DataSet`) raised an access violation for an editor with no
    `Parent`, and for **any** editor on an ordinary `TdxLayoutControl`: it
    treated every layout control as the grid's detached edit form and cast the
    editor's `Tag` to a layout item. It now checks that the editor's form really
    is a `TcxGridCustomDetachedEditForm`. Dead code after `Exit` and a `with`
    were removed.
  - `src/component/Rad.Dev.pas` — `PullWarning` (and so `RadChainAudit`) now
    reports an `AMaster` that is a **detail-level (pattern) column**. Its value
    can never be read — it is always `Unassigned` (measured) — so the list
    always opened against an empty master, silently. Two comments that said a
    column with no focused record yields `Null` were corrected: it yields
    `Unassigned` (`cxGridCustomTableView.pas:13724`). The code already handled
    both.
  - `src/share/Kisayol.Edit.pas` — `TableAct`'s columns were used to index
    `TableGlobal`'s records, which only worked while both views kept the same
    column order. Each view now uses its own columns, update blocks are in
    `try..finally`, the style handler tolerates an empty value, and a `with` was
    removed. **Not compiled.** *Correction (2026-09-13):* this entry first said
    the unit could not compile because `rad.rtl` does not exist in this
    repository. That was wrong — `src/component/rad.rtl.pas` is tracked and in
    the package; only `src/core` had been searched. The real missing piece
    was the JVCL (`JvHotKey`) path. With the machine's JVCL
    (`E:\system\dev\Delphi\component\2026.6.6\jvcl`) the unit now compiles
    and links (one pre-existing hint: the unused global `Kisayol_Edit`). Its
    behaviour at run time has not been exercised.
  - `src/packages/Rad.Editor.pas` — a debugging `ShowMessage` was left on the
    navigator editor's live path, followed by dead code that cast
    `TcxControlNavigator` to the unrelated `TcxGridViewNavigator`. The editor
    now checks the type, applies the change and calls `Modified`. **Not
    compiled:** `DesignEditors.dcu` is unavailable here.
  - `src/share/k.setting.pas` — the frame now detaches its grid, search and
    NavBar handlers before freeing the lookup tables they use. This is a
    defensive change: whether an event actually fires during destruction was
    not measured.

- `src/component/Rad.Dev.pas` — **a repository item deleted while consumers
  were still attached raised an access violation, every time.** The destructor
  freed its consumer list before calling `inherited`, and
  `TcxEditRepositoryItem.Destroy` removes its listeners through a *virtual*
  `RemoveListener` (`cxEdit.pas:6745-6755`, `:260`) — which lands back in the
  override that touches the list just freed. Deleting an item in the designer
  while columns still reference it is enough. The list is now freed after
  `inherited`, and every reader tolerates nil. Reported by Codex as
  RADDEV-001; reproduced before fixing, green after (`DestructorTest.dpr`).

- `src/component/Rad.Dev.pas` — `TRadEditSlots.Get`/`Put` did no bounds
  checking while the package compiles with `{$RANGECHECKS OFF}`
  (`RadKon.dpk:17`), so `Get(0)` read and `Put(5, X)` **wrote** outside the
  array, silently. Measured, then guarded with `ERadDev` (RADDEV-006).

- `src/component/Rad.Dev.pas` — `DoSearch` cleared its caches outside the
  `try/finally`, so a search handler that raised left a stale resolved key
  behind; measured as `AOnLocate` failing to re-fire for a key whose list had
  just changed (RADDEV-004). And `Leave` now sits in its own innermost
  `finally` in both `DoSearch` and `DoFilter`: if `ResetCaches` itself raised
  — it calls into vendor code — the dataset stayed permanently busy and every
  later search and filter was swallowed in silence (RADDEV-003).

- `src/component/Rad.Dev.pas` — the resolved-key and display-text caches are
  now disabled when Properties is owned by a repository item with more than
  one consumer. The kit's own documented pattern (one handler, shared item, a
  type per consumer) makes the same key mean different records for different
  consumers, and the shared cache served the first consumer's answer to the
  second. Per-consumer caching is impossible — the paint path has no consumer
  — so the cache is switched off exactly where identity is ambiguous, and kept
  everywhere else (RADDEV-002).

- `src/test/scratch/rad_dev_repolisteners/RuntimeTest.dpr` — the probe passed a
  `for..in` loop variable straight into `DoEditKeyPress(var Key: Char)` (W1015,
  twice). A key-press handler is allowed to rewrite the key — swallowing it is
  `Key := #0` — so this wrote back into a loop variable the compiler may keep in
  a register. Copies into a local now. Also an unused variable (H2164). The
  probe directory is now diagnostic-free on both platforms.

- `src/component/Rad.Dev.pas` — `RadChainAudit` looked only at each consumer's
  *active* Properties, so it missed a master set on a consumer's **own**
  Properties while a shared `RepositoryItem` was bound. That is precisely the
  layout `ChainWarning` tells you to adopt, and the kit's own `PerConsumerTest`
  measures — the audit could not check the configuration it recommends. It now
  inspects own and active, deduplicating by instance. `PullTest` T13 was
  verified red before the fix.

- `src/component/Rad.Dev.pas` — `DoFilter` cleared its caches *after* the
  try/finally, so a handler that raised part-way through reopening the list left
  the list changed and both caches stale, and the editor went on rendering the
  old text. Moved into `finally`. The same block also broke the unit's own
  `Enter`-immediately-before-`try` discipline (which `DoLocate` and `DoSearch`
  follow); an assignment sat between them.

- `src/component/Rad.Dev.pas` — `AMaster` accepted a circular assignment: an
  editor as its own master, or — with a shared `RepositoryItem` — a master that
  is another consumer of the very Properties being configured, since one
  `AMaster` field serves them all. `FFiltering` stopped it recursing, so it
  produced no crash, just a list silently filtered by its own value. Now raises
  `ERadDev`.

- `src/component/Rad.Dev.pas` — `RadChainAudit`'s header printed an empty name
  for a root created in code; falls back to the class name.

- `src/component/Rad.Dev.pas` — `DoCascade` exited early when no `AOnCascade`
  handler was assigned, which also killed the target invalidation that runs
  alongside it. Harmless while every cascade had a handler; a silent
  data-integrity bug the moment pull makes an unassigned `AOnCascade` the norm —
  the master changed, the target kept its now-invalid key **and** its stale
  display text, and nothing warned. The gate is now "is there any target",
  the event call is conditional, and `PullTest` asserts it (red-first verified).
  Both families fixed; `TRadComboBoxProperties.CascadeOne` additionally never
  invalidated its targets' caches at all.

### Added

- `src/share/k.setting.pas` + `src/share/k.setting.dfm` — the searchable
  settings panel. `TdxNavBar` on the left (group = category, item = sub-group),
  one `TcxVerticalGrid` holding **every** setting on the right, a search box on
  top, and a Delphi-Object-Inspector-style description strip below it. Values
  live in an `IDocDict` with `PathDelim` set to `'.'`, keyed by the full dotted
  path (`fatura.satis.vade_asim_uyar`); the grid row is only the view. A
  setting class is a `TRadOptions` descendant whose published properties are
  the settings and whose nested published `TRadSetting` fields become
  sub-categories — `TSynAutoCreateFields` already creates, owns and serializes
  that tree, so it is not declared a second time anywhere. Registration and
  presentation come from one fluent chain (`AddMenu` / `AddSubMenu` /
  `Register` / `Title` / `Repository` / `Choices` / …); `Register` builds a row
  for every published property on its own, so the chain only names the ones
  that differ from the default. Rows are created once and filtered by
  `Visible`, which is what lets search span categories.
- `src/test/scratch/rad_setting/` — the panel's probe: `SettingTest.dpr`,
  `SettingModel.pas` (the test setting classes, deliberately in their own unit
  rather than the `.dpr`), `build_and_run.bat` (takes `Win32`/`Win64`).
  52 assertions, green on both platforms: key generation, the `default`
  directive read back through RTTI, the JSON actually being a tree, unknown
  keys surviving a load/save round trip, duplicate/missing `index` raising,
  search crossing category boundaries, and the property accessors reaching the
  store in both directions.

- `.agents/skills/rad-code-fix/` — bundled copy of the workspace's own
  `rad-code-fix` skill: `SKILL.md`, `agents/openai.yaml`,
  `references/finding-taxonomy.md`, `references/probe-patterns.md`,
  `references/toolchain-map.md`. Language- and toolchain-agnostic whole-file
  code auditing — it measures a baseline before changing anything, reports
  findings with evidence, applies approved repairs leaf-first from a dependency
  DAG, implements requested enhancements against acceptance criteria, and
  applies a findings report written elsewhere by re-verifying every entry
  against the code as it stands now rather than trusting it. Now part of the workspace's default skill
  bundle.

- `.agents/skills/mormot2-integration/references/verified-api-traps.md` — mORMot2
  APIs that compile cleanly and fail **silently** at runtime, each entry proven
  by a probe rather than a read-through. First entries: `AesPkcs7` does not
  store a GCM authentication tag even when passed `mGcm` (tamper detection
  silently absent — use `TAesGcm.MacAndCrypt`), its password overload derives
  the IV from the password so repeated saves reuse the keystream, `TAesGcm`
  instances are stateful and not thread-safe, and `mormot.crypt.core` needs
  the separately-downloaded `static/` binaries. `SKILL.md` now points at it and
  instructs adding to it whenever a probe uncovers another one.
- `src/core/rad.cipher.pas` — the encryption layer: `IRadCipher` (bytes in,
  bytes out — no base64, envelope or file-format concerns) and
  `TRadAesGcmCipher` over `TAesGcm.MacAndCrypt` with a random IV per call.
  Documented honestly as **at-rest obfuscation** rather than encryption,
  because the design brief embeds the key in the application: it protects the
  file from anyone who sees the file but not the binary, and nothing more.

### Changed

- `.agents/skills/mormot2-integration/references/verified-api-traps.md` — eight
  more measured traps, taking the file from four entries to twelve. Six come
  from the JSON-layer work and were sitting uncommitted: `DocDict`/`DocList`
  accept invalid JSON silently, `DocDict()` erases the real `Kind`,
  `FlattenFromNestedObjects` does not add the counter it promises,
  `AddOrUpdateObject(..., RecursiveUpdate := True)` corrupts the target,
  `TDocVariantData` is not thread-safe and `IDocDict` cannot be subclassed, and
  a nested `IDocDict` dangles after **one** insertion into its parent. Two are
  new, found while building the settings panel: `mormot.core.base` brings
  `RawUtf8` overloads of `LowerCase`, `Pos` and `Trim` that shadow the RTL
  ones, so unqualified calls on `string` silently round-trip through UTF-8 —
  seven occurrences in one unit that never mentions `RawUtf8`, reported only as
  W1057 warnings a hidden-warning build would drop; and `IDocDict.PathDelim`
  defaults to `#0`, so dotted keys are written as one flat key and no JSON tree
  is ever built. Measured both ways; neither raises.

- `src/core/rad.core.pas` - `TAbstractLockable` routes every lock method through
  a now-**virtual** `GetSafe`, so a descendant that shares another object's data
  can redirect to that object's lock. Without it, an object holding a view over
  another object's structure would guard that structure with a second, private
  lock - two locks, one structure, and writers that never see each other.
  Classes that do not share data are unaffected.
- `src/core/help.mormot.pas` - the flatten failure is `EMormotFlatten`, not the
  shorter `EJsonFlatten`. The short name collided with an identically named
  exception in another unit, so `on E: EJsonFlatten` in any unit that used both
  resolved by `uses` order - silently, with no diagnostic.

- `src/core/rad.config.pas` — encryption now has three modes, chosen with a new
  `TRadCryptMode` constructor argument. `rcmFile` (the default) wraps the whole
  document; **`rcmSection` encrypts only sections whose new virtual
  `TRadOptions.Encrypted` class function returns True**, leaving the rest of the
  file readable and the section names visible — an encrypted section's value
  becomes the single string `RADSEC1:aes-gcm-256:<base64url>` (in INI, a one-key
  `enc=` block). The payload is always the section's JSON, so all three file
  formats share one decrypt path. `rcmNone` is forced whenever no cipher is
  supplied, so a file can never claim encryption it is not doing.
- `TRadOptionsFile` now hashes **its own plaintext serialization** on both save
  and load, instead of the file text. Two bugs made this necessary: a
  section-encrypted document contains a marker that changes every save (random
  IV), so it could never hash equal; and hashing the file text meant any
  formatting difference between disk and our serializer triggered a pointless
  write after every load. Both sides now measure the same deterministic thing.
- `tools/verify-kit.ps1` no longer fails on its own documentation. Excluding the
  script by name was not enough — any file describing the placeholder check
  contains the literal marker, so `docs/proje-haritasi.md` and `CHANGELOG.md`
  were reported as holding unfilled placeholders. Prose writes the marker
  backticked; a real placeholder never is, so only the backticked form is
  excluded. A gate that fails on its own docs teaches people to ignore it.
- **The "dependency-free core" claim is gone — it was false.** `.agents/rules/vendor-integration.md`
  now states two tiers: mORMot2 is a **base dependency** that `src/core/` calls
  directly with no adapter, while UniDAC, DevExpress, TMS, FastReport and JEDI
  remain optional and isolated under `src/vendor/`. The old wording contradicted
  every core unit that ships (`rad.core`, `rad.cipher`, `rad.config`,
  `rad.cache`, `rad.utils`, `rad.thread`, `rad.eventbus` all `uses` mORMot), and
  a rule that contradicts the code teaches the next session either to break
  working code enforcing it or to stop trusting the rules. Corrected in the same
  pass across `library-packaging.md`, `component-patterns.md`, the four identity
  files (`AGENTS.md`, `.claude/CLAUDE.md`, `.github/copilot-instructions.md`,
  `.gemini/rules/project-rules.md`), `.kiro/steering/product.md`, `src/README.md`,
  `ACKNOWLEDGMENTS.md` and five vendor skills. Earlier CHANGELOG entries citing
  the old rule are left as-is: they record what was believed at the time.
- `.agents/rules/delphi-conventions.md` gained two compile-verified traps: set
  constructors cannot hold an element above 255 (`in [128, 192, 256]` is
  `E1012`, and the message points at the whole expression rather than the
  offending member), and an identifier shadowing a same-named routine
  case-insensitively (a local `c` hides a procedure `C`, and the compiler
  reports a missing semicolon that is not there).
- `src/core/rad.config.pas` — optional whole-file encryption. Passing an
  `IRadCipher` to the constructor wraps the entire serialized document in a
  single `data.enc` envelope (base64url, plus `alg` and `v`), so section names
  are hidden too and per-section encryption is unnecessary. The file stays
  valid in its own format and keeps its extension. Also drops this unit's
  duplicate `ERadCore` in favour of `rad.core`'s, so one `except on E: ERadCore`
  really does catch the whole tree.

### Removed

- `src/rad.json.pas` - the JSON abstraction layer is withdrawn. It was an
  interface tree (`IJson`/`IJsonArray`) with a runtime provider-registration
  mechanism over a single implementation, and the abstraction earned nothing:
  there was never a second provider, while a caller who forgot the provider
  unit still compiled and failed only at runtime. `rad.config` now uses
  mORMot's `IDocDict` directly.
- `src/core/rad.cache - Kopya.pas` — an 829-line stray copy of
  `src/core/rad.cache.pas` sitting in the same folder. Two units declaring the
  same symbols in one compilation shadow each other by `uses` order, which is
  exactly the defect that had to be removed from `rad.pas` in this same
  release. Recoverable from git history if it turns out to have been wanted.

### Added

- `TSmartCache` (and `ISmartCache`) gained JSON persistence: `SaveJson`,
  `LoadJson`, `SaveToFile`, `LoadFromFile`. The format is a versioned envelope
  that stores an explicit **type tag** per entry, because this cache is
  type-strict on read — writing `Integer 42` and reading it back as `Int64`
  would make `Get<Integer>` silently return the default. Values that cannot
  round-trip (objects, interfaces, records, arrays, sets, non-Boolean enums)
  are skipped and reported through `SaveJson(out ASkipped)` rather than being
  written as garbage; `TObject` in particular is a raw unowned pointer here, so
  persisting it would be meaningless. `LoadJson` parses in full before touching
  the dictionary, so a malformed document leaves the cache unchanged, and
  `SaveToFile` writes to a temp file and moves it over the target
  (`MoveFileEx`/rename) so a crash mid-write cannot destroy the previous state.
  Persistence uses RTL `System.JSON`, not `rad.json` — the cache must not
  require a JSON provider to be registered.
- `rad.json` gained fluent writers (`SetV` overloads plus `SetVar`), fluent
  `Add` on `IJsonArray`, `Get(AKey, ADefault)` readers, ISO-8601
  `GetDateTime`/`SetDateTime`, and object/record conversion
  (`FromObject`/`ToObject`/`FromRecord`/`ToRecord` with the `TJsonRec.Save`/
  `Load` generic wrapper, since Delphi interfaces cannot carry generic methods).
  `TDateTime` deliberately stays out of the overload sets: it shares `Double`'s
  representation and would make numeric literals ambiguous.
- `src/vendor/rad.json.mormot2.pas` — the first implementation of the
  `rad.json` contract, built on mORMot2 `IDocDict`/`IDocList`. Registers itself
  from `initialization`, so adding the unit to `uses` is the whole setup. It
  lives under `src/vendor/` because `vendor-integration.md` keeps the core
  dependency-free: `rad.json` still knows nothing about mORMot.
- `rad.json` gained a real error contract (`EJson` and four descendants),
  provider registration (`RegisterJsonProvider` / `UnregisterJsonProvider` /
  `IsJsonProviderRegistered`) replacing the two global factory variables, and
  `GetDef` overloads on `IJsonArray` plus the missing `Currency` one on `IJson`.
  Its interface GUIDs were regenerated — the previous pair was hand-written and
  one of them was not a valid RFC 4122 variant.
- `GenerateFluentUnit`, `ListFluentRegions` and `PruneFluentRegions` in
  `src/core/rad.utils.pas`. `GenerateFluentUnit` writes a compile-ready unit to
  disk (UTF-8 + BOM) instead of returning a fragment to paste by hand: it
  resolves `uses` from RTTI `QualifiedName`, wraps everything in
  `{$REGION 'RAD-FLUENT:<Class>:TYPES|IMPL'}` markers, and in `fumMergeRegions`
  mode updates only its own regions so one unit can carry several classes
  alongside hand-written code. Re-runs reuse the GUID already in the file, so
  the operation is idempotent. `PruneFluentRegions` removes orphaned regions
  (dry-run by default) — nothing else in the kit could detect them.
- `.agents/rules/delphi-conventions.md` gained two sections, "RTTI blind spots"
  and "Unit name qualification in generated `uses`". Both document defects that
  were found by compiling and running probe programs, not by reading docs, and
  both silently corrupt any RTTI-driven generator/serializer/mapper.

### Fixed

- **`GenerateFluentCode` silently omitted properties, and silently emitted
  wrong method signatures.** Delphi produces no RTTI for enumerations with
  explicitly assigned values (`TAESKeyLength = (kl128 = 128, ...)`), so such a
  published property is invisible at runtime — confirmed by execution on Delphi
  37.0. The generator now accepts the declaring `.pas` path, reconciles the
  source against what RTTI reports, emits the missing members marked
  `// [KAYNAK]`, and refuses to emit a method whose RTTI signature is provably
  wrong (a lost parameter, or a function degraded to `mkProcedure`) instead of
  producing code that fails to compile or drops a return value.
- **Untyped parameters crashed the generator.** `TRttiParameter.ParamType` is
  `nil` for `var Buf`; the old code dereferenced `.Name` unconditionally.
- **Open-array parameters produced a wrong signature.** `pfArray` was ignored,
  so `const A: array of Integer` was emitted as `const A: Integer`.
- **Generated `uses` could not compile against legacy sources.** RTTI reports
  `System.Classes` while an older unit's own `uses` says `Classes`; both in one
  clause is `E2004`. Bare and namespace-qualified forms of the standard RTL
  roots are now collapsed to one entry.
- `src/core/rad.pas` no longer carries a byte-identical duplicate of
  `GenerateFluentCode` (~350 lines). Two units exporting the same function meant
  `uses` order silently decided which one a project got. `rad.utils.pas` is the
  single source; `rad.pas` keeps a pointer comment.

- **Claude Code could not discover any of this kit's skills.** It looks only
  under `.claude/skills/`; `.agents/skills/` is not one of its discovery
  locations, so every skill here was unreachable by trigger matching and only
  worked if the user typed the generated `/<skill-name>` wrapper by hand.
  `tools/generate-ai-configs.ps1` now creates one junction (Windows, no
  elevation needed) / symlink per skill under `.claude/skills/`, pointing back
  at `.agents/skills/`. The links are gitignored and regenerated after a clone,
  so the "symlink degrades on clone" hazard that keeps rules as copies does not
  apply. Verified against `code.claude.com/docs/en/skills`.
- **Cursor ignored every rule in this kit.** `.cursor/rules/` held `.md` files;
  Cursor recognizes only `.mdc` there and silently skips anything else. The
  frontmatter was already correct — only the extension was wrong. The generator
  now writes `.mdc` and sweeps the old `.md` copies instead of leaving both.
  Verified against `cursor.com/docs/rules`.
- **Gemini CLI read nothing.** The AI-tool table pointed it at
  `.gemini/rules/project-rules.md`, but Gemini CLI builds context from the
  `GEMINI.md` hierarchy. Added a root `GEMINI.md` that imports that file rather
  than duplicating it. Verified against `geminicli.com/docs/cli/gemini-md`.
- **`.claude/settings.json` used invented keys.** `allowCommands`/`denyPaths`
  are not Claude Code settings, so the advertised `.env`/`.key` protection and
  the pre-approved generator command never existed. Rewritten to the real
  `permissions.allow`/`permissions.deny` schema.
- Corrected the false claim, repeated across this kit's rules, `AGENTS.md`,
  `docs/ai-ignore-strategy.md`, the READMEs and the generator itself, that
  `.agents/skills/` "is read as a fallback location natively by every supported
  tool." It is not, and that assumption is what left the skills unreachable.
- Fixed the mutually broken links between `prompt-engineer-analyst.md` and
  `design/prompt-patterns.md` in the bundled `rad-prompt-studio`.

### Added

- `.agents/rules/analysis-output.md` — the input-resolution and output-naming
  rule the three bundled `rad-prompt-studio` master prompts reference but which
  was not present in this kit, leaving them unable to resolve a report path.
- `tools/verify-kit.ps1` and `.github/workflows/verify.yml` — a mechanical
  consistency gate (generator drift, Cursor extension, skill-link presence,
  `SKILL.md` frontmatter, `[FILL IN` residue, README image links, `LICENSE`),
  runnable locally as `pwsh tools/verify-kit.ps1` and in CI from one script.

## [0.1.1] - 2026-08-03

### Fixed

- `CONTRIBUTING.md`/`.tr-TR.md` and `SECURITY.md`/`.tr-TR.md` linked to
  `github.com/SecondLife/rad-library` — a typo'd owner name (missing
  trailing `s`) that 404s. The real authenticated owner is `SecondLifes`;
  every link now points there. Root cause was a stale
  `github_username_or_org` value in the workspace's `template-vars.json`,
  already fixed upstream — this propagates that fix to files generated
  before the correction.

## [0.1.0] - 2026-07-24

### Added

- Initial commit-pinned derivation from the approved base kit.
- Delphi 13+ Win32/Win64, VCL/FMX library and component contract.
- Helper, component, test, performance and optional vendor-integration rules.
- FMX, JEDI and mORMot2 guidance; JEDI/mORMot2 remain conditional pending
  local Delphi 13+ compilation.
