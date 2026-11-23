# Faz 3: UBL yazmanın ölçümü

Durum (2026-11-23): **ölçüt karşılandı.** XSD, gidiş-dönüş ve şematron (Bölüm 6). Şematron ilk turda
çalıştırılamamıştı; kullanıcı aynı gün Saxon ve SchXslt'in indirilmesini onayladı ve testlere eklenmesini
istedi. Bu fazda hiçbir entegratör ya da GİB servisine istek gönderilmedi. Kararlar: `karar-belgesi.md`;
model: `faz1-ubl-model.md`.

## 1. Ölçüt ve sonuç

Karar belgesi Bölüm 7, Faz 3: okunan her örnek yeniden yazılır; imza yer tutuculu çıktı XSD'den ve
şematrondan geçer; tekrar okunduğunda modelin kapsadığı alanlar aynı veriyi verir. Elle kurulan en az bir
fatura aynı kontrollerden geçer.

| Kontrol | 35 GİB örneği | Elle kurulan fatura | Nasıl |
|---|---|---|---|
| Yeniden yazılır | 35/35 | evet | `ToXml` |
| XSD | 35/35 geçer | geçer | `TUblSchema.Validate` (MSXML6, GİB'in budanmış şeması) |
| Şematron | 35/35: yeni bulgu yok, kayıp yalnız imza alanında ve `xsi:schemaLocation`'da | 0 bulgu | `ebelge_schematron.py` (Saxon-HE 12.9 + SchXslt 1.10.1), Bölüm 6 |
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

## 6. Şematron (karar belgesi açık soru 4)

**Araçlar** (yalnız test, git dışı, kütüphaneye girmez, ADR-6.4): `Saxon-HE-12.9.jar` (MPL-2.0),
`xmlresolver-5.3.3.jar`, `schxslt-1.10.1.jar` (MIT), Maven Central'dan, SHA-1 sabitlenmiş;
`get_schematron_tools.ps1` indirir ve doğrular. Saxon 12 Java 11 ister; koşucu `RAD_JAVA`, `JAVA_HOME` ya da
Program Files altındaki JDK'yı bulur (makinede PATH'teki `java` 8 sürümü).

**GİB şematronu olduğu gibi çalışmıyor; üç ölçülmüş engel** (yama yalnız derleme kopyasında, kaynak değişmez):

| Engel | Ölçüm | Yama |
|---|---|---|
| `queryBinding` yok | SchXslt XSLT 1.0 sayar ve derlemeyi reddeder: "The query language 'xslt' is not supported" | `queryBinding="xslt2"` |
| 9 genel kural desen dışında (`Main:84-113`) | SchXslt hata vermeden **atar**: derlenmiş XSLT'de `//cbc:IdentificationCode` bağlamı ve `current-date()` yok | kurallar `general` adlı bir desende toplanır |
| `type` parametresi tırnaksız (`Main:17`) | boş dizi döner; kurallar bunu e-Fatura sayar (`Common:147`) | `EARSIVFATURA` profilli faturaya `'earchive'` ile derlenmiş ikinci kopya |

Desene alınan genel kuralların çalıştığı görülüyor: özgün örneklerdeki 98 "Geçersiz currencyID 'TRL'"
bulgusu `//@currencyID` kuralından, 10 `unitCode` bulgusu `//@unitCode`'dan geliyor.

**Zarfa bakan kurallar:** zarf desenleri zarfsız faturada eşleşmez. `IhracatYolcuBeraberCheck`'in ilk iki
assert'i (`Common:346-347`) `$receiverAlias`'ı zarftan okur; zarfsız faturada boş dizi olur ve assert
doğru döner. Bu denetim zarfı kuran entegratörde kalır. `TimeCheck` (`IssueDate`) `current-date()` kullanır:
test verisinde ileri tarih yok.

**Ölçüt:** GİB'in kendi örneklerinin 16'sı kendi şematronundan geçmez (35 örnekte 153 bulgu: eski TR1.0
örnekleri, `TRL`, kur bilgisi eksik para birimi, birim kodsuz miktar, imza yapısı, numara biçimi...).
Bu yüzden ölçüt farka göre kuruldu:

