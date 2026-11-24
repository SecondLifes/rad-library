# Faz 1 spec: ortak UBL class'ları ve `Invoice`

Durum: **onaylandı (kullanıcı, 2026-11-23).** Onayla birlikte Bölüm 13'teki açık soru 1 de yanıtlandı: beş ek alan modele girer (ADR-2.1'in kullanıcı onaylı genişlemesi). **Uygulandı (2026-11-23); onaydan sonra uygulamada netleşen beş nokta işaretli:** kap kuralı ve `Validate`'in boş isteğe bağlı parçayı atlaması (7.1), kalemde vergi yokken başlığa dokunulmaması (9.2), `Signature`'ın zorunlu denetimden çıkması ve şematronda olmayan YTB kuralının silinmesi (10). Bağlayıcı kararlar: `karar-belgesi.md` ADR-2, ADR-6, ADR-9 ve
Bölüm 7'deki Faz 1 notları. Bu belge kararları yeniden açmaz; onların uygulanma biçimini yazar.

## 1. Kapsam ve faz sınırı

Faz 1 şunları yazar ve Win32/Win64 derler:

- ortak UBL parçaları, dar okuyucu ve yazıcı (`rad.ebelge.ubl`);
- `TUblInvoice` ve kalemi (`rad.ebelge.invoice`);
- giriş birimi (`rad.ebelge`), yalnız tip takma adlarıyla;
- `CalculateTotals`, `Validate`, akıcı yardımcılar.

`ToUbl`/`FromUbl` gövdeleri de bu fazda yazılır, çünkü class'lar onları taşır (ADR-2.2) ve derleme ölçütü
gövdesiz anlamsızdır. **Doğrulukları bu fazda kanıtlanmaz:** okuma Faz 2'de 28 örnekle, yazma Faz 3'te
XSD/şematronla sınanır. Faz 1'in kanıtı yalnız derlemedir.

Faz 1'de olmayanlar: `TRadEBelge` bileşeni, provider arayüzü, HTTP/SOAP, `TResult<T>.ErrorCode` (Faz 4),
XSD birimi (Faz 3), `CreditNote` ve diğer kökler (Faz 7+).

## 2. Ölçülen girdiler

Kaynak: resmi paket, salt okunur (kullanıcı izni 2026-11-23). Betikler oturum karalama klasöründe.

