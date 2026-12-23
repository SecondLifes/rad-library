# Specification: ERP masaüstü (`rad.desktop`)

Durum: **uygulandı** (2026-11-04; ölçümler en altta). Kullanıcı tasarım konuşmasından sonra "hiçbir şey sormadan bütün
fazları yap" dedi. Bu yüzden açık kararlar, konuşmada önerilen varsayılanlarla kapatıldı. Hepsi aşağıda
**Varsayılan karar** olarak işaretli; kullanıcı dönünce itiraz edebilir.

## Bağlam

Büyük bir ERP'de (ERPPlus) yüzlerce komut var. Kullanıcı sık kullandıklarını, gerçek masaüstündeki gibi
gruplar halinde bir "masaüstüne" dizmek istiyor. Gruplar, Stardock Fences'teki gibi her zaman açık kutu ya
da Wolvox'taki gibi tıklayınca açılan klasör olabilir. Bunun yanında script ile beslenen canlı
kutucuklar (widget) ve DevExpress BI Dashboard'larına açılan kutucuklar da olacak. Görünüm şık olmalı.

### İncelenenler ve çıkan dersler

- **AkınSoft `TASAnaMenuDesktop` (2006):**
  - Konumu piksel olarak INI'ye yazıyor.
  - Kısayolu `FindComponent(Name)` ile buluyor; ad değişince kısayol sessizce kayboluyor.
  - Kaydetmeyi destructor'da yapıyor.
  - Yetki kontrolü yok.
  - İyi fikirleri: yazarak bulma ve ok tuşlarıyla en yakın öğeye geçiş. Bu ikisi alındı.
- **Wolvox 26:** Renkli klasör grupları, sağ tık menüleri ve özellikler popup'ı var. Görünümü kopyalanmadı,
  yalnızca rakip referansı olarak kullanıldı.
- **Fences 6:** Grup katlama (roll-up), sekmeler, hızlı gizleme ve sayfalar. En uzun süredir yaşadığı
  hata, çözünürlük değişince düzenin kaybolması. Bu yüzden konumlar **piksel değil, hücre** olarak
  saklanır.
- **SAP Fiori:** Yönetici varsayılanı ile kullanıcı farkı ayrı katmanlarda tutulur ve "varsayılana dön"
  vardır. Sayfa başına öneri: en çok 25 uygulama.
- **Rainmeter:** Script çizmez, değer üretir; yenileme hızı kısılır. Widget modeli buradan alındı.
- **DevExpress ExpressDashboards:** 100 MB'lık bir x64 .NET süreci (`VCLBackend.exe`), named pipe ve
  WebView2 kullanıyor; Windows 10 ve üstünü istiyor.
  - Müşteriler **ortak RDS sunucusunda** çalıştığı için bu bileşen hep açık duran masaüstüne konmaz.
  - Yalnız tıklanınca açılan ayrı bir öğe türü olur.
- **Çizim seçenekleri:**
  - Skia: `sk4d.dll` dağıtımı gerektiriyor.
  - WebView2 / CEF: kullanıcı başına süreç açıyor ve RDS'de bu süreçler çoğalıyor.
  - Image32: yeni bir vendor ekliyor.
  - **Seçilen: RTL'deki GDI+ (`Winapi.GDIPOBJ`).** Yazılımla çizer, GPU istemez; RDS'de tutarlı
    davranır, ek bağımlılık getirmez.

## Kararlar

| # | Karar | Durum |
|---|---|---|
| 1 | Çizim: RTL GDI+, tek pencere, kendi çizen yüzey (`TCustomControl`) | Varsayılan karar |
| 2 | Yerleşim: ızgaraya oturan serbest yerleşim; konum hücre olarak saklanır | Varsayılan karar |
| 3 | Grup biçimi: `kutu` (Fences, her zaman açık, katlanır) ve `klasör` (tıklayınca açılan panel) | Varsayılan karar |
| 4 | Widget: script veri üretir, hazır şablonlar çizer | Varsayılan karar |
| 5 | Kalıcılık: şirket katmanı ve kullanıcı katmanı, `TRadStateRepository` üzerinden | Varsayılan karar |
| 6 | Dashboard: ayrı öğe türü, ilk tıklamada açılır; masaüstü DevExpress Dashboards'a bağımlı değildir | Varsayılan karar |
| 7 | Uzak oturum (`SM_REMOTESESSION`): animasyon ve blur kapanır | Ölçümle doğrulanacak |

## Kullanıcı hikâyeleri

1. **Kullanıcı olarak** sık kullandığım menü komutlarını gruplar halinde masaüstüne koymak istiyorum,
   **böylece** menüde aramadan tek tıkla açarım.
2. **Kullanıcı olarak** grupları sürükleyip yerleştirmek, renk ve ikon vermek, katlamak istiyorum.
3. **Kullanıcı olarak** klavyeyle (oklar, Enter, yazarak bulma) kısayolları kullanmak istiyorum.
4. **Yönetici olarak** şirkete varsayılan bir masaüstü vermek istiyorum. Kullanıcı bunu kendine göre
   değiştirebilmeli ve "varsayılana dön" ile geri alabilmeli.
