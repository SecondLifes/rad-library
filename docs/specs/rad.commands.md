# TRADCommands — komut kataloğu bileşeni (2026-11-05, uygulandı)

## Amaç

ERP'nin komut kataloğu (eylem listeleri, menüler, özel komutlar) formda duran tek bir bileşendir.
Masaüstü ve arama kutusu ona Object Inspector'dan bağlanır; yetki ve kullanım sayacı tek yerde durur.
Önceden katalog (`TRadDeskCommands`) yalnız koddan, iki ayrı giriş noktasıyla
(`TRadDesktop.EkleAksiyonlar/EkleMenu/Izin`, `TRadSearch.Kur`) kuruluyordu.

## Kararlar (kullanıcı)

1. Kaynaklar bir koleksiyon: birden çok ActionList ve Menu.
2. Yetki: `OnAllow` olayı; ERPPlus kendi yetki sistemini orada çağırır.
3. Komut araması bileşende (`Search`); cari/stok gibi ek kaynaklar aynı motora (`Engine`) eklenir.
4. Eski kod girişleri kaldırılır; `TRadDesktop.Kur` kayıt ve widget'lar için kalır (aşağıda).

## Birimler

- `src/component/rad.commands.pas`: `TRADCommands`, `Sources` koleksiyonu ve `TRadCommandSource`
  (eylem listesi + menü kaynağı). Eski `rad.desktop.sources.pas` buraya taşındı ve silindi.
- `src/component/rad.search.pas`: arama kutusu (`TRadSearchBox`) ve açılır liste. Eski
  `rad.search.popup.pas` buraya taşındı ve silindi; `rad.search` hem giriş birimi hem gerçek birim.
- `src/core/rad.desktop.commands.pas` (çekirdek katalog) ve `src/core/rad.search.core.pas` olduğu gibi
  kalır: çekirdek testleri ve masaüstü çekirdeği onlara bağlı, bileşen onları sarar.
- `src/core/rad.search.match.pas` ayrı kalır: `rad.desktop.core` da kullanıyor; birleşirse masaüstü
  çekirdeği arama motorunun tamamını yükler.

## Bileşen

```pascal
TRADCommandSourceItem = class(TCollectionItem)
published
  property ActionList: TCustomActionList;
  property Menu: TMenu;
  property Prefix: string;   // boşsa eylemler 'act', menü 'menu'; aynı önekli öğeler birleşir
end;

TRADCommands = class(TComponent)
public
  procedure AddSource(const ASource: IRadDeskCommandSource);   // koddan kaynak (ICmds...)
  procedure RemoveSource(const APrefix: string);
  function All: TRadDeskCommandInfos;
  function Resolve(const AId: string; out AInfo: TRadDeskCommandInfo): TRadDeskResolve;
  function Execute(const AId: string): Boolean;     // yetkiyi yeniden sorar, OnExecuted, sayaç
  function Search(const AText: string): TRadSearchHits;   // komutlar + Engine'deki diğer kaynaklar
  function Frequent(AMax: Integer): TRadSearchHits;
  procedure Invalidate;                              // menü/yetki/şirket değişince
  procedure AddChangeListener / RemoveChangeListener(const AEvent: TNotifyEvent);
  class function UsageKey(const AId: string): string;   // 'cmd|act:actFatura'
  property Catalog: TRadDeskCommands;
  property Engine: TRadSearchEngine;                 // cari/stok kaynakları buraya; Clear etmeyin
  property Usage: TRadSearchUsage;                   // uygulama Assign ile yükler
published
  property Sources: TRADCommandSources;
  property SearchCaption: string;                    // varsayılan 'Komutlar'
  property CountUsage: Boolean default True;         // False: uygulama kendisi sayar
  property OnAllow: TRADCommandAllowEvent;           // (Sender; const AId; var AAllowed)
  property OnExecuted: TRADCommandEvent;             // (Sender; const AId)
  property OnUsageChange: TNotifyEvent;              // uygulama sayaçları burada saklar
end;
```

- Öneki boş iki eylem listesi aynı `act` önekini paylaşır: eski `EkleAksiyonlar` iki kez çağrılmış
  gibi davranır, kayıtlı kısayollar çözülmeye devam eder. Ayrı önek isteyen öğeye `Prefix` verilir;
  önek kısayolun kimliğinde saklandığı için sonradan değiştirmek o kısayolları bozar.
- Koleksiyon öğesi `FreeNotification` alamaz; kayıt `TRADCommands` adına yapılır ve
  `TRADCommands.Notification` silinen ActionList/Menu'yu öğede nil'ler, katalog yeniden kurulur.
- Kaynaklar `Loaded`'da kurulur: DFM'den yüklenirken başka formdaki bir listeye referans da çözülmüş olur.
- Kullanım sayacı tek: masaüstünden çalıştırma (`Execute`) ve arama kutusundan çalıştırma
  (`Engine.Execute`) aynı anahtarı (`cmd|<kimlik>`) artırır, ikisinde de `OnExecuted` çağrılır.
- Değişiklik bildirimi: `Sources` değişince ve `Invalidate`'te dinleyiciler çağrılır;
  `TRADDesktopView` bu yolla kendini yeniden çizer.