- Örnek seti: `UBLTR_1.2.1_Paketi\xml\` altındaki 28 `Invoice` kökü + `e-FaturaPaketi\xml\TEKNOLOJI_DESTEK.xml`
  = 29 dosya. Bu dosyalarda 60 `cac` bileşeni ve onların kullandığı alt elemanlar çıkarıldı; Bölüm 6'daki alan
  listesi tam olarak bu kümedir; istisnalar `PricingExchangeRate` (aşağıda) ve kullanıcının eklediği beş saha alanı (Bölüm 5 kural 8).
- Eleman sırası ve kardinalite: `UBL-Invoice-2.1.xsd` ve `UBL-CommonAggregateComponents-2.1.xsd`
  `xsd:sequence`'larından. Yazıcı bu sırayı izler.
- `currencyID`: 29 dosyanın hepsinde her tutarın `currencyID`'si `DocumentCurrencyCode` ile aynı.
- `schemeID` taşıyan `cbc:ID`'ler: `PartyIdentification` (104), `Signature` (29), `ContractDocumentReference`
  (12), `AdditionalItemIdentification` (7), `AdditionalDocumentReference` (1), `DeliveryTerms` (1).
- Şematron: `CustomizationIDCheck` (`Common:142`), `decimalCheck` (`Common:229-230`, uygulandığı 6 alan
  `Main:264-290`), `CurrencyCodeCheck` (`Common:189-190`), `UUIDCheck` (`Common:225-226`), `InvoiceIDCheck`
  (`Common:155`), senaryo-tip kuralları (`Common:175-178`). **Şematronda toplamların aritmetik tutarlılığını
  sınayan kural yok** (`sum(` 0 eşleşme); toplam kuralı kılavuzdan gelir (Bölüm 9).

**`PricingExchangeRate` örneklerde yok ama modele girer:** `Common:189` belge para birimi TRY değilse
`PricingExchangeRate/CalculationRate`'i zorunlu tutar. Örnek setinde dövizli fatura yok; bu alan olmadan
dövizli fatura hiç yazılamaz.

## 3. Entry unit and setup call

- **Giriş birimi:** `rad.ebelge` (`src/component/rad.ebelge.pas`). Tüketici yalnız bunu `uses`'a ekler.
- **Faz 1'de dışa verilenler (takma adla):** `TUblInvoice`, `TUblInvoiceLine`, Bölüm 6'daki tüm parça
  class'ları, `TUblOptAmount`, `TUblOptNumber`, `TUblId`, `TUblIssue`, `TUblSeverity`, `EUblError`, kod
  sabitleri (`TUblProfile`, `TUblInvoiceType`, `TUblTaxType`, `TUblScheme`). Enum değerleri takma adla
  geçmediği için `TUblSeverity` değerleri giriş biriminde `const` olarak yeniden bildirilir.
- **Kurulum çağrısı: yok.** Model saf nesnedir: `TUblInvoice.Create` / `Free`. Faz 4'te giriş birimi
  `TRadEBelge` bileşenini de dışa verir; o da kurulum çağrısı istemez (karar belgesi Bölüm 5:
  forma bırakılan bileşen `single-entry-facade.md`'nin tanımlı istisnası).
- **Kullanım:**

```pascal
uses rad.ebelge;

LInv := TUblInvoice.Create;
try
  LInv.ProfileID := TUblProfile.TemelFatura;
  LInv.InvoiceTypeCode := TUblInvoiceType.Satis;
  LInv.UUID := KayitliEttn;
  LInv.IssueDate := Date;
  LInv.AccountingSupplierParty.Vkn('1234567890').Name('Satıcı A.Ş.').TaxOffice('Kadıköy')
    .Address('Moda Cd. 1', 'Kadıköy', 'İstanbul', 'Türkiye');
  LInv.AccountingCustomerParty.Tckn('11111111111').PersonName('Ali', 'Veli')
    .Address('Bağdat Cd. 2', 'Maltepe', 'İstanbul', 'Türkiye');
  LInv.AddLine('Kalem', 2, 'C62', 100).AddAllowance(10).AddTax(TUblTaxType.Kdv, 20);
  LInv.CalculateTotals;
  LIssues := LInv.Validate;
  LXml := LInv.ToXml;
finally
  LInv.Free;
end;
```

## 4. Birimler

| Birim | Yer | İçerik | Bağımlılık |
|---|---|---|---|
| `rad.ebelge.ubl` | `src/core` | yazıcı, okuyucu, opsiyonel sayı kayıtları, `TUblIssue`, `TUblMath`, kod sabitleri, Bölüm 6.1-6.3 parçaları | RTL, `Xml.xmldom` + `Xml.omnixmldom` (xmlrtl) |
| `rad.ebelge.invoice` | `src/core` | `TUblInvoice`, `TUblInvoiceLine`, toplam ve denetim | `rad.ebelge.ubl` |
| `rad.ebelge` | `src/component` | giriş birimi, takma adlar | ikisi |

Ortak parçalar ayrı birime bölünmez: aynı katman, aynı bağımlılık (few-units kuralı). Okuyucu `xmlrtl`
istediği için parçalar da ona bağlanır; bu bilinçli: parçaların başka bağımlısı yok ve RadKon zaten
`xmlrtl` alacak (ADR-6).

Paket: üç birim `RadKon.dpk`'ye eklenir, `requires`'a `xmlrtl` eklenir. Palet kaydı yok (Faz 1'de bileşen yok).

## 5. Model kuralları

1. **Class = XSD complexType.** Aynı tipi kullanan elemanlar tek class'ı paylaşır: `TUblParty`
   (`Party`, `AgentParty`, `CarrierParty`, `HeadOfficeParty`, `IssuerParty`, `SignatoryParty`,
   `TaxRepresentativeParty`), `TUblAddress` (`PostalAddress`, `DeliveryAddress`,
   `JurisdictionRegionAddress`), `TUblDocumentReference` (altı `...DocumentReference`), `TUblTaxTotal`
   (`TaxTotal`, `WithholdingTaxTotal`), `TUblExchangeRate`, `TUblFinancialAccount`.
2. **Tek veri taşıyan sarmalayıcı düz özelliğe iner.** Örnek sette tek bir değer taşıyan bileşen class
   olmaz; kapsayıcıda bileşenin UBL adını taşıyan özellik olur. Örnek: `Party.PartyName: string` =
   `cac:PartyName/cbc:Name`; `Address.Country` = `cac:Country/cbc:Name`; `InvoiceLine.Price: Double` =
   `cac:Price/cbc:PriceAmount`. Yazıcı ara elemanları kendisi kurar. Tam liste Bölüm 6'nın "UBL yolu"
   sütunundadır.
3. **Tek alt elemanlı sarmalayıcı kapsayıcıya iner.** `AccountingSupplierParty`, `AccountingCustomerParty`,
   `BuyerCustomerParty` yalnız `cac:Party` taşır; özellik doğrudan `TUblParty`'dir. `BillingReference`
   için bu kural 2026-11-24'te kaldırıldı: gerçek bir iade faturası tek `cac:BillingReference` içinde hem
   `InvoiceDocumentReference` hem `AdditionalDocumentReference` taşıyor; liste `TUblBillingReference` tutar
   (kullanıcı onayı, kırıcı değişiklik).
4. **Ad:** class ve özellik adı UBL adını izler; liste özelliği de UBL'deki tekil adı taşır
   (`InvoiceLine`, `TaxTotal`). Öznitelik özelliği `<Eleman><Öznitelik>` (`InvoicedQuantityUnitCode`,
   `IDSchemeID`). Kural 2'nin iki istisnası: `TaxCategory/TaxScheme/Name` → `TaxSchemeName`,
   `DigitalSignatureAttachment/ExternalReference/URI` → `ExternalReferenceURI`; UBL adı ikisinde de
   kapsayıcının başka bir alanıyla karışırdı.
5. **Tipler** (ADR-2.4, 2.5):

| Veri | Delphi tipi | Not |
|---|---|---|
| metin, kod, kimlik | `string` | kodlar metin; okunurken kırpılmaz |
| zorunlu tutar | `Currency` | |
| isteğe bağlı tutar | `TUblOptAmount` | `Value: Currency; Assigned: Boolean`; `Currency`'den örtük dönüşüm |
| birim fiyat, miktar, kur, oran, ölçü | `Double` | |
| isteğe bağlı sayı | `TUblOptNumber` | `Value: Double; Assigned: Boolean`; `Double`'dan örtük dönüşüm |
| tarih | `TDate` | `0` = yok |
| saat | `string` | `hh:nn:ss[.zzz]`; özgün metin korunur (bir örnekte kesirli saniye var) |
| `ChargeIndicator`, `CopyIndicator` | `Boolean` | |
| kimlik + `schemeID` listesi | `TList<TUblId>` | `TUblId = record Value, SchemeID: string` |
| metin listesi (`Note`, ...) | `TList<string>` | |
| parça listesi | `TObjectList<T>` | sahip |

   İsteğe bağlı sayıda `0` ile "yok" ayrımı şart: `Percent = 0` istisnada anlamlıdır ve yazılmalıdır.
6. **Ömür:** tekil alt parçalar ilk okunduklarında yaratılır (tembel getter), sahibi kapsayıcıdır.
   Tembellik zorunlu: `Party → PartyLegalEntity → HeadOfficeParty: TUblParty` özyinelemeli, kurucuda
   yaratmak sonsuz döngüdür. Listeler kurucuda yaratılır. Kalan nesneler `Free` ile; `Send` sonrası
   başvuru tutulmaz (ADR-7).
7. **Varsayılanlar:** `UBLVersionID = '2.1'`, `CustomizationID = 'TR1.2'`, `CopyIndicator = False`,
   `DocumentCurrencyCode = 'TRY'`. Diğer her şey boş.
8. **Örnek dışı, kullanıcı onayıyla eklenen:** `Item.Description`, `Item.BrandName`,
   `Item.BuyersItemIdentification`, `Item.SellersItemIdentification` (stok kodu), `Invoice.OrderReference`.
   **Gerçek gelen faturalarla eklenen (2026-11-24, kullanıcı onayıyla; İzibiz test kutusundaki 40 fatura):**
   `Contact.Note`, `PaymentMeans.PaymentDueDate`, `AllowanceCharge.SequenceNumeric`, `TaxExchangeRate`,
   `InvoiceLine.OrderLineReference`, `TaxCurrencyCode`, `PricingCurrencyCode`, `PaymentCurrencyCode`,
   `PaymentAlternativeCurrencyCode`, `Address.CountryCode` (`cac:Country/cbc:IdentificationCode`),
   `LegalMonetaryTotal.PayableRoundingAmount` (`CalculateTotals` ve `Validate` ödenecek tutara ekler) ve
   `BillingReference` altındaki `AdditionalDocumentReference`.
   **Dışarıda kalan, bilinçli:** `SubInvoiceLine`, `OrderReference/DocumentReference`, `Item`'ın diğer alanları.
   Okunurken uyarı listesine yazılırlar.

## 6. Class listesi ve alanlar

"UBL yolu" boşsa özellik adı eleman adıdır. `[z]` = XSD'de zorunlu.

### 6.1 Ortak küçük parçalar (`rad.ebelge.ubl`)

**TUblAddress** — `cac:...Address` (AddressType)

| Özellik | Tip | UBL yolu |
|---|---|---|
| ID | string | |
| Room, StreetName, BlockName, BuildingName, BuildingNumber | string | |
| CitySubdivisionName [z], CityName [z] | string | |
| PostalZone, Region, District | string | |
| Country [z] | string | `cac:Country/cbc:Name` |

**TUblContact** — Telephone, Telefax, ElectronicMail: string.

**TUblFinancialAccount** — ID [z], CurrencyCode, PaymentNote: string; FinancialInstitutionBranch: string
(`cac:FinancialInstitutionBranch/cbc:Name`); FinancialInstitution: string
(`cac:FinancialInstitutionBranch/cac:FinancialInstitution/cbc:Name`).

**TUblAttachment** — EmbeddedDocumentBinaryObject: string (base64 metin, olduğu gibi); MimeCode,
EncodingCode, CharacterSetCode, Filename: string (öznitelikler).

**TUblDocumentReference** — ID [z], IDSchemeID: string; IssueDate [z]: TDate; DocumentTypeCode,
DocumentType: string; DocumentDescription: TList<string>; Attachment: TUblAttachment; IssuerParty: TUblParty.

**TUblPeriod** — StartDate, EndDate: TDate; StartTime, EndTime: string.

**TUblExchangeRate** — SourceCurrencyCode [z], TargetCurrencyCode [z]: string; CalculationRate [z]: Double.

**TUblAllowanceCharge** — ChargeIndicator [z]: Boolean; AllowanceChargeReason: string;
MultiplierFactorNumeric: TUblOptNumber; Amount [z]: Currency; BaseAmount: TUblOptAmount.

**TUblTaxSubtotal** — TaxableAmount: TUblOptAmount; TaxAmount [z]: Currency; CalculationSequenceNumeric:
TUblOptNumber; Percent: TUblOptNumber; PerUnitAmount: TUblOptAmount; TaxExemptionReasonCode,
TaxExemptionReason: string (`cac:TaxCategory/...`); TaxSchemeName, TaxTypeCode: string
(`cac:TaxCategory/cac:TaxScheme/...`).

**TUblTaxTotal** — TaxAmount [z]: Currency; TaxSubtotal [z, 1..n]: TObjectList<TUblTaxSubtotal>.

**TUblMonetaryTotal** — LineExtensionAmount, TaxExclusiveAmount, TaxInclusiveAmount, PayableAmount [z]:
Currency; AllowanceTotalAmount, ChargeTotalAmount: TUblOptAmount. (`CreditNote` de kullanacağı için ortak.)

**TUblPaymentMeans** — PaymentMeansCode [z]: string; PayeeFinancialAccount: TUblFinancialAccount.

**TUblPaymentTerms** — Note: string; PaymentDueDate: TDate.

**TUblSignature** — ID [z], IDSchemeID: string; SignatoryParty [z]: TUblParty; ExternalReferenceURI: string
(`cac:DigitalSignatureAttachment/cac:ExternalReference/cbc:URI`).

### 6.2 Taraf (`rad.ebelge.ubl`)

**TUblPerson** — FirstName [z], FamilyName [z], Title, MiddleName, NationalityID: string;
FinancialAccount: TUblFinancialAccount; IdentityDocumentReference: TUblDocumentReference.

**TUblCorporateRegistrationScheme** — ID, Name: string; JurisdictionRegionAddress: TObjectList<TUblAddress>.

**TUblPartyLegalEntity** — RegistrationName, CompanyID: string; CorporateRegistrationScheme;
HeadOfficeParty: TUblParty.

**TUblParty** (PartyType)

| Özellik | Tip | UBL yolu |
|---|---|---|
| WebsiteURI | string | |
| PartyIdentification [z, 1..n] | TList<TUblId> | `cac:PartyIdentification/cbc:ID[@schemeID]` |
| PartyName | string | `cac:PartyName/cbc:Name` |
| PostalAddress [z] | TUblAddress | |
| PartyTaxScheme | string | `cac:PartyTaxScheme/cac:TaxScheme/cbc:Name` (vergi dairesi) |
| PartyLegalEntity | TObjectList<TUblPartyLegalEntity> | |
| Contact | TUblContact | |
| Person | TUblPerson | |
| AgentParty | TUblParty | |

### 6.3 Teslimat ve kalem parçaları (`rad.ebelge.ubl`)

**TUblPackage** — ID, PackagingTypeCode: string; Quantity: TUblOptNumber. (`cac:ActualPackage`)

**TUblTransportHandlingUnit** — ActualPackage: TObjectList<TUblPackage>.

**TUblShipment** — ID [z]: string; GrossWeightMeasure, NetWeightMeasure: TUblOptNumber +
GrossWeightMeasureUnitCode, NetWeightMeasureUnitCode: string; TotalTransportHandlingUnitQuantity:
TUblOptNumber; InsuranceValueAmount, DeclaredForCarriageValueAmount: TUblOptAmount; GoodsItem: TList<string>
(`cac:GoodsItem/cbc:RequiredCustomsID`, GTİP); ShipmentStage: TList<string>
(`cac:ShipmentStage/cbc:TransportModeCode`); TransportHandlingUnit: TObjectList<TUblTransportHandlingUnit>.

**TUblDelivery** — DeliveryAddress: TUblAddress; CarrierParty: TUblParty; DeliveryTerms: TList<TUblId>
(`cac:DeliveryTerms/cbc:ID[@schemeID]`, teslim şartı); Shipment: TUblShipment.

**TUblItemInstance** — ProductTraceID, SerialID: string.

**TUblOrderReference** — ID [z], SalesOrderID, OrderTypeCode: string; IssueDate [z]: TDate.

**TUblItem** — Description, Name [z], BrandName, ModelName: string; BuyersItemIdentification,
SellersItemIdentification: string (`cac:...ItemIdentification/cbc:ID`); AdditionalItemIdentification: TList<TUblId>;
CommodityClassification: TList<string> (`cac:CommodityClassification/cbc:ItemClassificationCode`);
ItemInstance: TObjectList<TUblItemInstance>.

### 6.4 Fatura (`rad.ebelge.invoice`)

**TUblInvoiceLine**

| Özellik | Tip | UBL yolu |
|---|---|---|
| ID [z] | string | |
| Note | TList<string> | |
| InvoicedQuantity [z] | Double | |
| InvoicedQuantityUnitCode | string | `@unitCode` |
| LineExtensionAmount [z] | Currency | |
| Delivery | TObjectList<TUblDelivery> | |
| AllowanceCharge | TObjectList<TUblAllowanceCharge> | |
| TaxTotal | TUblTaxTotal | 0..1 |
| WithholdingTaxTotal | TObjectList<TUblTaxTotal> | |
| Item [z] | TUblItem | |
| Price [z] | Double | `cac:Price/cbc:PriceAmount` |

**TUblInvoice** (yazma sırası XSD sırasıdır)

| Özellik | Tip | Not |
|---|---|---|
| UBLVersionID, CustomizationID, ProfileID, ID, UUID [z] | string | `ID` boş olabilir: numarayı entegratör atar (ADR-3.4) |
| CopyIndicator [z] | Boolean | |
| IssueDate [z] | TDate | |
| IssueTime | string | |
| InvoiceTypeCode [z], DocumentCurrencyCode [z] | string | |
| Note | TList<string> | |
| LineCountNumeric [z] | Integer | `AddLine` ve `CalculateTotals` günceller; `Validate` kalem sayısıyla karşılaştırır |
| InvoicePeriod | TUblPeriod | |
| OrderReference | TUblOrderReference | örnek dışı, onaylı ek |
| BillingReference | TObjectList<TUblBillingReference> | `cac:BillingReference` (`InvoiceDocumentReference`, `AdditionalDocumentReference`) |
| DespatchDocumentReference, OriginatorDocumentReference, ContractDocumentReference, AdditionalDocumentReference | TObjectList<TUblDocumentReference> | gömülü XSLT `AdditionalDocumentReference/Attachment`'ta veridir |
| Signature [z, 1..n] | TObjectList<TUblSignature> | Provider modele eklemez; yazma seçeneğiyle (`TUblWriteOptions.SignatureVkn`) imzalayan entegratörün yer tutucu bloğunu yazdırır (Faz 4 spec Bölüm 11) |
| AccountingSupplierParty, AccountingCustomerParty [z] | TUblParty | `.../cac:Party` |
| BuyerCustomerParty | TUblParty | `.../cac:Party` |
| TaxRepresentativeParty | TUblParty | |
| Delivery | TObjectList<TUblDelivery> | |
| PaymentMeans | TObjectList<TUblPaymentMeans> | |
| PaymentTerms | TUblPaymentTerms | |
| AllowanceCharge | TObjectList<TUblAllowanceCharge> | |
| PricingExchangeRate | TUblExchangeRate | örnekte yok, şematron dövizde ister (Bölüm 2) |
| PaymentAlternativeExchangeRate | TUblExchangeRate | |
| TaxTotal [z, 1..n] | TObjectList<TUblTaxTotal> | |
| WithholdingTaxTotal | TObjectList<TUblTaxTotal> | |
| LegalMonetaryTotal [z] | TUblMonetaryTotal | |
| InvoiceLine [z, 1..n] | TObjectList<TUblInvoiceLine> | |

`ext:UBLExtensions` modelde yoktur. Yazıcı her zaman boş `ext:UBLExtensions/ext:UBLExtension/ext:ExtensionContent`
yazar (AkınSoft'un davranışı; imzayı entegratör koyar). Okuyucu içeriğini atlar, uyarı üretmez.

## 7. Yazıcı ve okuyucu

İkisi de tek uygulamalı somut tiptir; arayüz (interface) yoktur. Değiştirme ihtiyacı yalnız okuyucuda
öngörülüyor (OmniXML örnekleri okuyamazsa `TXmlParser`'a dönüş, ADR-6.1) ve o değişiklik bu tipin içinde kalır.

### 7.1 `TUblWriter` (class)

```pascal
TUblWriter = class
public
  constructor Create(const ACurrency: string);   // her tutarın currencyID'si
  destructor Destroy; override;
  procedure BeginDocument(const ARoot, ANamespace: string);
  function EndDocument: UTF8String;              // XML bildirimi + kök, UTF-8, BOM yok
  procedure Open(const AName: string);           // zorunlu kap: her zaman yazılır
  procedure OpenOpt(const AName: string);        // isteğe bağlı kap: içinde veri yoksa hiç yazılmaz
  procedure KeepNext;                            // sonraki kap veri taşımasa da yazılır (liste kalemi, Faz 3)
  procedure Close;
  procedure Leaf(const AName, AValue: string); overload;                       // boşsa yazılmaz
  procedure Leaf(const AName, AValue, AAttr, AAttrValue: string); overload;    // boş öznitelik yazılmaz
  procedure LeafAttrs(const AName, AValue: string; const AAttrs: array of string);  // ad, değer çiftleri
  procedure LeafReq(const AName, AValue: string); overload;                    // boş da olsa yazılır
  procedure LeafReq(const AName, AValue, AAttr, AAttrValue: string); overload;
  procedure Amount(const AName: string; AValue: Currency);                     // zorunlu, currencyID ile
  procedure OptAmount(const AName: string; const AValue: TUblOptAmount);
  procedure AmountNumber(const AName: string; AValue: Double);                 // Double tutar (birim fiyat)
  procedure Int(const AName: string; AValue: Integer);
  function HasData: Boolean;                     // açık kapta veri taşıyan bir şey yazıldı mı
  procedure Number(const AName: string; AValue: Double; const AUnitCode: string = '');
  procedure OptNumber(const AName: string; const AValue: TUblOptNumber; const AUnitCode: string = '');
  procedure Date(const AName: string; AValue: TDate);                          // 0 ise yazılmaz
  procedure DateReq(const AName: string; AValue: TDate);
  procedure Bool(const AName: string; AValue: Boolean);
end;
```

**"Veri taşımayan parça yazılmaz" kuralı yazıcının içindedir, class'larda değil.** Her açık kap kendi
tamponunu ve `HasData` bayrağını tutar:

- boş olmayan bir yaprak, bulunduğu kapı `HasData` yapar;
- `LeafReq` boş değerle yazılır ama `HasData` yapmaz;
- `Close`: `OpenOpt` ile açılmış kap `HasData` değilse içeriğiyle birlikte atılır; aksi halde üst kaba
  eklenir ve üst kabı `HasData` yapar. `Open` ile açılmış kap her zaman eklenir, üstünü yalnız kendi
  `HasData` ise işaretler.

- öznitelikli yaprak, değeri ya da özniteliklerinden biri doluysa veri taşır (`<cbc:ID schemeID="VKN"/>`
  gibi; boş ek dosyasının öznitelikleri böyle korunur);
- zorunlu sayı ve tutar her zaman yazılır ama yalnız sıfırdan farklıysa `HasData` yapar.

**Kap kuralı (uygulamada kesinleşti, Faz 3'te ölçümle düzeltildi):** parçalar `OpenOpt` kullanır; veri
taşımayan tembel parça düşer ve eksikliğini `Validate` söyler. Kök, `ext:UBLExtensions`, `LegalMonetaryTotal`,
`InvoiceLine` ve kalemin `cac:Price`'ı `Open` ile her zaman yazılır, çünkü sıfır tutarlı fatura ve sıfır
fiyatlı kalem meşrudur. Faz 3'te iki istisna eklendi (`faz3-ubl-yazma.md` Bölüm 4): listeye konan kalem
veri taşımasa da yazılır (`KeepNext`; 22 örnekte sıfır tutarlı iskonto kayboluyordu) ve yazılan parçanın
XSD'de zorunlu alt kabı (`Country`, `TaxCategory`, `TaxScheme`, `DigitalSignatureAttachment/ExternalReference`)
`Open` ile yazılır (boş `TaxScheme` düşünce çıktı XSD'den geçmiyordu).

**Aynı kural `Validate`'te:** `TUblPart.HasData` parçayı atılacak bir yazıcıya yazıp veri kalıp kalmadığına
bakar. İsteğe bağlı tekil parçalar (`BuyerCustomerParty`, `Person`, kalemin `TaxTotal`'ı, kurlar...) yalnız
veri taşıyorsa denetlenir. Uygulama sırasında ölçüldü: bu olmadan okumak için dokunulan boş
`BuyerCustomerParty` XML'e yazılmıyor ama `Validate` dört hata veriyordu.

Sonuç: tembel getter yüzünden okumak için yaratılmış boş bir `Person`, boş bir `TaxRepresentativeParty`
hiçbir şey yazdırmaz; zorunlu bir alt parçanın zorunlu yaprakları (`CityName`) boş da olsa yerini alır ve
eksikliği `Validate` söyler. Class'lar `IsEmpty` taşımaz; kural tek yerde.

Sayı biçimi (kültürden bağımsız, nokta, üs yok):

- `Currency`: en az 2, en çok 4 ondalık; 2'den sonraki sıfırlar atılır (`1234.5` → `1234.50`, `0.125` → `0.125`).
- `Double`: en çok 8 ondalık, sondaki sıfırlar ve gereksiz nokta atılır (ADR-2.5); `Integer` → tam sayı.
- Tarih `yyyy-mm-dd`; `Boolean` → `true`/`false`; metin XML kaçışıyla (`& < > "`; kontrol karakteri
  `EUblError`).