5. **Script yazarı olarak** veriyi script'le üreten bir widget (KPI, liste, mini grafik) eklemek
   istiyorum, **böylece** derleme yapmadan canlı bilgi gösterebilirim.
6. **Kullanıcı olarak** bir Dashboard kutucuğuna tıklayınca BI dashboard'unun açılmasını istiyorum.

## Kabul kriterleri (EARS)

1. **WHEN** bir kısayolun hedef komutu bulunamazsa **THE SYSTEM SHALL** kısayolu silmeden soluk ve
   "kırık" olarak çizer; tıklandığında çalıştırmaz.
2. **WHEN** kullanıcının komuta yetkisi yoksa **THE SYSTEM SHALL** kısayolu çizimde gizler. Yetki her
   çizimde çözülür, kayıt anında değil.
3. **WHEN** bir kısayola çift tıklanırsa ya da odaktayken Enter'a basılırsa **THE SYSTEM SHALL** komutu
   kaynağı üzerinden çalıştırır (`TAction.Execute`, `TMenuItem.Click`, `ICmds.Execute`). Tek tıklama
   yalnız seçer. Kullanıcı "Tek tıklamayla aç"ı (`SingleClick`) seçtiyse tek tıklama açar ve çift
   tıklamanın ikinci basışı yok sayılır (2026-11-15, kullanıcı kararı).
4. **WHEN** bir grup bırakılırsa **THE SYSTEM SHALL** onu en yakın boş hücreye oturtur. Çakışan grupları
   aşağı iter.
5. **WHEN** pencere boyutu ya da DPI değişirse **THE SYSTEM SHALL** grupları kaybetmez. Sığmayan grup en
   yakın görünür hücreye taşınır; kayıttaki hücre değişmez.
6. **WHEN** bir kutu grubunun başlığına çift tıklanırsa **THE SYSTEM SHALL** grubu katlar ya da açar.
   Durum kalıcıdır.
7. **WHEN** bir klasör grubu açılırsa (çift tıklama; `SingleClick` ile tek tıklama) **THE SYSTEM SHALL**
   öğelerini grubun yanında bir panelde açar. Dışarı tıklanınca ya da Esc'ye basılınca panel kapanır.
8. **WHEN** kullanıcı harf yazarsa **THE SYSTEM SHALL** başlığı Türkçe büyük/küçük harf duyarsız eşleşen
   ilk görünür kısayola odaklanır. Yazım 1 saniye susunca sıfırlanır.
9. **WHEN** ok tuşuna basılırsa **THE SYSTEM SHALL** o yöndeki en yakın kısayola odaklanır.
10. **WHEN** düzen değişirse **THE SYSTEM SHALL** kaydı geciktirerek (debounce) yazar, destructor'da
    değil. Hiçbir değişiklik kaybolmaz: `Flush` ve `Kapat` bekleyen kaydı yazar.
11. **WHEN** şirket katmanına yeni bir grup ya da öğe eklenirse **THE SYSTEM SHALL** onu kendi düzenini
    değiştirmiş kullanıcılara da ekler. Kullanıcının kaldırdığı şirket öğeleri geri gelmez.
12. **WHEN** "Varsayılana dön" seçilirse **THE SYSTEM SHALL** kullanıcı kaydını siler ve şirket düzenini
    gösterir.
13. **WHEN** widget'ın yenileme süresi dolarsa **THE SYSTEM SHALL** veriyi sağlayıcıdan alır. Bir
    sağlayıcının hatası yalnız o widget'ta "hata" olarak çizilir, masaüstünü düşürmez.
14. **WHEN** uygulama uzak masaüstü oturumunda çalışırsa **THE SYSTEM SHALL** animasyonları ve blur'u
    kapatır.
15. **WHEN** Gezgin'den dosya bırakılırsa ya da "Dosya ekle..." ile seçilirse **THE SYSTEM SHALL** her
    yol için bir `dkFile` öğesi ekler; açılınca dosyayı Windows'un varsayılan programıyla açar.
    Bulunamayan dosya silinmez, "kırık" çizilir. Ağ yolu çizim sırasında diskte aranmaz.
    `AllowFiles = False` bu öğeleri gizler ve eklemeyi kapatır.
16. **WHEN** kullanıcı Ctrl+Z'ye basarsa ya da "Geri al"ı seçerse **THE SYSTEM SHALL** son düzen
    değişikliğini geri alır (en çok 20 adım, "Varsayılana dön" dahil) ve sonucu kaydeder. Ctrl+Y yineler.
17. **WHEN** birden çok kutucuk seçiliyken biri sürüklenirse **THE SYSTEM SHALL** hepsini tek adımda
    taşır: kutuya bırakılırsa içine, boş masaüstüne bırakılırsa aralarındaki konumu koruyarak ikon olarak.
