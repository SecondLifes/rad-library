# Faz 3: UBL yazmanın ölçümü

Durum (2026-11-23): **XSD ve gidiş-dönüş kısmı karşılandı; şematron kısmı açık.** Şematronu çalıştıracak
XSLT 2.0 motoru makinede yok ve kullanıcı Saxon'un indirilmesini onaylamadı (Bölüm 6). Bu fazda hiçbir
entegratör ya da GİB servisine istek gönderilmedi. Kararlar: `karar-belgesi.md`; model: `faz1-ubl-model.md`.

## 1. Ölçüt ve sonuç

Karar belgesi Bölüm 7, Faz 3: okunan her örnek yeniden yazılır; imza yer tutuculu çıktı XSD'den ve
şematrondan geçer; tekrar okunduğunda modelin kapsadığı alanlar aynı veriyi verir. Elle kurulan en az bir
fatura aynı kontrollerden geçer.

| Kontrol | 35 GİB örneği | Elle kurulan fatura | Nasıl |
|---|---|---|---|
| Yeniden yazılır | 35/35 | evet | `ToXml` |
| XSD | 35/35 geçer | geçer | `TUblSchema.Validate` (MSXML6, GİB'in budanmış şeması) |
| Şematron | **çalıştırılmadı** | **çalıştırılmadı** | Bölüm 6 |
| Tekrar okuma, bağımsız dökümle | 35/35 aynı | aynı | Delphi: `LoadFromXml` + Faz 2 dökümü; Python: `ebelge_expected.py` + `ebelge_compare.py` |
| Okuma uyarısı | 0 | 0 | `LoadFromXml` dönüşü |
| İkinci yazım = ilk yazım | 35/35 | evet | `ToXml` tekrar |
| `Validate` | — | 0 bulgu | örneklerin bir kısmı kendi içinde çelişkili (Faz 1 Bölüm 9.2) |

Win32 ve Win64, `-$Q+ -$R+`: 56/56 test geçer (`src/test/scratch/rad_ebelge/build.bat`). `RadKon` iki
platformda derlenir; e-Belge birimlerinde uyarı ve ipucu yok.

Elle kurulan fatura örneklerde hiç geçmeyen beş alanı taşır (`Item.Description`, `BrandName`,
`BuyersItemIdentification`, `SellersItemIdentification`, `Invoice.OrderReference`), ayrıca XML kaçışı isteyen
metin (`& < > "`), Türkçe harf, iskonto, iki KDV oranı ve provider'ın ekleyeceği `cac:Signature`. Beş alanın
doğru elemana yazıldığını hem metin karşılaştırması hem Python dökümü gösterir; yalnız gidiş-dönüş bunu
kanıtlamaz (okuyucu ve yazıcı aynı yanlış adı paylaşabilirdi).

## 2. MSXML6 UBL-TR şema setini yüklüyor mu (karar belgesi açık soru 2)

**Yüklüyor, bir engelle.** `UBL-Invoice-2.1.xsd`'yi göreli `xsd:import`'larıyla `XMLSchemaCache60`'a eklemek
ilk denemede düşer: `UBL-xmldsig-core-schema-2.1.xsd` iç DTD taşır (`<!DOCTYPE schema [<!ENTITY ...>]>`) ve
MSXML6 iç içe import'ta DTD'yi reddeder ("DTD kullanılamaz"). Çözüm: o şemayı önce `ProhibitDTD = False`,
`validateOnParse = False` ile ayrı bir DOM'a yükleyip kendi ad alanıyla önbelleğe eklemek; önbellek aynı ad
alanının import'unu bir daha yüklemez. Sonuç: 13 ad alanı, yaklaşık 48 ms (PowerShell'den COM ile ölçüldü;
Delphi birimi aynı yolu izler, süresi ayrıca ölçülmedi).