- Önekler sabit: `cac`, `cbc`, `ext`; kök varsayılan ad alanında (ADR-6.2). `xsi:schemaLocation` yazılmaz
  (şematron yalnız varsa denetler, `Common:149`).

### 7.2 `TUblReader` (record)

```pascal
TUblReader = record
public
  function Next: Boolean;                  // kapsamdaki sonraki alt elemana geç
  function Name: string;                   // 'cbc:ID' — önek URI'den kurulur, dosyadaki önek önemsiz
  function Text: string;                   // ham metin, kırpılmaz
  function Attr(const AName: string): string;
  function AsCurrency: Currency;
  function AsOptAmount: TUblOptAmount;     // boş eleman = atanmamış
  function AsDouble: Double;
  function AsOptNumber: TUblOptNumber;
  function AsInteger: Integer;             // '4.0' gibi değerleri kabul eder
  function AsDate: TDate;
  function AsBoolean: Boolean;
  function Children: TUblReader;           // geçerli elemanın altını gezen yeni okuyucu
  function ChildText(const AName: string): string;   // tek alt yaprak (sarmalayıcı inişi için)
  procedure Unknown;                       // geçerli elemanın yolunu uyarı listesine yazar
end;
```

- Record, çünkü kapsam başına bir yineleyici gerekir ve alanları (`IDOMNode`, paylaşılan uyarı listesi)
  arayüz sayımlıdır: `Free` yoktur, her `FromUbl` kendi kopyasını gezer.