18. **WHEN** boş masaüstünden sürüklenirse **THE SYSTEM SHALL** bir seçim çerçevesi çizer ve dokunduğu
    kutucukları seçer; düzen değişmez.
19. **WHEN** bir dosya kısayolu eklenirse **THE SYSTEM SHALL** kullanıcı profilinin altındaki yolu
    `%USERPROFILE%` ile saklar.
20. **WHEN** "Simgeleri hizala" seçilirse **THE SYSTEM SHALL** ikonları sütun (yukarıdan aşağıya) ya da
    satır (soldan sağa) olarak dizer; "Seçilenleri" seçeneklerinde yalnız seçili ikonları taşır, diğerleri
    yerinde kalır.
21. **WHEN** kısayol ikonu bir SVG ise **THE SYSTEM SHALL** onu `IconSize`'da (kullanıcının seçimi önce)
    yeniden çizer; bitmap ikonu büyütmez. Büyük (2×2) kısayolda ikon iki kat çizilir.

## Fonksiyonel olmayan gereksinimler

- **Performans:** Arka plan ve grup çerçeveleri önbellekli bir bitmap'te tutulur; değişince yeniden
  çizilir. Hover ve odak yalnızca önbelleğin üstüne çizilir. 200 kısayolluk bir düzende ölçüm sonucu
  test kaydına yazılır.
- **Uyumluluk:** Delphi 13 ve üstü (37.0), Win32 ve Win64, VCL. Yalnız RTL GDI+ kullanılır.
- **DPI:** Bütün ölçüler 96 DPI mantıksal piksel olarak tanımlanır ve `ScaleValue` ile ölçeklenir.

## Veri modeli

`src/core/rad.desktop.core.pas` (RTL + mORMot):

- `TRadDeskItem`:
  - `Id`
  - `Kind`: `dkShortcut`, `dkWidget`, `dkDashboard` ya da `dkFile` (JSON `"file"`)
  - `Target`: komut kimliği, widget sağlayıcı kimliği, dashboard adı ya da dosya yolu
  - `Caption`: boşsa kaynaktan gelir
  - `Size`: widget için `dsSmall`, `dsWide` ya da `dsLarge`
  - `Settings`: JSON metni
- `TRadDeskGroup`:
  - `Id`, `Title`
  - `Color` (ARGB)
  - `Style`: `gsBox` ya da `gsFolder`
  - Konum ve boyut hücre olarak: `Col`, `Row`, `Cols`, `Rows`
  - `Collapsed`
  - `Items`
- `TRadDeskLayout`:
  - `Groups`
  - `Removed`: kullanıcının kaldırdığı şirket kimlikleri
  - `BaseVersion`
  - `ToJson` / `FromJson`, `MergeBase`
- `TRadDeskGrid`: hücre yerleşimi, boş hücre bulma, çakışma çözme. Saf mantık, test edilir.
- `TRadDeskNav`: yöndeki en yakın dikdörtgen ve Türkçe harf duyarsız eşleşme.

JSON örneği:

```json
{"schema":1,"baseVersion":3,"removed":["g-satis"],
 "groups":[{"id":"g1","title":"Satış","color":4282557941,"style":"box","col":0,"row":0,
   "cols":4,"rows":3,"collapsed":false,
   "items":[{"id":"i1","kind":"shortcut","target":"act:actFatura"}]}]}
```

Kayıt anahtarları (`TRadStateKey`):
- Şirket katmanı: `desktop\base`.
- Kullanıcı katmanı: `desktop\user.<kullanıcı>`.

## Komut kaynakları

`src/core/rad.desktop.commands.pas`:

- `IRadDeskCommandSource`: `Prefix`, `Enumerate`, `Find`, `Execute`.
- `TRadDeskCommands`: kaynakları toplar. Bir kimlik `önek:ad` biçimindedir. Yetki kontrolü
  `TFunc<string, Boolean>` ile ya da `rad.permission` üzerinden yapılır.
- `rad.cmd` kaynağı: `ICmds` bir başlık, kategori ve ikon tutmuyordu. Bu bilgileri tanım kaydı
  (`Describe`) ekler.