- yeniden yazılan örnek özgününe **hiç yeni bulgu eklemez**;
- özgününden yalnız yazıcının bilerek taşımadığı şeylere ait bulguları kaybedebilir: imza alanı
  (`ext:UBLExtensions`; imzalı belgenin özgün baytını host saklar) ve `xsi:schemaLocation` (yazılmaz). Ölçümde
  10 bulgu, 4 örnek (`1_TEMEL_FATURA`, `2_TICARI_FATURA`, `IHRACAT`, `YOLCUBERABER`);
- elle kurulan fatura **sıfır** bulgu verir.

Sonuç: 35/35 ve elle kurulan fatura geçer, iki platformda. Koşu yaklaşık 6 saniye (altı JVM başlatması:
iki derleme, dört toplu doğrulama).

**Boş `ID`:** numarasız fatura (entegratör atayacak, ADR-3.4) şematronun numara desenine takılır (ölçüldü).
Elle kurulan faturaya bu yüzden provider'ın geri yazacağı biçimde bir numara (`RAD2026000000001`) verildi.

**Kırmızı kanıtı:** elle kurulan faturada birim kodu `KGM` yerine `KILO` yapıldı. XSD, `Validate`, okuma
ve Python karşılaştırması geçti; yalnız şematron düşürdü ("Geçersiz unitCode niteliği : 'KILO'"). Geri alındı.

## 7. Test ve kanıt

- `src/test/unit/rad.ebelge.invoice.Tests.pas`, `TUblWriteTests`: 35 örneğin gidiş-dönüşü, elle kurulan
  fatura (XSD, okuma, beş alanın metni), `TUblSchema` (eksik ve hatalı eleman, bozuk XML, şema klasörü yok,
  dolu imza alanı); `TUblReaderTests`'e `TBytes` ve boş bayt.
- Testin yazdığı XML'ler `src/test/data/ebelge/written/` altına gider (git dışı); `build.bat` her koşudan sonra
  `ebelge_expected.py` ile döker ve `ebelge_compare.py` ile özgün dökümle karşılaştırır (36/36 aynı), sonra
  `ebelge_schematron.py` şematronu özgün ve yeniden yazılan dosyalara uygular (36/36).
- `prepare_samples.ps1` örneklerin yanında `xsdrt` klasörünü `src/test/data/ebelge/xsd/`, şematron kaynağını
  `src/test/data/ebelge/schematron/src/` altına kopyalar (GİB dağıtım izni vermiyor, git dışı).
  `get_schematron_tools.ps1` araçları indirir.
- Kırmızı kanıtı (her biri geri alındı):

| Bozma | Düşen |
|---|---|
| `cac:TaxScheme` yeniden `OpenOpt` | örnek testi (XSD) |
| `WriteList`'ten `KeepNext` çıkarıldı | örnek testi; Python karşılaştırması 22 dosya |
| `BrandName` `cbc:ModelName` olarak yazıldı | elle kurulan faturanın iki testi; Python karşılaştırması 1 dosya |
| Yer tutucu eklenmedi | örnek testi, elle kurulan fatura, eksik eleman testi |

## 8. Açık kalanlar

1. Şematron kütüphaneye girmez (ADR-6.4); host'un faturasını göndermeden önce şematrondan geçiren yol
   yoktur. Faz 5-6'da entegratör test ortamının ret kodu çapraz kontroldür; İzibiz'in "Şema-Şematron
   Kontrolü" ucu Faz 4'te değerlendirilir.
2. ~~`Validate` birim kodunu denetlemiyor~~ — **kapandı (2026-11-23):** listede olmayan birim kodu uyarı
   (kalem miktarı, sevkiyat ağırlıkları; liste şematronun `UnitCodeList`'i, `TUblCodes.UnitCodes`), kalem
   miktarında boş birim kodu hata (Faz 1 Bölüm 10, denetim 7 ve 16). Örneklerde şematronun birim kodsuz miktar
   bulgusuyla aynı 5 dosya ve 10 kalem; test `HASTANE.xml`'in 4 kalemini sınar.
3. ~~`ToXml` boş `ext:ExtensionContent` yazar; EDM ve İzibiz'in bunu mu, başka bir yer tutucu mu beklediği~~ —
   **kapandı (Faz 4):** iki entegratör de boş elemanı kabul ediyor (AkınSoft'un sahadaki kodu); değişmez.
   `cac:Signature` yazma seçeneğiyle eklenir (`faz4-provider.md` Bölüm 11). Faz 5-6 test ortamı teyit eder.