- Ad alanı URI ile çözülür; bilinmeyen URI'li eleman `{uri}yerel` adını alır ve `Unknown`'a düşer.
- Ayrıştırma: `GetDOM('Omni XML')` ile yalnız bu belge için; küresel `DefaultDOMVendor`'a dokunulmaz (ADR-6.1).
  **Faz 2'de ölçüldü (Win32, Win64):** `preserveWhiteSpace` ile metin boşluğu olduğu gibi gelir (baş/son
  boşluk, yalnız boşluktan oluşan metin, CDATA); CR LF, XML 1.0 §2.11 gereği LF gelir. Okumadan sonra
  `DefaultDOMVendor` değişmez ve `MSXML`'i de bağlayan bir programda `GetDOMVendor('')` `MSXML` kalır.
  `GetDOMVendor` yalnız bilgi amaçlı `LastDOMVendor` değişkenini yazar. ADR-6.1'in `TXmlParser`'a dönüş
  koşulu oluşmadı.
- `currencyID` (Faz 2'de eklendi): okuyucu açılışta kökün `cbc:DocumentCurrencyCode`'unu okur; her tutar
  okunurken `currencyID`'si doluysa ve farklıysa değeri yine okur, yolunu uyarı listesine yazar. Şematron
  eşitlik istemez (yalnız kod listesi, `Main:97`); model belge başına tek para birimi tuttuğu için fark
  sessizce kaybolmasın diye uyarıdır.
- Okunmayan öznitelikler uyarı üretmez. 35 örnekte okunmayan tek öznitelik grubu
  `DocumentCurrencyCode`'un kod listesi bilgisidir (`listAgencyName`, `listID`, `listName`, `listVersionID`;
  6 dosya): veri değil, bilinçli olarak düşer.