`src/component/rad.commands.pas` (VCL; 2026-11-05'e kadar `rad.desktop.sources`): `TRADCommands`
bileşeni ve `TRadCommandSource`. Masaüstü komutlarını `TRADDesktopView.Commands`'tan alır; ayrıntı
`docs/specs/rad.commands.md`.
- `act:`: `TCustomActionList` kaynağı. `Update` çağrılarak `Enabled` okunur.
- `menu:`: `TMenu` kaynağı. Kategori, üst menü başlıklarından kurulur.
- Görünürlük kuralı tek yerde: `TRadCommandSource.IsShown` (ayraç değil, eylemi güncellendikten
  sonra görünür) ve `IsCommand` (çocuğu yok, `OnClick` ya da eylem var). Arama dizini ve menü ağacı
  ikisini de kullanır; bir öğe birinde görünüp diğerinde kaybolmaz.

## Menü ağacı

`src/component/rad.desktop.menutree.pas`, `TRadDeskMenuTree` (2026-11-05). Bir `TMenu`'yü
`TcxTreeList`'e aktarır; ağaç ana menünün ikinci yüzüdür. `TRadDesktop.Kur` gerektirmez.

- **Kurulum:** `TRadDesktop.MenuAgaci(ATree, AMenu, AImages, AOwner)` ağacı tek sütunlu, başlıksız,
  salt okunur yapar; ağacın önceki `OnClick`/`OnKeyDown` olayları zincirde kalır. `Doldur` ayrı
  çağrılır: girişten sonra, yetki ve menü değişikliğinden sonra.
- **Aktarım:** gizli öğe, ayraç ve tıklanmayan yaprak atlanır; bütün çocukları atlanan grup
  gösterilmez. Pasif öğe pasif düğümdür. Simge `ImageIndex` ile gelir; menü 32 px liste kullanıyorsa
  ağaca aynı sıradaki 16 px liste verilir.
- **Çalıştırma:** grup tek tıklamayla ya da Enter ile açılıp kapanır (`ExpandOnDblClick` kapalı).
  Yaprak `TMenuItem.Click` ile çalışır, fare/klavye işlenişi bittikten sonra (`ForceQueue`); açılan
  form odağı ağaca geri kaptırmaz. Eylemli öğede uygulamanın `OnActionExecute` sayacı çalışır.
- **Yeniden kurulum:** `Doldur` açık grupları ve seçili satırı başlık yoluyla korur. İlk kurulumda
  bütün gruplar kapalıdır (kullanıcı kararı 2026-12-18; önce kök gruplar açıktı).
- **Süzme:** `Suz(metin)` menü aramasının eşleştiricisini kullanır (`TRadSearchMatch`: Türkçe harf,
  baş harf). Grup adları yola sayılır: `kasa` Kasa grubunun bütün yapraklarını bırakır. Eşleşen
  yaprağın grupları açılır; boş metin süzmeden önceki açık/kapalı durumunu geri getirir.
- **Ömür:** ağaç menü öğelerine işaret eder ama sahiplenmez. Her öğeye `FreeNotification` verilir;
  serbest kalan öğenin düğümü silinir, sonra çalıştırılmaz. MDI birleştirmesi öğeleri serbest
  bırakmadan değiştirir: bundan sonra `Doldur` çağrılmalıdır.
- **Neden form tabanında değil:** ağaç bir kez, ana (MDI üst) formda kurulur. Formların ortak
  tabanına (`TRadFormBase`, `base.form`) konsaydı her alt form kendi ağacını taşırdı; ERPPlus alt
  formlarının ana menüsü yok.
- **Masaüstü düğümü (2026-12-06):** `Masaustu` verilince kullanıcının masaüstü ilk kök düğümdür, başlığı
  `MasaustuBasligi` (ERPPlus "ERP Plus" verir; boşsa `Application.Title`). Ağaç, masaüstünü tek favori yeri
  yapar: ayrı bir Favoriler düğümü bu yüzden yok (kullanıcı kararı).
  - Kutu/klasör alt düğüm, `gsIcon` grubunun öğesi doğrudan kökte yaprak. Sıra (satır, sütun).
  - Öğe görünümün `ResolveItem`'ıyla çözülür; `crOk` olmayan ve widget atlanır. Çalıştırma `ExecuteItem`.
  - Düğüm → öğe eşlemesi öğe kimliğiyle tutulur (`TRadDeskItem` düzen değişince serbest kalır).
  - Yenileme `AddLayoutListener` ile, `ForceQueue`'ya alınarak: masaüstüne bırakma anında ağaç sürüklemenin
    kaynağıdır ve düğümleri o an silinmemeli. `LoadState` de dinleyicileri çağırır (`OnChange` çağırmaz).
  - Ağaca bırakma yok: `OnDragOver` atanınca DevExpress düğüm taşımayı açıyor ve `TcxTreeListController.DragDrop`
    `TBaseDragControlObject.Control = TreeList` olan nesnede düğümü taşıyor (cxTL.pas).
- **Menü sayfaları (2026-12-06):** `Sayfa` ikinci bir `TRADDesktopView`'dur. Ağaçta menü grubu seçilince grubun
  çocukları onda döşeme olarak görünür (Windows Gezgini gibi): alt menü `dkPage` (klasör glifi), komut
  `dkShortcut`. Klasör döşemesi açılınca (`OnOpenPage`) ağaçta o menü seçilir, sayfa da onunkine geçer.
  - Yaprak seçilince üst grubunun sayfası açılır, yaprağın döşemesi seçili gelir. Masaüstü düğümü ya da boş
    seçim masaüstünü gösterir.
  - Ayar: `TRadDeskSettings.MenuPages` (varsayılan açık, JSON `menuPages`), masaüstünün görünüm
    diyaloğunda. Kapalıysa ya da `Sayfa` yoksa ağaç bugünkü gibi davranır. Ayar masaüstünde durur, sayfalar
    onun görünüm ayarlarını kullanır; sayfadaki sağ tık menüsünde "Görünüm" yoktur.
  - Ağaç `Masaustu` ile `Sayfa`'nın `Visible`'ını her zaman değiştirir. Eskiden yalnız aynı `Parent`'ta
    değiştiriyordu; ERPPlus'ta sayfa `alClient` bir panele taşınınca panel masaüstünü sessizce örttü (2026-12-06).
  - Katmanlar masaüstününkiyle aynıdır, anahtar `desktop\pages\<menü öğesinin Name'i>` altında:
    `base` şirket, `user.<kullanıcı>` kullanıcı. Kullanıcının eklediği, taşıdığı, sildiği döşeme kalır.
    Menüden üretilen döşemeler en alttaki katmandır (`MergeBase`, kimlik `page:<hedef>`): menüye yeni öğe
    eklenince sayfada görünür, kullanıcının sildiği gelmez. "Düzeni sıfırla" üretileni geri getirir.
  - Adı olmayan menü grubu ve komutu sayfada yer almaz (kalıcı kimlik `Name`'dir).
  - Sınır: şirket katmanı üretilmiş döşemeyi gizleyemez (`SaveBase` silinenler listesini atar); gizleme
    yetkiyle yapılır.
  - `Sayfa`'yı `TRadPropertiesStore.Items`'a eklemeyin: durumu `ShowPage` yükler, kaydı `SaveNow` yazar.
    Depo store'dan bulunamazsa `TRadAppStorage.Default`'tur.
- **Geri ve adres çubuğu (2026-12-07):** "yer" menü grubunun `Name`'i ya da masaüstüdür (`''`); yaprak kendi
  grubudur, adsız grup yer değildir. `Geri` yerin ağaçtaki ilk adlı üst grubuna, yoksa masaüstüne gider. Kullanıcı
  kararı (2026-12-07): geri "üst menü" demektir; gezinme geçmişi ve ileri yok (önceki sürümdeki geçmiş kaldırıldı).
  - Tuşlar ve fare: Backspace, Alt+Sol, Alt+Yukarı. Görünüm bunları `OnBack` ile bildirir; ağaç `Masaustu` ve
    `Sayfa`'ya bağlar. Farenin geri tuşu `WM_APPCOMMAND` (DefWindowProc, `WM_XBUTTONUP`'tan üretir; komut
    `HIWORD(lParam) and not $F000`, 1 = APPCOMMAND_BROWSER_BACKWARD, işlenince `Result := 1`; Microsoft belgesi).
    VCL'de karşılığı yok: görünümde mesaj işleyicisi, ağaçta `WindowProc` kancası. Görünüm değişince odak gizlenen
    görünümdeyse gösterilene geçer.
  - `Reloaded` fare altını (`FHot`) sıfırlar: sayfa yeniden kurulunca eski döşemeler serbest kalır, sonraki boyama
    serbest döşemenin `Id`'sini okuyordu (ERPPlus erişim ihlali, map: `System.@UStrEqual`, Read of FFFFFFFF).
  - Bekleyen sayfa kaydı: `TRADDesktopView.Destroy` `FSaveTimer` açık ve `PageKey <> ''` ise `SavePage` çağırır.
    Masaüstü kipine gerek yok, onu form store'u `OnDestroy`'da yazar.
  - `Adres` (`TdxBreadcrumbEdit`): kök masaüstü, altında adı olan gruplar (`AddChild(Name, Başlık, ImageIndex)`).
    `Doldur` sonunda yeniden kurulur; silmeden önce seçim köke alınır.
  - Doğrulandı (`dxBreadcrumbEdit.pas`): `Selected := X` `OnPathSelected`'ı tetikler (`SetSelected` →
    `Changed([bcecSelection])` → `SelectionChanged`). Ağaçtan adrese eşleme `FSyncingAddress` ile korunur, yoksa
    ağaç ve adres birbirini çağırır.
