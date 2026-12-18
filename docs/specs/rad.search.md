# Specification: Menü ve kayıt araması (`rad.search`)

Durum: **1. aşama uygulandı** (2026-11-05): menü/komut araması, sık kullanılanlar, açılır liste.
2. aşama (cari, stok gibi kayıt kaynakları) Rad-DB kararını bekliyor.

## Kullanım

Forma bir `TRADCommands` (`rad.commands`, bkz. `rad.commands.md`) ve bir `TRadSearchBox` bırakılır;
kutunun `Edit` (bir `TcxTextEdit`) ya da `BarItem` (ribbon/araç çubuğu `TcxBarEditItem`), `Commands` ve
`Images` özellikleri Object Inspector'dan bağlanır. `Edit` ile `BarItem` birbirini dışlar: biri atanınca öteki
bırakılır ve olaylarını geri alır.
Kodda yalnız sayaçlar kalır:

```pascal
uses rad.search;

Commands.Usage.Assign(<kayıtlı sayaçlar>);  // girişten sonra
// Commands.OnUsageChange: sayaçları sakla
// Commands.CountUsage := False: uygulama Application.OnActionExecute ile kendisi sayıyorsa
```

Yeni bir kaynak (cari, stok...) `IRadSearchProvider` uygular ve `Commands.Engine.Add` ile takılır;
kutuya dokunulmaz. Kaynak kendi yetki filtresini uygular. Komutların yetkisi `Commands.OnAllow`'dadır.
(2026-11-05'e kadar kurulum `TRadSearch.Kur/Bagla` ile koddandı; kaldırıldı.)

## Birimler

| Birim | Katman | İş |
|---|---|---|
| `core/rad.search.match.pas` | RTL | Katlama, kelime ve baş harf, puan |
| `core/rad.search.core.pas` | RTL | `IRadSearchProvider`, motor, kullanım sayaçları, komut kaynağı |
| `component/rad.search.pas` | VCL + DevExpress | Giriş birimi: takma adlar, `TRadSearchBox` (forma bırakılır), açılır liste |
| `component/rad.commands.pas` | VCL | `TRADCommands`: motoru, komut kaynağını ve sayaçları sahiplenir |

## Eşleştirme kuralları

Web istemcisi aynı kuralları uygular; değişiklik iki tarafta birlikte yapılır. Test tablosu:
`src/test/unit/rad.search.match.Tests.pas`.

**Katlama:** küçük harf; `I/İ/ı/i`, `ş/s`, `ğ/g`, `ü/u`, `ö/o`, `ç/c`, `â/a`, `î/i`, `û/u` aynı;
`&` silinir. Harf ve rakam dışındaki her karakter kelime ayırıcıdır.

| Puan | Kural | Örnek ("Yurt İçi Satış Faturası") |
|---|---|---|
| 500 | Başlık aranan metinle başlar | `yurt` |
| 400 | Baş harfler aranan metinle başlar (tek terim, en az 2 harf) | `yisf`, `yis` |
| 300 | Her terim bir başlık kelimesinin başı | `sat fat`, `satis` |
| 200 | Başlık aranan metni içerir | `atış` |
| 100 | Her terim başlık ya da yol kelimesinin başı | `finans kasa` (yol: Finans Yönetimi) |

Aynı puanda: çok kullanılan önce, sonra kısa başlık, sonra alfabetik. Atlamalı baş harf
(`ysf`) bilerek yoktur: gürültü getirir.

## Kararlar

| # | Karar | Gerekçe |
|---|---|---|
| 1 | Yol aranabilir, en düşük puanla | Sahip kararı (2026-11-05) |
| 2 | Yalnız açılabilen komutlar listelenir; ara menüler yalnız yolda görünür | Sahip kararı |
| 3 | Kısayol Alt+Q (ERPPlus `actAra`, `GlobalKey = 'menu.ara'`) | Office "Ne yapmak istiyorsunuz?" ile aynı; AltGr+Q (`@`) ile çakışmaz |
| 4 | `TRadDeskNav.Fold` aynı katlamayı kullanır | Sahip kararı: her yerde tek kural |
| 5 | Kullanım sayacı kalıcıdır, saklama uygulamaya aittir | Kütüphane `Config`'e bağlı kalmaz |
| 6 | Önbellek: yalnız katlanmış başlık, kelime ve baş harf dizini (ilk aramada bir kez) | Birkaç yüz öğede tuş başına tarama ms altı; diske yazılan önbellek yetki ve şirket değişince bayat kalır |
| 7 | DevExpress repository item yerine kutuya bağlanan denetleyici | Kaynaklar editöre değil motora aittir; yeni editör sınıfı gerektirmez, her `TcxCustomTextEdit` ile çalışır. 2026-11-05'ten beri denetleyici forma bırakılan bir bileşen (`Edit` özelliği); olaylar tasarım zamanında bağlanmaz |
| 8 | Liste odak almayan, kendi çizen açılır pencere | Yazarken odak kutuda kalır; renkler kutunun skin'inden |
| 9 | Ribbon'da kutu `TcxBarEditItem` olur (`BarItem`), kontrol kabındaki bir `TcxButtonEdit` değil | 2026-12-18 (ERPPlus): kap içindeki pencereli editör kendi yüksekliği, çerçevesi ve zeminiyle sekme alanına oturmuyordu; bar öğesini ribbon kendi öğesi gibi çizer. DevExpress de sekme alanı arama araç çubuğu için `TcxBarEditItem` önerir |

## Davranış

- Kutu boşken odaklanınca sık kullanılanlar listelenir.
- Ok tuşları, PgUp/PgDn seçer; Enter ya da tık çalıştırır; Esc önce listeyi kapatır, sonra metni siler.
- Çalıştırma `TThread.ForceQueue` ile, tuş olayı bittikten sonra yapılır.
- Liste kutu odağı kaybedince (`OnExit`, `OnFocusChanged`) ve uygulama etkinliğini kaybedince kapanır.
- **`BarItem` ile:** öğenin kendi olayları (`OnCurChange`, `OnKeyDown`, `OnEnter`, `OnExit`) bağlanır, iç
  editörünkiler değil: iç editörü bar kontrolü her düzenlemede kurar, yok eder ve olaylarını kendisi değiştirir
  (`cxBarEditItem`, `FSavedEditEvents`). Metin, odak, liste konumu ve skin o anki yerinde editörden
  (`ActiveEdit`) okunur; düzenleme yokken `ActiveEdit` nil'dir. Araç çubuğu tuşu öğenin `OnKeyDown`'ından
  sonra işler (`dxBar` `TdxBarWinControl.KeyDown`): kutu Enter'ı ve Esc'i kullandığında `Key := 0` yapar,
  böylece araç çubuğu düzenlemeden çıkmaz. Esc sırası: listeyi kapat, metni sil, düzenlemeden çık.
  `Odakla` öğenin görünür bağlantısını odaklar (`SetFocus(True)`).

## Açık işler

- **2. aşama, kayıt kaynakları.** PostgreSQL'de katlama ifadesi sorguda yapılırsa indeks kullanılmaz.
  Katlanmış arama kolonu ve indeks için Rad-DB'de tek bir kalıp belirlenmeli. Sorgu ana iş parçacığında,
  `LIMIT` ve yazma bittikten ~300 ms sonra çalışır, ya da ayrı bağlantıyla: karar verilecek.
- Ana form taşınırken liste yerinde kalır (kutu odağını kaybetmez); sonraki tuşta yeniden konumlanır.
- Eşleşen harfler kalın gösterilmiyor.