- Sayı okuma: baş/son boşluk atılır, `,` binlik ayraç kabul edilir (`decimalCheck` izin veriyor), nokta
  ondalık. Çözülemeyen sayı ya da tarih `EUblError` değil, uyarıdır ve alan boş kalır; okuma sürer.

## 8. `ToUbl` / `FromUbl`

Her class:

```pascal
procedure ToUbl(AWriter: TUblWriter; const AName: string);   // AName: bu örneğin eleman adı
procedure FromUbl(AReader: TUblReader);                       // AReader: bu elemanın çocuklarını gezer
```

`AName` zorunlu, çünkü aynı class farklı adlarla yazılır (`TUblParty` → `cac:AgentParty`, `cac:CarrierParty`...).
Kök class ek olarak:

```pascal
function TUblInvoice.ToXml: UTF8String;
function TUblInvoice.LoadFromXml(const AXml: UTF8String): TArray<string>; overload;   // dönen: uyarılar
function TUblInvoice.LoadFromXml(const AXml: TBytes): TArray<string>; overload;       // Faz 3; BOM kabul
```

`LoadFromXml` önce modeli temizler. İyi biçimli olmayan XML ya da kökü `Invoice` olmayan belge `EUblError`
fırlatır: bu çağıranın hatasıdır, modelde yarım veri bırakılmaz.