- **Masaüstüne gönder (2026-12-09):** sayfa açıkken masaüstü gizli, ağaçtan sürükleyecek yer yok; kullanıcı ağacın ve
  sayfa kısayolunun sağ tık menüsünden ekler. `TRADDesktopView.PlaceShortcut` komutu `TRadDeskGrid.FreeCell` ile
  satır satır ilk boş hücreye koyar (sabit hücreye koyup `PlaceGroup` ile diğerlerini itmek yerine); aynı komut
  ikinci kez eklenmez, var olan seçilir. Ağaç öğesi `GonderOgesi` (GeriDugmesi deseni); sayfada seçenek
  `OnSendToDesktop` atanınca görünür, ağaç atar.
- **Ağaçtaki masaüstüne sürükle-bırak (2026-12-18):** ağacın masaüstü dalı bırakma yeridir; ağaçtan ve sayfadan
  gelen `TRADCommandDragObject` kabul edilir, `PlaceShortcut` ile konur. Sayfa döşemesi kendi sürüklemesindeyken
  görünümün dışına çıkınca (yalnız `CanSendToDesktop`) `BeginDrag(True)` ile VCL sürüklemesine döner;
  `DoStartDrag` `CreateId` nesnesini verir, görünüm kendi nesnesini geri kabul etmez.
  - Doğrulandı (`cxTL.pas`): `TcxTreeListController.DragDrop` kaynak `TBaseDragControlObject`'in `Control`'ü ağacın
    kendisiyse sürüklenen düğümleri bırakılan düğüme taşır (`DropTo` → `DoInternalMoveTo`). `OnMoveTo`'da
    `Done := True` bunu durdurur; `DoInternalMoveTo` olayı taşımadan önce sorar.
  - Boş masaüstünün kökü artık kaldırılmaz: bırakma yeri olmadan ilk kısayol sürüklenemezdi.
