# rad-library bileşen kullanım kılavuzu

Bu dosya, kütüphanenin her bileşenini ve sistemini kaynak kodunu okumadan kullanabilmeniz için yazıldı.
Her bölümde şunlar var: hangi birimi `uses`'a ekleyeceğiniz, forma ne bırakacağınız, kurulum çağrısı,
gereken özellikler ve olaylar, tuzaklar, ayrıntılı spesifikasyonun yeri.

- **Kural:** `.agents/rules/component-usage-guide.md`. Bir bileşenin kullanımı değişince bu dosya aynı commit'te güncellenir.
- **Kaynak:** Bilgiler kodun interface bölümünden alındı. `DOĞRULANMADI:` yazan yer çalıştırılarak denenmedi; kullanmadan önce deneyin.
- **Kılavuz yetmezse:** Kaynağa bakın ve öğrendiğinizi buraya ekleyin.
- **Başka projeden okumak:** ERPPlus gibi bir projeden bu dosyaya `.rad` hub'ı üzerinden ulaşın: `settings.json` → `kits.rad-library.path` → `docs/kullanim-kilavuzu.md`.

## Paketler

| Paket | Tür | İçerik |
|---|---|---|
| `RadKon` | Çalışma zamanı | Çekirdek ve bileşenlerin çoğu. Hostlar bunu kullanır. |
| `RadKonD` | Tasarım zamanı | Palet kaydı ("RadKon" sekmesi), özellik editörleri ve IDE'nin **RadMenü** menüsü. IDE'ye kurulur, RadKon'u çeker. RadMenü > **Listedeki birimleri IDE ile kaydet**: etkin projenin deposundaki `analysis/ide-kaydet.txt` listesindeki birimleri (`src/ERP/Crm/md.crm` ya da `md.crm.pas`) açar, tasarımcıya kaydettirir, raporu `analysis/ide-kaydet.rapor.txt`'ye ve Messages penceresine yazar (`Rad.Ide.TopluKaydet`). |
| `RadScriptTms` | Çalışma zamanı | Script motoru (TMS Scripter). KP'ye yeter. |
| `RadScriptTmsDesign` | Çalışma zamanı + IDE | Script tasarımcısı, IDE, paket yöneticisi, form özelleştirme oturumu. ERP'ye kurulur. |

Bazı birimler hiçbir pakette değildir (`rad`, `rad.worker`, `rad.date`, `rad.searchexpr`, `help.*` ...).
Bunları projeye kaynak olarak ekleyin; ilgili bölümde ayrıca yazıyor.

Bütün kütüphane, hostlar gibi `{$Q+}` ve `{$R+}` açıkken test edilir.

## İçindekiler

1. ERP masaüstü, komutlar ve arama: `TRADCommands`, `TRADDesktopView`, `TRadDeskSkin`, `TRadSearchBox`
2. Form durumu ve form özelleştirici: `TRadAppStorage`, `TRadPropertiesStore`, `TRadFormState`, `TRadFormCustomizer`
3. Veritabanı katmanı: `TRadConnection`, `TRadQuery`, `TRadUnitOfWork`, `TRadEventHandler`, `TRadFieldCascade`, `rad.sqlfilter`, `rad.searchexpr`, özel alanlar, `Help.DB`/`Help.uni`
4. DevExpress editörleri ve diğer görsel bileşenler: lookup/combo zinciri, check combo, `TRadSvgImageList`, `TRadPermission`, `TRadActionList`, form yaratma (`TFormHelper`, `TFormFactory`), `TRadFormTabs`
5. Script sistemi: host tarafı kurulum
6. e-Belge: `rad.ebelge` (`TUblInvoice` ve parçaları, `TRadEBelge` entegratör bileşeni)
7. Çekirdek servisler: `rad`, `rad.core`, `rad.cache`, `rad.config`, `rad.cipher`, `rad.cmd`, `rad.eventbus`, `rad.thread`, `rad.worker`, tarih, yardımcılar
8. Kodda bulunan ve henüz düzeltilmemiş hatalar

## ERP masaüstü, komutlar ve arama

Üç bileşen birlikte çalışır: **`TRADCommands`** uygulamanın komut kataloğudur. **`TRADDesktopView`** bu
komutlardan kısayol kutucukları çizer, **`TRadSearchBox`** de bir metin kutusunu komut aramasına çevirir.
Üçü de forma bırakılır (RadKon paleti) ve birbirine Object Inspector'dan bağlanır.

### TRADCommands — komut kataloğu

- **Birim / paket:** `rad.commands` (RadKon). `rad.desktop` ve `rad.search` de `TRADCommands` adını dışa verir.
- **Kurulum (DFM):**
  1. Forma `TRADCommands` bırakın, örneğin adı `Commands` olsun.
  2. `Sources` listesine öğe ekleyin: her öğede `ActionList` ve/veya `Menu` doldurun.
     - `Prefix` boş kalırsa eylemlerin kimliği `act:<EylemAdı>`, menü öğelerininki `menu:<ÖğeAdı>` olur.
  3. `OnAllow` olayına yetki kontrolünü yazın:

```pascal
procedure TfrmMain.CommandsAllow(Sender: TObject; const AId: string; var AAllowed: Boolean);
begin
  AAllowed := Yetkili(AId);   // hostun yetki fonksiyonu; AId 'act:actFatura', 'menu:miYedek'...
end;
```

- **Koddan kaynak:** `Commands.AddSource(TRadDeskCmdSource.Create(Cmds))`. `rad.cmd`'in `ICmds`
  komutları için `Describe(Ad, Başlık, Kategori)` ile başlık verilir. `RemoveSource(Önek)` kaynağı çıkarır.
- **Çalıştırma ve sorgu:**
  - `Execute(Id)` yetkiyi yeniden sorar, komutu çalıştırır, `OnExecuted` olayını tetikler ve sayacı artırır.
  - `Resolve(Id, Bilgi)` şunlardan birini döner: `crOk`, `crMissing`, `crDenied`, `crHidden`.
  - `All` görünür ve izinli komutları kategoriye, sonra başlığa göre sıralı verir.
- **Arama:**
  - `Search(Metin)` ve `Frequent(N)` sonuçları `TRadSearchHits` olarak döner.
  - Cari, stok gibi başka kaynaklar `Commands.Engine.Add(IRadSearchProvider)` ile eklenir. `Engine.Clear` çağırmayın: komut kaynağını da siler.
- **Kullanım sayacı:**
  - Girişten sonra `Commands.Usage.Assign(KayıtlıSayaçlar)` ile yükleyin.
  - Sayaç değişince `OnUsageChange` tetiklenir; saklamayı orada yapın.
  - Sayacın anahtarı `TRADCommands.UsageKey(Id)` = `'cmd|' + Id`.
  - Uygulama her çalıştırmayı zaten kendisi sayıyorsa (`Application.OnActionExecute`), `CountUsage := False` yapın.