Desen (gerçek kod Bölüm 6'nın her class'ı için aynı biçimde):

```pascal
procedure TUblContact.FromUbl(AReader: TUblReader);
begin
  while AReader.Next do
    if AReader.Name = 'cbc:Telephone' then FTelephone := AReader.Text
    else if AReader.Name = 'cbc:Telefax' then FTelefax := AReader.Text
    else if AReader.Name = 'cbc:ElectronicMail' then FElectronicMail := AReader.Text
    else AReader.Unknown;
end;
```

- Okuma eleman sırasından bağımsızdır; yazma XSD sırasına bağlıdır.
- Uzun eleman listeleri (Invoice 33, Party 9) gruplara bölünür (`ReadHeader`, `ReadParties`, `ReadTotals`
  her biri `Boolean` döner), kitin 20 satır kuralı için.
- XML eleman adları `ToUbl`/`FromUbl` içinde metin sabiti olarak durur. Kitin "hardcoded string" yasağına
  bilinçli istisnadır: bunlar biçim tanımlayıcısıdır ve her biri class başına tek yerde geçer. Kullanıcıya
  giden iletiler `resourcestring`'dir.

## 9. Toplamlar ve yuvarlama

### 9.1 Kural kaynağı

GİB Ortak Elemanlar kılavuzu (MonetaryTotal ve InvoiceLine açıklamaları) ve Fatura kılavuzu (s.35 örneği):

- kalem `LineExtensionAmount` = miktar × birim fiyat, iskonto düşülmüş;
- başlık `LineExtensionAmount` = miktar × birim fiyat toplamı (iskontosuz);
- `AllowanceTotalAmount` = toplam iskonto; `ChargeTotalAmount` = toplam artırım;
- `TaxExclusiveAmount` = vergi matrahı (iskonto ve artırım dahil, vergi hariç).

### 9.2 `CalculateTotals`

İsteğe bağlıdır (ADR-2.3); ERP toplamını kullanan host çağırmaz. **Hiçbir şeyi çarpmaz ve yuvarlamaz**:
yalnız kalemlerde açıkça duran `Currency` değerlerini toplar, bu yüzden host'un kalem yuvarlamasıyla
çelişemez. Doldurduğu alanlar:

| Alan | Hesap |
|---|---|
| `LineCountNumeric` | kalem sayısı |
| `TaxTotal` | kalem `TaxTotal` alt toplamları (`TaxTypeCode`, `Percent`, `TaxExemptionReasonCode`) anahtarıyla gruplanır; `TaxableAmount` ve `TaxAmount` toplanır; tek `TaxTotal` yazılır |
| `WithholdingTaxTotal` | kalem tevkifatları (`TaxTypeCode`, `Percent`) anahtarıyla aynı biçimde |
| `TaxTotal.TaxAmount` | alt toplam vergileri − tevkifat toplamı |
| `LineExtensionAmount` | Σ (kalem tutarı + kalem iskontosu − kalem artırımı) |
| `AllowanceTotalAmount` | Σ kalem iskontosu + Σ belge iskontosu (sıfırsa da atanır) |
| `ChargeTotalAmount` | Σ kalem artırımı + Σ belge artırımı (yalnız sıfırdan farklıysa atanır) |
| `TaxExclusiveAmount` | `LineExtensionAmount` − `AllowanceTotalAmount` + `ChargeTotalAmount` |
| `TaxInclusiveAmount` | `TaxExclusiveAmount` + alt toplam vergileri (tevkifat düşülmeden) |
| `PayableAmount` | `TaxInclusiveAmount` − tevkifat toplamı |