- **Çoklu seçim (2026-12-22):** menü girişi `ActionItems(Öğe)` üzerinde çalışır: öğe seçiliyse seçimin tamamı.
  "Masaüstüne gönder", ağaca sürükleme ve "Boyut" bunu kullanır. `OnSendToDesktop` imzası değişmedi, bir kez çağrılır;
  işleyici `SendTargets(AItem)` okur. `PlaceShortcuts` toplu ekler, `Changed` bir kez çalışır (tek geri alma adımı,
  tek kayıt). `TRADCommandDragObject.CreateIds`/`IdsIn` birden çok kimlik taşır.
- **Testler:** `test/unit/rad.desktop.menutree.Tests.pas` (41), runner `RunMenuTreeTests`; yalnız
  `rad.desktop` kullanır.

## Görünüm

`src/component/rad.desktop.view.pas`:

- `TRADDesktopView`:
  - Çizim ve önbellek.
  - Fare: tıklama, hover, sürükleme, bırakma.
  - Klavye.
  - Klasör paneli.
  - Düzenleme işlemleri: grup ekle, sil, yeniden adlandır, renk.
- `src/component/rad.desktop.theme.pas`: görünümle ilgili her şey tek birimde (kural "Few units",
  `.agents/rules/delphi-conventions.md`): tema ve GDI+ çizim yardımcıları (yuvarlak dikdörtgen, gölge,
  cam, klasör glifi), DevExpress tema renkleri, `TRadDeskPalette`, duvar kağıdı resimleri.
- Sağ tık menüleri ve diyaloglar DFM'dedir: `rad.desktop.dialogs.pas/.dfm`.
- Yeni kısayol seçicisinde aranabilir bir komut listesi vardır.

### DevExpress tema renkleri (2026-11-05)

- `TRadDeskSkin` (`rad.desktop.theme.pas`):
  - `TRadDeskSkin.TryResolve`: `@Primary`, `@Success`, `@Warning`, `@Danger`, `@Question` adlarını
    etkin DevExpress temasının paletinden çözer. Yöntem DevExpress'in kendi renk düzenleyicisinin
    yöntemidir (`TdxColorData.GetDisplayAlphaColor`); tema yokken DevExpress'in yedek renkleri gelir
    (`@Danger` = clRed). `#RRGGBB` ve `clRed` biçimleri de çözülür. `clDefault`: renk temaya bırakılır.
  - `TRadDeskSkin.Theme`: masaüstü temasını etkin temadan kurar. Açık/koyu, temanın içerik renginden
    seçilir; vurgu ve eğilim renkleri tema renkleridir.
  - `TRadDeskSkinWatcher`: `RootLookAndFeel` dinleyicisi. Tema, palet ya da NativeStyle değişince
    görünüm kendiliğinden yeniden çizilir.
- Grup ve widget rengi ad olarak saklanır (`colorName`); renk çizimde çözülür, yani kullanıcının temasını
  izler. Sayısal `color` eski kayıtlar için kalır; ad çözülürse ad kazanır.
- Varsayılan `ThemeKind = tkSkin`: masaüstü ayrıca seçilmeden uygulamanın temasına uyar. Görünüm
  penceresinde ilk seçenek "Programın teması (varsayılan)"; Koyu ve Açık sabit temalardır.
  `Settings.Theme = 2` eski kayıtlardan gelir, varsayılanla aynıdır.
- Temadan alınan renkler: içerik rengi (açık/koyu kararı, duvar kağıdı tabanı, cam panel), içerik yazı
  rengi (bütün yazılar), `@Primary` (duvar kağıdı tonu, ilk parıltı, odak, üzerine gelme, basma),
  `@Success` (ikinci parıltı, yükselen eğilim), `@Danger` (düşen eğilim), `@Warning` (bozuk komut), beşi
  birden (grup renkleri ve renk galerisinin ilk sırası).
- Grup rengi `TRadDeskColorForm` (DevExpress Office galerisi) ile seçilir; temanın adlı renklerinden biri
  seçilirse ad saklanır.

### Özel palet (2026-11-05)