GİB'in özgün 35 örneğinden 33'ü XSD'den geçer. `HKS-Ornek1/2` geçmez: `ext:ExtensionContent` boş, şema tam
bir eleman istiyor (Faz 0'ın öngördüğü gibi). Sonuç: ADR-6.3'ün "yüklemezse yalnız testte" dalı oluşmadı;
XSD denetimi kütüphanede, ayrı birimde (Bölüm 3).

## 3. `rad.ebelge.xsd`

```pascal
TUblSchema = class abstract
public const
  PlaceholderNamespace = 'urn:rad-library:ebelge:signature-placeholder';
public
  class function Validate(const ASchemaFolder: string; const AXml: UTF8String): TArray<string>; static;
end;
```

- `ASchemaFolder` GİB paketinin `xsdrt` klasörüdür (`maindoc\`, `common\`). Şema dosyası yoksa ya da
  yüklenemezse `EUblError`: bu çağıranın hatasıdır.
- Boş dizi geçerli demektir. Bozuk XML tek satırlık bir ayrıştırma hatası döner. Hatalar MSXML'in iletisi
  (Windows diline göre) ve okunur yoldur: `[/Invoice/AccountingCustomerParty[1]/Party[1]/PartyName[1]]`
  (MSXML'in `*[local-name()="X" and namespace-uri()="..."]` adımları `X`'e indirilir).
  `MultipleErrorMessages` açık: tüm hatalar döner (ölçüldü: iki kusur, iki satır).
- **İmza yer tutucusu:** boş `ext:ExtensionContent`'e doğrulamadan önce `PlaceholderNamespace`'te bir eleman
  eklenir. Şema bu alanı `processContents="lax"` ile denetler ve ad alanını tanımadığı elemanı atlar. Gerekçe:
  `ToXml` imzayı yazmaz (entegratör yazar, ADR-3) ve imzasız her fatura yalnız bu yüzden XSD'den düşerdi.
  İçi dolu alan olduğu gibi denetlenir: bozuk bir `ds:Signature` hata verir (testle ölçüldü).
- **`cac:Signature` zorunludur** (XSD `minOccurs` 1). Provider ekler (ADR-3.1) ve `Validate` istemez; provider
  eklemeden önce yapılan XSD denetimi bu yüzden hata verir.
- COM'u çağıran thread'de host başlatır (ADR-7). Birim `rad.ebelge` giriş birimine eklenmez: COM yalnız onu
  kullanan host'a gelir. Şema önbelleği çağrılar arasında tutulmaz: tutmak COM nesnesini thread'ler arası
  paylaşılan bir küresel değişkene çevirirdi; yükleme 50 ms civarı ve gönderim başına bir kez yapılıyor.

## 4. Yazıcıda ölçümle düzeltilen kural

Faz 1 kuralı "parçaların hepsi `OpenOpt` kullanır; veri taşımayan parça yazılmaz" idi (Faz 1 Bölüm 7.1).
İlk ölçümde 35 örneğin 24'ü gidiş-dönüşte ya da XSD'de düştü. İki kök neden:

| Kusur | Örnek | Etki |
|---|---|---|
| Listeye açıkça eklenmiş ama veri taşımayan kalem düşüyordu | 22 örnekte `ChargeIndicator=false`, `Amount=0` olan `cac:AllowanceCharge`; `ISTISNA-1/2`'de `<cbc:ID/>` taşıyan `cac:PartyIdentification` | Liste eleman sayısı değişti; `Party` zorunlu `PartyIdentification`'ı kaybetti, XSD hatası |
| Yazılan parçanın XSD'de zorunlu alt kabı boşsa düşüyordu | `ISTISNA-1/2`'de `<cac:TaxScheme/>` | `TaxCategory` içeriği eksik, XSD hatası |

Düzeltme (kural tek yerde, yazıcıda kalır):

1. **Listeye konan kalem her zaman yazılır.** `TUblWriter.KeepNext` sonraki kabı zorunlu yapar;
   `WriteList`, `WriteIds`, `WriteTexts` ve metin listesi sarmalayıcıları (`CommodityClassification`,
   `GoodsItem`, `ShipmentStage`) bunu kullanır, `BillingReference` de. Gerekçe: tembel getter'ın aksine listeye
   eklemek açık bir eylemdir. Boş kalem üst parçayı "veri taşıyor" yapmaz.
2. **Yazılan parçanın XSD'de zorunlu alt kabı `Open` ile yazılır:** `Address/cac:Country`,
   `TaxSubtotal/cac:TaxCategory`, `TaxCategory/cac:TaxScheme`, `Signature/cac:DigitalSignatureAttachment/
   cac:ExternalReference` (ve `cbc:URI` boş da olsa). Liste, GİB'in budanmış CAC şemasından modelin yazdığı
   her tip için zorunlu çocuklar çıkarılarak kuruldu; kalan zorunlu kaplar (`Party/PostalAddress`,
   `Signature/SignatoryParty`) tembel parçadır, boşsa `Validate` söyler.

Değişmeyen: tembel tekil parça (`BuyerCustomerParty`, `Person`...) veri taşımıyorsa yine yazılmaz.

## 5. `LoadFromXml(const AXml: TBytes)`

Kullanıcı onayıyla eklendi (geriye uyumlu public API). Okuyucu zaten baytla çalışıyordu; artık çekirdek
`TBytes` overload'udur, `UTF8String` sürümü `BytesOf` ile kopyalayıp ona verir. Neden: `UTF8String(TBytes)`
sert dönüşümü Win64'te boş string verir (Faz 2). Başında UTF-8 BOM olan bayt da okunur (ölçüldü).

## 6. Şematron (karar belgesi açık soru 4) — açık

**Neden çalıştırılmadı:** şematron XPath 2.0 kullanır (`matches`, `xs:date`, `current-date`), derlenmiş XSLT
pakette yok ve makinede XSLT 2.0 motoru yok (Java 8/21/25 var; Saxon, SchXslt, lxml, saxonche yok). Önerilen
araçlar (Maven Central): `Saxon-HE-12.9.jar` (5,78 MB, MPL-2.0), `xmlresolver-5.3.3.jar` (168 KB),
`schxslt-1.10.1.jar` (29 KB, MIT). Kullanıcı indirmeyi onaylamadı (2026-11-23). Araçlar kütüphaneye girmez
(ADR-6.4); kurulursa `src/test/data/ebelge/tools/` (git dışı) önerilir.

**Beklenen sonuç tanımı** (çalıştırıldığında ölçüt bu olacak; kural metnine dayanır, ölçülmedi):

| Kural grubu | Zarfsız faturada | Beklenen |
|---|---|---|
| Zarf desenleri (`document`, `header`, `package`) | bağlam (`sh:StandardBusinessDocument`, `ef:Package`) eşleşmez | hiç tetiklenmez |
| `IhracatYolcuBeraberCheck` ilk iki assert (`Common:346-347`) | `$receiverAlias` zarftan gelir, boş dizidir; `not(() = '...')` doğrudur | geçer; bu denetim zarfı kuran entegratörde kalır |
| Aynı kuralın son iki assert'i | zarfa bakmaz | çalışır, normal denetim |
| Desen dışındaki 9 genel kural (`Main:84-113`: `IdentificationCode`, `SourceCurrencyCode`, `TargetCurrencyCode`, `CurrencyCode`, `@currencyID`, `@unitCode`, `ChannelCode`, `IssueDate`, `@mimeCode`) | ISO Schematron'da kural desen içinde olmalı; derleyici ya reddeder ya sessizce atlar | koşucu bu 9 kuralı derlemeden önce kendi deseninde toplar ve çalıştırır; özgün dosyayla derleyicinin ne yaptığı ayrıca kayda geçer |
| `TimeCheck` (9 kuraldan `IssueDate`) | `current-date()` kullanır | test verisinde ileri tarih yok (elle kurulan fatura 2026-11-23); test saate bağlı kalır |
| `type` parametresi | `Main:17` tırnaksız, boş döner | `EARSIVFATURA` profilli örnekte `'earchive'`, diğerlerinde `'efatura'` verilir |

Örnekler için ölçüt fark üzerinden tanımlanır: GİB'in kendi örneklerinin bir kısmı kendi şematronundan
geçmez (eski TR1.0 örnekleri, Faz 0). Yeniden yazılan örneğin şematron bulguları özgün örneğinkiyle aynı küme
olmalı (yazma yeni bulgu eklemez); elle kurulan fatura sıfır bulgu vermeli.

## 7. Test ve kanıt

- `src/test/unit/rad.ebelge.invoice.Tests.pas`, `TUblWriteTests`: 35 örneğin gidiş-dönüşü, elle kurulan
  fatura (XSD, okuma, beş alanın metni), `TUblSchema` (eksik ve hatalı eleman, bozuk XML, şema klasörü yok,
  dolu imza alanı); `TUblReaderTests`'e `TBytes` ve boş bayt.
- Testin yazdığı XML'ler `src/test/data/ebelge/written/` altına gider (git dışı); `build.bat` her koşudan sonra
  `ebelge_expected.py` ile döker ve `ebelge_compare.py` ile özgün dökümle karşılaştırır: 36/36 aynı.
- `prepare_samples.ps1` örneklerin yanında `xsdrt` klasörünü `src/test/data/ebelge/xsd/` altına kopyalar
  (GİB dağıtım izni vermiyor, git dışı).
- Kırmızı kanıtı (her biri geri alındı):

| Bozma | Düşen |
|---|---|
| `cac:TaxScheme` yeniden `OpenOpt` | örnek testi (XSD) |
| `WriteList`'ten `KeepNext` çıkarıldı | örnek testi; Python karşılaştırması 22 dosya |
| `BrandName` `cbc:ModelName` olarak yazıldı | elle kurulan faturanın iki testi; Python karşılaştırması 1 dosya |
| Yer tutucu eklenmedi | örnek testi, elle kurulan fatura, eksik eleman testi |

## 8. Açık kalanlar

1. Şematron (Bölüm 6): araç kurulunca ölçülür; Faz 5-6'da entegratör test ortamının ret kodu ayrıca çapraz
   kontroldür (ADR-6.4).
2. `ToXml` boş `ext:ExtensionContent` yazar; EDM ve İzibiz'in bunu mu, başka bir yer tutucu mu beklediği Faz 4'te
   WSDL ve dokümanla, Faz 5-6'da test ortamında görülür. Gerekirse provider yazma seçeneği olur (ADR-3.1).