`Percent` anahtarı 4 ondalığa yuvarlanarak karşılaştırılır (Double eşitliği güvenilmez).

**Kalemde vergi yoksa** (örn. `HASTANE.xml`: vergi yalnız başlıkta) başlık `TaxTotal`'a dokunulmaz;
vergi toplamları başlıktaki alt toplamlardan alınır. Tevkifat için aynı kural geçerlidir.

**Desteklemediği durumlar** — `EUblError` fırlatır, toplamlara dokunmaz:

- `InvoiceTypeCode = OZELMATRAH`, ya da `TaxAmount`'u sıfırdan farklı olup `TaxExemptionReasonCode` taşıyan bir
  alt toplam varsa. Örnekler bu iki durumda birbirleriyle çelişiyor: `OZELMATRAH.xml` vergiyi `TaxTotal`'a
  koyup `TaxInclusiveAmount`'a eklemiyor, `YTB_Istisna_*.xml` alt toplamda 300 gösterip başlıkta 0 yazıyor.
  Tahmin etmek yerine reddeder; bu belgelerde toplamları host verir.
- Belge düzeyinde iskonto/artırım varken kalemlerin vergi matrahı toplamı `TaxExclusiveAmount`'tan farklıysa
  (belge iskontosu kalemlere dağıtılmamış).

**Ölçüm (örneklerin kendi değerleriyle, 0,01 tolerans):** `LineExtensionAmount` 27/29,
`AllowanceTotalAmount` 21/22, `TaxExclusiveAmount` 25/29, `TaxTotal.TaxAmount` 27/29,
`TaxInclusiveAmount` 21/29, `PayableAmount` 22/29. Tutmayanların hepsi ya yukarıdaki reddedilen durumlar
(`OZELMATRAH`, `YTB_Istisna_*`), ya da örneğin kendi iç çelişkisi: `ISTISNA-1/2` (matrah kalem toplamından
farklı), `TEKNOLOJI_DESTEK` (başlık kalemin yarısı), `HKS-Ornek2` (artırım ödenecekten düşülmüş),
`OTV` (2,02 fark; vergiler toplamı başlıktaki farktan küçük).

**Tevkifat kuralı örneğe dayanıyor:** `TaxTotal.TaxAmount = vergiler − tevkifat` yalnız `TEVKIFAT.xml` ve
`YTB_Tevkıfat_*.xml`'den çıkıyor; kılavuz bu alanı tanımlamıyor. Faz 5'te entegratör test ortamında
çapraz kontrol edilir (Bölüm 13).

### 9.3 Yuvarlama kuralı (tek yer: `TUblMath.Round2`)

Çarpım yapan tek kod akıcı yardımcılardır (Bölüm 11); `Validate` aynı kuralla karşılaştırır:

```pascal
class function TUblMath.Round2(AValue: Double): Currency; static;
```

1. Değer önce 8 ondalığa yuvarlanır (ikili kayan nokta gürültüsünü siler: `1.005` = `1.00499999...`).
2. Sonra 2 ondalığa **yarım yukarı, sıfırdan uzağa** yuvarlanır (`2.345` → `2.35`, `-2.345` → `-2.35`).
   Delphi'nin `Round`'u banker yuvarlaması yaptığı için kullanılmaz.
3. Sonuç `Currency`'dir.

Kalem tutarı `Round2(miktar × fiyat) − iskonto + artırım`; kalem vergisi `Round2(matrah × oran / 100)`.

## 10. `Validate`

```pascal
function Validate: TArray<TUblIssue>;
TUblIssue = record Severity: TUblSeverity; Path, Message: string; end;   // usError, usWarning
```

`Path` model yoludur (`InvoiceLine[2].Item.Name`), XML yolu değil (ADR-1). İleti Türkçe `resourcestring`.
`Validate` şematronun yerine geçmez; hızlı ve yerel bir ön denetimdir. Kapsamı:

| # | Denetim | Önem | Kaynak |
|---|---|---|---|
| 1 | XSD'de zorunlu olup boş kalan alan ve boş zorunlu liste (Bölüm 6'daki `[z]`); iki istisna: `ID` (entegratör atar) ve `Signature` (provider ekler, ADR-3.1) | hata | XSD |
| 2 | `UBLVersionID = '2.1'` | hata | `Common:136` |
| 3 | `CustomizationID` ∈ {`TR1.2`, `TR1.2.1`} | hata | `Common:142` |
| 4 | `CopyIndicator = False` | hata | `Common:164` |
| 5 | `UUID` biçimi; boş UUID | hata | `Common:226`; ADR-8.3 |
| 6 | `ID` doluysa `^[A-Z0-9]{3}20[0-9]{2}[0-9]{9}$`; boşsa sorun yok | hata | `Common:155` |
| 7 | `ProfileID`, `InvoiceTypeCode`, para birimi, vergi kodu, `schemeID`, birim kodu (kalem miktarı, sevkiyat ağırlığı; Faz 3) bilinen listede değil | uyarı | ADR-2.4 (listeler değişir); birim: `Common:209` |
| 8 | senaryo-tip uyumu: `IADE` yalnız izinli senaryolarla; `EARSIVFATURA` dışında `ENERJI` ↔ `SARJ/SARJANLIK`; `TEKNOLOJIDESTEK` yalnız `EARSIVFATURA` | hata | `Common:176-178` |
| 9 | belge para birimi TRY değilse `PricingExchangeRate.CalculationRate` > 0, en çok 6 ondalık | hata | `Common:189-190` |
| 10 | `LegalMonetaryTotal`'ın 5 alanı ve başlık `TaxTotal.TaxAmount` en çok 2 ondalık, negatif değil | hata | `decimalCheck` |
| 11 | `LineCountNumeric` = kalem sayısı | hata | GİB kılavuzu |
| 12 | `PartyIdentification`: her kimlikte `schemeID` dolu; `VKN` 10, `TCKN` 11 hane; `Signature.ID` (`VKN_TCKN`) 10 ya da 11 hane | hata | K06 s.19-20; `Common:244, 256` |
| 13 | kalem tutarı ≠ `Round2(miktar × fiyat) − iskonto + artırım` (0,01 tolerans) | uyarı | 9.3 |
| 14 | kalem vergisi ≠ `Round2(matrah × oran / 100)` (0,01 tolerans) | uyarı | 9.3 |
| 15 | başlık toplamları `CalculateTotals`'ın vereceği değerden farklı (desteklenen belgelerde) | uyarı | ADR-2.3 |
| 16 | kalem miktarının birim kodu boş (Faz 3) | hata | `Common:411`; yazıcı boş özniteliği yazmaz |