- `TRadDeskPalette` (`rad.desktop.theme.pas`): masaüstünün her rengi bir özellik; `clDefault` temaya
  bırakır, yani palet temanın üstüne konan bir değişiklik kümesidir. Saydamlık rol başına temadan
  gelir; kullanıcı yalnız kutu opaklığını ayarlar.
- İki kaynak: `TRADDesktopView.Palette` (geliştirici, `ThemeKind = tkCustom`) ve Görünüm → "Özel"
  (kullanıcı, `Settings.Theme = 3`, `Settings.Palette` JSON). Sıra: tema → geliştirici paleti →
  kullanıcı paleti.
- Kutu içi yazı (`Text`), masaüstü yazısı (`WallText`) ve grup başlığı (`GroupTitle`) ayrı roller: koyu duvar
  kağıdı + açık kutu bir arada okunabilsin. `Title` widget değerleri için kalır.
- Düzenleme Görünüm penceresinin "Renkler" sekmesinde: satırlar rol tablosundan üretilir, renk seçimi
  `TdxColorEdit`; bir renk değişince tema "Özel"e geçer.
- Hazır renkler: Programın teması, Koyu, Açık ve kayıtlı şablonlar. Başka DevExpress skinlerinin
  listesi kaldırıldı (kullanıcı kararı 2026-11-15): masaüstü programın skinini izler.
  "Uygula" paleti doldurur; birkaç düzeltmeyle yeni palet olur.
- Skin teması (`TRadDeskSkin.Theme`) yüzeyleri skinin kendi çiziminden alır: duvar kağıdı cxGroupBox
  gövdesi, kutu başlık şeridi cxGroupBox başlığı, kutular içerik rengi. Grup renkleri ve odak halkası
  tek bir nötr gri (kullanıcı kararı 2026-11-15: varsayılanda vurgu rengi yok); bir gruba renk ancak
  kullanıcı verirse gelir. Önceden duvar kağıdına karıştırılıyordu; TheBezier "Blackberry Shake" paletinde
  (`@Primary` = `$F95959`) masaüstü pembe oluyordu.
- Şablonlar kullanıcıya özel, layout'la birlikte saklanır (`Settings.Templates`), en sade biçimde:
  `{"Mor":[2132,45435,...,216]}`; rol sırasıyla birer `TColor`, sonda kutu opaklığı, -1 "temaya bırak".
  Bu yüzden rol sırası değişmez, yeni rol yalnız sona eklenir; daha kısa (eski) bir şablonda eksik
  roller temaya kalır.
- `TdxColorDataHelper` DevExpress'te "for internal use" işaretlidir. Bir sürümde değişirse derleme
  hatası verir, sessizce yanlış renk vermez.

## Widget

- `src/core/rad.desktop.core.pas` (widget bölümü):
  - `TRadDeskWidgetData`: başlık, değer, alt metin, eğilim, liste, seri.
  - `IRadDeskWidgetProvider` ve kayıt.
  - Hazır sağlayıcı: `clock`.
- `src/vendor/tms/rad.desktop.script.pas`: script sağlayıcı. Bir paket script'indeki
  `<Kod>_Yenile(W)` yordamı veriyi doldurur. Script dili TMS'in desteklediği herhangi biri olabilir.

## Dosya kısayolu

`dkFile` öğesi bir dosya, klasör ya da programdır; `Target` tam yoldur. Kabuk tarafı
`TRadDeskFiles`'tadır (`rad.desktop.view`): durum ve ikon yol başına önbelleklenir, açma
`ShellExecuteEx` ile varsayılan fiildir. `OpenFile` sanaldır; test ve host başka türlü açabilir.
Eski bir sürüm `"file"` türünü tanımaz ve o öğeyi yüklemez; o sürüm düzeni kaydederse öğe kaybolur.

## Dashboard

`dkDashboard` öğesi `OnOpenDashboard` olayını tetikler. Dashboard bileşeni host tarafında açılır.
Masaüstü ExpressDashboards'a bağımlı değildir; RDS'de yönetici bu öğe türünü kapatabilir
(`AllowDashboards`).

## Entry Unit and Setup Call

- **Entry unit:** `rad.desktop`.
- **Re-exported types:**
  - `TRADDesktopView`
  - `TRadDeskLayout`, `TRadDeskGroup`, `TRadDeskItem`
  - `IRadDeskCommandSource`, `TRadDeskCommands`, `TRADCommands`
  - `TRadCommandSource`, `TRadDeskMenuTree`
  - `IRadDeskWidgetProvider`, `TRadDeskWidgetData`
  - `TRadDeskTheme`
- **Cannot be aliased:** Enum değerleri. Bunlar `const` olarak yeniden verilir (`dkShortcut`, `gsBox`
  vb.).