- **Menü öğesinin kimliği:** `IdOf(MenuItem)` kaynaklardaki bir menünün komut öğesi için `'menu:ÖğeAdı'` döner. Grup, adsız öğe ya da kaynak olmayan menünün öğesi için `''` döner. Sürükleme nesnesi `TRADCommandDragObject` menü ağacından masaüstüne bunu taşır: `Create(Kontrol, MenuItem)` ya da `CreateId(Kontrol, Kimlik)`; alan taraf `IdIn(Commands)` ile kimliği alır (`CreateId`'de `Item` nil).
- **Yenileme:** Menü, yetki ya da şirket değişince `Invalidate` çağırın. Arama dizini sıfırlanır ve bağlı masaüstü yeniden çizilir.

| Üye | Ne yapar |
|---|---|
| `Sources: TRADCommandSources` | Öğeler: `ActionList`, `Menu`, `Prefix`. Aynı önekli öğeler tek kaynakta birleşir. |
| `SearchCaption: string` | Arama sonuçlarında komut grubunun başlığı; varsayılan 'Komutlar'. |
| `CountUsage: Boolean` (default True) | `Execute` ve arama kutusundan çalıştırma kullanım sayacını artırır. |
| `OnAllow`, `OnExecuted`, `OnUsageChange` | Yetki; çalıştırıldı bildirimi (log için); sayaç değişti. |
| `AddChangeListener/RemoveChangeListener(TNotifyEvent)` | Kaynaklar değişince ya da `Invalidate`'te haber alır. Masaüstü bunu kendisi kullanır. |
| `Catalog: TRadDeskCommands` | Çekirdek katalog (`rad.desktop.commands`); `SplitId`, `MakeId` sınıf metotları burada. |

**Dikkat:**
- Önek kısayolun kimliğine yazılır. Sonradan değiştirmek kayıtlı kısayolları "bozuk" gösterir.
- Bir ActionList ya da Menu yok edilince, `Sources`'taki öğe kendiliğinden nil olur ve katalog yeniden kurulur.
- Kaynaklar `Loaded`'da kurulur; başka bir formdaki listeye verilen referans da yüklemede çözülür.
- Komut adı, liste ya da menü içindeki bileşen `Name`'idir. Adı değişen bir eylem masaüstünde bozuk kutucuk olarak görünür; sessizce kaybolmaz.
- Spesifikasyon: `docs/specs/rad.commands.md`.

### TRADDesktopView — ERP masaüstü

- **Birim / paket:** Giriş birimi `rad.desktop`; bütün tipleri ve sabitleri dışa verir. Görünüm `rad.desktop.view` biriminde (RadKon).
- **Kurulum (DFM, kod yok):**
  1. Forma `TRADDesktopView` ve bir `TRadPropertiesStore` bırakın.
  2. `Commands` özelliğini forma bıraktığınız `TRADCommands`'a, `Images` özelliğini kısayol ikonlarının listesine bağlayın.
  3. Görünümü store'un `Items`'ına ekleyin (`Properties` boş). Kullanıcının düzeni formun kaydına, şirket
     düzeni o store'un `TRadAppStorage`'ına (`desktop\base`) yazılır. Kullanıcı `TRadAppStorage.User`'dan gelir.
  4. Widget eklemek için:

```pascal
uses rad.desktop;

Desktop1.RegisterWidget(TRadDeskFuncWidget.Create('ciro', 'Günlük ciro', dsWide, 60000,
  procedure(ASettings: string; W: TRadDeskWidgetData)
  begin
    W.Value := '₺1,28 M';
    W.Trend := dtUp;
    W.AddPoint(12.5);
  end));
```

- Görünümün düzen metotları:
  - `SaveNow`: bekleyen değişikliği hemen yazar.
  - `DoResetLayout`: kullanıcının düzenini bırakır, şirket düzenine döner (menüdeki "Sıfırla").
  - `DoSaveAsBase`: o anki düzeni şirket katmanı olarak kaydeder (menüdeki "Şirket varsayılanı yap", `CanEditBase`).
  - `RegisterWidget(Provider)`: widget türü ekler; saat başta vardır. `Widgets` görünümün kendi listesidir.
- **Menü ağacı:** `TRadDesktop.MenuAgaci(TreeList, MainMenu, Images, Owner)` bir `TRadDeskMenuTree` döner.
  - Girişten ve her yetki/menü değişikliğinden sonra `Doldur` çağırın.
  - **Sıra menünün sırasıdır:** `Doldur` ağacın sütun sıralamasını temizler (DFM'de `SortOrder` kalmış olsa da) ve `Bagla` başlıktan sıralamayı kapatır.
  - `Suz(Metin)` filtreler.
  - Çift tıklama ya da Enter, menü öğesinin `Click`'ini çalıştırır. Tek tıklama yalnız grubu açıp kapatır.
  - Adı olan, etkin bir komut düğümü masaüstüne sürüklenebilir. Bırakılan yer bir kutu ya da klasörse kısayol oraya eklenir, boş yerse tek başına bir kısayol olur. Grup düğümü sürüklenmez; düğümler ağaç içinde yer değiştirmez.
  - **Ağaçtaki masaüstüne bırakma:** komut düğümü ya da `Sayfa`'daki bir kısayol (görünümden dışarı sürüklenince)
    ağacın masaüstü dalına (kök ya da altındaki herhangi bir düğüm) bırakılabilir; kısayol masaüstünde ilk boş
    hücreye konur (`PlaceShortcut`, zaten varsa eklenmez). Menü düğümüne bırakılmaz. Masaüstü boşken de kök görünür.
  - `Bagla` ağacın `DragMode`'unu `dmAutomatic` yapar ve `OnBeginDragNode`/`OnStartDrag`/`OnDragOver`/`OnDragDrop`/
    `OnMoveTo`'yu zincirler; `Coz` hepsini geri verir. `OnMoveTo` her zaman `Done := True` yapar: cxTreeList
    bırakmadan sonra düğümleri taşımasın.
  - Kısayolun kimliği, görünümün `Commands`'ı üzerinden alınır. Ağacın menüsü `Commands.Sources`'ta değilse bırakma kabul edilmez.
  - **Masaüstü ağaçta:** `MenuAgaci(...).Masaustu := DesktopView1;` ve `MasaustuBasligi := 'ERP Plus';` (boşsa
    `Application.Title`). Masaüstü ilk kök düğüm olur. Kutular ve klasörler alt düğüm; kısayol, dosya ve pano
    yaprak. Sıra ekrandaki yerdir: satır, sonra sütun. Widget, eksik ya da yetkisiz kısayol ve içi boş kalan grup
    görünmez; kök boş masaüstünde de görünür (bırakma yeri).
  - Masaüstü düğümü çift tıklama/Enter ile görünümün `ExecuteItem`'ı üzerinden çalışır (yetki ve `OnExecute`
    dahil). Sürüklenmez.
  - Masaüstü değişince ve `LoadState`'te ağaç kendini yeniden kurar (`AddLayoutListener`, sıraya alınarak).
    Başlığı değiştirdikten sonra `Doldur` çağırın.
  - İlk `Doldur`'da bütün gruplar kapalıdır; sonraki `Doldur`'lar kullanıcının açtıklarını korur.
  - **Tuzak:** aynı adlı iki klasörün açık/kapalı durumu birlikte hatırlanır (anahtar başlık yoludur).
  - **Menü sayfaları:** forma masaüstünün yanına (aynı `Parent`) ikinci bir `TRADDesktopView` koyun, `Commands`'ını
    verin ve `MenuAgaci(...).Sayfa := DesktopView2;` yapın. Ağaçta grup seçilince çocukları bu görünümde döşeme olur:
    alt menü klasör (`dkPage`), komut kısayol. Klasör döşemesi açılınca ağaçta o menü seçilir. Yaprak seçilince üst
    grubunun sayfası açılır ve yaprağın döşemesi seçili gelir. Masaüstü düğümü masaüstünü geri getirir; ağaç iki
    görünümün `Visible`'ını kendisi değiştirir. İkisini aynı yere koyun (aynı panelde, ikisi de `alClient`);
    `Parent`'ları farklı olsa da ağaç biri görünürken ötekini gizler.
  - Ayar `Layout.Settings.MenuPages` (varsayılan açık): masaüstünün görünüm diyaloğunda "Menü sayfaları". Kapalıysa
    ağaç sayfasız eski davranıştadır.
  - Sayfanın düzeni kullanıcıya özeldir ve masaüstününkiyle aynı çalışır (ekle, taşı, sil, "Düzeni sıfırla",
    "Şirket düzeni olarak kaydet"); anahtar `desktop\pages\<grubun Name'i>`. Menüye sonradan eklenen öğe sayfaya
    gelir, kullanıcının sildiği gelmez.
  - **Tuzaklar:** `Sayfa`'yı `TRadPropertiesStore.Items`'a eklemeyin (durumunu ağaç yükler; store yoksa
    `TRadAppStorage.Default` kullanılır, `Loaded`'daki "store yok" uyarısı bu görünüm için beklenir). Adı olmayan
    grup ve komut sayfada yer almaz. Sayfanın görünüm ayarı masaüstününkidir; sayfada "Görünüm" menüsü yoktur.
    Kayıt `SaveDelayMs` gecikmesiyle yazılır; bekleyen kayıt görünüm yok edilirken (form kapanınca) yazılır.
  - **Geri:** `Geri` gösterilen yerin (menü grubu; yaprakta kendi grubu) ağaçtaki üst menüsüne, en üstte masaüstüne
    gider; masaüstündeyse ya da gidemezse `False`. `GeriVar`: üst yer var mı. Geçmiş tutulmaz, ileri yoktur.
  - **Tuşlar:** Backspace, Alt+Sol, Alt+Yukarı ve farenin geri tuşu `Geri`'dir. Ağaçta da, `Masaustu` ve `Sayfa`
    görünümlerinde de çalışır: ağaç görünümlerin `OnBack`'ini kendine bağlar, ağacın `WindowProc`'una kanca takar
    (`Coz` geri verir). Görünümden gidilince gizlenen görünümdeki odak gösterilene geçer.
  - **Düğme:** DFM'ye bir `TcxButton` koyun, `GeriDugmesi := btnGeri;` yapın. `OnClick`'ini ve `Enabled`'ını ağaç
    yönetir; düğmeye kendi `OnClick`'inizi yazmayın.
  - **Masaüstüne gönder:** ağacın sağ tık menüsüne (`TcxTreeList.PopupMenu`) bir `TMenuItem` koyun,
    `GonderOgesi := miMasaustuneGonder;` yapın; `OnClick` ve `Enabled` ağacındır. Odaktaki adlı, etkin komutu
    `Masaustu`'ya kısayol olarak ilk boş hücreye koyar; masaüstü gizliyken de (sayfa açıkken) çalışır. Koddan:
    `MasaustuneGonder: Boolean`, `MasaustuneGonderVar: Boolean`. `Sayfa`'daki kısayolun sağ tık menüsünde aynı
    seçenek kendiliğinden çıkar (ağaç `OnSendToDesktop`'u bağlar). Komut zaten masaüstündeyse eklenmez, var olan
    seçilir. Döşeme çoklu seçimin parçasıysa seçilen kısayolların hepsi gider (klasörler atlanır); seçimi ağacın
    masaüstü dalına sürüklemek de aynıdır. Hepsi tek "Geri al" adımıdır. Grup, `Locked` ya da `Commands`'ı olmayan masaüstünde seçenek pasiftir.
  - **Adres çubuğu:** DFM'ye bir `TdxBreadcrumbEdit` koyun (`Properties.Images` ağacınkiyle aynı liste,
    `Properties.PathEditor.Enabled = False` önerilir: yol düğüm adlarıyla yazılır, kullanıcı için anlamsız) ve
    `Adres := dxBreadcrumbEdit1;` yapın. Kök masaüstüdür (`MasaustuBasligi`), altında adı olan menü grupları
    (görünen ad başlık). Ağaçta seçilen yer adreste, adreste seçilen yer ağaçta seçilir.
    Adres her `Doldur`'da yeniden kurulur; `OnPathSelected` zincirlenir, `Adres := nil` geri verir.
  - **Tuzaklar:** adı olmayan grup adreste yoktur (alt grupları da), `Geri` onu atlar. Adres yetkili tam menüyü gösterir;
    süzme sırasında gizli bir yer seçilirse ağaç yerinde kalır.
- **Script widget'ları:** `TRadDeskScriptWidgets` (`rad.desktop.script`, RadScriptTms) kütüphane scriptlerini widget olarak yükler.
  - `Create`, ardından `Load(ScriptStore, Desktop1.Widgets)`.
  - Her `<Kod>_Yenile(W)` rutini `script:<Kod>` widget'ı olur.

| Yayımlanmış | Varsayılan | Ne yapar |
|---|---|---|
| `Commands: TRADCommands` | nil | Kısayollar bunun üzerinden çözülür ve çalışır. |
| `Images: TCustomImageList` | nil | Komutların `ImageIndex`'i bu listeden çözülür. `TcxImageList`'teki SVG'ler `IconSize`'da çizilir; bitmap'ler kendi boyunda kalır. |
| `IconSize` | 32 | Kısayol ikonu boyutu (96 DPI pikseli). Kullanıcının seçimi (`Settings.IconSize`) bunu ezer. Büyük (2×2) kısayolda iki katı. |
| `ThemeKind` | `tkSkin` | `tkSkin`: DevExpress temasını canlı izler. Diğerleri `tkDark`, `tkLight`, `tkCustom`. |
| `Palette: TRadDeskPalette` | hepsi `clDefault` | Her renk bir özellik; `tkCustom`'da kullanılır. `clDefault` rengi temaya bırakır. |
| `Wallpaper: TPicture` | boş | Geliştiricinin duvar kağıdı. |
| `CellSize` | 48 | 96 DPI'da ızgara hücresi; bir kutucuk iki hücre. |
| `Locked` | False | Sürükleme ve düzen menüsü kapanır. |
| `Effects` | `deAuto` | Uzak masaüstü oturumunda bulanıklığı kapatır ve yenilemeyi seyrekleştirir. |
| `AllowDashboards` | True | Dashboard kutucukları eklenebilir. |
| `AllowFiles` | True | Kullanıcı masaüstüne dosya, klasör ve program ekleyebilir. False kayıtlı dosya kısayollarını da gizler ve Gezgin'den bırakmayı kapatır. |
| `CanEditBase` | False | Menüde "Şirket varsayılanı yap" görünür (yöneticiler için). |
| `OnExecute(Sender, Item, var Handled)` | | Kısayolu (dosya kısayolu dahil) kendiniz çalıştırmak için. |
| `OnOpenDashboard(Sender, Item)` | | Dashboard kutucuğu açılınca. |
| `OnChange`, `OnConfirm`, `OnContextMenu` | | Düzen değişince, onay sorulacakken, sağ tıkta. |
| `OnBack(Sender)` | | Backspace, Alt+Sol, Alt+Yukarı ya da farenin geri tuşu. Atanmamışsa tuş görünümde kalır. Menü ağacı kendisi atar. |
| `OnSendToDesktop(Sender, Item)` | | Atanınca kısayol kutucuğunun menüsünde "Masaüstüne gönder" çıkar. Çoklu seçimde de bir kez, tıklanan öğeyle çağrılır: gönderilecek komutların hepsi `SendTargets(Item)`'dır, hedefe `PlaceShortcuts` ile konur. Menü ağacı `Sayfa`'ya kendisi atar. |

Koddan kullanılan metotlar:
- Seçim: `ActionItems(Öğe): TArray<TRadDeskItem>` (öğe seçiliyse seçimin tamamı, değilse kendisi),
  `SendTargets(Öğe): TArray<string>` (bunların gönderilebilir komutları), `ResizeItems(Öğeler, Boyut)`,
  `PlaceShortcuts(Kimlikler): Integer` (ilk boş hücrelere, tek değişiklik; eklenen sayısını döndürür).
- Grup ve kutucuk ekleme: `NewGroup`, `AddShortcuts(Grup, Kimlikler)`, `AddLooseShortcuts`, `AddFiles(Grup, Yollar)`, `AddLooseFiles(Yollar, Hücre)`, `AddWidget`, `AddDashboard`.
- `PlaceShortcut(Kimlik): Boolean`: komutu ilk boş hücreye koyar, başka simgeyi itmez. Zaten masaüstündeyse onu seçer, `False`; `Locked` iken `False`.
- `DropFiles(Yollar, Nokta)`: Gezgin'den bırakılan dosyaları ekler; `Locked` ya da `AllowFiles = False` iken bir şey yapmaz.
- Geri al: `Undo`, `Redo`, `CanUndo`, `CanRedo`, `ClearUndo`.
- Seçim: `IsSelected(Kimlik)`, `SelectedItems`, `SelectItems(Kimlikler)`, `SelectAll`, `RemoveItems(Öğeler)` (tek onayla).
- `AddFrequent(Hücre)`: en çok çalıştırılan 8 komuttan "Sık kullanılanlar" kutusu; hiç kullanım yoksa nil.
- `AlignIcons(Sıra = ioTopDown, YalnızSeçilenler = False)`: ikonları hizalar; `ioLeftRight` satır satır dizer. `SelectedIconCount`: seçili olup masaüstünde ikon olarak duran öğe sayısı. `RevealItem(Öğe)`: dosya kısayolunun dosyasını Gezgin'de seçili gösterir.
- Diğerleri: `RemoveGroup`, `RemoveItem`, `RefreshAllWidgets`, `EditAppearance` (Görünüm penceresi), `ApplySettings(TRadDeskSettings)`, `SaveSnapshot(PngDosyası)`.
- Düzeni kodla değiştirdiyseniz `Changed` çağırın (`OnChange` tetiklenir, kayıt zamanlanır). Yalnız veri ya da yetki değiştiyse `Rebuild` yeter.

**Dikkat:**
- Görünüm store'un `Items`'ında listelenmezse düzen saklanmaz. Uyarı olarak `Loaded` sırasında TSynLog'a `rad.desktop <Ad>: no TRadPropertiesStore lists it in Items` yazılır, kullanıcıya bir şey gösterilmez. ERPPlus'ta form store'suz yeniden yazılınca bu yüzden hiçbir değişiklik kaydedilmedi.
- Konumlar piksel değil, ızgara hücresidir; çözünürlük ya da DPI değişince düzen bozulmaz.
- Kayıt değişiklikten `SaveDelayMs` (1,5 sn) sonra yapılır; form kapanınca da store kaydeder. Store'suz menü sayfası
  bekleyen kaydını yok edilirken kendisi yazar.
- Eski sürümün `desktop\user.<kullanıcı>` kaydı bir kez okunur, ilk kayıtta forma taşınır ve silinir.
- Widget'ların `Fetch`'i ana iş parçacığında çalışır. Hata veren widget yalnız kendi kutucuğunda hata gösterir.
- Kütüphane `{$Q+}` ve `{$R+}` açık hostlarda test edilir; ERPPlus da böyle derlenir.
- Kullanıcının görünüm ayarları (tema, arka plan, renkler, şablonlar, yazı) düzenle birlikte saklanır ve kullanıcıyı her makineye izler.
- Görünüm → Genel, `TRadDeskSettings` alanları:
  - Arka plan "Tema (düz renk)" (`bkThemeFlat`): temanın duvar kağıdı renginin tek, düz hâli. Geçiş ve parıltı yoktur; skin değişince renk de değişir.
  - `FontName`: boşsa görünümün `Font.Name`'i kullanılır; makinede kurulu olmayan yazı tipi de görünümün yazı tipine düşer.
  - `FontSize`: 9-24 arası kısayol yazısı boyutu; 0 varsayılandır (12). Masaüstündeki diğer bütün yazılar bununla aynı oranda büyür.
  - `CaptionBold`: kısayol yazısı kalın.
  - `CaptionPlate`: duvar kağıdındaki kısayol yazısının arkasına yumuşak bir zemin. Koyu yazıya açık, açık yazıya koyu zemin çizilir.
- Duvar kağıdındaki kısayol yazısının gölgesi yazının tersidir: koyu yazıya açık, açık yazıya koyu. Önceden her zaman siyahtı ve açık duvar kağıdında yazıyı çift gösteriyordu.
- **İkon boyutu:** Görünüm → Genel → "İkon" (Varsayılan / 16 / 24 / 32 / 48; `TRadDeskSettings.IconSize`, 0 = bileşenin `IconSize`'ı).
  - 16×16 bir `TcxImageList`'teki SVG ikonlar seçilen boyutta bozulmadan çizilir (`TdxImageDrawer.DrawImage`, `TcxButton`'ın `SVGOptions`'ındaki yol). Bitmap ikonlar büyütülmez, kendi boylarında ortalanır.
  - Dosya kısayolları Windows'un ikonunu kullanır; Windows yalnız 16/32/48 verir, 24 seçilince dosya ikonları 16 kalır, büyük kutucukta en çok 48 olur.
  - İkonun altında en az bir satır yazı yeri kalır; kutucuk buna yetmeyecek kadar küçükse ikon küçülür. Uzun başlık önce küçülür, sonra tam satırlarla kesilir (üç nokta); yarım satır çizilmez.
- **Kısayol boyutu:** sağ tık → Boyut (Küçük 1×1 / Geniş 2×1 / Büyük 2×2), widget'lardaki gibi. Büyük kısayol ikonu iki kat çizer; masaüstündeki tek ikon da 4×4 hücre kaplar. Tek bir ikona ayrı piksel boyutu bilerek yok: aynı satırdaki başlıkları farklı yüksekliklere iterdi.
- **Açma: çift tıklama.** Kısayol, dosya, widget ve klasör grubu Windows masaüstündeki gibi çift tıklamayla açılır; tek tıklama yalnız seçer. Görünüm → Genel → "Tek tıklamayla aç" (`TRadDeskSettings.SingleClick`) tek tıklamaya döndürür. O kipte çift tıklamanın ikinci basışı bir şey yapmaz, form iki kez açılmaz. Enter her iki kipte de açar.
- **Geri al:** Ctrl+Z geri alır, Ctrl+Y (ya da Ctrl+Shift+Z) yineler; masaüstü menüsünde de "Geri al" ve "Yinele" var.
  - Son 20 düzen değişikliğini kapsar: taşıma, ekleme, kaldırma, yeniden adlandırma, renk, görünüm ayarları ve "Varsayılana dön". Geri alınan değişiklik de kaydedilir.
  - Geçmiş `LoadState`'te (form açılınca) sıfırlanır; `Locked` iken geri alma da kapalıdır.
  - Düzeni kodla değiştirip `Changed` çağırırsanız o da bir adım olur. Yalnız `Rebuild` çağırırsanız geri almanın başlangıç noktası eski kalır; `ClearUndo` ile yenileyin.
  - Host formun ana menüsünde Ctrl+Z kısayolu varsa tuşu form önce alır; masaüstü menüsü yine çalışır.
- **Çoklu seçim** (Windows masaüstü gibi):
  - Ctrl+tık ekler ya da çıkarır; tık tek öğe seçer; boş masaüstünden sürükleyince çizilen çerçeve dokunduğu kutucukları seçer (Ctrl ile eskilerine ekler). Ctrl+A hepsini seçer, Esc bırakır, ok tuşları seçimi taşır.
  - Seçili bir kutucuğu sürüklemek hepsini taşır; hayaletin köşesinde sayı görünür.
    - Kutuya, klasöre ya da açık panele bırakılırsa hepsi oraya girer.
    - Boş masaüstüne bırakılırsa her biri birbirine göre yerini korur; kutudan çıkanlar ikon olur.
    - Tek başına bir ikonun üzerine bırakılırsa hepsi onunla birlikte yeni bir klasör olur.
  - Delete ya da sağ tık → "Seçilen N öğeyi kaldır" tek onayla siler. Seçim dışındaki bir kutucuğa sağ tık önce onu seçer.
- **Sık kullanılanlar:** masaüstü menüsü → "Sık kullanılanlar grubu ekle". `Commands`'ın kullanım sayılarından en çok açılan 8 komutla bir kutu kurar. Kendini güncellemez: anlık bir kopyadır, kullanıcı onu her kutu gibi düzenler.
- **Simgeleri hizala:** masaüstü menüsünde bir alt menü. Tek başına duran ikonları, durdukları alanın sol üstünden başlayarak çift hücrelere dizer; kutuların üstüne binmez, kutu ve klasörlere dokunmaz.
  - "Yukarıdan aşağıya" (`ioTopDown`): sütun sütun; sütun pencerenin altında biter. İkonlar önce soldakinden, sonra üsttekinden alınır.
  - "Soldan sağa" (`ioLeftRight`): satır satır; satır ızgaranın sağ kenarında biter. İkonlar önce üsttekinden, sonra soldakinden alınır.
  - "Seçilenleri ..." iki seçenek: yalnız seçili ikonlar dizilir, seçilmeyen ikonlar yerinde kalır ve onların da üstüne binilmez. En az iki seçili ikon olunca görünür; seçili bir ikona sağ tıklayınca da "Seçilenleri hizala" çıkar. Kutunun içindeki seçili kutucuklar hizalanmaz: önce masaüstüne sürüklenmeleri gerekir.
- **Dosya kısayolları** (`dkFile`, `Target` = tam yol):
  - Eklemek için masaüstünde ya da bir grupta sağ tık → "Dosya ekle..." (çoklu seçim) ya da Gezgin'den sürükleyip bırakın. Gruba bırakılan gruba, boş yere bırakılan tek başına ikon olur.
  - Çift tıklama dosyayı Windows'un varsayılan programıyla açar (`ShellExecuteEx`, varsayılan fiil): Excel, PDF, klasör, `.exe`, `.lnk`. Açılamazsa hatayı Windows gösterir.
  - Başlık uzantısız dosya adıdır; klasör adının tamamı kalır. Yeniden adlandırılabilir. İpucunda tam yol görünür.
  - Kullanıcı profilinin (ya da Public) altındaki yol `%USERPROFILE%\...` olarak saklanır; düzen kullanıcıyla başka makineye gidince orada da bulunur. Açarken, ikon ve durum için değişken açılır (`TRadDeskFiles.Portable`/`Expand`).
  - Sağ tık → "Dosyanın konumunu aç": Gezgin dosya seçili açılır; dosya yoksa en yakın var olan klasör açılır.
  - İkon Windows'un ikonudur, sistem boyutlarından (16/32/48) kutucuğa sığan en büyüğü, büyütülmeden çizilir.
  - Bulunamayan dosya türünün ikonuyla, soluk ve "!" işaretiyle çizilir; silinmez (USB bellek geri takılabilir).
  - Ağ yolları (`\\sunucu\...`, ağ sürücüsü) diskte aranmaz, her zaman var sayılır. Kopan bir paylaşım her çizimde arayüzü dondurmasın diye.
  - Durum ve ikon önbelleklenir; dosya açılınca o yol yeniden kontrol edilir.
  - Yönetici olarak çalışan ERP'ye normal Gezgin'den bırakma da çalışır (UIPI için `WM_DROPFILES` izni pencereye verilir).
- Spesifikasyon: `docs/specs/rad.desktop.md`.
### TRadDeskSkin — DevExpress skin renkleri

Uygulamanın DevExpress skin'inden renk okur. Masaüstü kullanır, ama her form kullanabilir.

- **Birim / paket:** `rad.desktop` (giriş birimi; `TRadDeskSkin` ve `TRadDeskSkinColor`'ı dışa verir). Kod `rad.desktop.theme` biriminde (RadKon).

```pascal
uses rad.desktop;

var
  C: TRadDeskSkinColor;
  Renk: Cardinal;
begin
  for C in TRadDeskSkin.PaletteColors do       // aktif skin'in paleti; WXI'de 'Primary Background 0', 'Red'...
    Memo1.Lines.Add(C.Name + ' = ' + ColorToString(C.Color));
  Renk := TRadDeskSkin.ColorOf('@Danger', $FFFF0000);   // ARGB
end;
```

| Üye | İmza | Ne yapar |
|---|---|---|
| `PaletteColors` | `class function PaletteColors: TArray<TRadDeskSkinColor>; overload; static;` | Aktif skin'in aktif paletindeki renkler, paletteki sırayla. |
| `PaletteColors` | `class function PaletteColors(APainter: TcxCustomLookAndFeelPainter): TArray<TRadDeskSkinColor>; overload; static;` | Aynısı, etkin olmayan bir skin'in painter'ı için. |
| `TRadDeskSkinColor` | `record Name: string; Color: TColor; end` | Palet rengi: adı ve değeri. |
| `TryResolve` | `class function TryResolve(const AName: string; out AArgb: Cardinal): Boolean; static;` | `'@Primary'`, `'#RRGGBB'`, `'#AARRGGBB'` ya da `'clRed'` → ARGB. |
| `ColorOf` | `class function ColorOf(const AName: string; AFallback: Cardinal): Cardinal; static;` | Çözülmezse `AFallback`. |
| `NameOf` | `class function NameOf(AColor: TColor): string; static;` | Renk o an bir `@` adının gösterdiği renkse o ad, değilse ''. |
| `FillGallery` | `class procedure FillGallery(var ASet: dxCore.TColors); static;` | DevExpress Office renk galerisine skin renklerini koyar. Tema satırı (açık ve koyu tonlarıyla): içerik, yazı, grup kutusu başlığı, duvar kağıdı, seçim ve beş adlandırılmış renk. Standart satır: aktif paletin birbirinden belirgin farklı renkleri. Masaüstünün bütün renk seçicileri (`OnGetCustomColorSet`) bunu kullanır. |
| `Theme` | `class function Theme: TRadDeskTheme; overload; static;` | Masaüstünün skin teması. Duvar kağıdı, cxGroupBox gövdesinin çizilen renginden gelir; kutu başlık şeridi ve yazısı başlığın çizilen renginden gelir; kutular içerik renginden. Grup renkleri ve odak halkası tek bir nötr gridir (açık skinde yazı rengi, koyu skinde açılmış içerik rengi); bir gruba renk ancak kullanıcı verirse gelir. Artış/düşüş/bozuk renkleri skinin `@Success`/`@Danger`/`@Warning`'idir. |

**Dikkat:**
- Palet yalnız vektör skin'lerde vardır (WXI, Basic, Office2019*, TheBezier). Skin yoksa ya da raster skin'de `PaletteColors` boş dizi döner.
- Renk adları skin'e göre değişir: WXI'de `Primary Background 0`, `Foreground 100`, `Red`; başka skin'lerde `Key Paint`, `Accent Brush` gibi. Bir adı koda gömmeden önce o skin'in listesine bakın.
- Değerler okunduğu anki skin ve palete aittir. Skin değişince yeniden okuyun; `TRadDeskSkinWatcher` değişikliği haber verir.
- `@Primary`, `@Danger` gibi adlar palet adı değildir. DevExpress'in adlandırılmış renkleridir ve paletteki bir renge çözülür (`@Danger` → `Red`). `PaletteColors` ham palet adlarını verir.
- `ColorOf`/`TryResolve` ARGB `Cardinal` döner, `PaletteColors` `TColor` döner.
- `SkinNames` ve `ThemeOfSkin` kaldırıldı (2026-11-15). Görünüm penceresi başka skinlerin renklerini artık sunmuyor; masaüstü programın skinini izler.
- Kullanıcı daha önce "Özel" seçip paleti kaydettiyse, eski (renk karışımlı) renkler o palette kalır. Görünüm → Renkler → "Programın teması" → Uygula ile yenilenir.

### TRadSearchBox — menü ve kayıt araması

- **Birim / paket:** `rad.search` (RadKon). Bu birim `TRadSearchHit`, `IRadSearchProvider`, `TRadSearchEngine` ve `TRadSearchMatch` tiplerini de dışa verir.
- **Kurulum (DFM):**
  1. Forma bir `TcxTextEdit` (ribbon ya da araç çubuğunda bir `TcxBarEditItem`) ve bir `TRadSearchBox` bırakın.
  2. Kutunun `Edit` (ya da `BarItem`), `Commands` ve `Images` özelliklerini doldurun. Kod gerekmez.
  3. Kısayol tuşu için `SearchBox1.Odakla` çağırın. ERPPlus'ta Alt+Q kullanılır.

| Yayımlanmış | Varsayılan | Ne yapar |
|---|---|---|
| `Edit: TcxCustomTextEdit` | nil | Kutu. Kendi olay işleyicileri korunur ve zincirlenir. |
| `BarItem: TcxBarEditItem` | nil | Ribbon/araç çubuğundaki kutu, `Edit` yerine. Atanınca `Edit` boşalır (tersi de). |
| `Commands: TRADCommands` | nil | Arama motoru ve sayaçlar buradan gelir. |
| `Images` | nil | Sonuçlardaki ikonlar. |
| `FrequentCaption` | 'Sık Kullanılanlar' | Kutu boşken açılan listenin başlığı. |
| `FrequentCount` | 8 | Kutu boşken kaç sonuç gösterilir. |

**Dikkat:**
- Olaylara yalnız çalışma zamanında bağlanır; tasarım zamanında edit'e dokunmaz. `Edit := nil` ya da kutunun yok edilmesi edit'in kendi olaylarını geri verir.
- Ribbon'da `TdxBarControlContainerItem` içine `TcxButtonEdit` koymayın: pencereli editör kendi yüksekliği ve zeminiyle sekme alanına oturmaz. `TcxBarEditItem` (`PropertiesClassName = 'TcxButtonEditProperties'`) kullanıp `BarItem`'a bağlayın. Öğenin `OnCurChange`, `OnKeyDown`, `OnEnter`, `OnExit` olayları kutuya geçer (eskileri zincirlenir); düğme olayı (`Properties.OnButtonClick`) sizde kalır, `Sender` o anki yerinde editördür.
- `ActiveEdit` kullanıcının yazdığı editörü verir: `Edit`, ya da `BarItem` düzenlenirken onun yerinde editörü (yoksa nil).
- Seçilen komut, tuş olayı bittikten sonra çalışır (`TThread.ForceQueue`).
- Yeni bir kaynak `IRadSearchProvider` uygular: `Key`, `Caption`, `Search`, `Find`, `Execute`, `Invalidate`. Yetki filtresini kaynak kendisi uygular. Eklemek için `Commands.Engine.Add` kullanılır.
- Eşleştirme Türkçe harfleri katlar (ş=s, İ/ı=i...) ve kelime başlarına, baş harflere (`yisf`) göre puanlar.
- Spesifikasyon: `docs/specs/rad.search.md`.

## Form durumu ve form özelleştirici

Host yalnız `uses rad.formstate;` ekler; bu giriş birimi bütün tipleri dışa verir. Çalışma zamanı
birimleri **RadKon** paketinde. Palet kaydı ve özellik editörleri **RadKonD**'de, düzenleme oturumu
**RadScriptTmsDesign**'da.

Kurulum kodu yoktur, iki bileşen yeter (JVCL'deki `TJvFormStorage` → `AppStorage` modeli):
- Ana DataModule'e bir **`TRadAppStorage`**. Kayıt ve yükleme yalnız burada yapılır.
- Her forma bir **`TRadPropertiesStore`**. Neyin saklanacağını seçer; nereye yazılacağını bilmez.

### TRadAppStorage — kayıt ve yükleme

Bütün `TRadPropertiesStore`'ların kaydını anahtarla okur ve yazar. Varsayılan olarak dosyaya yazar.
`OnLoad`/`OnSave`/`OnDelete` atanırsa o iş hostundur (veritabanı, servis).

**Kurulum (DFM):**
1. Ana DataModule'e bir `TRadAppStorage` bırakın. Uygulamada ilk oluşturulan, `AppStorage`'ı boş olan
   bütün store'ların deposu olur (`TRadAppStorage.Default`).
2. Girişten sonra kullanıcıyı atayın: `AppStorage1.User := KullaniciAdi;`
3. Veritabanına yazmak için üç olayı doldurun:

```pascal
procedure TDm.AppStorage1Load(Sender: TRadAppStorage; const AKey: string; AData: PRawByteString;
  var AFound: Boolean);
begin
  qState.ParamByName('anahtar').AsString := AKey;
  qState.Open;
  AFound := not qState.IsEmpty;
  if AFound then
    AData^ := qState.FieldByName('veri').AsAnsiString;
  qState.Close;
end;

procedure TDm.AppStorage1Save(Sender: TRadAppStorage; const AKey: string; AData: PRawByteString);
begin
  // AKey: 'emrah\TfrmCari', AData^: UTF-8 JSON
end;
```

| Üye | İmza / tip | Varsayılan | Ne yapar |
|---|---|---|---|
| `Folder` | `string` | boş | Dosyaların klasörü; boşsa `%LOCALAPPDATA%\<exe>\state`, göreli yol exe klasöründen başlar. |
| `User` | `string` | boş | Girişteki kullanıcı; store'lar anahtarın başına koyar. |
| `SaveGrids`, `SaveLayouts` | `Boolean` | True | cxGrid ve dxLayout kullanıcı düzenlerinin saklanması. |
| `OnLoad` | `procedure(Sender: TRadAppStorage; const AKey: string; AData: PRawByteString; var AFound: Boolean) of object` | | Atanırsa okumayı host yapar. |
| `OnSave` | `procedure(Sender: TRadAppStorage; const AKey: string; AData: PRawByteString) of object` | | Atanırsa yazmayı host yapar. |
| `OnDelete` | `procedure(Sender: TRadAppStorage; const AKey: string) of object` | | Atanırsa silmeyi host yapar. |
| `Load`, `Save`, `Delete` | `function Load(const AKey: string; AData: PRawByteString): Boolean; virtual;` ... | | Elle okuma, yazma, silme. |
| `Default` | `class property Default: TRadAppStorage` | | Çalışma zamanında ilk oluşturulan; yok edilince nil. |

**Dikkat:**
- Anahtar `Kullanıcı\Ad` biçimindedir; `\` ile ayrılmış her parça bir klasördür: `emrah\TfrmCari` →
  `Folder\emrah\TfrmCari.state`. Masaüstünün şirket düzeni kullanıcısız `desktop\base` anahtarındadır.
- **Dosya adları bire birdir:** Windows'un kabul etmediği karakterler, `%`, sondaki nokta ve boşluk `%XX` olur;
  ayrılmış ad (`CON`...) başına `%` alır. `Ops:EU` ile `Ops_EU` artık ayrı dosyadır. 2026-11-20'den önce bu
  karakterleri içeren anahtarların eski dosyası okunmaz (bir kez varsayılana döner).
- Dosyaya yazılamazsa (exe Program Files altında, `Folder` göreli) kayıt yazılmaz, yalnız loglanır.
- Kapanışta DataModule formlardan önce yok edilirse, açık formlar o anda kaydedilir. DB'ye yazıyorsanız
  bağlantı DFM'de `TRadAppStorage`'dan **önce** gelmeli; bileşenler ters sırada yok edilir.
- Şifreleme yoktur. Eski sürümün şifreli kayıtları okunamaz; form tasarım görünümüyle açılır ve
  `Errors`'a bir satır düşer.
- Thread yoktur: okuma ve yazma ana iş parçacığında, senkron.

### TRadFormState — işlemler

Kurulum içermez; formu sıfırlama ve şirket düzeninden sonra kullanıcı katmanını yeniden uygulama içindir.

| Üye | İmza | Ne yapar |
|---|---|---|
| `ResetForm` | `class procedure ResetForm(AForm: TCustomForm); static;` | Formun kaydını siler, formu `Reopen` ile yeniden açar. |
| `Reapply` | `class procedure Reapply(AOwner: TComponent); static;` | Şirket düzeni sonradan uygulandıysa kullanıcı katmanını yeniden üste koyar. |
| `Reopen` | `class var Reopen: TRadReopenProc` (`reference to procedure(AForm: TCustomForm)`) | `ResetForm`'un formu yeniden açma yolu. |
| `CustomizeRules` | `class property CustomizeRules: string` | Bütün özelleştiricilerin kendi `Rules`'undan önce gelen kurallar. |

**Dikkat:**
- `Reopen` atanmamışsa `ResetForm` bir mesaj gösterip formu kapatır.
- Spesifikasyonlar: `docs/specs/rad.formstate.md`, `docs/specs/rad.formcustomizer.md`.

### TRadPropertiesStore — form ayarlarını saklayan bileşen

Sahibi olan formun ya da DataModule'ün seçilen published özelliklerini, pencere yerleşimini,
anahtar/değer çiftlerini ve `Items`'ta seçilen bileşenlerin kendi durumlarını JSON olarak saklar. Kaydı
sahibin `OnCreate`'inden önce geri yükler, `OnCloseQuery`'de kaydeder.

**Kurulum (DFM):**
1. Bileşeni forma bırakın. `AppStorage` boş kalabilir (`TRadAppStorage.Default`).
2. `Items` içinde her öğe için `Component` ve `Properties` girin. Özellikler noktalı yolla yazılır (`Font.Size`, `Panels.0.Width`).
3. Kendi durumunu saklayan bileşenleri (`TRadFormCustomizer`, `TRADDesktopView`, `TRadActionList`)
   `Items`'a `Properties` boş olarak ekleyin. Seçimi store yapar; bu bileşenler store seçmez.
4. Serbest değerler için `StoredValues` (`Name`, `ValueType`, `Value`) ekleyebilirsiniz.

Kodda serbest değer okuma ve yazma:

```pascal
N := RadPropertiesStore1.GetInteger('sonSekme', 0);
RadPropertiesStore1.StoredValue['sonSekme'] := 2;
```

| Üye | Tip | Varsayılan | Ne yapar |
|---|---|---|---|
| `AppStorage` | `TRadAppStorage` | boş | Kaydın gideceği yer; boşsa `TRadAppStorage.Default`. |
| `StorageName` | `string` | boş | Kayıt adı (`'rapor\ayar'` alt klasör olur); boşsa sahibin sınıf adı. Aynı form sınıfının iki ayrı kaydı için. |
| `Active` | `Boolean` | True | Kancayı açar ya da kapatır. |
| `Options` | `TRadStateOptions` | `[soPlacement, soProps, soValues, soCustom]` | Ayrıca `soActiveControl` seçilebilir. |
| `Version` | `Integer` | 0 | Değişince yalnız `form` ve `props` bölümleri atlanır. |
| `Items` | `TRadStateItems` | | Yollu bileşenler ve kendini saklayan bileşenler. |
| `OnLoad`, `OnSave` | `procedure(Sender: TRadPropertiesStore; const ABefore: Boolean) of object` | | Uygulamadan ya da kayıttan önce ve sonra çağrılır. |
| `OnGetKey` | `TRadStateKeyEvent` | | Kayıt anahtarını değiştirir. |
| `Load`, `Save` | `function Load: Boolean;`, `function Save: Boolean;` | | Elle yükler ve kaydeder. |
| `Reset`, `ResetSaved` | `procedure` | | Kaydı siler; `ResetSaved` bu oturumdaki kaydı da engeller. |
| `Storage` | `function Storage: TRadAppStorage;` | | Kullanılan depo (`AppStorage` ya da `Default`). |
| `StoreOf` | `class function StoreOf(AComponent: TComponent): TRadPropertiesStore; static;` | | `AComponent`'i `Items`'ta listeleyen store; yoksa nil. |
| `SaveFor` | `class function SaveFor(AComponent: TComponent): Boolean; static;` | | `AComponent`'i listeleyen store'ları hemen kaydeder; hiçbiri listelemiyorsa False. |
| `Errors` | `TRawUtf8DynArray` | | Son `Load`'un hataları (`'bileşen.yol: neden'`). |

**Dikkat:**
- Hiç `TRadAppStorage` yoksa store hiçbir şey okumaz ya da yazmaz, `Errors`'a bir satır düşer.
- Forma kanca yalnız `Loaded`'da takılır. Koddan oluşturulan bir store hiçbir olaya bağlanmaz; `Load` ve `Save`'i kendiniz çağırırsınız.
- Kayıt zamanı: form `OnCloseQuery`'de kaydeder; o yolla kaydedilmediyse `OnDestroy` başında kaydeder. `activeControl` ilk `OnShow`'da uygulanır.
- İçerik değişmediyse depoya yazılmaz.
- `Items`'ta listelenmeyen `IRadStateful` bileşen saklanmaz.
- Eski DFM'lerdeki `StorageType`, `StorageRoot`, `Encrypted` satırları okunup yok sayılır; IDE bir sonraki kayıtta onları siler.

### Katılımcılar ve sağlayıcılar

Başka bileşenler de aynı kayda veri yazabilir:
- **Katılımcılar:** `IRadStateful` uygulayan ve store'un `Items`'ında listelenen bileşenler; `custom.<ad>` bölümüne yazar.
- **Sağlayıcılar:** `IRadStateProvider` uygulayan, uygulama genelindeki nesneler; `ext.<ad>` bölümüne yazar.
- **Hazır sağlayıcılar** (`rad.formstate.dev`): `TRadGridStateProvider` cxGrid görünümlerini, `TRadLayoutStateProvider`
  dxLayout düzenlerini saklar. Birim bağlandığında kendiliğinden kayıt olur; `TRadAppStorage.SaveGrids/SaveLayouts` kapatır.

| Tip | Üyeler |
|---|---|
| `IRadStateful` | `procedure SaveState(const ADoc: IDocDict); procedure LoadState(const ADoc: IDocDict);` |
| `IRadStateVersion` | `function StateVersion: Integer;` |
| `IRadStateAlways` | Üyesi yok. Kayıt ya da uygun bölüm yoksa da `LoadState` boş belgeyle çağrılır (masaüstü şirket düzenini böyle gösterir). |
| `IRadStateProvider` | `Name: RawUtf8; Version: Integer; Wants(AOwner: TComponent): Boolean; Save(AOwner; const ADoc: IDocDict); Load(...)` |

**Dikkat:**
- Grid sağlayıcısı filtreyi, özeti ve veri durumunu saklamaz; sütun eklemez ya da silmez.
- Grid ve layout sağlayıcıları tasarıma bağlıdır: geliştirici grid'i ya da layout'u değiştirince eski kullanıcı düzeni uygulanmaz.
- Yalnız adı olan bileşenler saklanır.
- Bir bölümün sürümü uymazsa yalnız o bölüm atlanır.
- Katılımcı kendi değişikliğini hemen yazdırmak isterse `TRadPropertiesStore.SaveFor(Self)` çağırır.

### TRadFormCustomizer — son kullanıcının formu düzenlemesi

Son kullanıcı çalışan formda, geliştiricinin izin verdiği bileşenleri taşır, boyutlandırır ve izin
verilen özelliklerini değiştirir. Yalnız kullanıcıya özel fark saklanır.

**Kurulum:**
1. Forma bir `TRadPropertiesStore` ve bir `TRadFormCustomizer` bırakın; özelleştiriciyi store'un `Items`'ına
   ekleyin (`Properties` boş). Listelenmezse değişiklikler saklanmaz ve log'a bir satır düşer.
2. `Rules` alanına kuralları satır satır yazın:

```
TControl: Left, Top, Font
-Edit1
-TPanel: Color
```

3. Uygulama açılışında `TRadFormState.CustomizeRules := RAD_CUSTOMIZE_APPEARANCE;` atayın.
4. Host `uses rad.scripting;` eklesin; düzenleme oturumunu bu birim kaydeder.
5. "Formu düzenle" komutunda `Customizer1.Customize;` çağırın.

| Üye | Tip | Varsayılan | Ne yapar |
|---|---|---|---|
| `PermissionMode` | `TRadPermissionMode` | `rpRulesAndAllowed` | İzin yöntemi; diğer değer `rpAllowedOnly`. |
| `Rules` | `TStrings` | | İzin açan ya da kapatan kurallar. |
| `Allowed` | `TRadStateItems` | | Tek bir bileşen için istisnalar. |
| `Captions` | `TStrings` | | Türkçe başlıklar, `'Font.Size=Yazı boyutu'` biçiminde. |
| `GridStep` | `Integer` | 8 | Taşımada ızgara adımı. |
| `OnChanged` | `TNotifyEvent` | | Oturum kaydedilince tetiklenir. |
| `Customize`, `ResetPath(AComponent; const APath)`, `ResetAll`, `IsAllowed(AComponent; const APath): Boolean` | | | Oturumu açar, tek bir yolu ya da her şeyi sıfırlar, izni sorgular. |

**Dikkat:**
- Kayıtlı oturum yoksa `Customize` `ERadFormState` fırlatır: `rad.scripting` bağlı ya da RadScriptTmsDesign paketi yüklü olmalı.
- Kapatan kural her zaman kazanır, `Allowed`'dan da önce gelir. `Name` özelliği hiç açılmaz.
- `Rules` yalnız `TControl`'lere uygulanır; `Allowed` her bileşene uygulanır.
- Hatalı kural satırı atlanır ve `TRadCustomizeRules.Errors`'a yazılır.
- Uygulama sırası: DFM, sonra şirket düzeni, sonra kullanıcı farkı. Şirket düzeni sonradan uygulandıysa `TRadFormState.Reapply(Form)` çağırın.
- Aynı yol hem store'un `Items`'ında hem izin listesinde varsa iki kayıt çakışır ve customizer kazanır.
- Düzenleme oturumu (`TRadFormCustomizeSession`, `rad.scripting` dışa verir) canlı formda TMS `TAdvFormDesigner` ile DevExpress RTTI inspector'ı açar.
  - Aynı anda tek oturum açılabilir.
  - Tek bileşen seçilebilir.
  - Delete ve Ctrl+C/V/X engellidir.
  - Oturum araç penceresinin X düğmesiyle kapanır.

## Veritabanı katmanı (UniDAC)

Bu bölümdeki birimlerin hepsi RadKon paketinde; tek istisna `rad.searchexpr`. Palet kaydı RadKonD'de,
"RadKon" sekmesinde: `TRadConnection`, `TRadQuery`, `TRadEventHandler`, `TRadUnitOfWork`, `TRadFieldCascade`.

### TRADConnection — bağlantı (`rad.db`)

`TUniConnection`'dan türer. Ek olarak akıcı sorgu fabrikası, tek değer döndüren sorgular, transaction
sarmalayıcıları, audit ve SQL migration sunar.

```pascal
uses rad.db;

N := Cn.QueryInt('SELECT COUNT(*) FROM siparis WHERE durum = :S', [1]);
Cn.InTransaction(
  procedure
  begin
    Cn.Exec('UPDATE stok SET adet = adet - :A WHERE id = :I', [5, 10]);
  end);
Cn.WithQuery('SELECT * FROM cari',
  procedure(q: TRadQuery)
  begin
    q.Open;
  end);
```

| Üye | İmza | Ne yapar |
|---|---|---|
| `TryConnect` | `function TryConnect: Boolean;` | Bağlanmayı dener, hatayı yutar. |
| `NewQuery` | `function NewQuery: TRadQuery;` / `NewQuery(const ASQL: string): TRadQuery;` | Sahibi nil olan bir sorgu döner; çağıran `Free` eder. |
| `WithQuery` | `procedure WithQuery(const ASQL: string; AProc: TQueryProc);` | Sorguyu oluşturur, `AProc`'u çalıştırır, sonra `Free` eder. |
| `QueryInt/Int64/Str/Float/Bool/Var/Exists` | `(const ASQL: string; const AParams: array of Variant; ADefault)` ve parametresiz biçimi | İlk satırın ilk kolonunu döner. |
| `Exec` | `(const ASQL: string; const AParams: array of Variant)` | SQL çalıştırır. |
| `InTransaction` | `procedure InTransaction(AProc: TProc);` / `function InTransaction(AFunc: TFunc<Boolean>): Boolean;` | Başarıda commit; hata olursa ya da `False` dönerse rollback. |
| `WithSavepoint` | `procedure WithSavepoint(const AName: string; AProc: TProc);` | Savepoint açar; hata olursa o noktaya geri döner. |
| `ExecBatch` | `procedure ExecBatch(const ASQLList: array of string); overload;` ve `(const ASQLList: array of string; const AParamsList: array of TArray<Variant>)` | Cümleleri tek transaction'da çalıştırır. |
| `ExecAsync` | `function ExecAsync(const ASQL: string): TRadTask;` | Bağlantı ayarlarının kopyasıyla açılan **ayrı bir sunucu oturumunda** çalışır (işlem dışı); `.Start` sizin işiniz. |
| `AuditUser` | `string` | `sys_audit_log.kullanici` kolonuna yazılan kullanıcı. |
| `Setting` | `TRadConnectionSetting` | `Audit` (`auNone`/`auChange`/`auFull`), `DBSettingTable`, `DBVersionField`, `MigrateDBFolder(AFolder)`. |
| `IDGenerator`, `CmdExecutor`, `GlobalEvent` | yayımlanmış olaylar | ID üretimi, AutoValue komutu, her dataset olayı. |

**Dikkat:**
- `ExecBatch(SQL listesi)` ve `ExecBatch(SQL listesi, parametre listesi)`: bütün cümleler tek transaction'da
  çalışır; biri hata verirse hepsi geri alınır ve hata yeniden fırlatılır. Parametreler her cümleye sırayla
  bağlanır (`[TArray<Variant>.Create(7), ...]`). 2026-11-06'ya kadar boştu.
- `Query*` parametreleri ada göre değil, sıraya göre bağlar.
- `InTransaction` açık bir transaction olup olmadığına bakmadan `StartTransaction` çağırır. İç içe bir işlem gerekiyorsa `WithSavepoint` kullanın.
- `MigrateDBFolder`, `Klasör\<ProviderName>\N.sql` dosyalarından numarası `DBVersion`'dan büyük olanları çalıştırır. Sürüm numarasını kendisi güncellemez.
- Audit için `sys_audit_log` tablosu var olmalıdır.

### TRadQuery — sorgu (`rad.db`)

`TUniQuery`'den türer. Post ve Delete'te transaction'ı kendisi açar; akıcı kurulum, tek değer
döndüren uçlar, asenkron açma, olay ve AutoValue dağıtımı sunar.

```pascal
S := Cn.NewQuery.Text('SELECT ad FROM cari WHERE id = :id').Param('id', 7).ScalarStr('');   // Scalar* sorguyu Free eder
```

| Üye | Ne yapar |
|---|---|
| `Text`, `Param(const AName: string; const AValue: Variant)`, `ParamNull` | Akıcı SQL ve parametre ataması. |
| `BindDoc(const ADoc: TDocVariantData)` | mORMot belgesindeki değerleri parametrelere bağlar. |
| `CachedMode(AEnabled: Boolean = True)` | `CachedUpdates` ve `DMLRefresh` açar. |
| `ScalarInt(ADefault: Integer = 0)`, `ScalarStr`... | `Open`, değeri okur, `Close` ve **`Free`**. |
| `OpenSelf`, `OpenAsync: TRadTask`, `ExecAsync` | `OpenAsync`: sorguyu kaynak bağlantının ayrı bir oturumunda (sorgunun sahip olduğu klon) arka planda açar; bitene kadar bağlı kontroller kapalıdır. `ExecAsync`: SQL ve parametrelerin anlık kopyasını ayrı oturumda çalıştırır. |
| `Each(AProc: TProc)`, `ToDocList` | Satırları gezer (görsel kontroller kapalı). |
| `FiltreApply(const AValue: Variant)`, `FiltreClear` | `Setting.Filters`'tan `FilterSQL` üretir. |
| `Setting: TRadQuerySetting` | `EventHandlers`, `AutoValues`, `Filters`, `Commands`, `DeleteConfirm`, `LoadPermission(AScope, IPermission)`. |
| `UnitOfWork: TRadUnitOfWork` | Atanırsa sorgu kendi transaction'ını açmaz. |
| `_GenID(const AScopeName: string = ''): Variant` | Bağlantının `IDGenerator`'ı ile yeni ID üretir. |

**Dikkat:**
- `Connection` mutlaka bir `TRadConnection` olmalıdır; kod sert cast yapar.
- Yalnız Win32 ve Win64 hedeflerini destekler.
- Post ve Delete: bağlantıda açık transaction varsa savepoint açılır, yoksa transaction başlatılır ve commit edilir. `UnitOfWork` atanmışsa ya da `CachedUpdates` açıksa transaction açılmaz.
- `Scalar*` metotlarını DFM'deki bir sorguda **kullanmayın**: sorguyu serbest bırakır.
- `FiltreApply` değerleri SQL metnine gömer, parametre kullanmaz. Kullanıcı girdisi için `rad.sqlfilter` kullanın.
- `Setting.Commands` içindeki `rcNoInsert`, `rcNoEdit`, `rcNoDelete` `rad.db`'de uygulanmaz; yalnız düğme görünürlüğünü etkiler (`help.Dev`).
- **`OpenAsync`:**
  - Dönen görevi mutlaka başlatın; başlatılmazsa kontroller kapalı kalır.
  - Görev sürerken sorguyu serbest bırakmayın. İkinci çağrı `EDatabaseError` fırlatır.
  - Sorgu bundan sonra kendi klonunda açık kalır; işlem yardımcıları (`AsCn`) kaynak bağlantıyı kullanır.
  - `Before/AfterOpen` olayları arka plan iş parçacığında çalışır; VCL'e dokunmayın.
- **Async ve işlem:** `ExecAsync`/`OpenAsync` ayrı oturumda çalışır, açık transaction'ınızın parçası değildir.

### TRadUnitOfWork — tek transaction'da toplu kayıt (`rad.db`)

```pascal
Uow.Connection := Cn;
QryFis.UnitOfWork := Uow;
QryFis.CachedMode;
Uow.RegisterSQL('UPDATE sayac SET n = n + 1');
if not Uow.Commit then ...   // bağlantı yoksa ya da iş yoksa False; hata olursa rollback edip yeniden fırlatır
```

- **Üyeler:** `RegisterDataSet(ADataSet; AAction: TRadWorkAction)`, `RegisterSQL`, `Commit: Boolean`, `Rollback`, `Clear`, `Run(AProc)`, `InWork`, `InCommit`, `Connection`.
- **Bağlantı denetimi:** `RegisterDataSet`, başka bir bağlantıdaki DAC veri kümesini `EDatabaseError` ile reddeder (o küme işlemin dışında commit ederdi). Bağlantısız veri kümeleri serbesttir. `Connection` atanmamışsa denetim yapılmaz.
- **İşlem sınırı (`Commit`, `Run`):** açık işlem yoksa açar ve bitirir. Açık işlem varsa (testin ya da çağıranın) savepoint ile katılır: o işlemi commit etmez, hata olunca yalnız kendi işini geri alır.
- **`Run(AProc)`:** kodla yazan servisler için. Blok aynı işlem sınırında çalışır; iç içe çağrılabilir. Kayıtlı işlere dokunmaz.

```pascal
LUow := TRadUnitOfWork.Create(nil);
try
  LUow.Connection := Cn;
  LUow.Run(procedure begin
    Yaz(Cn, LCikis);   // parametreli insert
    Yaz(Cn, LGiris);
  end);
finally
  LUow.Free;
end;
```

- **`Rollback`:** bağlantının işlemine dokunmaz; önbellekli sorguların bekleyen değişikliklerini iptal edip kayıtlı işleri bırakır.
- **Dikkat:**
  - Atomiklik yalnız `CachedUpdates` açık sorgularda sağlanır. Önbelleksiz bir sorgu, `UnitOfWork` atanmış olsa da Post anında veritabanına yazar.
  - `InWork` iken `Connection` değiştirilirse istisna fırlatılır.

### TRadEventHandler ve TRadFieldCascade (`rad.db`)

**TRadEventHandler** birden çok sorgunun paylaştığı olay işleyicisidir.
- **Kurulum:** Forma bırakın; `Events := [evBeforePost]` ayarlayın, `OnEvent`'i doldurun, `Query`'ye sorguyu seçin
  (sorgu başka bir formda/data module'de olabilir). Çalışma anında handler kendini sorgunun `Setting.EventHandlers`
  listesine ekler; `Query` değişince ya da handler free olunca kendini siler. Kodla: `EvH.Query := dm.qryCari;`.
- **Birden çok sorgu:** `Query` tek sorgudur. Diğerlerine `Qry.Setting.EventHandlers.AddHandler(EvH)` ile bağlayın
  (zaten varsa mevcut öğeyi döner). Bu öğeler de handler free olunca silinir.
- **OnEvent imzası:** `procedure(const AEvent: TRadDSEventKind; ADataSet: TDataSet; const AArgs: TArray<TValue>) of object`. `AArgs` her zaman boştur.
- **Olaylar:** `evBeforeOpen`, `evAfterOpen` (`evBeforeOpen` yalnız `GlobalEvent`'e gider), `evBefore/AfterInsert`,
  `evBefore/AfterEdit`, `evBefore/AfterPost`, `evBefore/AfterDelete`, `evBeforeScroll`, `evAfterScroll`.
  `evLoaded` ve `evError` tanımlı ama hiçbir yerde tetiklenmiyor.
- **Çağrı sırası:** önce bağlantının `GlobalEvent`'i, sonra `AutoValues`, sonra `EventHandlers`. Olay yalnız sorgu
  açıkken dağıtılır.

| Üye | İmza | Ne yapar |
|---|---|---|
| `TRadEventHandler.Query` | `property Query: TRadQuery` | Çalışma anında bu sorguya kendini ekler; free olunca siler. |
| `TRadEventHandlers.AddHandler` | `function AddHandler(AHandler: TRadEventHandler): TRadEventHandlerItem;` | Öğe ekler; varsa mevcut öğeyi döner. |
| `TRadEventHandlers.RemoveHandler` | `procedure RemoveHandler(AHandler: TRadEventHandler);` | Handler'ı tutan bütün öğeleri siler. |
| `TRadEventHandlers.IndexOfHandler` | `function IndexOfHandler(AHandler: TRadEventHandler): Integer;` | İlk öğenin indeksi, yoksa -1. |

**Tuzaklar:**
- IDE'de `Query` seçmek sorguya öğe eklemez; öğe yalnız çalışma anında, `Loaded`'da (ya da formlar arası referans
  çözülünce) eklenir. Tasarımda sorgunun `EventHandlers` listesinde görünmez.
- `Query`'yi değiştirmek ya da nil yapmak, eski sorgudaki bu handler'a ait **bütün** öğeleri siler (elle eklenmiş olanlar dahil).
- Aynı handler'ı ikinci bir öğeye `Item.Handler := EvH` ile atamak `EArgumentException` fırlatır; `AddHandler` kullanın.
  DFM yüklenirken fırlatmaz; eski DFM'deki çift öğeler handler'ı yine bir kez çağırır.
- `OnEvent` içinde bir handler'ı free etmek güvenlidir: free edilen çağrılmaz, diğerleri atlanmaz.
- Scroll olayları her kayıt hareketinde gelir; `DisableControls` bunları durdurmaz. `while not Eof do Next`, `Each`
  ve `_ToList` döngülerinde satır başına çalışırlar; `GlobalEvent` de bunları alır, işleyicide `AEvent`'e bakın.
- `AutoValues`'a scroll olayı bağlamayın: alana yazmak kaydı Edit durumuna sokar.

**TRadFieldCascade** bir alan düzenlenince zincirde ondan sonra gelen alanları siler.
- **Kurulum:** `ADataSource := dsSirket`; `AChains` listesine her satıra bir zincir yazın (`'ulke;sehir;ilce'`).
- Gezinme, Cancel, Post sonrası tazeleme ya da aynı değerin yeniden yazılması hiçbir şey silmez. `Cancel` silinenleri geri getirir.

**AFills — seçilen kaydın ek alanlarını yazma.** Bir anahtar alan düzenlenince lookup tablosundaki eşleşen kayıttan başka
alanlar da kayda yazılır (para birimi seçilince simge, küçük birim...). DevExpress lookup'ı yalnız `DataField`'a yazar; bu
kural veri kümesinde durduğu için hangi editörle (Rad, Lite, satıcının lookup'u), gridde ya da kodla atanırsa atansın çalışır.

```
FieldCascade1.ADataSource = dsFatura
FieldCascade1.AFills[0]:
  KeyField     = 'para_birimi'                  // dsFatura'daki izlenen alan
  LookupSource = dsDoviz                        // combo'nun ListSource'u olabilir
  LookupKey    = 'kod'                          // boşsa KeyField ile aynı ad
  Fields       = 'simge;kusurat=kucuk_birim'    // hedef=kaynak; tek ad = aynı ad. [...] grid editörünü açar
```

| Üye (`TRadFieldFillItem`) | Tip | Ne yapar |
|---|---|---|
| `KeyField` | `string` | İzlenen alan |
| `LookupSource` | `TDataSource` | Lookup listesi; silinirse nil olur |
| `LookupKey` | `string` | Lookup'taki anahtar; boşsa `KeyField` |
| `Fields` | `TRadFieldPairs` | `'hedef=kaynak;...'` |

- **Dikkat:**
  - Değerler `DataSet.Lookup` ile okunur; lookup'un imleci oynamaz. Lookup veri kümesi kapalıysa o satır hiçbir şey yazmaz.
  - Anahtar boşaltılırsa ya da lookup'ta yoksa hedef alanlar **silinir**.
  - Aynı anahtarı yeniden yazmak doldurmaz: kullanıcının elle değiştirdiği simge korunur.
  - Önce `AChains` siler, sonra `AFills` yazar; ikisi aynı alana dokunursa doldurma kazanır.

**Alan eşleme editörü başka bileşenlerde.** `TRadFieldPairs` ayrı bir tiptir ve tasarım editörü (RadKonD) bu tipe kayıtlıdır.
Bir bileşen bu tipte bir özellik yayımlar ve `IRadFieldPairsContext.FieldPairsDataSets(AInstance; const APropName;
out ATarget, ASource: TDataSet): Boolean` metodunu yazarsa aynı editör onda da açılır. `AInstance`, özelliği taşıyan
nesnedir (bileşen ya da koleksiyon öğesi). Metni çözmek için `TRadFieldPairList.Parse` / `ToText`.

### rad.sqlfilter — parametreli WHERE / ORDER BY

Akıcı filtre: değerler her zaman `:p1, :p2...` parametresi olur, boş değer koşul üretmez.

```pascal
uses rad.sqlfilter, Help.uni;

LF := Cn._NewFilter                      // lehçe bağlantının ProviderName'inden
  .Equal('tip', cmbTip.EditValue)
  .Contains('ad', edtAd.Text)
  .BeginOr.Equal('a', 1).Equal('b', 2).EndOr
  .AddOrderBy('ad');
Qry._OpenFilter(LF);
// ya da: Q.SQL.Text := 'select * from cari ' + LF.GetSql; Q._ApplyFilter(LF);
```

- Doğrudan oluşturma: `TRadSqlFilter.New(ADialect = sdPostgreSQL; AMode = rfmSkipEmpty)`.
- **Ayarlar:** `Wildcards(AMany, AOne: Char)`, `CaseSensitive(Boolean)`, `ParamPrefix(const string)`, `WholeDay`.
- **Koşullar:**
  - `Equal`, `Contains`
  - `Like(AField, APattern; AEscape = True; ACase = rcDefault)`
  - `InList(AField; array of Variant)`
  - `Between(AField, AFrom, ATo)`
  - `Raw(ASql; array of Variant)`: içindeki `?` işaretleri parametre olur.
- **Çıktı:** `GetWhere`, `GetConditions`, `GetOrderBy`, `GetSql`, `Params`. `GetDebugSql` yalnız log içindir.
  `GetDialect` filtrenin lehçesini verir; `Raw` ile lehçeye özgü SQL yazan çağıran içindir.
- **Dikkat:**
  - Alan adı (`AField`) doğrulanmaz; yalnız koddan gelmelidir, kullanıcıdan asla.
  - İç içe `BeginOr` hata verir. `rfmStrict` modunda boş değer `ERadSqlFilter` fırlatır.
  - UNION içeren sorguda ya da parametre adı çakışırsa `_UseFilter` hata verir; çakışmada `ParamPrefix`'i değiştirin. Filtre etkinken `SQL.Text`'i elle değiştirmeyin.
  - Tanınan lehçeler: `PostgreSQL`, `SQL Server`, `MySQL`, `InterBase`. MySQL doğrulanmadı.
  - Filtre bir interface'tir; sınıf tipli bir değişkende tutmayın.
- Spesifikasyon: `docs/specs/rad.sqlfilter.md`.

### rad.searchexpr — arama kutusu ifadesi → filtre

Arama metnini terimlere ayırır; her terimi alanın türüne göre filtre koşuluna çevirir. Desteklenen
söz dizimi: `"..."`, `=x`, `>5`, `10..20`, `kasa*`, `a?c`.

```pascal
for T in TRadSearch.Parse(edtAra.Text) do
begin
  LF.BeginOr;
  TRadSearch.Apply(LF, 'c.ad', skText, T);
  TRadSearch.Apply(LF, 'c.bakiye', skDecimal, T);   // türü uymayan terimde False döner, koşul eklemez
  LF.EndOr;
end;
```

- Alan türleri (`TRadSearchKind`): `skText`, `skInteger`, `skDecimal`, `skDate`, `skBoolean`, `skDigits`.
- **Dikkat:**
  - **Hiçbir pakette değil:** birimi projeye kaynak olarak ekleyin.
  - Terimler birbirine AND ile bağlanır; alanlar arasında OR grubunu çağıran açar.
  - Üretilen SQL filtrenin lehçesine uyar (`ILIKE` yalnız PostgreSQL'de). PostgreSQL ve SQL Server'da canlı
    ölçüldü; Firebird ve MySQL yalnız üretilen SQL düzeyinde test edildi.
  - Eski adlar `RadSearchParse/Value/Apply` deprecated.

### Özel alanlar: rad.customfield, TRadCustomFieldsFrame, TRadCustomFieldDesigner

Çalışma zamanında tabloya gerçek kolon olarak özel alan (`ozel_N`) ekler. Çekirdek model ve DDL
`rad.customfield`'da, UniDAC deposu `Help.uni`'de, DevExpress arayüzü `rad.dev.customfields`'da.

```pascal
Store := Cn._CustomFields;             // her çağrıda yeni depo; bağlantıyı sahiplenmez
Store.EnsureDefinitionTables;          // idempotent
D := TRadCustomFieldDef.Create;
D.TableName := 'cari';
D.GroupId := G.Id;
D.Caption := 'Bölge';
D.FieldType := cfText;
D.Length := 50;
Store.AddField(D);                     // D.Id ve D.ColumnName dolar

// Formda:
TRadCustomFieldsFrame.DefaultStore := Cn._CustomFields;   // açılışta bir kez
Fr.TableName := 'cari';
Fr.DataSource := dsCari;
Fr.UserId := KullaniciId;
Fr.CanDesign := Yetkili;
Fr.Rebuild;
// Filtre kipi: Fr.Mode := cfmFilter; Fr.Rebuild; Fr.ApplyFilter(LF, 'c');
```

- **Ana sorgunun kolonları:** `Cn._CustomFieldColumns(ATable, AAlias)`, `Qry._ApplyCustomFieldMacro('ozel', 'cari', 'c')`, kapalı dataset'te `_EnsureCustomFields`.
- **Çerçeve özellikleri:** `UserId`, `CanDesign` (False), `AutoValidate` (True), `AutoDefaults` (True), `Mode` (`cfmEdit`), `FilterFlaggedOnly` (True).
- **Çerçeve metotları ve olayı:** `ShowDesigner`, `SaveLayout`, `ResetLayout`, `MissingRequired`, `ClearFilter`, `HasFilterValues`, `OnFieldsChanged`.
- **Tasarımcı penceresi:** `TRadCustomFieldDesigner.CreateDesigner(Self, Store, 'cari')`, ardından `ShowModal` ve `Modified` kontrolü. Normalde çerçevenin `ShowDesigner`'ı açar.
- **Çoklu seçim değerleri:** `TRadMultiChoice.Join`, `Split`, `Wrap('k')` (sonuç `'|k|'`), `Has`.
- **Dikkat:**
  - `UpdateField` tipi ya da kolon adını değiştiremez (`ERadCustomField`); `ExtendLength` yalnız uzunluğu genişletir.
  - Kolonlar NULL'a izin verir; zorunluluk ve varsayılan değer çerçevede uygulanır.
  - Silme `aktif_mi = false` ile yapılır; fiziksel DROP yok.
  - Firebird'de ayrı bir `TUniTransaction` gerekir. MySQL'de DDL geri alınamaz.
  - Çerçeve dataset'in `BeforePost` ve `OnNewRecord` olaylarını devralır, mevcut işleyicileri zincirler. `DataSource` atandıktan sonra bu olayları elle değiştirmeyin.
  - `DefaultStore`, bağlantı kapanmadan önce nil yapılmalı: depo bağlantıyı tutar.
  - Kod ile spec arasında farklar var: `AddField` bir procedure, `_EnsureCustomFields` parametresiz, olay tek (`OnFieldsChanged`). Kodu esas alın.
- Spesifikasyon: `docs/specs/rad.customfield.md`.

### Yardımcılar: Help.DB, Help.uni

- **Help.DB:** `TDataSet` (`TDataSetHelper`) ve `TField` (`TFieldsHelper`) için yardımcılar.
  - Alan adıyla okuma ve yazma: `_S['ad']`, `_I[]`, `_B[]`, `_D[]`, `_DT[]`, `_V[]`.
  - `_Value(AFieldName, AValue, AIIF = True, aError = True)`, akıcı yazma için `_W(...)`, `_F(FieldName)`.
  - Gezinme: `_DoEof(AProc; SavePosition = False)`, `_DoEofAndClose`, `_Locate`.
  - Diğerleri: `_LoadValue`, `_LoadValueALL`, `_ToJSONArray`, `_ToJSONObject`, `_FromJson`.
  - `FieldToSqlStr` değeri SQL metnine literal olarak yazar; parametreli SQL yerine kullanmayın.
- **Help.uni:** `TUniConnection` ve `TCustomDADataSet` için yardımcılar.
  - Bağlantı ayarı (akıcı): `_SetProvider`, `_SetServer`..., `_SetPool(AMin = 1, AMax = 10)`.
  - `_CreateQuery(sql, IsOpen, AParams)`: dönen sorguyu çağıran `Free` eder; parametreler sırayla bağlanır.
  - Tek değerli sorgular: `_sqlResults`, `_sqlCount`, `_ExitsTable`, `_ServerDate`.
  - `_ConnectTestAsync`: başlatılmamış bir `TRadTask` döner, `.Start` gerekir. Zaman aşımı için `SpecificOptions['ConnectionTimeout']` kullanın.
  - Fabrika metotları: `_NewFilter`, `_SqlDialect`, `_CustomFields`, `_Scripts`.
  - Dataset yardımcıları: `_ApplyFilter` (yalnız parametreleri yazar), `_UseFilter` (SQL'e WHERE/ORDER BY ekler, açmaz), `_OpenFilter`, `_ReOpen`, `_Macro`.
- İki birimin de tam listesi birimin kendisinde.

## DevExpress editörleri ve diğer görsel bileşenler

Editörler `rad.dev` biriminde (RadKon). Palet "RadKon"; edit repository öğeleri tasarım paketinde
(RadKonD) kaydedilir. Çalışma zamanında `rad.dev` sınıflarını kendisi kaydeder.

### TRadLookupComboBox / TRadDBLookupComboBox / TRadLookupComboBoxRepository

Sunucu taraflı, birbirine bağlı lookup zinciri kurar (Ülke → Şehir → İlçe):
- **Pull:** bağımlı liste açılırken master'ın değerine göre süzülür.
- **Push:** master değişince hedefler geçersiz kılınır.

```pascal
// Veri modülünde, ortak davranış repository'de:
riSehir.Properties.ListSource := dsSehir;
riSehir.Properties.AMasterField := 'ulke_id';
riSehir.Properties.AAutoFilter := afServerParam;     // UniDAC parametresiyle süzer
riSehir.Properties.AOnSearch := DM.SehirAra;
riSehir.Properties.AOnLocate := DM.SehirBul;
// Formda, tüketiciye özel:
cbSehir.RepositoryItem := riSehir;
cbSehir.Properties.AMaster := cbUlke;
cbUlke.Properties.AClearTargetsOnCascade := True;
```

Sorgu şu biçimde olmalı: `where ulke_id = :ulke_id and ad ilike :arama ... limit N`. Satır sınırını bileşen koymaz, uygulama koyar.

| Özellik | Varsayılan | Ne yapar |
|---|---|---|
| `AMaster: TComponent` | | Pull kaynağı: bir editör ya da grid kolonu. |
| `AMasterField: string` | '' | Otomatik kipte süzülecek parametre/alan adı; `AOnFilter`'a da gider. |
| `AAutoFilter: TRadAutoFilter` | `afNone` | `afServerParam`: UniDAC parametresi; `afClientFilter`: istemcide süzme. |
| `ASearchDelay: Cardinal` | 500 | Aramayı geciktirme süresi (ms). |
| `AMinSearchLength: Integer` | 3 | Bu uzunluğun altında `AOnSearch` çağrılmaz. |
| `AClearTargetsOnCascade` | False | Push'tan önce hedeflerin değerini temizler. |
| `AFilterOnPopup` | True | Liste her açılışta `AOnFilter`'ı çağırır. |
| `AEditOnPopup` | False | DB editöründe açılışta dataset'i Edit kipine alır. |
| `AOnSearch` | | `(Sender; ASource; var AText, ATail: string; ANext: Boolean)`: artımlı arama. |
| `AOnLocate` | | `(Sender; ASource; const AKey: Variant)`: süzülmüş listede olmayan anahtarı getirir. |
| `AOnFilter` | | `(Sender; ASource, AMaster; const AMasterValue)`: pull. |
| `AOnCascade` | | `(Sender; ASource, ATarget; const AValue)`: her hedef için bir kez. |
| `RadSetting: TcxRadSetting` | | Tüketiciye özel `Key`, `Tag`, `Idx`, `Master`, `Control1..4`, `DataBinding`. |

Kodla tetikleme: `CascadeNow`, `FilterNow` (editörde); `ResetCaches`, `PullWarning`, `HasMaster` (Properties'te).

**Dikkat:**
- `AMinSearchLength = 3`: "TL", "kg" gibi kısa kodlar sessizce boş liste getirir. Bu tür listelerde 0 verin.
- **`Sender` ve `ASource`:**
  - `Sender` paylaşılan Properties nesnesidir. Tüketiciye özel bilgiyi `TDev.OwnProperties(ASource)` ile okuyun; `_OwnProperties` deprecated.
  - `ASource`, `OnLocate`'te nil olabilir.
  - Grid içinde `ASource` inplace editördür; kolona `TcxCustomTextEdit(ASource)._Host` ile ulaşılır.
- **Zincir kurulumu:**
  - Aynı RepositoryItem iki zincir konumunda kullanılamaz; zinciri tüketicinin kendi `Properties`'inde kurun.
  - İşleyici `SQL.Text`'i yeniden atarsa master parametresi kaybolur: yalnız parametreye değer atayın.
  - `AMasterValue` Null ya da Unassigned gelebilir; ikisini de kontrol edin.
- **Süzme kipleri:**
  - `afClientFilter` yalnız tamsayı ve metin anahtarlarında çalışır; 200 satırdan büyük listede `PullWarning` verir.
  - `afServerParam` bir UniDAC dataset'i ister.
- **Kaskad ne zaman çalışmaz:**
  - Yükleme, yıkım ve tasarım sırasında çalışmaz. Koddan yükledikten sonra `CascadeNow` çağırın.
  - Liste penceresi hiç açılmadıysa süzme de olmaz; `FilterNow` kullanın.
- Yalnız ana iş parçacığı.

### TRadComboBox / TRadDBComboBox / TRadComboBoxRepository

Liste açılışta tek bir `AOnFill` olayıyla doldurulur. Master alanların değeri değişmediyse liste yeniden doldurulmaz.

```pascal
riSehir.Properties.AEditorId := 'sehir';
riSehir.Properties.AMasterFields := 'ulke';          // ';' ayraçlı
riSehir.Properties.AOnFill := DM.ListeDoldur;        // (Sender: TRadComboBoxProperties; ASource: TComponent; AParams: TParams; AItems: TStrings)
cbSehir.RepositoryItem := riSehir;
```

- **Diğer üyeler:**
  - Özellikler: `AOnCascade`, `AEditOnPopup` (False), `AllowDropDownWhenReadOnly` (True).
  - Metotlar: `ResetItems`, `FillItems`, `CascadeWarning`, `MissingMasterFields`.
- **Dikkat:**
  - Listeyi `AItems` parametresine doldurun. Repository atanmışsa editörün kendi `Items`'i kullanılmaz.
  - `OnButtonClick`'i yalnız repository'ye yazın; editöre de yazılırsa iki kez tetiklenir.
  - Zincir kurulu ama `AOnCascade` atanmamışsa hedefin listesi değişmez; `CascadeWarning` bunu bildirir.

### Lite combo editörleri: TRadComboBoxLite, TRadLookupComboBoxLite (+ DB, repository)

Satıcının combo ve lookup combo'su; tek farkı `Properties`'te `Buttons`, `Images` ve `OnButtonClick`'in Object Inspector'da
görünmesi. `RadSetting`, kaskad ve `AOnFill` yok; bunlar gerekiyorsa `TRadComboBox` / `TRadLookupComboBox` kullanın.

- Unit: `Rad.Dev` (RadKon). Palet: RadKon sekmesi.
- Editörler: `TRadComboBoxLite`, `TRadDBComboBoxLite` (`TRadComboBoxPropertiesLite`),
  `TRadLookupComboBoxLite`, `TRadDBLookupComboBoxLite` (`TRadLookupComboBoxPropertiesLite`).
- Repository: `TRadComboBoxRepositoryLite`, `TRadLookupComboBoxRepositoryLite` ("Rad ComboBox Lite", "Rad LookupComboBox Lite").
- Grid kolonu: `PropertiesClass` listesinde "Rad ComboBox Lite" / "Rad LookupComboBox Lite"; repository şart değil.

```pascal
cbCari.Properties.Buttons.Add.Kind := bkEllipsis;   // Buttons[0] açılır düğmedir (bkDown), silmeyin
cbCari.Properties.OnButtonClick := CariButtonClick; // (Sender: TObject; AButtonIndex: Integer)
```

- **Dikkat:**
  - `OnButtonClick`'te `AButtonIndex = 0` açılır düğmedir; kendi düğmeleriniz 1'den başlar.
  - Repository atanmışsa düğmeleri ve `OnButtonClick`'i repository'ye yazın; editörün kendi `Properties`'i kullanılmaz.
  - Düğme kodda eklenecekse alt sınıf gerekmez: `Buttons` satıcı sınıfında public'tir (`cxComboBox1.Properties.Buttons.Add`).

### TRadCheckComboBox / TRadDBCheckComboBox, TRadCheckListBox / TRadDBCheckListBox

Her öğe bir `Value` taşır. `EditValue` seçili değerlerin ayraçlı listesidir (`'t;f'`); SQL `in` ifadesi üretilebilir.

```pascal
cb.Properties.Items.AddItem('Aktif', 't');
cb.AValues := ['A', 'AS'];
S := cb.AValuesIn('cari_tip');      // "cari_tip in ('A','AS')"
lb.Items.AddItem('Aktif', 't');     // check list box: RadSetting kontrolün kendisinde
```

- **Özellikler:** `AValueDelimiter` (`;`), `AValueWrap` (False; `|a|b|` biçimi), `EditValueFormat` (`cvfStatesString`), `AValues`, `AHasValues`.
- **Dikkat:**
  - `OnStatesToEditValue` ya da `OnEditValueToStates` atanırsa olay kazanır, değer kipi sessizce kapanır.
  - Grid filtre satırında değer kipi çalışmaz.
  - DB editöründe `AValues` ataması kaydı Edit kipine alır. Combo alana `PostEditValue` ile ya da odak çıkınca yazar;
    liste kutusu veri kümesinin `Post`'unda yazar. Alan bağlı değilse ya da salt okunursa değer yalnız editörde kalır.

### RadSetting taşıyan editörler

Şu editörler stok DevExpress editörüne yalnız `Properties.RadSetting: TcxRadSetting` ekler; davranışları stok editörle aynıdır:
- `TRadButtonEdit`, `TRadImageComboBox`, `TRadExtLookupComboBox`, `TRadPopupEdit`
- bunların DB sürümleri ve `*Repository` öğeleri

`TcxRadSetting` alanları: `Key`, `Tag`, `Idx`, `Master`, `Control1..4`, `DataBinding` (salt okunur). Ayrıca DFM'e yazılmayan `Data: TObject`.

Zincir sorunlarını raporlamak için `TRadChain.Audit(ARoot): string` kullanılır; IDE'de "zincir denetimi" menüsü de var. `RadChainAudit` deprecated.

### TRadSvgImageList — SVG sanal listeden dolan DevExpress ikon listesi (`rad.svgimagelist`)

DevExpress bileşenleri SVG'yi ölçekli (`SVGOptions`) ve skin paletiyle yalnız bir `TcxImageList`'ten çizer
(`cxGraphics` `TdxImageDrawer` ve `cxButtons` sınıfa bakar; başka bir listeyi bitmap olarak, paletsiz esnetir).
`TRadSvgImageList` bir `TcxImageList`'tir: `Source` olarak verilen `TSVGIconVirtualImageList`'in ikonlarını aynı
sırayla SVG `TdxSmartImage` olarak kopyalar. Sıra ve adlar sanal listede yönetilir, DevExpress bileşenleri bu listeye
bağlanır.

`uses rad.svgimagelist;` (RadKon; SVGIconImageList paketini ister). Kurulum: forma ya da veri modülüne bırak,
`Source`'u sanal listeye bağla.

- **Dolma:** `Loaded`'da, `Source` atanınca ve sanal liste değişiklik bildirdiğinde (sıra, ad ya da SVG metni
  değiştiyse; boyut/renk bildirimi yeniden kurmaz). Tasarım anında da dolar, IDE'de ikon görünür.
- **Adlar:** her öğenin `Keywords`'ü sanal listedeki adıdır; `GetIndexByName`/`GetNameByIndex` onunla çalışır
  (`IsImageNameAvailable` = `Source` atanmış).
- **Koleksiyon:** her öğenin SVG'si koleksiyonda `CollectionName` ile aranır, kayıtlı numarayla değil. Koleksiyonun
  sırası değişince aynı numarada aynı ikon kalır (sanal listenin sırası değişmedikçe).
- **DFM:** görüntüler yazılmaz (yalnız konum ve biçim sürümü); SVG'nin ikinci kopyası olmaz.
- **`TRadSvgImageList.AdlariCoz(AOwner)`:** sahibin eylem, menü öğesi ve `TSVGIconImage` numaralarını `ImageName`'den
  yeniden hesaplar. Form DFM'den yüklenirken eylemler kayıtlı numarayı kullanır (liste başka modüldeyse bağ yüklemeden
  sonra kurulur, VCL adı yeniden çözmez); sıra değişebiliyorsa formun `DoCreate`'inde çağırın. Adı olmayan ya da
  listede bulunmayan öğeye dokunmaz.

Tuzaklar:

- Sanal listenin öğe sırası koddan değişince VCL bildirim üretmez: sıralamadan sonra `Source.Change` çağırın.
- `TcxButton`'ın `ImageName`'i yok; ikonu eylemden alsın, yoksa sıra değişince kayar.
- Sanal listenin kendi `FixedColor`/`GrayScale` ayarı bu listeye geçmez; renk DevExpress paletinden gelir.

Test: `src/test/unit/rad.svgimagelist.Tests.pas` (`src/test/scratch/rad_svgimagelist/build_and_run.bat`).

### TSkinRenk — DevExpress dışı bileşenler için skin renkleri (`Help.Dev`)

DevExpress olmayan bileşenleri (scControls, TMS, kendi çizimin) aktif DevExpress skin ve paletiyle aynı renge boyamak için kullanılır. Global `SkinRenk` kaydı düz RGB `TColor` alanları taşır. Skin ya da palet değişince alanlar kendiliğinden yenilenir.

`uses Help.Dev;` (RadKon, örtük). Kurulum: açılışta bir kez, skin yüklendikten sonra:

```pascal
TSkinRenk.OnChanged := SkinRenkUygula;   // isteğe bağlı: renkler değişince çağrılır
TSkinRenk.Init;                          // dinleyiciyi kaydeder, renkleri doldurur, OnChanged'i bir kez çağırır
...
Panel1.Color := SkinRenk.HeaderFill;
```

| Alan | Kaynak | Ne için |
|---|---|---|
| `HeaderFill`, `HeaderText` | cxGroupBox başlığının çizilen rengi, `GroupBoxTextColor` | panel/grup başlığı bandı |
| `HeaderBorder` | `DefaultGridLineColor` | kenar, ayırıcı çizgi |
| `Content`, `ContentText` | `DefaultContentColor` / `TextColor` | editör ve içerik zemini |
| `Selection`, `SelectionText` | `DefaultSelectionColor` / `TextColor` | seçili kayıt |
| `SearchHighlight`, `SearchHighlightText` | `DefaultSearchResultHighlight*` (yoksa sarı/siyah) | arama vurgusu |
| `Focus`, `FocusText` | arama vurgusuyla aynı çift | odaktaki editör (`dm.dev` bunu `DefaultEditStyle.StyleFocused`'a yazar) |
| `class var OnChanged: TNotifyEvent` | | renkler yenilendikten sonra, ana thread'de |
| `class procedure Init`, `class procedure Yenile` | | `Yenile`'yi elle çağırmak gerekmez |

Tuzaklar:
- Renkler skin renk adlarından değil `RootLookAndFeel.Painter`'dan okunur. Skin rengi adla arama (`GetColorByName('ContainerBorderColor')` gibi) yanlış sonuç verir. Boyayıcının `DefaultHeaderColor`'ı da WXI'de `$AFAFAF` verir; ekrandaki başlık ise `$FAFAFA`'dır. Başlık için `HeaderFill` kullan.
- Odak rengi bilerek seçim rengi değildir. Editör içindeki metin seçimi `clHighlight` (mavi) ile çizilir, mavi bir zemin seçili metni görünmez yapar.
- `OnChanged` tek bir işleyicidir. Birden fazla yer dinleyecekse işleyiciyi zincirle.
- Ölçülen: `TcxDefaultEditStyleController.StyleFocused.Color`, kendi stili atanmamış bağımsız bir `TcxTextEdit`'i skinli hâlde de boyuyor.
- DOĞRULANMADI: kendi `StyleFocused.Color`'ı atanmış editörler ile grid içindeki editörler (grid stillerini kullanırlar) bu rengi büyük olasılıkla almaz.
- Test: `src/test/scratch/rad_dev_repolisteners/SkinRenkTest.dpr` (TheBezier, WXI, WXI Darkness, Fireball paleti, skinsiz).

Skin elemanlarını adla okumak için `TdxSkinHelp` (`help.dev.skin`) vardır:
- `SkinColor(AName)`
- `SkinElementColor(AGroup, AElement)`
- `SkinElementTextColor(AGroup, AElement)`
- `SkinElementPixel(AGroup, AElement)`: elemanı çizip ortadaki pikseli okur.

Renk keşfi için `TSkinColorViewer.Create(AHostPanel)` aktif boyayıcının ve skinin renklerini örnek kutularla listeler. Bir kutuya tıklamak, o rengi okuyan kodu panoya kopyalar.

### TRadPermission ve IPermission (`Permission.Edit`, `rad.permission`)

- **Ne yapar:**
  - `Tree` yetki tanımlarını JSON olarak tutar; DFM'de ya da bir veritabanı alanında saklanır.
  - `Edit` / `Show` düzenleyiciyi modal açar.
  - `Data: IPermission` verilmiş yetkilerin kümesidir.
- **Kurulum:**

```pascal
Perm1.Storage := psDatabase;                 // psDfm (varsayılan) ya da psDatabase
Perm1.DataBinding.DataSource := dsAyar;
Perm1.DataBinding.DataField := 'yetki_tree';
Perm1.Edit;
Perm1.Data.FromJson('["stok.ekle"]');
if Perm1.Data.Get('stok.ekle') then ...
```

**`Get` ve `TRadPermissions.SilentError` (karar, 2026-12-17):** küme yalnız verilmiş adları tutar, bu yüzden
"reddedildi" diyemez. `SilentError` süreç genelinde tek bir ayardır, varsayılanı `False`'tur (katı kip).

| Durum | `SilentError = False` (varsayılan) | `SilentError = True` |
|---|---|---|
| Ad listede | True | True |
| Hiç yüklenmedi (`FromJson`/`Add` çağrılmadı ya da `Clear` sonrası) | `ERadPermission` | `ADefault` |
| Yüklendi, ad listede yok, `ADefault = True` | `ERadPermission` | True |
| Yüklendi, ad listede yok, `ADefault = False` | False | False |

`IsLoaded` kümenin yüklenip yüklenmediğini söyler. Hiç yetkisi olmayan kullanıcı için `Data.FromJson('[]')`
çağırın: küme yüklenmiş sayılır ve eksik ad hata değil False olur. Eski davranış için host açılışta
`TRadPermissions.SilentError := True;` yazar.

**Dikkat:**
- **`Data`'yı uygulama yükler (karar, 2026-11-06):** bileşen boş başlar ve hiçbir kaynaktan yüklemez.
  Bileşen yalnız tanımları (`Tree`) saklar. Bir kullanıcıya verilen yetkiler hostun kendi yetki
  sistemindedir (ERPPlus); host girişten sonra onları `Data.FromJson('["stok.ekle", ...]')` ya da
  `Data.Add` ile yükler. Kütüphane ikinci bir yetki tablosu tutmaz.
- **Veritabanında saklama:**
  - `SaveToField` bağlantı eksikse `ERadPermission` fırlatır; `LoadFromField` aynı durumda False döner.
  - `psDatabase` seçiliyken IDE'deki düzenleme canlı veritabanına yazar.
  - `Loaded`, yalnız çalışma zamanında ve `psDatabase` iken alandan yükler.
  - `Edit` ve `Show` da yalnız `psDatabase` iken alandan tazeler; `psDfm`'de alan bağlı olsa bile okunmaz.
    Açıkça çağrılan `LoadFromField` kipe bakmaz, okur.
- **`TRadQuerySetting.LoadPermission` katı kipte fırlatır:** `<kapsam>.add`, `.edit`, `.delete` adlarını
  `ADefault = True` ile sorar. Kipte bu üç ad verilmiş yetki listesinde olmalı ya da `SilentError` açık olmalı;
  yoksa sorgu ayarı yüklenirken `ERadPermission` çıkar.
- `ERadPermission` artık `rad.permission`'da tanımlı; `Permission.Edit`'teki ad aynı sınıfın takma adıdır.
- `Get`, `IsExists` ve `Add` anahtarı büyük/küçük harf duyarsız eşler; Türkçe karakterli anahtarlar çalışır
  (`src/test/unit/rad.permission.Tests.pas`).

### TRadActionList, TRadAction, TRadDataSetPost, TRadDataSetCancel (`rad.rtl`)

- **Ne yapar:**
  - `TRadActionList` kısayolları JSON olarak kaydeder ve geri yükler. `IRadStateful` olduğu için `TRadPropertiesStore.Items`'a eklenebilir.
  - Eylemler `GlobalKey: string` taşır: aynı anahtarlı eylemler formlar arasında aynı kısayolu paylaşır. JSON anahtarı `GlobalKey` doluysa o, değilse eylemin `Name`'idir.
- **Kod:** `ActionList1.ToJson`, `LoadFromJson(J)`, `ShortCutDefaultRestore`.
- **Dikkat:**
  - **Post'tan önce açık editör yazılır:** `TRadDataSetPost` önce `RadCommitEditors`, `TRadDataSetCancel` önce
    `RadCancelEditors` kancasını çağırır. İkisini `Help.Dev` atar (`rad.dev` onu kullanır; RadKon'da her zaman
    bağlıdır). Odaktaki editör bir cxGrid satır içi editörüyse değeri grid kaydına yazılır ya da (Cancel'da)
    atılır; bağımsız bir DB editörüyse alanına yazılır. Elle: `TDev.CommitEdit(Edit)`, `TDev.CancelEdit(Edit)`.
    Host kendi kancasını `Help.Dev` yüklenmeden önce atarsa ona dokunulmaz.
  - `TRadActionList.OnSave` bildirilmiş ama hiç çağrılmıyor; `OnLoad` yalnız `Loaded`'da çağrılıyor.
  - `rad.vcl` boş bir birim; içinde tip yok.

### Form yaratma: TFormHelper ve TFormFactory (`Help.vcl`)

Formu yaratmanın, tek örnek açmanın ve modal göstermenin tek yolu. `TFormHelper` her `TCustomForm`
sınıfına sınıf metodu ekler (`TKasa_K._Modal`); `TFormFactory` tek örnekleri bir sözlükte tutar ve
form olaylarını dinleyicilere dağıtır.

- **Birim:** `Help.vcl` (çekirdek; RadKon).
- **Kurulum:** `GlobalFormFactory` kendiliğinden yaratılmaz. Uygulama, ana formdan önce kurar:
  `GlobalFormFactory := TFormFactory.Create;` (ERPPlus bunu `ERPPlus.dpr`'da yapar).

```pascal
TKasa_Liste._Singleton(fsMDIChild)._SetStateMaximized;   // açıksa öne gelir, yoksa yaratılır
if TKasa_K._Modal = mrOk then ...                         // yaratır, gösterir, serbest bırakır
```

| Üye | İmza | Ne yapar |
|---|---|---|
| `_New` | `class function _New(const AFormStyle: TFormStyle=fsNormal; AOwner: TComponent = nil):TForm` | Her çağrıda yeni form. Sözlüğe kaydetmez, AutoFree bağlamaz |
| `_Singleton` | `class function _Singleton(const AFormStyle: TFormStyle = fsNormal; AOwner: TComponent = nil): TForm` | Bu sınıfın açık örneği varsa küçültülmüşse normale döndürüp öne getirir, yoksa yaratır. `GlobalFormFactory.GetForm` ile çalışır |
| `_Modal` | `class function _Modal(const APosition:TPosition = TPosition.poScreenCenter; const AOnCreate:TProc<TCustomForm>=nil; const AOnBeforeFree:TProc<TCustomForm>=nil):TModalResult` | Yaratır (sahipsiz), modal gösterir, kapanınca serbest bırakır |
| `_SetAutoFree` | `function _SetAutoFree(const aAutoFree:Boolean):TCustomForm` | `TRadFormBase` kapanınca kendini serbest bıraksın |
| `_SetStateMaximized` | `function _SetStateMaximized:TCustomForm` | Pencereyi büyütür (zincirlenir) |
| `_Active` | `function _Active: TCustomForm` | Görünen formu etkinleştirir. MDI çocukta ana forma odak verir (çocuğun kendi `SetFocus`'u bir şey yapmaz); `TFormFactory.GetForm` her dönüşte çağırır |
| `TFormFactory.Get<T>` | `function Get<T: TForm>(const AUniqueName: string = ''; const AFormStyle: TFormStyle = fsNormal; AOwner: TComponent = nil): T` | `AUniqueName` boşsa tek örnek (anahtar sınıf adı), doluysa o adla ayrı örnek |
| `TFormFactory.GetForm` | `function GetForm(AClass: TFormClass; const AUniqueName: string = ''; const AFormStyle: TFormStyle = fsNormal; AOwner: TComponent = nil): TForm` | `Get<T>`'nin sınıf referanslı hâli; `Get<T>` ve `_Singleton` bunu kullanır |
| `TFormFactory.New<T>` / `NewForm` | `function NewForm(AClass: TFormClass; const AFormStyle: TFormStyle; AOwner: TComponent = nil): TForm` | `_New` + AutoFree; düz `TForm`'a olay köprüsü takar |

- **Dikkat:**
  - **`_Singleton` ile `Get<T>` aynı örneği paylaşır** (ikisi de sınıf adını anahtar alır). `_New` ise sözlüğe
    hiç yazmaz: aynı formu bir yerden `_New`, başka yerden `_Singleton` ile açmak iki örnek üretir. Tek
    örnek istenen formu her yerde `_Singleton` (ya da `Get<T>`) ile açın.
  - **Tam sınıf eşleşmesi:** `TKasa_Liste` açıkken `TKasa_ListeOzel._Singleton` (türev) ayrı bir örnek açar.
  - `GlobalFormFactory` kurulmamışsa `_Singleton` açık bir hata verir; `_New` ve `_Modal` fabrikasız çalışır.
  - Aynı `AUniqueName` farklı bir sınıfla kullanılırsa `Get<T>`/`GetForm` hata verir (yanlış tipte form dönmez).
  - Modal formu `_Singleton` ile açmayın; `_Modal` formu kendi serbest bırakır.
  - `TRadFormBase` artık `TdxForm`'dan türer (`dxForms`). `TRadFormBaseMDI`: MDI çocukken sistem menüsü yoktur
    (büyütülünce simge ve düğmeler ana menü çubuğuna gelmez), büyütme kutusu kalır.
  - Spec: yok. Davranış testleri `src/test/scratch/rad_formfactory` (31 kontrol).

### TRadFormTabs (`rad.tms.formtabs`)

Her form (MDI olsun olmasın) bir TMS `TAdvOfficeTabSet` sekmesi olur. Pencereler bağımsız kaldığı için çoklu monitörde çalışır. RadKon paketinde; `TMSVCLUIPackPkg` gerekir.

```pascal
GlobalFormFactory := TFormFactory.Create;   // Help.vcl; kendiliğinden yaratılmaz
FormTabs1.AutoAttach := True;
FormTabs1.Attach(Form2);
```

- **Özellikler:**
  - `AutoAttach` (False).
  - `HideInactive` (False): sekmeli bir form etkinleşince MDI olmayan diğer sekmeli formlar gizlenir, sekmeleri
    kalır. Modal pencere ve sekmesi olmayan pencere (bekleme formu, ileti kutusu) gizletmez: modalın sahibi
    gizlenseydi modal kapanınca geri gelmezdi. Sekmeye bağlandığı an zaten etkin olan form (DFM'inde
    `fsMDIChild` + `Visible`) bağlanınca diğerlerini gizler. Çoklu monitörde False bırakın.
  - `OnAcceptForm(Sender; AForm: TForm; var AAccept: Boolean)`.
- **Metotlar:** `Detach`, `ActivateForm`, `TabOf`, `FormOf`.
- **Dikkat:**
  - **Hangi formlar sekme olur:**
    - Varsayılan kural modal formları, ana formu, sekme setinin bulunduğu formu ve görünmeyen formları dışlar.
    - `TRadFormBase`'de `ShowInTabs` (True) belirleyicidir.
    - Kod bir formu gizlerse sekmesi de kaldırılır.
  - **`GlobalFormFactory`:** nil iken `AutoAttach` fabrika dinleyicisini eklemez; yalnız `Screen.OnActiveFormChange` yolu çalışır.
  - Sekme kapatma ertelenir (`TThread.ForceQueue`); yalnız ana iş parçacığı.
  - Eski `rad.tms` birimindeki `TAdvOfficeMDITabSetHack` paketlenmemiş ve kullanılmıyor; `TRadFormTabs`'ı kullanın.

`TRadFieldCascade` için Veritabanı bölümüne, `TRadPropertiesStore` için Form durumu bölümüne bakın.

## Script sistemi (TMS Scripter) — host tarafı

ERP kullanıcısı ya da bir AI, programı yeniden derlemeden davranış ekler:
- Kaydet'ten önce kontrol, kayıttan sonra yan etki, formu değiştirme.
- Kontrol panelinde (KP) bir olaya bağlı ya da zamanlanmış iş.
- Modül menüsüne komut, script'in kendi penceresi, masaüstü widget'ı.

Ayrıntılar:
- Script'ler Pascal sözdizimiyle TMS Scripter 8.1'de çalışır.
- Şirket veritabanında 5 tabloda saklanır: `script_paket`, `script`, `script_parametre`, `script_db`, `script_kaynak`. Paketler tek bir `<kod>.radpaket` (JSON) dosyasıyla taşınır.
- Script türleri: `skForm`, `skEvent`, `skSchedule`, `skCommand`, `skLibrary`, `skWindow`.
- **Script yazmak** için: `.agents/skills/rad-script/SKILL.md` ve `docs/script-api.md`. Bu bölüm yalnız hostun yapacaklarını anlatır.

**Birimler ve paketler:**
- **ERP:** yalnız `uses rad.scripting;`. KP'de yalnız `uses rad.scripting.kp;`; tasarımcı ve IDE KP'de yok.
- **Masaüstü widget'ları:** `uses rad.desktop.script;`. `rad.scripting` bu birimi dışa vermez.
- **Paketler:**

| Paket | İçerik | Requires |
|---|---|---|
| RadKon | `rad.script`, script deposu | — |
| RadScriptTms (çalışma zamanı) | motor, kancalar, işler, facade | RadKon, TMSScripter, TMSScripter_VCL, DevExpress, UniDAC |
| RadScriptTmsDesign | tasarımcı, IDE, paket yöneticisi, `rad.scripting`, form özelleştirme oturumu | RadScriptTms |

- **Dağıtım:** ERP'ye RadScriptTmsDesign kurulur, KP için RadScriptTms yeter.

### ERP kurulumu (bağlantı kurulunca bir kez)

```pascal
uses rad.scripting;

var
  LSetup: TRadScriptingSetup;
begin
  LSetup := Default(TRadScriptingSetup);
  LSetup.Connection := cnSirketDB;          // TUniConnection, zorunlu (nil → ERadScript)
  LSetup.UserId := ...;  LSetup.UserName := ...;  LSetup.UserCode := ...;
  LSetup.CompanyCode := ...;  LSetup.CompanyName := ...;
  LSetup.Mailer := ...;                     // IRadScriptMailer; nil → Mail.Gonder ERadScript fırlatır
  // isteğe bağlı: OnLog, OnMessage, OnConfirm, OnWarning, OnError
  TRadScripting.Kur(LSetup);                // önceki kurulumu kapatır, 5 tabloyu gerekirse yaratır
end;
```

Diğer çağrılar:

```pascal
// Taban formda, DoCreate içinde inherited'dan sonra:
TRadScripting.Bagla(Self);   // düzen + script'ler + kancalar; script yoksa ya da derleme hatası varsa nil

// Modül başlangıcında, modülün 'komut' script'leri menüye:
TRadScripting.KomutlariBagla(Self,
  procedure(const ACode, ACaption: string; AOnExecute: TNotifyEvent)
  begin
    Komut(ACode, ACaption, 'Script', '', -1, AOnExecute, False);   // hostun kendi menü ekleme rutini
  end);

// Sistem → Script paketleri (yetki kontrolü hostta):
F := TRadScripting.PaketYoneticisi(Application);   // her çağrıda yeni, modeless form
F.OnOpenFormForDesign :=
  procedure(const AFormClassName, APackageCode: string)
  begin
    { host o sınıfın formunu açar, sonra: } TRadScripting.Tasarla(LForm, APackageCode);
  end;

// Kapanışta:
TRadScripting.Kapat;
```

| Üye | Ne yapar |
|---|---|
| `TRadScripting.Kur(const ASetup: TRadScriptingSetup)` | Kurulum. Yeniden çağrılırsa önce `Kapat` yapar. |
| `Bagla(AForm: TCustomForm): TRadScriptAttachment` | Önce formun düzeni (`<Sınıf>.duzen.json`) uygulanır. Sonra sınıfın ve atalarının script'leri yüklenir (önce ata), kancalar kurulur ve `Form_AfterCreate` çalışır. |
| `KomutlariBagla(AModule: TComponent; const AAdd: TRadScriptAddCommand)` | Modülün `komut` script'leri için `AAdd`'i çağırır. Script tarafındaki giriş rutini `<Kod>_Execute(Sender)`. |
| `PaketYoneticisi(AOwner): TRadScriptPackagesForm` | Paket yöneticisi. "IDE'de aç" ve "Tasarla" düğmeleri bu formun içinde. |
| `Tasarla(AForm; const APackageCode): TRadScriptDesigner` | Açık formda tasarım kipi. Paket yoksa, korumalıysa ya da başka bir oturum açıksa `ERadScript` fırlatır. |
| `Kapat`, `Kurulu`, `Store: IRadScriptStore`, `Context` | Kapatır; durum sorgusu; script deposu; çalışma bağlamı. |
| `TRadScriptEngine.RegisterClass(AClass)`, `RegisterClassHidden(AClass; const AHiddenMembers: array of string)` | Script'lerin kullanabileceği ek sınıfları kaydeder. |
| `TRadScriptPackageFile.ExportPackage(APkg): RawUtf8`, `ImportPackage(const AJson): TRadScriptPackage` | `.radpaket` dosyası yazar ve okur. |

Hata sınıfları: `ERadScript` (alt sınıfı `ERadScriptFormat`) ve `ERadScriptExec` (alt sınıfları `ERadScriptCompile`, `ERadScriptRuntime`, `ERadScriptTimeout`).

### KP: olay ve zaman görevleri

```pascal
uses rad.scripting.kp;

Jobs := TRadScriptingKp.Kur(LKp, Bus, Workers);   // LKp: TRadScriptingKpSetup = ERP alanları + DeadlineMs (0 = sınırsız) + OnError
TRadScriptingKp.Yenile;                            // paketler değişince abonelikleri ve planları yeniler
TRadScriptingKp.Kapat;
```

- **Olay ve zaman script'leri:**
  - `olay` script'leri `Bus` (rad.eventbus) kanalına abone olur; `zaman` script'leri `Workers` (rad.worker) ile planlanır.
  - Her tetiklemede yeni bir motor yaratılır.
  - KP'de `Msg.Soru` her zaman `False` döner. `Msg.Bilgi/Uyari/Hata` pencere açmaz, metni `OnLog`'a
    (atanmamışsa mORMot loguna) yazar: görev bir worker iş parçacığında çalışır.
  - Her görev kendi bağlantısını açar: `Kur`'a verilen bağlantının ayarlarıyla (`ProviderName`,
    `ConnectString`, `SpecificOptions`, `Kur` anında okunur) yeni bir `TUniConnection`, görev bitince
    kapanır. Script'teki `Db` bu bağlantıyı kullanır; ana bağlantıya başka iş parçacığından dokunulmaz.
    `Kur`'dan sonra ana bağlantının ayarını değiştirmek görevleri etkilemez; `Kapat` + `Kur` gerekir.
- **Paket değişince:** KP'ye haber vermek hostun işidir. Yönetici tarafı `script.paket.degisti` kanalına yayın yapar, KP de `Yenile` çağırır.
- **Yenileme ve kapanış:**
  - `Yenile` çalışan script'i beklemez; o script kendi paket kopyasıyla biter.
  - `Kapat` çalışan script'lerin bitmesini bekler (süre sınırı + 5 sn; sınır yoksa 30 sn). Süre dolarsa bağlam serbest bırakılmaz, sızar ama çökme olmaz.
  - `TRadScriptJobs.WaitIdle(ms)` aynı beklemeyi elle yapar.
  - Olaylar (`OnError`, `OnRun`...) `Start` anında kopyalanır; sonradan atanan bir sonraki `Start`'ta geçerli olur.

### Masaüstü widget script'leri

```pascal
uses rad.desktop.script;

FScriptWidgets := TRadDeskScriptWidgets.Create;
FScriptWidgets.Load(TRadScripting.Store, Desktop1.Widgets);  // her '<Kod>_Yenile(W)' → 'script:<Kod>'
// paketler değişince: Load yeniden; kapanışta: Unload(Desktop1.Widgets) ve Free
```

- Bir script'in süre sınırı 3 saniye, yenileme aralığı 60 saniyedir.
- DOĞRULANMADI: Widget motorunda facade nesnelerinin (`Db`, `Msg`...) kurulduğu kodda görülmüyor. Widget script'inden `Db` kullanmadan önce deneyin.

**Dikkat:**
- **Bağlama ve form sınıfı:**
  - Bağlama anahtarı form sınıf adı ve bileşen `Name`'idir. Adsız bileşen ne kancalanır ne de tasarımcıda görünür.
  - Host sözleşmesi: kayıt formunda `btnKaydet`, `btnVazgec`, `qry`, `lyt` adları sabittir.
  - Form sınıfını `RegisterClass` ile kaydetmeyin: TMS'de kalıtım kopar.
- **İş parçacığı:**
  - `Bagla`, tasarımcı ve kancalar ana iş parçacığında çalışır.
  - Bir script motoru başka bir iş parçacığından durdurulamaz.
  - Script deposu thread-safe değildir: bağlantı başına bir depo.
- **Hata davranışı:**
  - `_After` kancasındaki hata gösterilir ama kayıt geri alınmaz. Transaction gerektiren kontrol `_Before`'a yazılır.
  - `ApplyPendingDbSteps` ilk hatada durur.
  - `DeletePackage`, script'in yarattığı kullanıcı tablolarına dokunmaz.
- **Ömür:** `TRadScriptAttachment` formun sahipliğindedir. `Kapat` açık IDE ve tasarımcı oturumlarını da kapatır.
- **Gereken paketler:** TMS Scripter (`TMSScripter`, `TMSScripter_VCL`; tasarım için `_Memo` ve `_IDE`), DevExpress, UniDAC.
- **Spesifikasyonlar:** `docs/specs/rad.script.md`, `rad.script.hooks.md`, `rad.script.facade.md`, `rad.script.ide.md`, `rad.script.designer.md`.

## e-Belge UBL modeli (`rad.ebelge`)

e-Fatura ve e-Arşiv faturasını UBL-TR 1.2.1 nesnesi olarak kurar, XML'e yazar, XML'den okur. İkisi de
aynı `TUblInvoice` class'ıdır; farkı `ProfileID` ve `InvoiceTypeCode` değeridir. Entegratöre gönderen
bileşen `TRadEBelge`'dir (aşağıda).

- **Birim:** yalnız `rad.ebelge` (giriş birimi; `rad.ebelge.ubl` ve `rad.ebelge.invoice`'ı takma adla dışa verir).
- **Paket:** RadKon (`xmlrtl` ister). **Kurulum çağrısı yok:** `TUblInvoice.Create` / `Free`.

```pascal
uses rad.ebelge;

LInv := TUblInvoice.Create;
try
  LInv.ProfileID := TUblProfile.TemelFatura;          // e-Arşiv: TUblProfile.EArsivFatura
  LInv.InvoiceTypeCode := TUblInvoiceType.Satis;
  LInv.UUID := KayitliEttn;                            // host üretir ve kaydeder
  LInv.IssueDate := Date;
  LInv.AccountingSupplierParty.Vkn('1234567890').Name('Satıcı A.Ş.').TaxOffice('Kadıköy')
    .Address('Moda Cd. 1', 'Kadıköy', 'İstanbul', 'Türkiye');
  LInv.AccountingCustomerParty.Tckn('11111111111').PersonName('Ali', 'Veli')
    .Address('Bağdat Cd. 2', 'Maltepe', 'İstanbul', 'Türkiye');
  LInv.AddLine('Kalem', 2, 'C62', 100).AddAllowance(10).AddTax(TUblTaxType.Kdv, 20, 'KDV');
  LInv.CalculateTotals;                                // ERP toplamını kullanan host çağırmaz
  LIssues := LInv.Validate;                            // TArray<TUblIssue>
  LXml := LInv.ToXml;                                  // UTF8String
finally
  LInv.Free;
end;

LWarnings := LInv2.LoadFromXml(LXml);                 // TArray<string>: bilinmeyen eleman, okunamayan değer,
                                                       // belge para biriminden farklı currencyID
```

| Üye | İmza | Ne yapar |
|---|---|---|
| `TUblInvoice.ToXml` | `function ToXml: UTF8String; overload` | XML bildirimli UTF-8, BOM yok, girintisiz |
| `TUblInvoice.ToXml` | `function ToXml(const AOptions: TUblWriteOptions): UTF8String; overload` | Aynısı, provider seçenekleriyle: `ID` doluysa modelin numarası yerine, `SignatureVkn` doluysa ve modelde imza yoksa imzalayanın yer tutucu `cac:Signature` bloğu yazılır. Model değişmez |
| `TUblInvoice.LoadFromXml` | `function LoadFromXml(const AXml: UTF8String): TArray<string>; overload` | Modeli temizleyip okur; uyarıları döner. Bozuk XML ya da `Invoice` olmayan kök `EUblError` |
| `TUblInvoice.LoadFromXml` | `function LoadFromXml(const AXml: TBytes): TArray<string>; overload` | Aynısı, dosyadan ya da yanıttan okunan bayt için; başta UTF-8 BOM olabilir. UTF-8 olmayan bayt da `EUblError` |
| `TUblInvoice.CalculateTotals` | `procedure CalculateTotals` | Başlık toplamlarını kalem değerlerinden toplar; çarpmaz, yuvarlamaz |
| `TUblInvoice.ComputeTotals` | `function ComputeTotals(out ATotals: TUblTotals): string` | Aynı hesap, modele yazmadan; desteklenmeyen belgede gerekçe döner |
| `TUblInvoice.Validate` | `function Validate: TArray<TUblIssue>` | Yerel ön denetim; `Path` model yoludur (`InvoiceLine[0].Item.Name`) |
| `TUblInvoice.AddLine` | `function AddLine(const AName: string; AQuantity: Double; const AUnitCode: string; APrice: Double): TUblInvoiceLine` | Kalem ekler; tutar `TUblMath.Round2(miktar × fiyat)` |
| `TUblInvoiceLine.AddAllowance` | `function AddAllowance(AAmount: Currency; const AReason: string = ''): TUblInvoiceLine` | İskonto ekler, kalem tutarından düşer |
| `TUblInvoiceLine.AddTax` | `function AddTax(const ATaxTypeCode: string; APercent: Double; const ATaxName: string = ''): TUblInvoiceLine` | Kalem tutarı üzerinden vergi ekler |
| `TUblParty` | `Id`, `Vkn`, `Tckn`, `Name`, `TaxOffice`, `Address`, `PersonName`, `Phone`, `Email` | Akıcı yardımcılar, `Self` döner |
| `TUblMath.Round2` | `class function Round2(AValue: Double): Currency` | 8 ondalığa, sonra yarım yukarı (sıfırdan uzağa) 2 ondalığa |
| Varsayılanlar | | `UBLVersionID = '2.1'`, `CustomizationID = 'TR1.2'`, `DocumentCurrencyCode = 'TRY'`, `CopyIndicator = False` |

- **Adlar:** özellik adları UBL eleman adlarıdır; liste özelliği de tekil UBL adını taşır (`InvoiceLine`,
  `TaxTotal`). Tek değerli sarmalayıcılar düz özelliktir: `Party.PartyName` = `cac:PartyName/cbc:Name`,
  `Party.PartyTaxScheme` = vergi dairesi, `Item.SellersItemIdentification` = stok kodu,
  `InvoiceLine.Price` = birim fiyat. Tam liste spec'te.
- **Tipler:** tutar `Currency`; birim fiyat, miktar, kur, oran `Double`. İsteğe bağlı sayı `TUblOptAmount` /
  `TUblOptNumber`: atanmamışla sıfır ayrıdır (`Sub.Percent := 0` yazılır, hiç atanmayan yazılmaz).
- **Tuzaklar:**
  - İsteğe bağlı alt parçalar ilk okunduklarında yaratılır. Boş kalan parça XML'e yazılmaz ve `Validate`
    onu denetlemez; okumak için dokunmak zararsızdır. Listeye eklenen kalem ise boş da olsa yazılır
    (`AllowanceCharge.Add(...)` sıfır tutarla `<cac:AllowanceCharge>` üretir): kullanmayacağınız kalemi eklemeyin.
  - `AddAllowance`, `AddTax`'tan önce çağrılır; sonra çağrılırsa `EUblError` (matrah eskirdi).
  - `CalculateTotals` `OZELMATRAH` faturasında ve muafiyet kodlu, tutarı sıfır olmayan alt toplamda
    `EUblError` fırlatır: bu belgelerde toplamları host verir. Kalemlerde vergi yoksa başlık `TaxTotal`'a
    dokunmaz. Tevkifatta `TaxTotal.TaxAmount` = vergiler − tevkifat (GİB örneklerine dayanıyor).
  - `ID` (fatura no) boş kalabilir, entegratör atar. `Signature`'ı provider ekler; `Validate` ikisini istemez.
  - Örnek setinde olmayan eleman okunurken atlanır ve uyarıya yazılır. İmzalı gelen belgenin özgün baytını
    host saklar; modelden yeniden üretilen XML imzayı korumaz.
  - Model belge başına tek para birimi tutar. `currencyID`'si `DocumentCurrencyCode`'dan farklı bir tutar
    yine okunur ama uyarıya yazılır (değer belge para birimiyle okunmuş sayılır). Uyarı listesi boş değilse
    model belgeyi eksik ya da farklı taşıyor demektir; okunan belgeyi kaydetmeden önce uyarılara bakın.
  - Okunmayan öznitelikler sessizce düşer; örneklerde tek görülen `DocumentCurrencyCode`'un kod listesi
    bilgisidir (`listAgencyName`, `listID`...). Metin boşluğu olduğu gibi korunur (kırpılmaz); satır sonu
    XML kuralıyla LF olarak gelir.
  - Dosyadan ya da veritabanından gelen baytı `LoadFromXml(LBytes)` ile doğrudan verin. `UTF8String(LBytes)`
    ile tipini zorlamayın: Win32'de tesadüfen çalışır, Win64'te boş string verir ve `LoadFromXml` "top level
    element" hatası fırlatır.
  - Okuyucu OmniXML'i adıyla ister; host'un `DefaultDOMVendor` ayarına dokunmaz (ölçüldü).
  - Thread: model nesnesi thread'e bağlı değildir ama aynı nesneyi iki thread'den kullanmayın.
- **Okuma ölçüldü (Faz 2):** GİB'in 35 fatura örneği Win32 ve Win64'te uyarısız okunur; her alan bağımsız
  bir ayrıştırıcının (Python ElementTree) çıkardığı değerle eşleşir. Test: `src/test/unit/rad.ebelge.invoice.Tests.pas`;
  örnekler git dışında, `src/test/scratch/rad_ebelge/prepare_samples.ps1` ile kopyalanır.
- **Yazma ölçüldü (Faz 3):** 35 örnek ve elle kurulan bir fatura yeniden yazılır, XSD'den geçer, tekrar
  okununca aynı veriyi verir ve GİB şematronuna yeni bulgu eklemez (Win32, Win64). Şematron yalnız testte
  çalışır; kütüphane göndermeden önce şematron denetimi yapmaz. `Validate` yalnız şematronun bir alt kümesini
  yerelde denetler; örneğin kalem miktarında boş birim kodu hata, listede olmayan birim kodu uyarıdır.
- **Spesifikasyon:** `docs/specs/e-belge/faz1-ubl-model.md`, `docs/specs/e-belge/faz3-ubl-yazma.md`; kararlar
  `docs/specs/e-belge/karar-belgesi.md`.

### XSD denetimi (`rad.ebelge.xsd`, isteğe bağlı)

Yazılan faturayı GİB'in UBL-TR şemasına karşı MSXML6 ile denetler. COM kullandığı için giriş birimine
girmez: isteyen host `rad.ebelge.xsd`'yi ayrıca ekler. Paket: RadKon.

```pascal
uses rad.ebelge, rad.ebelge.xsd;

LErrors := TUblSchema.Validate(SemaKlasoru, LInv.ToXml);   // SemaKlasoru: GİB paketinin xsdrt klasörü
if Length(LErrors) > 0 then
  Goster(string.Join(sLineBreak, LErrors));                 // ileti + yol: [/Invoice/IssueDate[1]]
```

| Üye | İmza | Ne yapar |
|---|---|---|
| `TUblSchema.Validate` | `class function Validate(const ASchemaFolder: string; const AXml: UTF8String): TArray<string>; static` | Boş dizi = geçerli; bozuk XML tek ayrıştırma hatası döner |
| `TUblSchema.PlaceholderNamespace` | `const` | Boş `ext:ExtensionContent`'e denetimden önce konan elemanın ad alanı |

- **Tuzaklar:**
  - COM'u çağıran thread'de host başlatır (`CoInitializeEx`); başlatılmamışsa MSXML yaratılamaz.
  - `ASchemaFolder` `maindoc\` ve `common\` klasörlerini içeren `xsdrt` klasörüdür; dosya yoksa ya da
    yüklenemezse `EUblError`. Şema çağrılar arasında önbelleğe alınmaz (her çağrı ~50 ms).
  - Boş `ext:ExtensionContent` (imza henüz yok) yer tutucuyla geçer; içi doluysa olduğu gibi denetlenir.
  - XSD `cac:Signature` ister. Provider eklemeden önce denetlerseniz bu hata gelir; `TUblInvoice.Validate`
    onu istemez (ADR-3.1).
  - İletiler MSXML'den gelir ve Windows diline göre değişir; içeriğine göre karar vermeyin, sayısına bakın.
  - Şematronun yerini tutmaz (kod listeleri, senaryo kuralları şematronda).

### TRadEBelge — entegratöre gönderim (`rad.ebelge`)

Beş işlem: mükellef sorgusu, gönderim, durum, e-Arşiv iptali, görüntü (PDF/HTML/imzalı XML). Entegratör
şirket başına `OnGetSettings`'te seçilir: `'edm'` ya da `'izibiz'`.

- **Birim:** yalnız `rad.ebelge`. **Paket:** RadKon (`RESTComponents` ve mORMot2 ister), palette `RadKon`.
- **Kurulum çağrısı yok:** veri modülüne bir `TRadEBelge` bırakın, `OnGetSettings`'i bağlayın.
- **Çalışan tam örnek (EDM):** `src/samples/ebelge/EdmFaturaGonder.dpr`. Akışı: alıcının PK etiketi, fatura kurma,
  `Send`, `Status`, PDF. Hesap bir JSON dosyasından okunur; `build_and_run.bat` derler ve test ortamına gönderir.

```pascal
uses rad.ebelge;

procedure TDm.EBelge1GetSettings(Sender: TObject; const AVkn: string;
  var ASettings: TEBelgeSettings; var AFound: Boolean);
begin
  AFound := SirketAyari(AVkn, ASettings);   // Provider='edm'|'izibiz', UserName, Password, Test, Url, ChannelName, ApiKey
end;

LUser := EBelge1.CheckUser(SirketVkn, AliciVkn);                  // TEBelgeUserResult
if LUser.IsSuccess and LUser.Value.Registered then
  LInv.ProfileID := TUblProfile.TemelFatura
else
  LInv.ProfileID := TUblProfile.EArsivFatura;
LInv.UUID := KayitliEttn;                                        // TRadEBelge.NewUuid ile üretip ÖNCE kaydedin
LOptions.ReceiverAlias := PkEtiketi(LUser.Value.Aliases);        // EDM e-Fatura: AliasType = 'PK' olan etiket
LSent := EBelge1.Send(SirketVkn, LInv, LOptions);                // TEBelgeSentResult
if LSent.IsSuccess then
  Kaydet(LSent.Value.No, LSent.Value.State)                      // No boş olabilir: Status sonra verir
else if LSent.ErrorCode = TEBelgeErr.Uncertain then
  LStatus := EBelge1.Status(SirketVkn, ekEFatura, LInv.UUID);    // yeniden GÖNDERMEYİN, önce sorun
```

| Üye | İmza | Ne yapar |
|---|---|---|
| `CheckUser` | `function CheckUser(const AVkn, AIdentifier: string; AKind: TEBelgeKind = ekEFatura): TResult<TEBelgeUser>` | `Registered = False` hata değildir; yalnız e-Fatura |
| `Send` | `function Send(const AVkn: string; ADoc: TUblInvoice; const AOptions: TEBelgeSendOptions): TResult<TEBelgeSent>` | Tür `ProfileID`'den (`EARSIVFATURA` → e-Arşiv). Önce `ADoc.Validate`; hata varsa istek gitmez (`Rejected`). Atanan numarayı `ADoc.ID`'ye yazar; nesnede değişen tek alan |
| `Status` | `function Status(const AVkn: string; AKind: TEBelgeKind; const AUuid: string): TResult<TEBelgeStatus>` | `State`, `Final`, ham `Code`/`Text`, GİB/alıcı `ResponseCode` |
| `Cancel` | `function Cancel(const AVkn: string; AKind: TEBelgeKind; const AUuid: string; const AOptions: TEBelgeCancelOptions): TResult<TEBelgeStatus>` | Yalnız `ekEArsiv` |
| `Render` | `function Render(const AVkn: string; AKind: TEBelgeKind; const AUuid: string; AFormat: TEBelgeFormat): TResult<TBytes>` | `efPdf`, `efHtml`, `efXml` (imzalı aslı) |
| `Inbox` | `function Inbox(const AVkn: string; const AQuery: TEBelgeInboxQuery): TResult<TArray<TEBelgeIncoming>>` | Gelen e-Fatura; `Default(TEBelgeInboxQuery)` okunmamışların hepsi. `Xml` imzalı UBL'dir: `LInv.LoadFromXml(LItem.Xml)` |
| `MarkRead` | `function MarkRead(const AVkn: string; const AUuids: TArray<string>; ARead: Boolean = True): TResult<Boolean>` | Faturayı KENDİ kaydınıza yazdıktan SONRA işaretleyin; `False` okunmadı yapar |
| `Supports` | `function Supports(const AVkn: string; AKind: TEBelgeKind; AOperation: TEBelgeOperation): Boolean` | Entegratör bu tür/işlemi destekliyor mu |
| `Provider` | `function Provider(const AVkn: string): TResult<IEBelgeProvider>` | Arka plan görevi için: ana thread'de alın, işlemleri görevde ondan çağırın |
| `NewUuid` | `class function NewUuid: string; static` | 36 karakter, büyük harf, süslü parantezsiz |
| `CloseSessions` | `procedure CloseSessions` | Oturumları kapatır; yıkıcı da çağırır |
| `ConnectTimeout` / `ResponseTimeout` | `Integer`, varsayılan 15000 / 120000 ms | |
| `ApplicationName` | `string`, varsayılan `'rad-library'` | İstek başlığındaki uygulama adı; `'ERPPlus-2.4.1'` gibi |
| `OnTrace` | `TEBelgeTraceEvent` | Her HTTP çağrısının istek/yanıt baytı; şifre, `ApiKey`, oturum kimliği `***`. Gerisi gelen bayt olduğu gibi kalır, UTF-8 olmayan hata sayfası da |

`ErrorCode` değerleri (`TEBelgeErr`): `NotSent` (gitmedi, yeniden denemek güvenli), `Uncertain` (sonuç
belirsiz: aynı ETTN ile `Status` sorun, yeniden göndermeyin), `Duplicate`, `Rejected` (içerik; `ErrorMsg`
entegratör koduyla başlar: `'11048: ...'`), `Settings` (ayar, kimlik, saat), `Unsupported`, `NotFound`
(`Status`/`Render`: entegratör bu ETTN'yi tanımıyor).

- **Tuzaklar:**
  - ETTN'yi gönderimden önce kaydedin. Belirsiz sonuçtan sonra aynı ETTN ile `Status` sorulur; yeni ETTN ile
    yeniden göndermek mükerrer fatura üretir.
  - `ADoc.ID` doluysa olduğu gibi gönderilir ve seri öneki kullanılmaz (`esFailed` sonrası yeniden gönderim
    yolu); boşsa numarayı entegratör `SeriesPrefix`'ten atar. `SeriesPrefix` üç karakter olmalı: büyük harf ya da rakam (GİB deseni `[A-Z0-9]{3}`, ör. `AK2`).
  - EDM canlı adresi dokümanda yok: canlıda `Url` boşsa `Settings` döner; bayinizin verdiği adresi ayara yazın.
    WSDL adresi (`...svc?singleWsdl`) yazılmışsa `?` sonrası atılır.
  - EDM e-Fatura alıcının PK etiketini ister: `CheckUser(SirketVkn, AliciVkn)` sonucundan `AliasType = 'PK'`
    olan etiketi `ReceiverAlias`'a verin; boşsa istek gitmeden `Rejected` döner. e-Arşiv'de etiket gönderilmez.
  - `SenderAlias`'ı boş bırakın: EDM oturumun GB etiketini kullanır. Aynı VKN'nin başka bir GB etiketi 11023
    ile reddedilir (ölçüldü).
  - EDM e-Arşiv iptali yalnız taslak, başarısız ve `SEND-SUCCEED` durumundaki faturada çalışır; işlenen
    (`esProcessing`) fatura 11049 ile `Rejected` döner. Önce `Status` ile durumu sorun.
  - EDM e-Arşiv faturayı alıcıya e-postayla göndermez: `Email` dolu gönderim `Unsupported` döner, sessizce
    atılmaz. EDM'de e-postayı uygulama gönderir (ör. `Render(..., efPdf)` ile alınan PDF).
  - **İzibiz numarayı yalnız seri önekinden atar:** `ADoc.ID` boşsa `SeriesPrefix` zorunlu (portalda tanımlı
    olmalı); ikisi de boşsa istek gitmeden `Rejected` döner. Önek gönderilmezse İzibiz `cbc:ID`'deki yer tutucuyu
    numara sayıyor (ölçüldü). Tanımsız önek `Settings` döner.
  - İzibiz faturada görüntü şablonu ister: belgede XSLT (`AdditionalDocumentReference`, `DocumentType = 'XSLT'`)
    yoksa hesabın İzibiz'deki varsayılan şablonu (`CUSTOMER_DEFAULT`) istenir.
  - İzibiz `Url`'si taban adrestir: yalnız şema ve host kullanılır (WSDL adresi yazılmışsa da çalışır). Boşsa
    test ortamı ya da canlıda İzibiz'in üç servis adresi kullanılır.
  - İzibiz e-Arşiv'de `Email` alıcıya e-posta gönderir; e-Fatura'da `Email` kullanılmaz. e-Arşiv iptalinde
    `InvoiceNo`, `CancelDate` (0: bugün), `TotalAmount` ve `Note` gönderilir.
  - İzibiz durumunda `Code` İzibiz'in sayısal kodu, `Text` uzun açıklamadır; sonucu `State` verir (106 hem
    imzalanıyor hem `SIGN - FAILED` olabilir, `State` metinden ayırır).
  - Thread: kütüphane thread yaratmaz. `OnGetSettings` ve `OnTrace` işlemi çağıran thread'de tetiklenir. Bir
    provider aynı anda tek çağrı yürütür, farklı hesaplar paralel çalışır. Bileşeni yok etmeden önce arka plan
    görevlerinizi bitirin.
  - Ayar değişince (şifre, kanal adı, `ApiKey`) sıradaki işlem yeni oturum açar; eski oturum kapatılır.
  - `ResponseTimeout` yaklaşık değerdir: WinHTTP adım başına uygular, 1500 ms'lik değerde zaman aşımı 4 sn'de
    ölçüldü.
  - `Default(TEBelgeProviderResult)` yazmayın: Delphi 37.0 derleyici iç hatası verir (F2084).
- **Ölçüldü (Faz 5):** taşımanın baytları yerel dinleyiciyle; bütün istek zarfları EDM WSDL şemasına karşı;
  **EDM test ortamında** `CheckUser`, e-Fatura ve e-Arşiv `Send`, `Status`, PDF/HTML/XML `Render` çalıştı. Aynı
  ETTN'nin ikinci gönderimi `Duplicate` (11048), bilinmeyen ETTN'nin durumu `NotFound` (11017) döner.
  e-Arşiv `Cancel` da çalıştı: `SEND - SUCCEED` durumundaki fatura iptal edildi, durum `esCancelled` oldu.
- **Gelen fatura:**

```pascal
LInbox := EBelge1.Inbox(SirketVkn, Default(TEBelgeInboxQuery));   // TEBelgeInboxResult: okunmamışlar
for LItem in LInbox.Value do
begin
  LInv := TUblInvoice.Create;
  try
    LUyarilar := LInv.LoadFromXml(LItem.Xml);       // tanınmayan eleman uyarı olur; uyarı = kaybolan veri
    GelenKaydet(LItem.Uuid, LItem.Xml, LInv);       // imzalı aslı (Xml) da saklayın
  finally
    LInv.Free;
  end;
  EBelge1.MarkRead(SirketVkn, [LItem.Uuid]);        // kayıttan sonra; çökme olursa sonraki çekişte yine gelir
end;
```

  - Yalnız e-Fatura; e-Arşiv gelen kutusuyla gelmez.
  - `IssueDate` sorgu aralığı belge tarihidir. `Limit` boşsa entegratörün varsayılanı.
  - `LoadFromXml`'in döndürdüğü uyarı, modelin taşımadığı bir eleman demektir; o veri modele geçmez. Asıl kayıt
    imzalı `Xml`'dir, onu da saklayın. İzibiz test kutusundaki 40 gerçek fatura uyarısız okunuyor (vade
    `PaymentMeans.PaymentDueDate`, vergi kuru `TaxExchangeRate`, para birimi kodları, yuvarlama
    `LegalMonetaryTotal.PayableRoundingAmount`, sipariş satırı `InvoiceLine.OrderLineReference` dahil).
  - `BillingReference` öğesi `TUblBillingReference`'tır: iade edilen fatura `InvoiceDocumentReference`'ta,
    varsa ek belge (e-Arşiv faturası) `AdditionalDocumentReference`'ta.
  - `PayableRoundingAmount` verilirse `CalculateTotals` onu ödenecek tutara ekler, `Validate` da öyle karşılaştırır.
  - İzibiz'de numara atamak için kullanıcınıza portalda e-Fatura ve e-Arşiv serisi tanımlı olmalı; yoksa
    `Settings` döner ("seri ön eki sistemde bulunamadı/tanımlı değil").
  - İzibiz e-Arşiv faturasında gönderim şeklini ister: `AdditionalDocumentReference` öğesine
    `DocumentTypeCode := 'SendingType'`, `DocumentType := 'KAGIT'` (ya da `'ELEKTRONIK'`) ekleyin. Yoksa istek
    gönderilmeden `Rejected` döner (İzibiz'in kendisi ayrıntısız 10003 verir).
  - İzibiz e-Arşiv durum sorgusu 10008 dönerse fatura yok demek değildir (kuyruktaki fatura için ölçüldü): sonuç
    `NotFound` değil, sonra yeniden sorun. Yalnız `NotFound` yeniden gönderim gerektirir.
- **Ölçüldü (Faz 6, İzibiz test ortamı):** `CheckUser`, e-Fatura `Send`, `Status`, PDF/HTML/XML `Render` çalıştı;
  aynı ETTN `Duplicate`, bilinmeyen ETTN iki türde de `NotFound`. e-Arşiv `Send`, `Status`, PDF/HTML/XML
  `Render`, `Cancel` da çalıştı (`SendingType` referansıyla). `DOĞRULANMADI:` e-Fatura imzasının tamamlanması:
  test hesabında İzibiz'in kendi örnek faturası da `SIGN - FAILED`; İzibiz'e sorulacak.
- **Ölçüldü (gelen kutusu, İzibiz test ortamı):** 20 gelen fatura alındı ve 20'si `TUblInvoice`'a aktarıldı;
  `MarkRead` READ/UNREAD çalışıyor. EDM'de de ölçüldü: 20 fatura uyarısız, `MarkRead` READ/UNREAD çalışıyor.
- EDM gelen kutusunda tarih aralığı en çok 59 gün olabilir (60 gün 11098 ile `Rejected`). `EndDate` boşsa bugün
  gönderilir. EDM başlığındaki `ProfileID` bazen `0` gelir; kesin profil için `Xml`'i okuyun.
- **Spesifikasyon:** `docs/specs/e-belge/faz4-provider.md`.

## Çekirdek servisler (RTL + mORMot2)

**Paketler:**
- RadKon'da: `rad.core`, `rad.cache`, `rad.config`, `rad.cipher`, `rad.cmd`, `rad.eventbus`, `rad.thread`, `rad.utils`.
- Hiçbir pakette değil, projeye kaynak olarak eklenir: `rad`, `rad.AESObj`, `rad.hash`, `rad.worker`, `rad.date`, `rad.tms`, `help.date`, `help.str`, `help.rtti`, `help.mormot`.

### rad — uygulama tekili

```pascal
uses rad;

Caption := TRadApp.Instance.Info.AppInfo;
TRadApp.Config.SetV('ui.tema', 'koyu');       // TRadConfig
TSmartCache.Global.AddOrSet('k', 42);
```

- **Bağımlılıklar:** JCL (`JclSysInfo`) ve `Dext.Types.UUID`.
- **İlk çağrı:** `TRadApp.Instance` ve `TRadApp.Config` ilk kullanımda kilitsiz oluşturulur; ilk çağrıyı ana iş parçacığında yapın.
- **`TRadApp.Folders.App`:** çalışan exe'nin klasörü, sonunda ayraçla. 2026-11-06'ya kadar boş dönüyordu.
- **Deprecated rutinler:** `RadApp`, `Config`, `DateEQ`/`LT`/`LE`/`GT`/`GE`, `FixDT`, `DayOfMonth2Date`. Yerine `TRadDate.*` kullanın.
- **Ad çakışması:** Aynı adlı rutinler `rad.utils`'te de var; ikisi birlikte kullanılırsa hangisinin geçerli olacağı `uses` sırasına bağlı.

### rad.core — TResult<T>, kilitler, ILockable

```pascal
var
  R: TResult<Integer>;
begin
  R := TResult<Integer>.Success(5);       // atama şart: atamadan çağırmak derlenir ama bir şey yapmaz
  if R.IsSuccess then X := R.Value;       // başarısızsa Value EInvalidOpException
  R.SetFailure('hata');                   // yerinde değiştirir (closure'lar için)
  R := TResult<Integer>.Failure('Bağlantı yok', 'NotSent');   // ikinci argüman: ErrorCode
  if R.ErrorCode = 'NotSent' then Tekrarla;                    // kod makine içindir, ileti insan için
end;

type
  TMyRepo = class
  private
    FLock: TRadLock;                      // alan olarak tutun, kopyalamayın
  public
    procedure Oku;
  end;

procedure TMyRepo.Oku;
begin
  FLock.LockedRead(procedure begin { ... } end);   // LockedWrite, LockedUpdate da var
end;
```

- **Kilit seviyeleri:** `TRadLock` çok okuyucu / tek yazar çalışır: `ReadLock`, `WriteLock`, `UpdateLock` + `Unlock`; ya da `LockedRead/Write/Update`.
- **Dikkat:**
  - **İç içe kilit:** `TRadLock`'ta ReadLock içinde WriteLock (ya da tersi) **sessizce sonsuz döner**. Okuyup sonra yazacaksanız `UpdateLock` ile başlayın.
  - **Kilit tipi seçimi:** `TRadOSLock` için `Done` çağrısı zorunludur. `TRadOSLock` ile test edilmiş kod `TRadLock`'a çevrilince kilitlenebilir. Varsayılan `TRadLock`.
  - **Kilidi dışarı vermek:** record tipli bir kilit property ile dışarı verilecekse `PRadLock` (işaretçi) döndürün, değer değil (`delphi-conventions.md`).
  - **Paylaşılan veri:** veriyi paylaşan çocuk nesne `GetSafe`'i override edip kökün kilidini döndürür.
  - **`Enabled` değişimi:** kilit tutuluyorken `Enabled` değiştirmek `ERadLock` fırlatır.
  - **`ErrorCode`:** yalnız `Failure(AErrorMsg, AErrorCode)` ve `SetFailure(AErrorMsg, AErrorCode)` doldurur;
    kodsuz `Failure`/`SetFailure`, `Success`/`SetSuccess` ve `FromException` boş bırakır (aynı değişkene
    yeniden atamada da). Her sistem kendi kod sabitlerini tutar (`TEBelgeErr`); kodlara sistem öneki konmaz.

### rad.cache — ISmartCache

Thread-safe bir anahtar → `TValue` deposu. Değişiklik olayları, JSON/YAML/XML dosyaya kaydetme ve otomatik kayıt sunar.

```pascal
var
  C: ISmartCache;
begin
  C := TSmartCache.New;                                   // interface: Free yok
  C.AddOrSet('db.host', 'localhost');
  N := C.Get('db.port', 5432);
  L := TSmartCacheView(C).Get<TStringList>('liste', nil);
  C.RegisterEvent('db.host',
    function(K: string; O, N: TValue): Boolean
    begin
      Result := True;                                     // False yazmayı iptal eder
    end);
  C.FileSave('ayar.json');
  C.FileLoad('ayar.json');
end;
```

- **Diğer üyeler:**
  - `TryGet<T>`: istisna fırlatmaz.
  - `GetOrAdd(AKey, AFactory)`: değer yoksa üretir.
  - `SectionKeys(ASection)`: bir bölümün anahtarları.
  - `SetDoc`/`GetDoc`: belgeyi kopya olarak saklar.
  - `LoadJson(AJson, AClearFirst = True)`: JSON'u noktalı anahtarlara açar.
  - `AutoSave`: 5-10 sn gecikmeyle kaydeder.
  - `TSmartCache.Global`: ortak örnek.
- **Dikkat:**
  - **Tutma biçimi:** bir örneği ya `ISmartCache` olarak ya da `TSmartCache` olarak tutup `Free` edin; ikisini karıştırmayın.
  - **Nesneler:** cache, içindeki `TObject` değerlerin sahibi değildir.
  - **Tipler:** tip uyuşmazlığı "bulunamadı" sayılır. `'42'` metin olarak saklandıysa `Get('k', 0)` 0 döner.
  - **`GetOrAdd`:** üretici fonksiyon yazma kilidi altında çalışır; içinden aynı cache'e erişmeyin.
  - **Şifreli kayıt yok:** `FileSave(..., ACipher = True)` `ESmartCacheJson` fırlatır.
  - **Deprecated:** `NewSmartCache`, `Cache`.

### rad.config — TRadConfig

mORMot tabanlı ayar nesnesi. JSON/YAML/INI dosyasını published özelliklere yükler; serbest anahtarları `Root: IDocDict`'te tutar.

```pascal
Cfg := TRadApp.Config;
Cfg.SetV('tema', 'koyu').SetV('boyut', 12);
T := Cfg.Get('tema', 'acik');
Cfg.RecordSave<TMyRec>('pencere', R);
Cfg.SaveIfNeeded;                       // içerik değişmediyse yazmaz
```

- **Dikkat:**
  - **Açılış:** dosya adı `<exe>.setting.json`; dosya varsa açılışta yüklenir. Dosya bozuksa `ERadConfig` fırlatır ve kaydı kapatır (varsayılanlar bozuk dosyanın üzerine yazılmasın). Kayıt, başarılı bir `LoadFromFile` ya da yeni bir `FileName` ile yeniden açılır.
  - **`LoadFromFile`:** başarısız yükleme (dosya var ama okunamıyor) yazma hedefini ve biçimi değiştirmez, `False` döner. Olmayan ya da boş dosya hedef olur (ilk `SaveIfNeeded` oluşturur). Biçim (INI/YAML/JSON) her başarılı yüklemede o dosyadan alınır.
  - **Kapanış:** `Destroy` kaydetmez. Kapanışta `SaveIfNeeded`'i siz çağırın.
  - **`Json` özelliği** bir anlık kopya döner; kopyadaki değişiklik kaybolur.
  - **`Root`:** yalnız serileştirme için published. Doğrudan okumak ya da değiştirmek kilidi atlar; `GetValue`/`SetValue`/`SetJson` ya da `Json` kullanın.
  - **Yanlış tip:** `Get` tipe çevrilemeyen değerde varsayılanı döner ve `TSynLog`'a `sllWarning` yazar. Yalnız dönüşüm hataları (`EVariantError`, `ESynVariant`) yakalanır; başka bir hata yükselir.
  - **Kayıt:** `SaveIfNeeded` önce aynı klasörde `<dosya>.tmp`'ye yazar, sonra asıl dosyanın yerine taşır. Yazma ortasında çökme dosyayı yarım bırakmaz. Başka bir süreç dosyayı açık tutuyorsa taşıma başarısız olabilir: `False` döner, eski dosya bozulmaz, sonraki çağrı yeniden dener.

### rad.cipher — IRadCipher (AES-GCM)

Bayt dizilerini şifreler ve kurcalamayı yakalar.

```pascal
var
  C: IRadCipher;
begin
  C := TRadAesGcmCipher.Create(LKey);   // Create(const AKey; AKeySizeBits: Integer = 256)
  FillZero(LKey);
  Enc := C.Encrypt(Plain);              // aynı girdi her seferinde farklı çıktı verir
  Plain := C.Decrypt(Enc);              // bozulmuş veride ERadCipherData
end;
```

- **Dikkat:**
  - **Koruma düzeyi:** saklanan veriyi gizler, gerçek gizlilik sağlamaz. Anahtar exe'nin içindedir; kart, sağlık verisi ya da başkasının sırrını buraya koymayın.
  - **Anahtar:** kit varsayılan bir anahtar taşımaz. Her uygulama kendi anahtarını üretir; birim başlığında anahtarı parçalara bölüp birleştirme örneği var.
  - **Anahtar boyutu:** 128, 192 ya da 256 bit; başka bir boyutta `ERadCipherKey` fırlatılır.
  - Thread-safe.

### rad.cmd — ICmds (komut kaydı)

```pascal
var
  Cmds: ICmds;
begin
  Cmds := TRadCmds.New;
  Cmds.RegisterCommand('Topla',
    function(S: TObject; const A: TArray<TValue>): TValue
    begin
      Result := A[0].AsInteger + A[1].AsInteger;
    end);
  R := Cmds.Execute('topla', nil, [1, 2]);
  Cmds.ExecuteAsync('topla', nil, [1, 2], procedure(V: TValue) begin end);
end;
```

- **Dikkat:**
  - Komut adları büyük/küçük harf duyarsızdır.
  - `Execute` bilinmeyen bir adda `Exception` fırlatır; `TryExecute` hatayı loglayıp False döner.
  - `ExecuteAsync`'in `OnDone` ve `OnError` geri çağırımları ana iş parçacığına aktarılır.
  - Masaüstünde göstermek için: `TRADCommands.AddSource(TRadDeskCmdSource.Create(Cmds))`.

### rad.eventbus — TChannelBus

Adlandırılmış kanallarla pub/sub veriyolu.
- **Teslim modları:** `dmSync`, `dmAsync`, `dmMainSync`, `dmMainAsync`.
- **Diğer özellikler:** joker kanal adları (`'siparis.*'`), debounce, interceptor'lar.

```pascal
Sub := TChannelBus.Global.Subscribe<TSiparisEvent>('order.process', dmMainAsync,
  procedure(const E: TSiparisEvent) begin { ... } end);
TChannelBus.Global.Publish<TSiparisEvent>('order.process', S);
Sub.Unsubscribe;          // ya da WaitAndUnsubscribe(ATimeoutMs): çalışan teslimleri bekler
```

- **Abonelik biçimleri:**
  - `Subscribe` dinamik biçimde `TArray<TValue>`, JSON biçiminde `IDocDict` yükü taşır.
  - `Publish<T>(AChannel, AEvent, ADelivery)` teslim modunu o yayın için değiştirir.
- **Ayrı bus ve hatalar:** yalıtılmış bir bus için `TChannelBus.New(AOverflowPolicy, AQueueDepth, AErrorIsolation)`. Abone hataları `OnError`'a gelir.
- **Dikkat:**
  - **Ömür:** `New` ile oluşturulanı `Free` edin. `Global`'i `Free` etmeyin.
  - **Tipler:** `Subscribe<T>` ve `Publish<T>` yalnız record tipleriyle çalışır.
  - **Abone türleri karışmaz:** generic, dinamik ve JSON aboneleri yalnız kendi türlerindeki yayını alır.
  - **`UnsubscribeChannel`** joker desenli abonelikleri silmez.
  - **Debounce:** abone başına tek zamanlayıcı; yoğun yayında thread sayısı artmaz. Sessizlikten sonra en son değer bir kez teslim edilir.
  - **Deprecated:** `ChannelBus` fonksiyonu; yerine `TChannelBus.Global`.

### rad.thread — TRadTask

Arka planda iş çalıştırır; yaşam döngüsü geri çağırımları UI iş parçacığında çalışır.

```pascal
TRadTask.Create(procedure(t: TRadTask) begin t.StepResult := TValue.From<Integer>(42) end)
  .Named('Yukle')
  .Before(procedure(t: TRadTask) begin t.SetData('q', Edit1.Text) end)
  .OnSuccess(procedure(t: TRadTask) begin Caption := t.StepResult.ToString end)
  .OnError(procedure(t: TRadTask) begin ShowMessage(t.ErrorMsg) end)
  .Retry(3, 500)
  .WithTimeout(10000)
  .Start;
```

- **Dikkat:**
  - **Ömür:** `Start` ve `Wait` görevi kendiliğinden serbest bırakır. `Free` çağırmayın, referansı sonra kullanmayın.
  - **Hatalı kullanım:** ikinci kez başlatmak (bitişten sonra ya da `OnFinally` içinden de) `ERadTaskAlreadyStarted` fırlatır; `Before` ikinci kez çalışmaz. `Create(nil)` `ERadTaskInvalidArgument` fırlatır.
  - **Zaman aşımı:** iş kendisi kontrol ederek durur. Süre dolunca `OnCancel` değil `OnTimeout` çalışır.
  - **Veri:** `StepResult` kilitsizdir, yalnız pipeline içinde kullanın; `Data` kilitlidir.
  - **`WhenAll`:** başlatılmamış bir görev döner ve verilen görevleri kendisi başlatır; onları ayrıca başlatmayın.
  - **İptal:** dışarıdan iptal için `TRadCancellation.NewSource` + `WithCancel`. `Before` içinde `t.Cancel` gövdeyi atlar; `OnCancel` ve `OnFinally` yine çalışır.

### rad.worker — Workers (iş havuzu)

```pascal
Id := Workers.Post(procedure begin { ... } end);
Workers.Every(procedure begin { ... } end, 60000);
Workers.Plan(procedure begin { ... } end, '0 */5 * * * ?');   // 7 alanlı Quartz maskesi (rad.date)
Workers.WaitJob(Id, 5000, True);
S := Workers.GetJobStatus(Id);
```

- Ayrıca `Delay`, `LongJob`, `ForEach` var.
- **Dikkat:**
  - **Ömür:** `Workers` global bir nesnedir, birim kendisi oluşturup serbest bırakır.
  - **Veri kopyalanmaz:** `Post`'a verilen `IDocDict` kopyalanmaz; gerekiyorsa kopyasını verin.
  - **`MaxWorkers`:** değiştirmek yeni bir havuz kurar, ucuz değildir. Eski havuz kuyruğundaki işleri bitirir ve `Workers` yok edilene kadar yaşar; çok sık değiştirmeyin.
  - **`WaitJob`:** iş zaten bittiyse hemen `True`; iptal edilmiş ya da bilinmeyen id için hemen `False`. Beklerken `Cancel(Id)` ya da `Clear` gelirse bekleyen hemen `False` ile uyanır. `PostMainThread` işlerini de bekler (ana iş parçacığında `AMsgWait = True` verin, yoksa iş hiç çalışamaz). Birden çok bekleyen aynı işi bekleyebilir.
  - **Durum tablosu:** yüksek hacimde `Clear` çağırın, kendiliğinden temizlenmez.
  - **COM:** COM kullanan sürücüler için `ComInitPerWorker := True`.
  - DOĞRULANMADI: örnek maskedeki `*/5` ve `?` söz dizimi çalıştırılarak denenmedi.

### rad.date ve help.date — tarih ve süre

- **`rad.date` parçaları:**
  - `TDtElapsed`: ns hassasiyetinde süre ölçümü. `T0 := TDtElapsed.Now; Ms := T0.Elapsed.ToMilliseconds`.
  - `TDtInterval`: takvimsel süre. `Now + TDtInterval.EncodeInterval(0, 1)`.
  - `TDtTimeZone`: saat dilimi. `TDtTimeZone.ToUtc(Now, 'Turkey Standard Time')`.
  - `TDtSchedule`: Quartz maskesiyle plan. `TDtSchedule.Create('0 0 9 * * ?').NextTime(Now)`.
- **`help.date`:** `TDateTime` için record helper, yaklaşık 90 metot.
  - Dönüşüm: `_ToISO8601`, `_FromISO8601`, `_ToUnix`.
  - Ay ve gün hesabı: `_StartOfMonth`, `_EndOfMonth`, `_DaysBetween`.
  - Biçim: `_Format` (ISO hafta), `_ToRelativeString`.
  - İş günleri ve yaş: `_IsWorkingDay`, `_IncWorkDays`, `_Age`.
- **Dikkat:**
  - Farklı kaynaklardan gelen `TDtElapsed` değerleri karıştırılamaz (`EInvalidOpException`).
  - **Sistem saatini değiştirenler:** `ChangeOperatingSystemTimeZone`, `_SetOperatingSystemDateTime` ve `_SetOperatingSystemTimeZone` işletim sisteminin gerçek saatini değiştirir.
- **`TRadDate` (`rad.utils`):** tarihleri 1/10 ms toleransla karşılaştırır: `TRadDate.EQ(D1, D2)`, `LT`, `LE`, `GT`, `GE`.

### rad.utils — TRadFluent (kod üretici)

`TRadFluent.GenerateCode` ve `GenerateUnit(AClass, AOutputPath, ...)` bir sınıftan RTTI ile fluent sarmalayıcı kaynağı üretir.
- **Dikkat:**
  - **Görünmeyen enumlar:** değeri açıkça atanmış enumlar (`kl128 = 128`) RTTI'de görünmez; `AUnitSourcePath` verin.
  - **Varsayılanlar:** `GenerateUnit` dosya varsa varsayılan olarak hata verir (`fumFailIfExists`). `PruneRegions`'ın `ADryRun`'ı varsayılan True.
  - **Üretilen birimler:** `rad.AESObj` bu yolla üretilmiştir (TMS Cryptography fluent sarmalayıcıları). İçindeki `RAD-FLUENT` bölgelerini elle düzenlemeyin; yeniden üretimde kaybolur.

### Yardımcılar: help.str, help.rtti, help.mormot, rad.hash

- **`help.str`:** `string` için record helper.
  - Türkçe: `_ToUpperTR` (i/İ/ı/I eşlemesi).
  - Dönüşüm ve kırpma: `_ToIntOrDefault`, `_Truncate`, `_Mask`, `_DefaultIfEmpty`.
  - Eşleştirme ve bölme: `_IsWildcardMatch`, `_Between`, `_SplitTrimmed`, `_ToUtf8`.
  - **Dikkat:** bu birim `uses`'tayken RTL'in noktalı string metotları (`S.Trim`, `S.StartsWith`) **E2003** verir; `Trim(S)` ve `StrUtils` fonksiyonlarını kullanın.
- **`help.rtti`:** dosya adı `help.rtti.pas`, birim adı `Help.Rtti`. `TRtti` (static üyeler):
  - Özellik erişimi: `PropertyExists`, `ReadPropertyText`, `WritePropertyVariant`.
  - Yolla erişim: `ReadPathText`, `WritePathText` (`'Font.Style'` gibi).
  - Toplu işlemler: `ToJson`, `FromJson`, `CopyProperties`, `GetPropertyNames`.
- **`help.mormot`:** `TMormot` (static) ve `TDocVariantDataHelp`.
  - `TMormot.Flatten(var ADoc; ACollision = fcRaise)` **yıkıcıdır**: sonrasında `GetValueByPath` boş döner.
  - Dönüşüm: `YamlToJsonText`, `XmlToJsonText`, `JsonToYamlText`, `StripBom`.
  - Kayıt: `_RecordLoad<T>`, `_RecordSave<T>`.
  - Ayar dosyalarında `woDontStoreDefault` ve `woDontStoreVoid` kullanmayın.
- **`rad.hash`:** tek metot `THash.md5(v): string`. Ad RTL'deki `System.Hash.THash` ile çakışır; `uses` sırasına dikkat edin.

## Kodda bulunan ve henüz düzeltilmemiş hatalar

Bu kılavuz yazılırken (2026-11-06) kodda görülen ve doğrulanan, henüz düzeltilmemiş sorunlar.
Düzeltilen satırı buradan ve ilgili bölümden silin.

| Yer | Sorun | Şimdilik |
|---|---|---|
| `rad.rtl` `TRadActionList.OnSave` | Bildirilmiş ama hiç çağrılmıyor. | — |
| `rad.searchexpr` | Hiçbir pakette değil. | Kaynak olarak ekleyin. |