13-15 uyarıdır, hata değil: host ERP toplamını kullanabilir (ADR-2.3) ve kuruş farkları yasal olabilir.
Taslaktaki "`YTB*` tipleri yalnız `EARSIVFATURA`" denetimi çıkarıldı: şematronda böyle bir kural yok
(`YatirimTesvikEArsivInvoiceTypeCodeList` yalnız koşul olarak geçiyor, `Common:318-501`).
Senaryoya bağlı koşullu bloklar (IHRACAT, YOLCUBERABER, KAMU, HKS, YATIRIMTESVIK alanları) ilk sürümde
denetlenmez; şematron (Faz 3) ve entegratör yakalar.

## 11. `CustomizationID`'nin şematrona karşı doğrulanması

- `Common:142`: `CustomizationID = 'TR1.2' or CustomizationID = 'TR1.2.1'`; aynı kural fatura, uygulama
  yanıtı, irsaliye ve irsaliye yanıtına bağlı (`Main:147, 324, 481, 544`). `History.txt` 20170317:
  "CustomizationIDCheck güncellendi" — iki değer o tarihten beri kabul.
- Fatura kılavuzu (K01 s.12) `TR1.2` der; 29 fatura örneğinin 29'u `TR1.2`.
- **Karar uygulaması:** varsayılan `'TR1.2'`; `Validate` ikisini de kabul eder; okunan değer korunur.
  Sabit: `TUblInvoice.DefaultCustomizationID`. Karar belgesindeki açık soru 12 böylece "şematron ikisini de
  kabul ediyor, kılavuz ve örnekler TR1.2" olarak kapanır; Faz 5-6'da entegratör `TR1.2`'yi reddederse
  yalnız sabit değişir.

## 12. Akıcı katman

Ayrı birim ya da sarmalayıcı yok: model class'larında `Self` dönen birkaç yardımcı. Özellik adlarıyla
çakışmasın diye UBL adı taşımazlar.

| Class | Yöntem | Ne yapar |
|---|---|---|
| TUblParty | `Id(AScheme, AValue)`, `Vkn(AValue)`, `Tckn(AValue)` | `PartyIdentification`'a ekler |
| TUblParty | `Name(AValue)` | `PartyName` |
| TUblParty | `TaxOffice(AValue)` | `PartyTaxScheme` |
| TUblParty | `Address(AStreet, ACitySubdivision, ACity, ACountry; APostalZone = '')` | `PostalAddress` |
| TUblParty | `PersonName(AFirst, AFamily)` | `Person.FirstName/FamilyName` |
| TUblParty | `Phone(AValue)`, `Email(AValue)` | `Contact` |
| TUblInvoice | `AddLine(AName; AQuantity: Double; AUnitCode; APrice: Double): TUblInvoiceLine` | kalem ekler; `ID` = sıra no, tutar `Round2(miktar × fiyat)`, `LineCountNumeric` artar |
| TUblInvoiceLine | `AddAllowance(AAmount: Currency; AReason = '')` | iskonto ekler, kalem tutarından düşer |
| TUblInvoiceLine | `AddTax(ATaxTypeCode; APercent: Double; ATaxName = '')` | kalem `TaxTotal`'a alt toplam ekler: matrah = kalem tutarı, vergi `Round2`; `TaxTotal.TaxAmount`'u günceller |

- `AddAllowance`, kalemde vergi varken çağrılırsa `EUblError`: matrah sessizce eskimesin.
- Tevkifat, istisna ve ÖTV için akıcı yardımcı yok; özelliklerle kurulur. Yardımcı eklemek, Bölüm 9.2'deki
  belirsiz kuralları ikinci bir yerde kodlamak olurdu.

## 13. Açık sorular

1. ~~Örnekte olmayan ama sahada yaygın alanlar~~ — **kapandı (kullanıcı, 2026-11-23): beşi de girer**
   (Bölüm 5 kural 8). Faz 2'de örneklerle sınanamazlar; Faz 3'te elle kurulan faturada yazılıp okunurlar.
2. Tevkifatta `TaxTotal.TaxAmount` kuralı yalnız örneklere dayanıyor (9.2) — Faz 5'te ölçülür.
3. ~~OmniXML'in metin boşluğunu koruduğu ve `GetDOM('Omni XML')`'in küresel ayara dokunmadan çalıştığı
   ölçülmedi~~ — **kapandı (Faz 2, 2026-11-23):** ikisi de ölçüldü ve tuttu (Bölüm 7.2).

## 14. Derleme ve kabul

- Kaynak kodlaması: her yeni `.pas` yazıldıktan hemen sonra `delphi-kodlama.ps1 -Duzelt`, iş bitmeden
  `-Denetle` (UTF-8 BOM).
- Derleme kanıtı:
  1. `src/test/scratch/rad_ebelge/` altında yalnız `uses rad.ebelge` içeren konsol projesi; `dcc32` ve
     `dcc64`, `-$Q+ -$R+` ile (host ayarı, kit kuralı). Proje bir fatura kurar, `CalculateTotals`,
     `Validate`, `ToXml` çağırır ve çıktıyı dosyaya yazar — bu bir test değil, çağrı yollarının
     bağlandığının kanıtıdır; içerik Faz 3'te sınanır.
  2. `RadKon.dpk` Win32 ve Win64 derlenir.
- `docs/kullanim-kilavuzu.md`'ye "e-Belge UBL modeli" bölümü, `CHANGELOG.md`'ye satırlar, aynı commit'te
  (kit kuralı `component-usage-guide.md`).

**Bitti:** bu spec onaylandı; üç birim yazıldı; scratch projesi ve `RadKon` Win32 ve Win64 hatasız derleniyor.
Uyarı ve ipucu kalırsa raporda tek tek gerekçesiyle listelenir.