- **Setup call: yok (2026-11-09, kullanıcı kararı).** `TRadDesktop.Kur/EkleWidget/Kaydet/Sifirla/VarsayilanYap/Kapat`
  kaldırıldı:
  - Görünüm bir `IRadStateful` + `IRadStateAlways`: formun `TRadPropertiesStore.Items`'ına eklenir; seçimi
    store yapar. Kullanıcı düzeni formun kaydındaki `custom.<görünüm adı>` bölümüdür.
  - Şirket katmanı, o store'un `TRadAppStorage`'ında kullanıcısız `desktop\base` anahtarındadır
    (`TRadDeskStore(AStorage)`: `LoadBase`, `Combine`, `SaveBase`).
  - Komutlar formdaki `TRADCommands` (`Sources`, `OnAllow`) → `TRADDesktopView.Commands`.
  - Widget'lar görünümün kendi listesi: `RegisterWidget(AProvider)`; saat başta vardır.
  - Gecikmeli kayıt görünümde: `SaveDelayMs` sonra `TRadPropertiesStore.SaveFor(Self)`; `SaveNow` hemen yazar.
    "Sıfırla" (`DoResetLayout`) kullanıcı bölümünü bırakır, "Şirket varsayılanı yap" (`DoSaveAsBase`) `CanEditBase` ile.
  - Eski `desktop\user.<kullanıcı>` kaydı bir kez okunur, ilk kayıtta forma taşınıp silinir.
  - `TRadDesktop.MenuAgaci(ATree, AMenu, AImages, AOwner)` kalır.
- **Acceptance:** `src/test/unit/rad.desktop.view.Tests.pas` (`TDesktopStoreTests`) ve demo, Win32 + Win64.

## Uygulama notları ve ölçümler (2026-11-04)

Uygulandı. Testler Win32 ve Win64'te: çekirdek 33/33, görünüm + mağaza + facade 25/25, script widget 5/5.
Demo uygulaması `src/test/scratch/rad_desktop/DesktopDemo.exe -shot <klasör>` ile 7 ekran görüntüsü üretir.

- **Ölçüm** (1184×761 piksel, 200 kutucuk, 5 tekrarın ortalaması):
  - Sahnenin yeniden çizimi: Win32 87 ms, Win64 92 ms.
  - Yalnız hover ya da odak yenilemesi: 1,1 / 1,2 ms.
  - Sahne yalnız düzen ya da widget verisi değişince yeniden çizilir; widget verisinin `Signature`'ı
    karşılaştırılır. Saat bu yüzden saniyede bir değil, dakikada bir yeniden çizdirir.
- **Spec'ten sapmalar:**
  - "Düzenleme modu" yerine `Locked` özelliği var. Sürükleme Fences'teki gibi her zaman açıktır;
    `Locked` açıkken sürükleme ve düzenleme menüleri kapanır.
  - Menü ağacından masaüstüne sürükle-bırak (2026-11-15): `TRadDeskMenuTree` komut düğümü için
    `TRADCommandDragObject` (rad.commands) oluşturur; görünüm `DragOver`/`DragDrop` ile kabul eder ve
    kimliği `TRADCommands.IdOf` ile alır (aramayla aynı `menu:ÖğeAdı`). Kutu/klasör üstüne bırakılırsa
    oraya, boş yere bırakılırsa tek başına kısayol olur. Ağaç yabancı sürükleme nesnesini kendi üstüne
    kabul etmez, düğümler yer değiştirmez. `Locked` bırakmayı da kapatır.
  - Grup yüksekliği içeriğe göre otomatik hesaplanır; yalnız genişlik (`Cols`) saklanır.
- **DPI:** Pencereli bir kontrolde `CurrentPPI`, `GetDpiForWindow` değerini döndürür. Form `Scaled`
  değilse `ChangeScale`'in kaydettiği değer döner. Bu yüzden DPI testi `Scaled := False` ve
  `ChangeScale(144, 96, True)` kullanır. Bu, VCL'in `WM_DPICHANGED` sırasında yaptığı çağrının
  aynısıdır. `ScaleForPPI`, DPI-aware olmayan bir konsol uygulamasında hiçbir şey yapmaz (ölçüldü).
- **TMS script:** İstisna `raise Exception.Create(...)` ile değil, `Raise('mesaj')` ile atılır.
  İlki derlemede "method 'raise' expects 1 parameter" hatası verir.
- **İkon:** Masaüstü, ikonu `Images` listesinin kendi boyutunda çizer. Yüksek DPI'da net ikon için
  host'un SVG tabanlı bir `TVirtualImageList` vermesi gerekir. İkonu olmayan komut, baş harfli renkli
  bir kare olarak çizilir.
- **Paket derlemesi:** RadKon ve RadKonD depo içindeki geçici bir klasöre derlendi; kurulu BPL'lere
  dokunulmadı. MSBuild, birimlerin C++ başlıklarını (`rad.desktop*.hpp`) yine de
  `%PUBLIC%\Documents\Embarcadero\Studio\37.0\hpp\Win32` klasörüne yazdı.

## Kapsam dışı

- Birden çok sayfa ve sekmeli grup. İleride eklenebilir.
- Kullanıcının widget'ı kendi elle çizmesi (script'le `Canvas`'a çizim).
- DevExpress Dashboard'un kendisini açmak. Bu, host'un işidir.