- Taslaktaki `Kind` ve `Images` çıkarıldı: bir öğede hem liste hem menü olabildiği için `Kind`
  gereksizdi; resimler tüketicinin işi (`TRADDesktopView.Images`, `TRadSearchBox.Images`).

## Tüketiciler

- `TRADDesktopView.Commands: TRADCommands` (yayımlanmış, `FreeNotification`, değişiklik dinleyicisi).
- `TRadSearchBox` (forma bırakılır): `Edit`, `Commands`, `Images`, `FrequentCaption`, `FrequentCount`
  yayımlanmış. Olaylar yalnız çalışma zamanında bağlanır; tasarım zamanında edit'e dokunulmaz.
  `Edit := nil` ya da kutunun yok edilmesi edit'in kendi olaylarını geri verir.
- `TRadDeskMenuTree` menü hiyerarşisini gösterir; görünürlük kuralı `TRadCommandSource.IsShown/IsCommand`.
- Tasarım paketi (`Rad.Register`): `TRADCommands`, `TRadSearchBox` "RadKon" sekmesinde.

## TRadDesktop.Kur kalır (kullanıcı kararı, 2026-11-05)

> **Geçersiz (2026-11-09):** `TRadDesktop.Kur` kaldırıldı. Görünüm kendi durumunu formun
> `TRadPropertiesStore`'u üzerinden saklar; ayrıntı `docs/specs/rad.desktop.md` → "Entry Unit and Setup Call".

`TRadDesktop.Kur(View, Repository, User)` komutsuz olarak kalır. Repository nesnesi ve oturum açan
kullanıcı tasarım zamanında yok, bir bileşen özelliği bunları taşıyamaz. Kur'da kalanlar: şirket ve
kullanıcı düzeninin yüklenmesi, 1,5 sn gecikmeli kayıt, widget'lar (`EkleWidget`), `Sifirla`,
`VarsayilanYap`, `Kaydet`, `Kapat`. Kur, görünümün `Commands` bağlantısına dokunmaz.

## Kaldırılanlar (kırıcı değişiklik)

| Eski | Yeni |
|---|---|
| `TRadDesktop.EkleAksiyonlar(AL)`, `EkleMenu(MM)` | `TRADCommands.Sources` (DFM) |
| `TRadDesktop.Ekle(Kaynak)` | `TRADCommands.AddSource(Kaynak)` |
| `TRadDesktop.Izin(Fonksiyon)` | `TRADCommands.OnAllow` |
| `TRadDesktop.Commands` | `TRADDesktopView.Commands` (ya da formdaki bileşen) |
| `TRadSearch.Kur(Kurulum)`, `TRadSearchSetup` | `TRadSearchBox.Commands`; sayaçlar `Commands.Usage.Assign`, `OnUsageChange`, `CountUsage` |
| `TRadSearch.Bagla(Edit, Images, Owner)` | `TRadSearchBox` forma bırakılır (`Edit`, `Images`) |
| `TRadSearch.Motor` | `TRADCommands.Engine` |
| `TRadSearchBox.Bagla/Coz` | `Edit` özelliği |
| `TRadDeskActionSource`, `TRadDeskMenuSource` | `TRadCommandSource` |
| `TRadSearchCommandProvider` re-export'u (`rad.search`) | `rad.search.core`'da durur; bileşen kendi sarmalayıcısını kullanır |

Yan etki: `rad.search` artık `TRadSearch` sınıfı tanımlamıyor. Önceden aynı ad `rad.searchexpr`'de de
vardı (Parse/Value/Apply); ikisini birden `uses` eden bir birimde hangisinin geçerli olacağı sıraya
bağlıydı.

ERPPlus'ta değişecek yerler: ana formda bir `TRADCommands` (Sources = eylem listeleri ve ana menü,
OnAllow = yetki kontrolü), `DesktopView.Commands`, arama kutusu için bir `TRadSearchBox`; koddaki
`EkleAksiyonlar/EkleMenu/Izin/TRadSearch.Kur/Bagla` çağrıları silinir. Kayıtlı kısayollar ve kullanım
sayaçları aynı kimliklerle çalışır.

## Doğrulama

`src/test/unit/rad.commands.Tests.pas` (11 test, `RunDesktopVclTests`): koleksiyondan katalog, iki
listenin aynı önekte birleşmesi, ayrı önek, silinen listenin katalogdan düşmesi, `OnAllow`'un
Resolve/Execute/All'da sorulması, masaüstü ve arama kutusunun ortak sayacı ve `OnExecuted`,
`CountUsage = False`, dinleyiciler, DFM akışı (kaynak referansı yüklemede çözülür, `Loaded` kurar),
arama kutusunun olayları bağlayıp geri vermesi, edit önce yok edilince hata olmaması. Masaüstü testleri
de artık bileşen üzerinden ve yetki değişikliğini `Invalidate` dinleyicisiyle görüyor. Win32 ve Win64,
`-$Q+ -$R+`. Demo formu (`DesktopDemoMain.dfm`) bileşeni ve arama kutusunu DFM'den yükler.
