# Faz 4 spec: ortak provider tasarımı

Durum: **onaylandı (kullanıcı, 2026-11-23). Faz 4 tamamlandı.** Bölüm 14'teki on alt karar önerildiği gibi
onaylandı. Bu fazda kod yazılmadı. Entegratörlere giden tek istek, kullanıcı izniyle test adreslerinden yalnız
WSDL ve şema dosyalarının `GET` ile indirilmesidir; hesap, kimlik ya da belge gönderilmedi.
Bağlayıcı kararlar: `karar-belgesi.md` ADR-3, ADR-5, ADR-7, ADR-8, ADR-9; model: `faz1-ubl-model.md`;
yazma: `faz3-ubl-yazma.md`. Kit kuralları (`.agents/rules/`) ve `share/rules/single-entry-facade.md`
bağlayıcıdır.

Faz 4 ölçütü (karar belgesi Bölüm 7): spec onaylandı ve Bölüm 9'daki entegratör soruları yanıtlandı. Soruların
durumu Bölüm 12'de; test ortamı gerektirenler orada gerekçesiyle Faz 5-6'ya bırakıldı.

## 1. Kapsam ve faz sınırı

- **Bu spec:** `TRadEBelge` bileşeni, provider arayüzü ve taban sınıfı, beş işlemin imzaları, ortak durum
  kümesi, hata kodları ve `TResult<T>.ErrorCode`, oturum önbelleği, HTTP ve SOAP yardımcısı, yazma
  seçenekleri (Faz 3'ten devredilen iki soru), birim planı ve paket yerleşimi, Faz 5-6'nın test planı.
- **Faz 5 (EDM) ve Faz 6 (İzibiz):** provider birimleri, zarfların ve yanıt çevirilerinin yazılması, test
  ortamında beş işlem. Bölüm 10'daki eşleme tabloları o fazlarda ölçümle kesinleşir.
- **Kapsam dışı (karar belgesi Bölüm 2):** gelen kutusu ve kabul/ret (Faz 7), toplu gönderim, taslak,
  internet satışı alanları, tam mükellef listesi, istemci imzası.

## 2. Entry unit and setup call

- **Giriş birimi:** `rad.ebelge` (`src/component/rad.ebelge.pas`). Tüketici yalnız bunu `uses`'a ekler.
- **Kurulum çağrısı: yok.** Veri modülüne bir `TRadEBelge` bırakılır; ayar `OnGetSettings` ile istenir
  (karar belgesi Bölüm 5: forma bırakılan bileşen `single-entry-facade.md`'nin tanımlı istisnası ve
  kullanıcının "basit bileşen, kurulum çağrısı yok" kuralı).
- **Bileşen giriş biriminde yayımlanır.** IDE, forma bırakılan bileşenin bildirildiği birimi `uses`'a yazar.
  Sınıf `rad.ebelge.core`'da bildirilseydi host'un `uses`'ında iki e-Belge birimi olurdu. VCL deseni
  izlenir: `rad.ebelge.core` mantığı taşıyan `TCustomRadEBelge`'yi bildirir, giriş birimi yalnız
  özellikleri `published` yapan boş alt sınıfı bildirir (`TEdit`/`TCustomEdit` gibi). Bu bir bildirimdir,
  iş mantığı değildir; giriş biriminin "mantık taşımaz" kuralı korunur.

```pascal
// rad.ebelge (giriş birimi), Faz 1 takma adlarına ek olarak
type
  TRadEBelge = class(rad.ebelge.core.TCustomRadEBelge)
  published
    property ConnectTimeout;
    property ResponseTimeout;
    property ApplicationName;
    property OnGetSettings;
    property OnTrace;
  end;
```

- **Takma adla dışa verilenler:** Bölüm 4'teki her tip, `IEBelgeProvider`, `TEBelgeErr`, ve kapalı sonuç
  tipleri (`TEBelgeUserResult = TResult<TEBelgeUser>`, `TEBelgeSentResult`, `TEBelgeStatusResult`,
  `TEBelgeBytesResult`, `TEBelgeProviderResult`): host `rad.core`'u eklemeden sonucu bir değişkene yazabilir.
- **Takma adla geçmeyenler:** enum değerleri. Her değer giriş biriminde gerçek sabit olarak yeniden
  bildirilir (`ekEFatura = rad.ebelge.core.ekEFatura;`), Faz 1'deki `usError` gibi.
- **Kabul:** yalnız `uses rad.ebelge` içeren bir konsol projesi bileşeni kodla kurar, `OnGetSettings`'i bağlar,
  sahte bir taşıma ile (Bölüm 13.2) beş işlemi çağırır; başka e-Belge birimi `uses`'a girmez. Bileşen
  bir veri modülüne bırakıldığında IDE'nin `uses`'a yalnız `rad.ebelge` yazdığı Faz 5'te IDE'de görülür
  (`DOĞRULANMADI`: olay işleyicisinin parametre tipleri için IDE'nin ayrıca birim ekleyip eklemediği).

```pascal
uses rad.ebelge;

procedure TDm.EBelge1GetSettings(Sender: TObject; const AVkn: string;
  var ASettings: TEBelgeSettings; var AFound: Boolean);
begin
  AFound := SirketAyari(AVkn, ASettings);   // Provider, UserName, Password, Test, Url, ChannelName
end;

LUser := EBelge1.CheckUser(SirketVkn, AliciVkn);
if LUser.IsSuccess and LUser.Value.Registered then
  LInv.ProfileID := TUblProfile.TemelFatura
else
  LInv.ProfileID := TUblProfile.EArsivFatura;
LInv.UUID := KayitliEttn;                          // TRadEBelge.NewUuid ile üretilmiş ve kaydedilmiş
LSent := EBelge1.Send(SirketVkn, LInv, LOptions);
if LSent.IsSuccess then
  Kaydet(LSent.Value.No, LSent.Value.State)        // No boş olabilir: Status sonra verir
else if LSent.ErrorCode = TEBelgeErr.Uncertain then
  LStatus := EBelge1.Status(SirketVkn, ekEFatura, LInv.UUID);   // yeniden gönderme, önce sor
```

## 3. Birimler ve paket yerleşimi

| Birim | Yer | İçerik | Bağımlılık |
|---|---|---|---|
| `rad.ebelge.core` | `src/core` | Bölüm 4'teki tipler, `IEBelgeProvider`, `TEBelgeProvider` (taban), provider kaydı, `IEBelgeHttp` ve `TEBelgeHttp`, SOAP yardımcısı, `TCustomRadEBelge` ve oturum önbelleği | `rad.core`, `rad.ebelge.ubl`, `rad.ebelge.invoice`, RESTRequest4D, `System.Zip`, mORMot2 Base64 |
| `rad.ebelge.edm` | `src/core` | `TEBelgeEdm`: tek SOAP servisi; `initialization`'da `'edm'` adıyla kaydolur | `rad.ebelge.core` |
| `rad.ebelge.izibiz` | `src/core` | `TEBelgeIzibiz`: AuthenticationWS, EFaturaOIB, EIArchiveWS; `'izibiz'`; e-Arşiv ZIP'i (Faz 6) | `rad.ebelge.core`, `System.Zip` |
| `rad.ebelge` | `src/component` | giriş birimi: takma adlar, `TRadEBelge` (yayımlayan alt sınıf); `uses` iki provider birimini de bağlar | hepsi |
| `rad.ebelge.ubl`, `.invoice`, `.xsd` | `src/core` | Faz 1-3; `.invoice`'a yazma seçenekleri eklenir (Bölüm 11) | |

- **Neden üç yeni birim, daha fazla değil (few-units kuralı):** taşıma ve SOAP yardımcısı ayrı birime
  bölünmez; aynı katman, aynı paket, tek tüketicisi provider'lar. RESTRequest4D'ye yalnız `TEBelgeHttp`
  dokunur; karar belgesindeki "gerekirse `THTTPClient`'a bir birimde dönülür" önlemi bir class'ın yerini
  değiştirmektir. Provider başına bir birim: her biri ayrı entegratörün sözleşmesidir ve birbirinden
  bağımsız değişir (karar belgesi ADR-9).
- **Provider kaydı:** her provider birimi `initialization`'da kendini kaydeder (`Entegre.Banka`'nın iyi
  bulunan deseni). Kayıt hostta veri istemediği için giriş biriminin `uses`'ı onu çalıştırır
  (`single-entry-facade.md` kural 3). Kayıt tablosu `class var`'dır, açılışta dolar, sonra yalnız okunur.
- **RadKon:** üç birim ve RESTRequest4D'nin Delphi istemci yolunun yedi birimi (`RESTRequest4D`,
  `.Request.Contract`, `.Request.Adapter.Contract`, `.Request.Client`, `.Response.Contract`,
  `.Response.Client`, `.Utils`) eklenir; `requires`'a `RESTComponents`. RESTRequest4D kaynağı
  `6f42c43`'ten (2026-11-02, MIT) `src/vendor/restrequest4d/` altına kopyalanır, `LICENSE` ve sürüm notuyla;
  Indy, Synapse, ICS, NetHTTP ve FPC adaptörleri kopyalanmaz (başka paket isterler). `ACKNOWLEDGMENTS`'a
  satır. Karar belgesi ADR-5'in sonucu: aynı birimleri içeren başka bir paket kurulursa IDE ikincisini yüklemez.
- **RadKonD:** `Rad.Register.pas` `TRadEBelge`'yi `RadKon` paletine kaydeder (`rad.ebelge` üzerinden).
  Tasarım zamanı editörü yok.

## 4. Tipler (`rad.ebelge.core`)

Enum'lara yeni değer yalnız sona eklenir: host sıra numarasını saklayabilir (`Entegre.Banka`'daki kuralın aynısı).

```pascal
TEBelgeKind = (ekEFatura, ekEArsiv);                   // Faz 7+: e-İrsaliye, e-Müstahsil...
TEBelgeOperation = (eoCheckUser, eoSend, eoStatus, eoCancel, eoRender);
TEBelgeFormat = (efPdf, efHtml, efXml);                // efXml: Bölüm 14, alt karar 6
TEBelgeState = (esUnknown, esProcessing, esDelivered, esWaitingAnswer, esAccepted, esRefused,
  esFailed, esCancelled);

TEBelgeSettings = record
  Provider: string;       // 'edm' | 'izibiz'
  UserName: string;
  Password: string;
  Test: Boolean;          // test ortamı
  Url: string;            // isteğe bağlı taban adres (EDM'de bayiye özel adres olabiliyor)
  ChannelName: string;    // istek başlığındaki CHANNEL_NAME: kullanan firmanın unvanı
  ApiKey: string;         // EDM LoginRequest/SECRET_KEY, İzibiz REQUEST_HEADER/API_KEY; boşsa gönderilmez
end;

TEBelgeAlias = record
  Alias: string;          // 'urn:mail:...'
  AliasType: string;      // 'GB' | 'PK'
  CreatedAt: TDateTime;
end;

TEBelgeUser = record
  Identifier: string;     // sorgulanan VKN/TCKN
  Registered: Boolean;    // False: e-Fatura mükellefi değil (hata değildir)
  Title: string;
  UserType: string;       // 'OZEL' | 'KAMU' (entegratör veriyorsa)
  RegisteredAt: TDateTime;
  Aliases: TArray<TEBelgeAlias>;
end;

TEBelgeSendOptions = record
  SeriesPrefix: string;   // 3 karakter A-Z ya da 0-9 (GİB deseni; Faz 6'da düzeltildi); boşsa entegratörün varsayılan serisi (ADR-8 kuralı)
  ReceiverAlias: string;  // e-Fatura alıcı PK etiketi; EDM'de zorunlu (11059, Faz 5 ölçümü), e-Arşiv'de yok sayılır
  SenderAlias: string;    // GB etiketi; boşsa hesabın varsayılanı (EDM: başka etiket 11023)
  Email: string;          // e-Arşiv: alıcıya e-posta ile iletim; boşsa gönderilmez
end;

TEBelgeCancelOptions = record
  InvoiceNo: string;      // İzibiz isteğe bağlı alır
  CancelDate: TDate;      // 0: bugün
  TotalAmount: Currency;  // İzibiz zorunlu tutar
  Note: string;
end;

TEBelgeStatus = record
  Uuid: string;
  No: string;             // numara sonradan atanabilir (İzibiz 141 → 140): host buradan kaydeder
  State: TEBelgeState;
  Final: Boolean;         // entegratör tarafında kendiliğinden değişmez: yoklama bırakılabilir
  Code: string;           // ham entegratör kodu/metni ('SEND-SUCCEED', '112'...)
  Text: string;           // ham açıklama
  ResponseCode: string;   // GİB ya da alıcı yanıt kodu, varsa (EDM GIB_STATUS_CODE, RESPONSE_CODE...)
  ResponseText: string;
end;

TEBelgeSent = record
  Uuid: string;
  No: string;             // boş olabilir (ADR-3.4)
  State: TEBelgeState;    // gönderim yanıtının söylediği; çoğunlukla esProcessing
  TxnId: string;          // entegratörün işlem kimliği (INTL_TXN_ID / TRXID): destek talebi için
end;

TEBelgeTrace = record
  Provider: string;
  Operation: string;      // 'Login', 'SendInvoice'...
  Url: string;
  Request: TBytes;        // şifre ve oturum kimliği maskeli
  Response: TBytes;       // ham yanıt (maskeli)
  HttpStatus: Integer;    // 0: taşıma hatası
  ElapsedMs: Int64;
  Error: string;          // taşıma hatası iletisi
end;

TEBelgeErr = class abstract
public const
  NotSent = 'NotSent';          // kesin gitmedi; yeniden denemek güvenli
  Uncertain = 'Uncertain';      // sonuç belirsiz: aynı ETTN ile Status sorulur, yeniden gönderilmez
  Duplicate = 'Duplicate';      // entegratör bu belgeyi zaten tanıyor
  Rejected = 'Rejected';        // içerik reddedildi: yerel Validate ya da entegratörün şema/şematron/iş kuralı
  Settings = 'Settings';        // ayar ya da kimlik hatası, saat kayması dahil
  Unsupported = 'Unsupported';  // provider bu tür/işlemi desteklemiyor
  NotFound = 'NotFound';        // Status: entegratör bu ETTN'yi tanımıyor (Bölüm 12, soru 6)
end;

TEBelgeGetSettingsEvent = procedure(Sender: TObject; const AVkn: string; var ASettings: TEBelgeSettings;
  var AFound: Boolean) of object;
TEBelgeTraceEvent = procedure(Sender: TObject; const ATrace: TEBelgeTrace) of object;
```

- **Olayların `Sender`'ı `TObject`:** VCL geleneği. Karar belgesindeki taslak `Sender: TRadEBelge` yazıyordu;
  `TRadEBelge` giriş biriminde bildirildiği için çekirdek onu adlandıramaz. Gereken host `Sender as TRadEBelge`
  yazar.
- **`TEBelgeErr` sabitleri** `rad.core`'daki genel `ErrorCode` alanına yazılır (Bölüm 7). Kod adlarına sistem
  öneki konmaz: aynı `TResult` değişkeninde iki sistemin kodu karışmaz.
- **`NotSent` ile `Uncertain` ayrımı (ADR-8.2):** durum değiştiren işlemde (`Send`, `Cancel`) her taşıma
  hatası ve zaman aşımı `Uncertain`'dır; bağlantının hiç kurulmadığını güvenle ayırt eden bir yol yok
  (RESTRequest4D istisnayı sarmadan iletir, WinHTTP'nin hata metni dile göre değişir). Okuma işlemlerinde
  (`CheckUser`, `Status`, `Render`) aynı hata `NotSent`'tir: yeniden denemek her zaman güvenli.

## 5. Bileşen: `TCustomRadEBelge` / `TRadEBelge`

```pascal
TCustomRadEBelge = class(TComponent)
public
  constructor Create(AOwner: TComponent); override;
  destructor Destroy; override;      // CloseSessions çağırır
  /// <summary>Yeni ETTN: 36 karakter, büyük harf, süslü parantezsiz.</summary>
  class function NewUuid: string; static;
  function Provider(const AVkn: string): TResult<IEBelgeProvider>;
  function Supports(const AVkn: string; AKind: TEBelgeKind; AOperation: TEBelgeOperation): Boolean;
  function CheckUser(const AVkn, AIdentifier: string;
    AKind: TEBelgeKind = ekEFatura): TResult<TEBelgeUser>;
  function Send(const AVkn: string; ADoc: TUblInvoice;
    const AOptions: TEBelgeSendOptions): TResult<TEBelgeSent>;
  function Status(const AVkn: string; AKind: TEBelgeKind; const AUuid: string): TResult<TEBelgeStatus>;
  function Cancel(const AVkn: string; AKind: TEBelgeKind; const AUuid: string;
    const AOptions: TEBelgeCancelOptions): TResult<TEBelgeStatus>;
  function Render(const AVkn: string; AKind: TEBelgeKind; const AUuid: string;
    AFormat: TEBelgeFormat): TResult<TBytes>;
  /// <summary>Her oturumu kapatır (Logout); önbellek boşalır. İki kez çağrılabilir.</summary>
  procedure CloseSessions;
protected
  property ConnectTimeout: Integer default 15000;     // ms
  property ResponseTimeout: Integer default 120000;   // ms
  property ApplicationName: string;                   // APPLICATION_NAME; varsayılan 'rad-library', stored işlevli
  property OnGetSettings: TEBelgeGetSettingsEvent;
  property OnTrace: TEBelgeTraceEvent;
end;
```

- Beş işlem ve `Supports` kısa yoldur: `Provider(AVkn)` ile provider'ı alıp aynı işlemi çağırır. Ayar
  bulunamazsa ya da provider adı kayıtlı değilse `Settings` döner; `OnGetSettings` atanmamışsa da.
- **`Provider(AVkn)` (ADR-7.1):** arka planda çalışacak host provider'ı ana thread'de alır, işlemleri kendi
  görevinde ondan çağırır. Dönen provider önbellektekidir; host tutabilir.
- `NewUuid` `TGUID.NewGuid.ToString`'den süslü parantezler atılarak üretilir. GİB örneklerinde büyük harf
  ETTN var; şematronun ETTN deseni Faz 5'te elle kurulan faturayla birlikte ölçülür.
- `ApplicationName` uygulamanın adı ve sürümüdür (`'ERPPlus-2.4.1'`); şirkete değil uygulamaya bağlı olduğu
  için ayarda değil bileşende. `ChannelName` şirkete bağlı olduğu için ayarda (Bölüm 14, alt karar 3).
- `HOSTNAME` provider tarafından bilgisayar adından, `REASON` işlem adından doldurulur; host vermez.
- **Faz 5 eki: `property Http: IEBelgeHttp` (public, yayımlanmaz).** Yeni provider'lar bu taşımayla kurulur;
  `nil` ise `TEBelgeHttp`. Bölüm 13'ün sahte taşımalı kabul testi bileşen üzerinden ancak böyle kurulur;
  host dokunmaz.
- **Kütüphane thread yaratmaz, zamanlayıcı tutmaz, olayı ana thread'e taşımaz** (ADR-7). `OnGetSettings` ve
  `OnTrace` işlemi çağıran thread'de tetiklenir.

### 5.1 Oturum önbelleği (ADR-3.5, ADR-8.5)

- Her işlem `OnGetSettings(AVkn)`'i çağırır. Dönen ayardan anahtar kurulur: provider adı (küçük harf),
  kullanıcı adı, ortam (`Test`) ve `Url`. Anahtara karşılık provider örneği ve ayarın kopyası tutulur.
- Anahtar var, ayarın geri kalanı (şifre, `ChannelName`) aynı: aynı provider döner, oturumu yaşıyor.
  Anahtar var ama ayar değişmiş: eski provider önbellekten çıkar ve `Close` edilir, yenisi kurulur.
  Eski provider'ı bir host görevi hâlâ tutuyorsa onun sonraki çağrısı eski ayarla yeniden girmeye çalışır;
  bu bilinçli: ayarı değiştiren host görevlerini önce bitirir.
- Aynı entegratör hesabını iki VKN paylaşıyorsa ikisi aynı provider'ı kullanır; `Send` gönderici VKN'yi
  belgeden ve `AVkn`'den alır.
- `OnGetSettings` kilit dışında çağrılır (host kodu yavaş olabilir); önbellek okuma ve yazması bileşenin
  kilidi altındadır, çünkü kısa yol arka plandan da çağrılabilir (ADR-7 sonucu).
- Giriş tembeldir: oturum ilk işlemde açılır. Oturum süresi tutulmaz; oturum düşmesi hatası gelince bir
  kez yeniden girilip işlem tekrarlanır (ADR-8.2, Bölüm 6.2).
- `CloseSessions` ve yıkıcı her provider için `Close` çağırır; `Close` yanıt zaman aşımı olarak
  `ResponseTimeout` ile 10 saniyeden küçük olanı kullanır, uygulama kapanışı uzamasın. Başarısız `Close`
  `OnTrace`'e yazılır ve yıkıcıdan istisna çıkmaz. Host görevlerini bileşeni yok etmeden önce bitirir (ADR-7).

## 6. Provider arayüzü ve taban sınıf

```pascal
IEBelgeProvider = interface
  ['{8F3C1B52-4E7A-4D19-9C2E-6A5B0D7E31F4}']   // Faz 5'te yeni GUID üretilir
  function Id: string;
  function Supports(AKind: TEBelgeKind; AOperation: TEBelgeOperation): Boolean;
  function CheckUser(const AVkn, AIdentifier: string; AKind: TEBelgeKind = ekEFatura): TResult<TEBelgeUser>;
  function Send(const AVkn: string; ADoc: TUblInvoice; const AOptions: TEBelgeSendOptions): TResult<TEBelgeSent>;
  function Status(const AVkn: string; AKind: TEBelgeKind; const AUuid: string): TResult<TEBelgeStatus>;
  function Cancel(const AVkn: string; AKind: TEBelgeKind; const AUuid: string;
    const AOptions: TEBelgeCancelOptions): TResult<TEBelgeStatus>;
  function Render(const AVkn: string; AKind: TEBelgeKind; const AUuid: string;
    AFormat: TEBelgeFormat): TResult<TBytes>;
  function Close: TResult<Boolean>;
end;
```

- Her işlemin ilk parametresi şirket VKN'sidir (ADR-3). `Send`'in türü yoktur: e-Fatura mı e-Arşiv mi
  belgenin `ProfileID`'sinden çıkar (`EARSIVFATURA` → e-Arşiv; ADR-3.3). `Send` kendiliğinden mükellef
  sorgusu yapmaz ve belgeyi dönüştürmez; yanlış senaryonun hatasını entegratör verir.
- `Status`, `Cancel` ve `Render` türü alır: İzibiz'de e-Fatura ve e-Arşiv ayrı servistir ve ETTN'den tür
  çıkarılamaz. `Cancel` ilk sürümde yalnız `ekEArsiv` için desteklenir (ADR-4.2); tür parametresi Faz 7'nin
  e-Müstahsil iptalinde imzayı kırmamak için şimdiden vardır.
- `Render` sıkıştırılmış yanıtı açar ve belgenin baytını döner (PDF, HTML ya da imzalı XML).
- `Send`'in `ADoc` parametresi `TUblInvoice`'tır. Diğer kök class'lar (Faz 7) gelince her biri için bir
  `Send` aşırı yüklemesi eklenir; ortak bir taban sınıfı bugün yok ve tek kullanım için kurulmaz.
- **`Supports` adı ve `System.SysUtils.Supports`:** sınıfın içinde yöntem, aynı adlı RTL işlevini gizler
  (kit kuralı: "a member name that hides what its body calls"). Ad ADR-3.2'de kararlaştırıldı; provider ve
  bileşen kodunda arayüz sorgusu `System.SysUtils.Supports(...)` diye nitelikli yazılır.

### 6.1 `TEBelgeProvider` (taban sınıf)

```pascal
TEBelgeContext = record
  Http: IEBelgeHttp;
  ConnectTimeout, ResponseTimeout: Integer;
  ApplicationName: string;
  Trace: TProc<TEBelgeTrace>;   // bileşenin OnTrace'ine bağlanır; nil olabilir
end;

TEBelgeProvider = class abstract(TInterfacedObject, IEBelgeProvider)
protected
  // Alt sınıf doldurur
  procedure DoLogin; virtual; abstract;                  // oturum kimliğini FSession'a yazar
  procedure DoLogout; virtual; abstract;
  function Classify(const AFault: TEBelgeFault): string; virtual; abstract;   // TEBelgeErr ya da SessionLost
  function DoSend(const AVkn: string; ADoc: TUblInvoice; const AOptions: TEBelgeSendOptions): TEBelgeSent; virtual;
  ...                                                    // DoCheckUser, DoStatus, DoCancel, DoRender
public
  constructor Create(const ASettings: TEBelgeSettings; const AContext: TEBelgeContext); virtual;
end;
TEBelgeProviderClass = class of TEBelgeProvider;
```

- Ayar ve bağlam kurucuda verilir (ADR-3); taşıma arayüz olarak gelir (kit kuralı: soyutlama kurucuda),
  bu sayede testler sahte taşıma verir (Bölüm 13.2).
- `Do*` yöntemlerinin varsayılanı `Unsupported` sonucu üreten bir istisna fırlatır; taban bunu sonuca çevirir.
  Alt sınıf yalnız desteklediğini ezer ve `Supports`'u bir tabloyla yanıtlar.
- `Do*` yöntemleri beklenen hatayı `EEBelgeFault` (kod + ham entegratör kodu + metin) olarak fırlatır;
  taban sınıfın tek bir şablon yöntemi (`Run`) bunu `TResult`'a çevirir. İstisna provider'ın içinden dışarı
  çıkmaz (ADR-8.1); dışarı çıkan tek istisna programcı hatasıdır (`ADoc = nil`).

### 6.2 `Run`: her işlemin ortak akışı

1. Provider'ın kilidini al (ADR-7.3: bir örnek aynı anda tek çağrı; farklı hesaplar paralel).
2. Oturum yoksa `DoLogin`. Giriş hatası `Settings`'tir (yanlış şifre, pasif kullanıcı, saat kayması).
3. İşlemi çalıştır. Hata `Classify`'dan `SessionLost` gelirse oturumu at, bir kez `DoLogin`, işlemi bir kez
   tekrarla (ADR-8.2). İkinci `SessionLost` `NotSent` döner. Oturum hatası belgenin kabul edilmediğini
   söylediği için `Send`'de de tekrar güvenlidir.
4. Taşıma hatası (HTTP durumu 0): durum değiştiren işlemde `Uncertain`, okumada `NotSent`. Yeniden
   deneme yok; RESTRequest4D'nin `Retry()`'ı kullanılmaz (ADR-5).
5. Kilidi bırak, sonucu döndür.

### 6.3 `Send`'in akışı

1. `ADoc = nil` → `EArgumentNilException` (programcı hatası).
2. Tür `ProfileID`'den; `Supports(tür, eoSend)` değilse `Unsupported`.
3. Yerel denetim (ADR-8 kuralı): `ADoc.Validate`'in hata düzeyindeki bulguları varsa `Rejected`; ileti bulguların
   yolu ve metnidir. Boş ETTN `Validate`'in zorunlu alan denetimine takılır (ADR-8.3; `UUID` iki istisnadan
   biri değildir). Seri öneki `[A-Z0-9]{3}` değilse `Rejected`.
4. Provider yazma seçeneklerini ve numara kuralını uygular (Bölüm 11), `ADoc.ToXml(LOptions)` çağırır, zarfı
   kurar, gönderir.
5. Başarıda atanan numara yanıtta varsa `ADoc.ID`'ye yazılır; nesnede değişen tek alan budur (ADR-3.1).
   `Send` döndükten sonra belgeye başvuru tutulmaz (ADR-7).

![e-Belge Send akışı](../../diagrams/ebelge-send-akisi.svg)

## 7. `rad.core`: `TResult<T>.ErrorCode` (ADR-8.1)

```pascal
TResult<T> = record
private
  FErrorCode: string;
  ...
public
  class function Failure(const AErrorMsg: string): TResult<T>; overload; static;          // mevcut, kod ''
  class function Failure(const AErrorMsg, AErrorCode: string): TResult<T>; overload; static;
  procedure SetFailure(const AErrorMsg: string); overload;                                // mevcut
  procedure SetFailure(const AErrorMsg, AErrorCode: string); overload;
  property ErrorCode: string read FErrorCode;
end;
```

- Geriye uyumlu: mevcut çağrılar değişmez, kodları boş kalır. `Success`/`SetSuccess` kodu temizler,
  `FromException` boş kod verir. `Initialize` operatörüne dokunulmaz (string zaten sıfırlanır).
- Kitin tamamı yeniden derlenir; mevcut testler çalıştırılır (karar belgesi Bölüm 8 riski).
- **Kodlama uyarısı:** `rad.core.pas` bugün dört satırda kayıp karakter (U+FFFD) taşıyor (`Failure`'ın
  yorumu dahil; Faz 3 teslim notu). Düzenleme `delphi-kodlama.ps1 -Denetle` ile yeni kayıp eklemediğini
  gösterir; mevcut dört satırın onarımı ayrı bir iştir (Bölüm 14, alt karar 9).

## 8. Ortak durum kümesi (ADR-8.4)

| `State` | Anlamı | `Final` | Host ne yapar |
|---|---|---|---|
| `esProcessing` | Entegratörde ya da GİB'de işleniyor (kuyruk, zarflama, imza, GİB yanıtı bekleniyor, numara atanıyor) | hayır | Daha sonra yine sorar |
| `esDelivered` | Alıcıya ulaştı (e-Fatura) ya da düzenlendi (e-Arşiv) | evet; ticari faturada `esWaitingAnswer` gelir | Kaydeder |
| `esWaitingAnswer` | Ticari fatura alıcının kabul/ret yanıtını bekliyor (8 gün) | hayır | Daha seyrek sorar |
| `esAccepted` | Alıcı kabul etti | evet | |
| `esRefused` | Alıcı reddetti | evet | Ticari süreç (iade, yeni fatura) |
| `esFailed` | Gönderim başarısız (paketleme, imza, GİB hatası) | evet | Düzeltip aynı numara ve ETTN ile yeniden gönderir (EDM `SEND-FAILED` notu) |
| `esCancelled` | e-Arşiv iptal edildi | evet | |
| `esUnknown` | Ham kod tanınmadı | hayır | `Code`/`Text`'e bakar; tablo güncellenir |

- `Final`, "entegratör tarafında kendiliğinden değişmez" demektir; host'un iptal gibi bir eylemi yine değiştirebilir.
- Ham kod ve metin her zaman taşınır; eşleme bir kayıp değildir.
- e-Arşiv'in e-posta ve rapor alt durumları kümede yoktur: "raporlanacak" ve "raporlandı" ikisi de
  `esDelivered`'dır (rapor entegratörün işi, karar belgesi Bölüm 2), ham kodda ayrılır.
- Eşleme taslağı Bölüm 10'da; Faz 5-6'da ölçümle kesinleşir.

## 9. HTTP ve SOAP yardımcısı (ADR-5)

### 9.1 Taşıma

```pascal
TEBelgeHttpRequest = record
  Url: string;
  SoapAction: string;
  ContentType: string;    // 'text/xml; charset=utf-8' (SOAP 1.1)
  Body: TBytes;
  ConnectTimeout, ResponseTimeout: Integer;
end;

TEBelgeHttpResponse = record
  Status: Integer;        // 0: taşıma hatası, Error dolu
  ContentType: string;
  Body: TBytes;
  Error: string;
  ElapsedMs: Int64;
end;

IEBelgeHttp = interface
  ['{2B9E6D40-7C1F-4A83-B5D2-91E04F6C8A17}']   // Faz 5'te yeni GUID üretilir
  function Post(const ARequest: TEBelgeHttpRequest): TEBelgeHttpResponse;
end;
```

- Gerçek uygulama `TEBelgeHttp` (RESTRequest4D, Delphi'de varsayılan `TRESTClient` yolu). İki uygulaması
  var: bu ve testin sahtesi; arayüz tek uygulama için kurulmuş değildir.
- Gövde `TBytesStream` olarak, `ContentType(...)` başlığı ve `SOAPAction` başlığı `poDoNotEncode` ile verilir.
  Kurulu kaynaktan doğrulanan davranışlar:
  - `AddHeader` boş ad ya da değeri **sessizce atar** (`RESTRequest4D.Request.Client.pas:267`). Yardımcı her
    başlığı göndermeden önce denetler; boş zorunlu başlık programcı hatasıdır.
  - Akış gövdesi `application/octet-stream` içerik tipiyle eklenir (`:782`); aynı istekte `Content-Type`
    başlık parametresi varsa `TRESTRequest` onu seçer (`REST.Client.pas:3511-3516`). **Ölçüldü (Faz 5,
    2026-11-23, Win32 ve Win64, yerel dinleyici `ebelge_http_probe.py`):** tek `Content-Type: text/xml;
    charset=utf-8` gidiyor; `SOAPAction: "LoginRequest"` tırnaklı, boş eylem `""`; gövde baytları (Türkçe
    harfler dahil) değişmeden, `Content-Length` ile, parçasız gidiyor; ek başlıklar `Accept: text/xml`,
    `Accept-Charset`, `User-Agent: Embarcadero RESTClient/1.0`, `Connection: Keep-Alive`. `AddBody(TStream)`
    yolu kalır.
  - `RaiseExceptionOn500` varsayılan `False` (`:381`): SOAP Fault taşıyan HTTP 500 istisna değil yanıt olarak
    gelir, yardımcı Fault'u ayrıştırır.
  - Ağ hatası ve zaman aşımı istisna olarak çıkar (`ExecuteRequest`, `:460-478`); `TEBelgeHttp` bunu yakalar
    ve `Status = 0`, `Error` dolu yanıta çevirir. Taşımadan istisna çıkmaz. **Ölçüldü:** reddedilen bağlantı
    `ERESTException ... (12029)`, okuma zaman aşımı `(12002)` olarak `Status = 0` döner; HTTP 500 istisna değil
    yanıttır ve gövdesi korunur. `ResponseTimeout = 1500` ms ile zaman aşımı **4014 ms**'de geldi (iki
    platformda aynı): WinHTTP süreyi tek bir bekleme için değil adım başına uyguluyor; host süreyi üst sınır
    değil yaklaşık değer olarak okumalı. `Error` metni Windows'un dilinde ve ANSI kod sayfasında gelir; kod
    ona bakmaz (Bölüm 4, `NotSent`/`Uncertain`).
  - `Timeout()` bağlantı ve okuma zaman aşımını aynı değere kurar (`:734-743`); ayrı değer için
    `ConnectTimeout`/`ReadTimeout` kullanılır (Delphi 10.4+ dalı, `Request.Contract.pas:134-138`).
  - `SynchronizedEvents` varsayılan `False` (`:365, 371`): RESTRequest4D ana thread'e geçmez (ADR-7.2 ile uyumlu).

### 9.2 SOAP zarfı ve yanıt

- **Zarf elle kurulur (ADR-5.1); yeni bir yazıcı yazılmaz.** `TUblWriter`'a ad alanı listesi alan bir
  `BeginDocument` aşırı yüklemesi eklenir (`rad.ebelge.ubl`):

```pascal
procedure BeginDocument(const ARoot: string; const ANamespaces: array of string); overload;
// ANamespaces: önek-URI çiftleri: ['soapenv', 'http://schemas.xmlsoap.org/soap/envelope/', 'tns', '...']
```

  Yazıcının boş isteğe bağlı alanı atma, kaçış ve kap kuralları SOAP isteği için de doğrudur. Faz 1'in
  sabit önek kuralı UBL belgesi için geçerli kalır. **Faz 5 eki:** öznitelikli kap için
  `Open(const AName: string; const AAttrs: array of string)` aşırı yüklemesi (EDM `INVOICE TRXID="0" UUID=...`
  hem öznitelik hem çocuk taşıyor; mevcut yöntemler yalnız yaprağa öznitelik yazabiliyordu). Boş değerli
  öznitelik yazılmaz.
- **Yanıt `TUblReader` ile okunur.** Okuyucu ad alanını URI ile çözer, tanımadığı URI'yi `{uri}ad` olarak
  adlandırır (`CanonicalName`, `rad.ebelge.ubl.pas:1242-1257`); SOAP yanıtındaki rastgele önekler sorun
  olmaz. Kök `Envelope`, SOAP 1.1 ad alanı.
- **Hata üç yerden gelebilir; üçü de `TEBelgeFault`'a** (`ErrorCode`, `ShortText`, `LongText`, `TxnId`) okunur,
  `Classify` onu `TEBelgeErr`'e çevirir. Ham kod `ErrorMsg`'nin başında taşınır (`'11048: Daha önce
  gönderilmiş...'`; ADR-8.1). Kaynak: AkınSoft'un WSDL'den üretilmiş birimleri (Bölüm 12 soru 11).
  - EDM: `soap:Fault/detail/RequestFault` (`INTL_TXN_ID`, `CLIENT_TXN_ID`, `ERROR_CODE`, `ERROR_SHORT_DES`,
    `ERROR_LONG_DES`, `STACKTRACE`, `ERROR_ELEMENT_INDEX`).
  - İzibiz Auth ve e-Fatura: aynı alanlarla `RequestFault`; **ayrıca HTTP 200 yanıtın gövdesinde** `ERROR_TYPE`
    elemanı. Yalnız Fault'a bakan kod gövdedeki hatayı başarı sanar.
  - İzibiz e-Arşiv: `RequestFault/RequestFaultResponse` iç içe, `CLIENT_TXN_ID` yerine `TXN_ID`. AkınSoft'un oturum
    düşmesi denetimi bu yüzden e-Arşiv'de büyük olasılıkla hiç çalışmıyor (raporun çıkarımı, çalıştırılmadı).
- **SOAP sözleşmesi, gerçek WSDL'den** (2026-11-23'te dört test adresinden indirildi, Bölüm 12 soru 11):
  - **EDM** (`EFaturaEDM.svc`, WCF): ad alanı `http://tempuri.org/`, document/literal, SOAP 1.1.
    `SOAPAction` istek elemanının çıplak adı (`LoginRequest`, `SendInvoiceRequest`, `CheckUserRequest`,
    `GetInvoiceStatusRequest`, `CancelInvoiceRequest`, `GetInvoiceRequest`, `EmailInvoiceRequest`, `LogoutRequest`).
    Sarmalayıcı eleman `tempuri` ad alanında; şemanın varsayılanı `qualified` olsa da **her yerel eleman
    `form="unqualified"`**: çocuklar ad alanısız yazılır. Oturum SOAP başlığında değil, gövdedeki
    `REQUEST_HEADER/SESSION_ID`'de. `INVOICE/@TRXID` zorunlu (`long`). `GetInvoiceRequest` ve `EmailInvoiceRequest`
    `INVOICE_CONTENT_TYPE` ister (`XML`, `HTML`, `PDF`, `ALL`).
  - **EDM `INVOICE/HEADER` şemada zorunlu alan taşıyor** (`INTERNETSALES`, `EARCHIVE`, `EARCHIVE_REPORT_SENDDATE`,
    `CANCEL_EARCHIVE_REPORT_SENDDATE`, `OTHER_ENTEGRATION`); iki rapor tarihi sunucunun dolduracağı alanlar ve
    `nillable` değil. AkınSoft `HEADER`'ı `INTERNETSALES` ve `EARCHIVE` ile gönderiyor, iki tarihi siliyor ve
    sahada çalışıyor: WCF'in seri çözücüsü `minOccurs`'u zorlamıyor. Bu tasarım da öyle yapar (e-Arşiv bayrağı
    için `HEADER` gerekir); şemaya karşı zarf testi bu beş alanı bilinen sapma olarak listeler (Bölüm 13.1).
  - **İzibiz** (JAX-WS): `SOAPAction` boş; document/literal. Servisler: `AuthenticationWS`, `EFaturaOIB`
    (dokümanın adıyla `EInvoiceWS`; AkınSoft ve WSDL `EFaturaOIB` kullanıyor), `EIArchiveWS/EFaturaArchive`.
    Ad alanları: Auth ve e-Fatura `http://schemas.i2i.com/ei/wsdl`, e-Arşiv `.../ei/wsdl/archive`, başlık ve hata
    tipleri `.../ei/entity`; tüm şemalar `unqualified`. `REQUEST_HEADER` ve içinde `SESSION_ID` her istekte zorunlu
    (girişte boş). Başlıkta isteğe bağlı `API_KEY` var (anlamı belgelenmemiş). `SendInvoiceRequest/RECEIVER`
    bugünkü WSDL'de isteğe bağlı (AkınSoft'un 2020 birimi zorunlu diyordu).
  - AkınSoft istek metnini gönderimden önce `StringReplace` ile yamalıyor (`xsi:type`, `xsi:nil`, yanlış ad alanlı
    dizi elemanları). Sebebi Delphi'nin WSDL içe aktarıcısının çıktısı; zarfı elle kuran bu tasarımda o yamalar
    gerekmez (ADR-5.1'in gerekçesi).
- **Base64:** mORMot2'nin `BinToBase64`/`Base64ToBin`'i. `TNetEncoding.Base64` kullanılmaz: 76 karakterde bir
  satır sonu ekler.
- **ZIP:** `System.Zip.TZipFile`, bellekte. İzibiz e-Arşiv içeriği ve görüntü yanıtları için (Bölüm 12).
- **Maskeleme (ADR-5.4):** `OnTrace`'e giden istek ve yanıtta şifre, `ApiKey` ve oturum kimliği değerleri, eleman adına
  bakılmadan, değer olarak `***` ile değiştirilir; değer bilinen tek yer provider'dır. Kütüphane diske yazmaz.
- **Saat:** EDM `ACTION_DATE`'i güncel değilse isteği reddeder (10005). Bu kod `Settings`'e eşlenir ve ileti
  bilgisayar saatini söyler (Faz 0 bulgusu).

## 10. Durum ve hata eşleme taslağı

Faz 5-6'da test ortamında ölçülür; tablo provider biriminde tek yerdedir.

**EDM `STATUS` (AŞAMA-SONUÇ):**

| Ham | `State` |
|---|---|
| `PACKAGE-PROCESSING`, `SEND-PROCESSING`, `SEND-WAIT_GIB_RESPONSE`, `SEND-WAIT_SYSTEM_RESPONSE` | `esProcessing` |
| `SEND-SUCCEED` | `esDelivered` |
| `SEND-WAIT_APPLICATION_RESPONSE` | `esWaitingAnswer` |
| `ACCEPTED-SUCCEED` / `REJECTED-SUCCEED` | `esAccepted` / `esRefused` |
| `PACKAGE-FAIL`, `SEND-FAILED` | `esFailed` |
| `CANCELLED-SUCCEED` | `esCancelled` |
| `UNKNOWN-UNKNOWN` ve tanınmayan | `esUnknown` |

**İzibiz e-Fatura (sayısal):**

| Ham | `State` |
|---|---|
| 100-104, 106, 107, 109, 110, 135, 137, 140, 141 | `esProcessing` |
| GİB 1300 "başarıyla tamamlandı" | `esDelivered` |
| 111 | `esWaitingAnswer` |
| 112 / 120 | `esAccepted` / `esRefused` |
| 105, 134, 136, 139, GİB 11xx-12xx | `esFailed` |
| 117 ve tanınmayan | `esUnknown` |

**İzibiz e-Arşiv** (`GetEArchiveInvoiceStatus`, `HEADER/STATUS`): 100, 105, 110, 115 → `esProcessing`;
120, 130, 140 → `esDelivered`; 150 → `esCancelled`; 200 → `NotFound` hatası. (115 ve 140 AkınSoft'un eşleme
tablosunda var, dokümanda yok.) e-posta durumu (`EMAIL_STATUS`) ham alanda taşınmaz; kümede yer almaz.

İzibiz e-Fatura durum yanıtında `STATUS`, `STATUS_DESCRIPTION` ve `STATUS_CODE` zorunlu; AkınSoft kodu
`STATUS_DESCRIPTION`'dan, metni `STATUS`'tan okuyor (alanlar ters görünüyor). Hangisinin sayısal kod olduğu
Faz 6'da kaydedilen yanıttan okunur.

**Hata kodları:**

| `TEBelgeErr` | EDM | İzibiz |
|---|---|---|
| `SessionLost` (iç) | 10011; 11006, 11075 (etiket değişti, yeniden giriş) | 10004 (girişte değil) |
| `Settings` | 10003-10009 başlık; 10005 saat; giriş hataları; 11003 askıda | 10002, 10005, 10006, 10012, 10016, 10018; girişte 10004 |
| `Duplicate` | 11048, 11056 | 10009, 10017, 10011 |
| `Rejected` | 11029 şema, 11030 şematron, diğer 110xx iş kuralı; ölçülen: 11059 alıcı etiketi, 11023 gönderen etiketi, 11049 iptal edilemedi (işleniyor) | 10003 şematron, 10013 (`Status` dışında), 10014, 10007 |
| `NotFound` (yalnız `Status`) | 11017 (Bölüm 12, soru 6) | 10013 "kritere uygun fatura bulunamadı" (`GetInvoiceStatusAll` sayfası); e-Arşiv 200 |
| `NotSent` | HTTP 5xx Fault'suz (yalnız okuma işlemlerinde; aşağıya bakın) | -1, 10001, 10010 |

**Faz 5'te uygulanan ek kurallar** (ADR-8.2'nin doğrudan sonucu; tabloyu daraltır, karar değiştirmez):

- Fault'suz ya da okunamayan yanıt ve kodu tabloda olmayan Fault: `Send`/`Cancel`'da `Uncertain`, okumada ve
  girişte `NotSent`. "HTTP 5xx Fault'suz → `NotSent`" yalnız okumada doğrudur: uygulama sunucusu işi yapıp
  sonra çökebilir, o durumda `NotSent` yeniden gönderime, yani mükerrere götürür.
- HTTP 401, 403, 404 (Fault'suz): `Settings` (yanlış adres ya da kimlik; hiçbir şey işlenmedi).
- Girişte her hata `Settings`'tir, taşıma hatası dışında: o `NotSent`'tir, `Send` için de (belge hiç gitmedi).
- EDM `REQUEST_RETURN/RETURN_CODE` sıfır değilse Fault gibi sınıflanır; tanınmayan kod `Rejected`
  (yanıt gelmiştir, istek reddedilmiştir).
- `Render`'da belge dönmezse `NotFound` (EDM 11017 `Status` ve `Render`'da `NotFound`, diğer işlemlerde
  `Rejected`).
- EDM `STATUS` metni `SEND - SUCCEED` gibi boşluklu da gelebilir (AkınSoft); eşleme boşlukları atar.
- `GetInvoiceStatus` yanıtında `INVOICE_STATUS` yoksa sonuç `esUnknown`'dır, `NotFound` değil: `NotFound`
  hosta "yeniden gönder" der (ADR-8.3), kanıtsız söylenmez.

## 11. Yazma seçenekleri ve Faz 3'ten devredilen iki soru

ADR-3.1: provider yazma seçeneklerini kendi belirler, nesnede yalnız atanan numarayı yazar. Faz 1 modeli bugün
seçenek almıyor; `rad.ebelge.invoice`'a eklenir:

```pascal
TUblWriteOptions = record
  ID: string;            // dolu ise modelin ID'si yerine yazılır (numara yer tutucusu)
  SignatureVkn: string;  // dolu ise ve modelde cac:Signature yoksa imzalayanın yer tutucu bloğu yazılır
end;

function ToXml: UTF8String; overload;                                   // mevcut: seçeneksiz
function ToXml(const AOptions: TUblWriteOptions): UTF8String; overload;
```

**Kanıt: iki entegratörle sahada çalışan AkınSoft kodu** (doküman ikisini de anlatmıyor, Bölüm 12 soru 7):

| | EDM | İzibiz |
|---|---|---|
| `ext:ExtensionContent` | boş eleman | boş eleman (`AsUBL.pas:3334-3339`) |
| `cac:Signature` | yazılmaz | yazılır; `cbc:ID` ve kimlik **İzibiz'in VKN'si** `4840847211` (`AsEFatura_WolvoxU.pas:650`), adres elemanları boş, `cbc:URI` `#Signature` (`AsEGenelU.pas:1245-1280`) |
| `cbc:ID` (numara) | sabit `ABC2009123456789`, seri `HEADER/INVOICESERIAL_REQUESTED`'ta (`AsUBL.pas:2598-2600`; EDM dokümanı da bu değeri veriyor) | ERP numarası, ayrıca `SERI_PREFIX` |

- **`cac:Signature` imzalayanı adlandırır, satıcıyı değil.** İmzayı entegratör kendi mali mührüyle attığı için
  (karar belgesi Bölüm 4) blokta entegratörün VKN'si durur; QNB yolunda AkınSoft satıcının VKN'sini yazıyor,
  çünkü orada imza satıcının. Bu yüzden seçenek satıcıdan kurulan bir blok değil, provider'ın verdiği VKN'dir.
  XSD bloğu zorunlu tutuyor (`minOccurs` 1), şematron en çok bir tane ve `schemeID="VKN_TCKN"` istiyor
  (`UBL-TR_Common_Schematron.xml:234, 243`).
- **Yazılan blok:** `cbc:ID schemeID="VKN_TCKN"` = `SignatureVkn`; `cac:SignatoryParty` içinde aynı VKN ile
  `cac:PartyIdentification` ve `cac:Country`'si olan boş bir `cac:PostalAddress` (XSD'nin zorunlu kapları);
  `cbc:URI` `#Signature`. İzibiz provider'ı `SignatureVkn`'i adlandırılmış bir sabitten verir, EDM boş bırakır.
  Sabitin İzibiz'in kendi VKN'si olduğu dokümanda doğrulanmadı; Faz 6'da test ortamı gösterir.
- Host modele kendi imza bloğunu koymuşsa o yazılır. **Nesne değişmez:** provider bloğu nesneye ekleseydi,
  yerel denetimden dönüp düzeltilen belge ikinci `Send`'de iki imza taşırdı.
- **`ext:ExtensionContent`:** bugünkü boş eleman korunur; iki entegratör de bunu kabul ediyor (AkınSoft).
  Faz 3'ün açık kalanı 3 kapanır; seçenek gerekmez.
- `Validate` değişmez: `Signature`'ı zorunlu tutmaz (Faz 1 Bölüm 10), çünkü provider ekler.

**Numara (`ID`) kuralı (ADR-3.4, ADR-8):**

- `ADoc.ID` **doluysa** olduğu gibi gönderilir, seri öneki kullanılmaz. Bu, `esFailed` sonrası yeniden
  gönderimin yoludur: EDM "aynı fatura no ile tekrar gönderilmelidir" diyor, İzibiz aynı numara ve aynı ETTN ile
  yeniden göndermeye izin veriyor (Bölüm 12 soru 5). Host kaydettiği numarayı `ADoc.ID`'ye yazar.
- `ADoc.ID` **boşsa** numarayı entegratör atar. EDM: yer tutucu `ABC2009123456789`, seri öneki
  `INVOICESERIAL_REQUESTED`'ta. İzibiz: seri öneki `SERI_PREFIX`'te (e-Arşiv'de `EARSIV_PROPERTIES/SERI`); UBL'deki
  `cbc:ID` için yer tutucu Faz 6'da ölçülür. Boş `cbc:ID` GİB şematronunun numara desenine takılıyor (Faz 3
  Bölüm 6) ve İzibiz yüklemede şematron çalıştırıyor; taslak yer tutucu `<önek><yıl>000000001`.
- `TUblSchema.Validate` (`rad.ebelge.xsd`) imzasız belgeyi `cac:Signature` yüzünden reddeder; XSD denetimi
  isteyen host belgeyi provider'ın kuracağı seçenekle yazdırır. Bunun için `TRadEBelge` bir yardımcı vermez
  (Bölüm 14, alt karar 8).

## 12. Entegratör soruları (karar belgesi Bölüm 9, soru 5-11)

Yöntem: EDM ve İzibiz'in herkese açık doküman sayfaları okundu; AkınSoft'un iki entegratörün gerçek WSDL'inden
üretilmiş Delphi birimleri ve onları çağıran kod okundu (EDM birimi 27.04.2026'da AkınSoft'a özel adresten,
İzibiz birimleri 2020'de test adresinden üretilmiş). Onaydan sonra (alt karar 1) dört test adresinden güncel
WSDL'ler indirildi ve sözleşme onlarla karşılaştırıldı; başka hiçbir istek gönderilmedi. Ayrıntılı raporlar
oturumun notlar klasöründe (`faz4-entegrator-dokuman.md`, `faz4-wsdl-akinsoft.md`); repo içeriği değildir.

| # | Soru | Durum | Yanıt |
|---|---|---|---|
| 5 | Aynı ETTN ikinci kez gönderilince ne dönüyor; mükerrer kodlarının anlamı | **EDM ölçüldü (Faz 5): 11048, iki türde de; İzibiz ölçüldü (Faz 6): Fault 2005 metniyle, e-Fatura (13.4).** Faz 4'teki durum: **Kısmen.** Kodların anlamı yanıtlandı; davranış Faz 5-6'da test ortamında | EDM 11048 "daha önce gönderdiğiniz faturayı tekrar göndermeye çalıştınız" (gönderim), 11056 aynısı yüklemede. İzibiz 10009 ve 10017 aynı metin: "gönderilen belge daha önce gönderilmiş bir belge ile eşleşmektedir. ID: ve UUID:", 10011 "tekrarlanan işlem: kayıt sistemde mevcuttur". İzibiz: GİB'de hata almış fatura aynı numara ve aynı ETTN ile yeniden gönderilebilir, 1300 almış belge gönderilemez. EDM: `SEND-FAILED` "aynı fatura no ile tekrar gönderilmelidir"; aynı ETTN'nin kabul edildiği yazmıyor. Hepsi `Duplicate`'e eşlenir (Bölüm 10). |
| 6 | Durum sorgusu bilinmeyen ETTN için ne dönüyor | **EDM ölçüldü (Faz 5): 11017 Fault'u, iki türde de; ayırt edilebiliyor, ADR-8.3 tutuyor. İzibiz ölçüldü (Faz 6): e-Fatura Fault 2005 "Fatura Bulunamadı", e-Arşiv `STATUS` 200; ADR-8.3 tutuyor (13.4).** | Doküman bağlamıyor. Adaylar: EDM 11017 "fatura bulunamadı"; İzibiz e-Fatura 10013 "kritere uygun fatura bulunamadı" (yalnız `GetInvoiceStatusAll` sayfasında); İzibiz e-Arşiv durum 200 "fatura ID bulunamadı". ADR-8.3 buna dayanır: belirsiz gönderimden sonra `NotFound` "yeniden gönder", başka her sonuç "gönderme" demektir. Ayırt edilemezse ADR-8.3 yeniden açılır (karar belgesi Bölüm 8 riski). |
| 7 | EDM'nin test adresi, oturum süresi, toplu gönderim sınırı | **Yanıtlandı (tasarım için yeterli)** | Test: `https://test.edmbilisim.com.tr/EFaturaEDM21ea/EFaturaEDM.svc`. Canlı adres dokümanda yok; AkınSoft bayiye özel adres kullanıyor → canlıda `Url` ayarı gerekebilir (Bölüm 14, alt karar 4). Oturum süresi ve toplu sınır belgelenmemiş; ikisi de tasarımı etkilemiyor: oturum düşünce bir kez yeniden girilir (ADR-8.2), toplu gönderim kapsam dışı. `ACTION_DATE` örneği `2018-11-01T10:56:36.6274908+03:00`, tolerans yazmıyor. **Yeni bulgu:** EDM `LoginRequest`'te isteğe bağlı `SECRET_KEY` var; AkınSoft bir yazılımcı anahtarı gönderiyor (Bölüm 14, alt karar 4). |
| 8 | İzibiz tek VKN sorgusunda sıklık sınırı | **Yanıtlandı: belgelenmemiş** | `CheckUser` için sınır yazmıyor; liste çekimi için sayfalar çelişkili ("2 saatte bir" / "günlük"). `CheckUserResponse/USER` WSDL'de çoklu: her etiket bir kayıt. Kütüphane sonucu önbelleğe almaz; aynı alıcıyı gün içinde tekrar soran host sonucu kendisi tutar. Sınır sahada görülürse Faz 6'da yeniden değerlendirilir. |
| 9 | İzibiz'de numara ile seri öneki birlikte verilince hangisi geçerli | **Ölçüldü (Faz 6, 13.4): önek yoksa `cbc:ID` numara olarak alınıyor; tanımlı önekle (`AKN`, `AK2`) İzibiz sıralı numara atayıp yanıtta dönüyor** | Dokümanda yok. AkınSoft ERP numarası + `SERI_PREFIX` gönderip yanıttaki `INVOICE_ID`'yi kaydediyor; sunucunun ön eki esas aldığına işaret, kanıt değil. Bu tasarım ikisini birlikte göndermez (Bölüm 11, numara kuralı); açık kalan, numara atanacakken `cbc:ID`'nin yer tutucusu. `SendInvoice` numarayı örnekte eşzamanlı döner, ama 140/141 durumları da var: `Send` boş numara dönebilir, `Status` sonradan verir (Bölüm 4). |
| 10 | Giden ticari faturanın kabul/ret sonucunu EDM'nin durum sorgusu veriyor mu | **Yanıtlandı: evet** | `SEND-WAIT_APPLICATION_RESPONSE`, `ACCEPTED-SUCCEED`, `REJECTED-SUCCEED`; yanıt kodu `INVOICE_STATUS/RESPONSE_CODE` ve `RESPONSE_DESCRIPTION`'da (WSDL birimi aynı alanları gösteriyor). |
| 11 | SOAP alan adları gerçek WSDL ile uyuşuyor mu | **Yanıtlandı (sözleşme düzeyinde).** Kullanıcı izniyle (alt karar 1) dört test adresinden yalnız `GET ?wsdl` ve İzibiz'in `?xsd=N` ekleri indirildi (2026-11-23; hesap ve kimlik gönderilmedi); `src/test/data/ebelge/wsdl/`, git dışında | Bu spec'in kullandığı her işlemin adı, `SOAPAction`'ı, istek ve yanıt elemanları, sıraları, zorunlulukları, ad alanları ve Fault tipleri WSDL'den okundu (Bölüm 9.2). AkınSoft birimleriyle iki fark: EDM çocukları gerçekten niteliksiz (çelişki çözüldü: yamalanan metin Delphi'nin hatasıydı); İzibiz `RECEIVER` artık isteğe bağlı ve e-Arşiv başlığında 2020'deki `SIGN_STATUS` yok. Zarfın bayt düzeyinde WSDL şemasına karşı doğrulanması zarfı yazan kodla birlikte Faz 5'te (Bölüm 13.1, 2): bugün zarf kodu yok. |

**Faz 3'ten devredilen iki soru:** Bölüm 11'de yanıtlandı. `ext:ExtensionContent` boş kalır; `cac:Signature`'ı
provider yazma seçeneğiyle ekler, imzalayan entegratörün VKN'siyle (İzibiz), EDM'de eklenmez.

**Yanıtlanmamış diğer doküman boşlukları** (Faz 5-6'da test ortamı ya da entegratörün onayıyla):

- EDM e-Arşiv'de alıcı e-postasının nereden verildiği: **yanıtlandı (kullanıcı, 2026-11-25): EDM'de bu özellik
  yok.** Başlıkta alan yok, `EmailInvoice` "uyumluluk sebebiyle" notlu. EDM provider'ı `Email` seçeneği dolu
  `Send`'e kalıcı olarak `Unsupported` döner; seçeneği sessizce atmaz. E-postayı host gönderir.
- EDM `GetInvoice` HTML döndürüyor mu: enum HTML içeriyor, açıklama "XML veya PDF" diyor. Dönmüyorsa EDM
  `Render(efHtml)` `Unsupported`'dır.
- İzibiz e-Arşiv ZIP'inin iç dosya adı (AkınSoft `EStateUbl.xml` kullanıyor; taslak `<ETTN>.xml`).
  `EARSIV_TYPE` zorunlu, değeri `NORMAL` (internet satışı kapsam dışı). `ReadFromArchive` yanıtı WSDL'de
  `INVOICE` (base64, çoklu); içeriğin ZIP olup olmadığı test ortamında görülür. `GetEArchiveInvoiceStatus`
  yanıtı ayrıca `ACTION` (`SENDABLE`, `CANCELLABLE`...) taşıyor; ilk sürümde kullanılmaz.
- İzibiz `EARSIV_PROPERTIES/VALIDATION_FLAG`'in anlamı (adı "yalnız doğrula" olabileceğini düşündürüyor; doğrulanmadı).
- İzibiz başlığındaki `API_KEY`'in hesabınızda gerekip gerekmediği; ayardaki `ApiKey` iki entegratörde de taşınır.

**İzibiz REST'in iki ucu (karar belgesi Bölüm 7'deki ek):**

| Uç | Bilinen | Bilinmeyen |
|---|---|---|
| Şema-Şematron Kontrolü | `POST {baseUrl}/{sürüm}/earchives/validate`, gövde `content` (base64 UBL) ve `compressed`; yalnız e-Arşiv kategorisinde | taban adres, yanıtın hata listesi biçimi, ücret, sınır |
| Sistemde Olmayan Belge Önizleme | `POST {baseUrl}/v2/einvoices/outbox/preview/ubl/{html,pdf,ubl}`, aynısı `earchives` altında; gövde `content`, `compressed`, `xsltName`; Bearer token | taban adres, yanıt biçimi, belgenin saklanıp saklanmadığı, ücret |

Değerlendirme: ikisi de SOAP'ta yok; ikinci bir kimlik doğrulaması (`/auth/token`, süresi belgesiz) ve
dokümanda görünmeyen bir taban adres istiyor; yalnız İzibiz'de var. Şema kontrolünün kazancı küçük: `Send`
zaten yüklemede şema ve şematron çalıştırıyor ve hatalı belgeyi hiç yüklemiyor, yani reddin kendisi bir doğrulama.
Önizleme gerçek bir boşluğu kapatıyor (ADR-4: "belge entegratöre ulaşmadan önizleme yapılamaz"), ama yalnız İzibiz
müşterisine. Önerim: ilk sürüme girmez; Faz 7'nin yerel XSLT işiyle birlikte, `Supports`'a eklenecek isteğe
bağlı bir `eoPreview` işlemi olarak ele alınır (Bölüm 14, alt karar 7).

## 13. Test planı (Faz 5-6)

### 13.1 Yerel, ağsız

1. **Taşıma ölçümü:** `TEBelgeHttp`'nin gönderdiği başlık ve baytlar yerel bir dinleyiciye karşı (Bölüm 9.1).
2. **Zarf ↔ WSDL:** her işlemin istek gövdesi, WSDL'in tip bölümünden çıkarılan şemaya karşı MSXML6 ile
   doğrulanır (ADR-5: "yanlış eleman adını derleyici yakalamaz"). WSDL dosyaları `src/test/data/ebelge/wsdl/`
   altında, git dışında (Bölüm 12, soru 11). Bilinen sapma listesi testin içinde ve gerekçeli: EDM `HEADER`'ın
   iki rapor tarihi ve `OTHER_ENTEGRATION` (Bölüm 9.2). Liste dışı her şema hatası testi düşürür.
3. **Yanıt çevirisi:** test ortamında `OnTrace` ile kaydedilen yanıtlar `src/test/data/ebelge/responses/`
   altında saklanır; sahte `IEBelgeHttp` bunları geri oynatır. Durum eşlemesi, Fault sınıflaması, oturum
   düşmesinde tek tekrar, maskeleme ve ZIP açma bu yolla ağsız sınanır.
4. **Bileşen:** önbellek anahtarı, ayar değişince yeni provider, `OnGetSettings` atanmamış/`AFound=False`,
   `Close`'un yıkıcıda istisna çıkarmaması; sahte taşıma ile.
5. Win32 ve Win64, `-$Q+ -$R+` (kit kuralı).

### 13.2 Test ortamı (kullanıcı izni ve test hesabıyla)

- Beş işlem: `CheckUser`, e-Fatura ve e-Arşiv `Send`, `Status`, e-Arşiv `Cancel`, PDF ve HTML `Render`.
- Soru 5 ve 6'nın ölçümleri (aynı ETTN ikinci gönderim; bilinmeyen ETTN durum sorgusu).
- Elle kurulan faturanın entegratör şema/şematron denetiminden geçmesi (karar belgesi ADR-6.4 çapraz kontrol).

### 13.3 Faz 5 durumu (2026-11-23)

**Ağsız kısım bitti. Test ortamında beş işlemin beşi de çalıştı** (e-Arşiv iptali 2026-11-25'te, fatura
`SEND - SUCCEED`'e geçtikten sonra ölçüldü; Bölüm 13.4 sonundaki EDM notu).

| Madde | Durum | Kanıt |
|---|---|---|
| `TResult<T>.ErrorCode` | bitti | `rad.ebelge.edm.Tests`: tek argümanlı `Failure`, `Success`, `SetFailure` kodu temizler (aynı değişkene atamada da) |
| RESTRequest4D (yedi birim) ve RadKon | bitti | `src/vendor/restrequest4d/` (`6f42c43`, MIT); RadKon ve RadKonD Win32 + Win64 derlendi |
| 13.1-1 taşıma ölçümü | bitti | `ebelge_http_probe.py`: 13 madde Win32 ve Win64'te geçti (Bölüm 9.1) |
| 13.1-2 zarf ↔ WSDL | bitti | sekiz istek (giriş, beş işlemin yedi çağrısı, çıkış) EDM WSDL şemasına MSXML6 ile karşı; bilinen sapma listesi dışında hata yok |
| 13.1-3 yanıt çevirisi | bitti, **WSDL'den yazılmış yanıtlarla** | durum eşlemesi, Fault sınıflaması, tek yeniden giriş, maskeleme, `Render` çözme; test ortamından kaydedilen yanıtlar geldiğinde `responses/` altına alınır |
| 13.1-4 bileşen | bitti | önbellek, ayar değişince yeni provider ve eskisinin `Close`'u, ayar yok / provider yok, canlıda `Url` yok, yıkıcıda başarısız çıkış |
| 13.2 test ortamı | **beş işlem bitti** (iptal 2026-11-25) | aşağıda |

Test sayısı: 88 (Faz 2-3'ün 60'ı + Faz 5'in 28'i), Win32 ve Win64 `-$Q+ -$R+`, sızıntısız.

**EDM test ortamı (2026-11-23, kullanıcı izniyle, `run_edm_live.bat`; hesap `src/Bilgiler/test.json`, git dışı;
istek ve yanıtlar maskeli olarak `src/test/data/ebelge/responses/edm/`, git dışı):**

| İşlem | Sonuç |
|---|---|
| `CheckUser` | çalıştı; hesabın VKN'si 23 etiketle döndü. Etiket türü `UNIT` alanında (`PK`/`GB`); `DOCUMENTTYPE` boş geldi |
| e-Fatura `Send` | çalıştı; numara yanıtta atandı (`SNF2026000000082`), durum `PACKAGE - PROCESSING`. `ReceiverAlias` boşken 11059 ("alıcının GİB posta kutusu etiketi () hatalı"); `SenderAlias` oturumun firmasının etiketi değilken 11023. Boş `SenderAlias` ile EDM oturumun GB etiketini kullanıyor |
| e-Arşiv `Send` | çalıştı (`SNE2026000000092`); alıcı etiketi gönderilmiyor |
| `Status` | çalıştı; `STATUS` boşluklu geliyor (`PACKAGE - PROCESSING`). Test ortamında faturalar 10 dakika sonra da bu durumda kaldı |
| `Render` | PDF, HTML, XML (imzalı aslı) çalıştı, iki türde de; içerik sıkıştırılmadan base64 geliyor |
| e-Arşiv `Cancel` | 11049 "faturalar iptal edilemedi". EDM dokümanı: e-Arşiv iptali yalnız taslak (`LOAD-SUCCEED`), başarısız ve `SEND-SUCCEED` durumunda. **Ölçüldü (2026-11-25):** bir gün önce gönderilen fatura (`SNE2026000000092`) `SEND - SUCCEED` olmuştu; iptal başarılı, sonraki durum `CANCELLED - SUCCEED` → `esCancelled`. Aynı gün gönderilen fatura `PACKAGE - PROCESSING`'de kaldı ve yine 11049 aldı: iptal için faturanın işlenmesini beklemek gerekir |
| Soru 5 | aynı ETTN ikinci gönderim → 11048 (`Duplicate`), e-Fatura ve e-Arşiv |
| Soru 6 | bilinmeyen ETTN → 11017 (`NotFound`), e-Fatura ve e-Arşiv; reddedilen gönderimden sonra da 11017 (EDM reddedileni saklamıyor). **ADR-8.3 ölçümle tutuyor** |

**Faz 5'te ölçümle bulunan:** `class var` aynı görünürlük bölümünde ardından gelen alanları da sınıf değişkeni
yapıyor; ilk taslakta her provider tek `FLock`'u paylaşıyordu ve iki provider'lı her testte `EInvalidPointer`
verdi. Kural `.agents/rules/delphi-conventions.md`'ye işlendi. Ayrıca `Default(TResult<IEBelgeProvider>)`
Delphi 37.0'da derleyici iç hatası veriyor (F2084 C32560); kütüphane bunu kullanmıyor.

**Ölçümle değişen kod:** etiket türü `UNIT`'ten okunur; EDM e-Fatura'da boş `ReceiverAlias` istek gitmeden
`Rejected` olur (yeni taban kancası `SendProblem`; `Email` kuralı da oraya taşındı, giriş yapılmaz); e-Arşiv'de
alıcı etiketi gönderilmez; ayardaki adresin `?...` kısmı atılır (kullanıcının test ayarında WSDL adresi
`...svc?singleWsdl` vardı). Elle kurulan fatura EDM'nin şema/şematron denetiminden geçti (ADR-6.4 çapraz
kontrolü). `SENDER vkn` doldurmanın zararı görülmedi.

**Kapandı (2026-11-25):** e-Arşiv iptali `RunEBelgeLive.exe edm later <ETTN>` ile ölçüldü: `SEND - SUCCEED`
durumundaki fatura iptal edildi, durum `CANCELLED - SUCCEED`. Aynı gün gönderilen fatura `PACKAGE - PROCESSING`'de
kalıp 11049 alıyor; iptal faturanın işlenmesini bekler.

### 13.4 Faz 6 durumu: İzibiz (2026-11-23)

**Ağsız kısım bitti. Test ortamında e-Fatura'nın `CheckUser`, `Send`, `Status`, `Render` (PDF/HTML/XML) işlemleri
çalıştı; soru 5, 6 ve 9 ölçüldü. Test ortamı faturayı imzalayamadı (`SIGN - FAILED`) ve e-Arşiv gönderimi İzibiz'in
kendi şematronundan geçmedi (10003); bu yüzden e-Arşiv `Status`/`Render`/`Cancel` ölçülemedi.**

| Madde | Durum | Kanıt |
|---|---|---|
| `rad.ebelge.izibiz` | bitti | `TEBelgeIzibiz`, `'izibiz'`; giriş birimi bağlar; RadKon ve RadKonD Win32 + Win64 derlendi |
| Çekirdek ekleri | bitti | `SoapCall(AUrl, ...)` aşırı yüklemesi (üç servis), `TransportCode` korumalı |
| 13.1-2 zarf ↔ şema | bitti | on istek (giriş, sekiz işlem çağrısı, çıkış) servisin kendi XSD'lerine karşı MSXML6 ile temiz; doğrulayıcının bozuk gövdeyi yakaladığı negatif kontrol testin içinde. Şemalar WSDL'e gömülü değil, ayrı `?xsd=N`: `ebelge_wsdl_schemas.py izibiz` |
| 13.1-3 yanıt çevirisi | bitti | `ERROR_TYPE` (HTTP 200), `RETURN_CODE`, iç içe e-Arşiv Fault'u, tek yeniden giriş, ZIP iki yönde, durum eşlemesi, maskeleme; kayıtlı test ortamı yanıtları örnek alındı |
| Testler | 105 (Faz 5'in 88'i + 17), Win32 ve Win64 `-$Q+ -$R+`, sızıntısız | |

**İzibiz test ortamı (kullanıcı izniyle, `run_live.bat izibiz`; hesap `src/Bilgiler/test.json`, git dışı; kayıtlar
maskeli olarak `src/test/data/ebelge/responses/izibiz/`, git dışı):**

| İşlem | Sonuç |
|---|---|
| `CheckUser` | çalıştı; 8 etiket, tür `UNIT`'te (`PK`), ayrıca `DELETED` (`N`/`Y`) alanı. Test hesabının VKN'si İzibiz'in kendi VKN'si (4840847211) |
| e-Fatura `Send` | çalıştı (host numarası ile); yanıt `REQUEST_RETURN` + `INVOICE_ID`. Şablon zorunlu: belgede XSLT yoksa `XSLT_NAME` verilmezse 2005 "belge içerisinde şablon bulunamadı"; `CUSTOMER_DEFAULT` kabul edildi |
| `Status` | çalıştı. `STATUS` kısa "AŞAMA - SONUÇ" metni, `STATUS_DESCRIPTION` uzun açıklama, `STATUS_CODE` sayı (AkınSoft'un 2020 kodu ilk ikisini ters okuyordu); sayı aşamadır, sonuç değildir: 106 `SIGN - FAILED` olarak geldi. `GIB_STATUS_CODE` -1: GİB'e henüz sorulmadı |
| `Render` | PDF, HTML, XML çalıştı (e-Fatura); `GetInvoiceWithType` yanıtı ZIP, açılıyor |
| İmza | test ortamı faturayı imzalamadı: `SIGN - FAILED ... Could not sign UblDocument document! vkn:4840847211`; hem fikstürün imza bloğuyla hem sağlayıcının İzibiz bloğuyla. Hata entegratör tarafında; `SignerVkn`'in doğruluğu bu hesapla ayırt edilemiyor (satıcı = İzibiz) |
| e-Arşiv `Send` | `ERROR_TYPE` 10003 "Belge şematron kontrolünden geçemedi", HTTP 200 içinde, ayrıntısız. Aynı belge GİB e-Arşiv şematronundan yerelde bulgusuz geçiyor: kural İzibiz'e özgü. **Ölçülemedi:** e-Arşiv `Status` (başarılı yol), `Render`, `Cancel` |
| Soru 5 | aynı ETTN, başka numara → Fault 2005 "Fatura UUID/ID daha önce gönderilmiş bir faturayla eşleşmektedir" → `Duplicate` |
| Soru 6 | e-Fatura: Fault 2005 "Fatura Bulunamadı! Fatura UUID: ..." → `NotFound`; e-Arşiv: `STATUS` 200 "FATURA ID BULUNAMADI" → `NotFound`. **ADR-8.3 İzibiz'de de tutuyor** |
| Soru 9 | `SERI_PREFIX` yoksa İzibiz `cbc:ID`'deki yer tutucuyu **numara olarak alıyor** (`ABC2026000000001` mükerrere düştü). Tanımsız önek: 2005 "Gönderilen seri ön eki sistemde tanım değildir". Test hesabında tanımlı bir önek bilinmediği için önekli numara atamasının yanıtı ölçülemedi |

**Ölçümle değişen kod:**

- **2005 İzibiz'in genel iş hatası kodudur** (mükerrer, şablon yok, fatura yok ve tanımsız seri, dördü de 2005
  ile geldi); yalnız metniyle ayrılır: mükerrer → `Duplicate`, `Status`/`Render`'da "Fatura bulunamadı" →
  `NotFound`, tanımsız seri → `Settings`, diğerleri `Rejected`. Metne bağlı eşleme kırılgandır; tanınmayan metin
  `Rejected` olur, hiçbir zaman `NotFound` değil (ADR-8.3).
- `ID` boş ve `SeriesPrefix` boşsa istek gitmeden `Rejected` (`SendProblem`): yoksa her fatura aynı yer tutucu
  numarayı alırdı.
- Belgede XSLT (`AdditionalDocumentReference/DocumentType = 'XSLT'`) yoksa `XSLT_NAME = CUSTOMER_DEFAULT`.
- `STATUS`'un sonuç kısmı `FAIL` ise `esFailed`; GİB kodu sıfır ya da eksi ise yanıt kodu boş.
- `CheckUser` `DELETED = Y` ve silinme tarihli etiketleri atar.
- Bölüm 10 tablosundan sapmalar: -1 ve 10001 `Send`/`Cancel`'da `Uncertain`, okumada `NotSent` (Faz 5 ek kuralının
  gerekçesi: sunucu işi yapıp sonra hata dönebilir); 10010 (boyut) `Rejected`; 10013 `Status`/`Render`'da
  `NotFound`. 10008 `Status`/`Render`'da sınıfsız (okumada `NotSent`), diğerlerinde `Rejected`: kabul edilip kuyrukta
  bekleyen bir e-Arşiv faturasının durumu 10008 döndü (ölçüldü, 2026-11-24), `NotFound` yeniden gönderim demek olurdu.
  e-Arşiv durumu 201 (`İPTAL`, iptalden sonra ölçüldü) `esCancelled`. GİB kodu: 1300 `esDelivered`, 1100 ve 1200 dışındaki 11xx-12xx `esFailed`.
- Adres: `Url` İzibiz'de taban adrestir, yalnız şema ve host'u kullanılır (yapıştırılan WSDL adresi de çalışır);
  canlıda `Url` boşsa AkınSoft'un üç canlı adresi. e-Arşiv başlığında `API_KEY` elemanı yok (şema), yazılmaz.
- e-Fatura'da `Email` kullanılmaz (`TEBelgeSendOptions` gereği e-Arşiv seçeneği).

**Hâlâ açık (İzibiz'e sorulacak):** (1) test hesabında imzanın neden başarısız olduğu; (2) e-Arşiv'deki 10003'ün
hangi kurala takıldığı (yanıtta ayrıntı yok); (3) test hesabının tanımlı seri öneki. Bunlar gelince
`run_live.bat izibiz` (test.json'a `series` eklenerek) e-Arşiv `Status`/`Render`/`Cancel` ve önekli numara
atamasını ölçer.

### 13.5 Gelen e-Fatura (Faz 7'nin ilk işi, 2026-11-24)

Karar belgesi ADR-4.4 ve Bölüm 2: gelen kutusu (listele, indir, alındı işaretle) Faz 7'nin ilk işi. Kullanıcı
kararları (2026-11-24): (1) `Inbox` + ayrı `MarkRead`: host faturayı kendi kaydına yazdıktan sonra işaretler, arada
çökme fatura kaybettirmez; (2) içe aktarma mevcut `TUblInvoice.LoadFromXml` ile, yeni API yok; (3) test ortamında
işaret konup geri alınabilir. Kabul/ret (uygulama yanıtı) sonraki iş.

```pascal
TEBelgeOperation = (..., eoInbox);   // sona eklendi
TEBelgeInboxQuery = record StartDate, EndDate: TDate; IncludeRead: Boolean; Limit: Integer; end;
TEBelgeIncoming = record Uuid, No, SenderVkn, SenderTitle, ProfileID: string; IssueDate: TDate; Xml: TBytes; end;
function Inbox(const AVkn: string; const AQuery: TEBelgeInboxQuery): TResult<TArray<TEBelgeIncoming>>;
function MarkRead(const AVkn: string; const AUuids: TArray<string>; ARead: Boolean = True): TResult<Boolean>;
```

- İki entegratörde aynı sözleşme: `GetInvoiceRequest` (`INVOICE_SEARCH_KEY`: `LIMIT`, `START_DATE`, `END_DATE`,
  `READ_INCLUDED`, `DIRECTION=IN`; `HEADER_ONLY=N`; EDM ayrıca zorunlu `INVOICE_CONTENT_TYPE=XML`) ve
  `MarkInvoiceRequest` (`MARK value="READ|UNREAD"`, `INVOICE/@UUID`). Yanıttaki `INVOICE` ortak biçimde okunur
  (`TEBelgeProvider.ReadIncoming`); içerik ZIP ise açılır (`Zip`/`Unzip` çekirdeğe taşındı).
- Yalnız e-Fatura (`Supports(ekEArsiv, eoInbox) = False`): e-Arşiv gelen kutusuyla iletilmez.
- `MarkRead` tekrarlanabilir bir işlemdir; taşıma hatası `NotSent` (yeniden işaretlemek güvenli). Boş liste istek
  göndermez.
- **Ağsız:** İzibiz ve EDM zarfları kendi şemalarına karşı temiz; ZIP'li ve düz içerik; `LoadFromXml` ile içe
  aktarma uyarısız; `ERROR_TYPE`. Testler 108, Win32 ve Win64.

**İzibiz test ortamı (kullanıcı izniyle, `RunEBelgeLive.exe izibiz inbox`):** 20 gelen fatura alındı (son 60 gün,
okunmuşlar dahil; ortak test hesabına başkalarının kestiği faturalar, üç farklı gönderici), **20'si de
`TUblInvoice`'a aktarıldı, `Validate` hatası 0**. `MarkRead`: READ sonrası okunmamışlar sorgusunda yok, UNREAD sonrası
var; fatura eski hâline (okunmuş) döndürüldü. İçerik bu serviste düz geldi.

**Ölçümle bulunan ve kapatılan model açığı (2026-11-24, kullanıcı onayıyla):** okuyucu gerçek gelen faturalardaki beş
geçerli UBL-TR elemanını tanımıyor ve içe aktarmada kaybediyordu. Beşi de modele, okuyucuya ve yazıcıya eklendi (XSD
sırasıyla, `rad.ebelge.ubl` / `rad.ebelge.invoice`):

| Eleman | Model |
|---|---|
| `cac:Contact/cbc:Note` | `TUblContact.Note` |
| `cac:PaymentMeans/cbc:PaymentDueDate` | `TUblPaymentMeans.PaymentDueDate` (vade) |
| `cac:AllowanceCharge/cbc:SequenceNumeric` | `TUblAllowanceCharge.SequenceNumeric` |
| `cac:TaxExchangeRate` | `TUblInvoice.TaxExchangeRate` (döviz faturasında vergi kuru) |
| `cac:InvoiceLine/cac:OrderLineReference/cbc:LineID` | `TUblInvoiceLine.OrderLineReference` (satır başına liste) |

İlk koşu her faturanın yalnız ilk uyarısını yazdığı için son ikisi önce gözden kaçtı; `RunEBelgeLive.exe izibiz reread`
(ağsız: indirilen faturaları yeniden okur) bütün uyarıları gösterir. **Sonuç: 20 gerçek gelen faturanın 20'si
uyarısız okunuyor.** Kurgu faturası yeni alanlarla XSD ve GİB şematronundan geçiyor; Python model karşılaştırması
farksız; `TaxExchangeRate` için ayrı gidiş-dönüş testi. Testler 109.

**İkinci tur (son 30 gün, 20 fatura daha; toplam 40):** yedi eleman daha kayboluyordu ve eklendi: başlıkta
`TaxCurrencyCode`, `PricingCurrencyCode`, `PaymentCurrencyCode`, `PaymentAlternativeCurrencyCode`;
`cac:Country/cbc:IdentificationCode` (`TUblAddress.CountryCode`); `LegalMonetaryTotal/cbc:PayableRoundingAmount`
(`CalculateTotals` ve `Validate` ödenecek tutara ekler); tek `cac:BillingReference` içinde `InvoiceDocumentReference` ile
birlikte gelen `AdditionalDocumentReference` (e-Arşiv faturaya iade). Sonuncusu için `BillingReference` listesi
`TUblBillingReference` tutar (**kırıcı değişiklik**, kullanıcı onayı). **40 gerçek faturanın 40'ı uyarısız.**
Bu turda bulunan test açığı: GİB örneklerinin kâhini (`expected.tsv`) yalnız `prepare_samples.ps1` ile
üretiliyordu; Python tarafı değişince test eski kâhine karşı koşuyordu. `build.bat` artık her koşuda yeniden üretir.
Testler 110.

**Olay:** `reread` modu eklenirken derleme sessizce başarısız oldu ve eski koşucu tanımadığı modu tam koşu sayıp İzibiz
test ortamına yaklaşık 12 istek gönderdi (dünkü koşunun tekrarı; yalnız test ortamı). Koşucu artık bilinmeyen modda
istek göndermeden durur.

**İzibiz hataları, ölçümle (2026-11-24):**

- **Tanımsız seri:** önekle (`OXP`) gönderilince İzibiz açıkça "Seri ön eki sistemde bulunamadı" dedi (10013, HTTP
  200 içinde `ERROR_TYPE`). 10013 + "seri ön eki" artık `Settings` (önce `Rejected`).
- **Kullanıcı seri tanımladıktan sonra (2026-11-24: e-Fatura `AKN`, e-Arşiv `AKA` ve `AK2`):**
  - **Soru 9 ölçüldü (e-Fatura):** `SERI_PREFIX` ile İzibiz sıralı numara atıyor (`AKN2026000000001`, `...0002`, ...) ve
    numarayı `SendInvoice` yanıtının `INVOICE_ID`'sinde dönüyor; atama sürerken durum 141 `WAIT_ID_ASSIGN`.
  - **Bulunan hata:** yer tutucu `<önek><yıl>000000001` serinin ilk gerçek numarasıyla aynıydı; kod yanıttaki eşit
    numarayı "yankı" sayıp attığı için ilk fatura numarasız döndü. Yer tutucu artık sıra numarası 0
    (`<önek><yıl>000000000`); GİB deseni `[0-9]{9}` bunu kabul eder, hiçbir seri 0 atamaz. Regresyon testi var.
  - **Bulunan hata:** yerel kontrol seri önekini yalnız A-Z kabul ediyordu; GİB deseni `[A-Z0-9]{3}` ve kullanıcının
    e-Arşiv serisi `AK2`. Rakam artık geçerli.
  - **e-Arşiv 10003 çözüldü — sebep gönderim şekli:** İzibiz e-Arşiv faturasında
    `AdditionalDocumentReference` içinde `DocumentTypeCode = SendingType`, `DocumentType = KAGIT|ELEKTRONIK` ister
    (dev.izibiz.com.tr "E-Arşiv Dikkat Edilmesi Gereken Hususlar": "DocumentTypeCode ve DocumentType alanları
    zorunludur"; İzibiz'in GitHub istemci örneklerindeki e-Arşiv XML'leri de taşıyor). GİB şematronunda bu kural yok,
    o yüzden yerel denetim geçiyordu. Ölçüm: aynı belge bu referans olmadan 10003, yalnız bu referans eklenince kabul
    (`AK22026000000002`). Sağlayıcı artık referans yoksa istek göndermeden `Rejected` döner; değer (kağıt ya da
    elektronik teslim) satıcının bilgisi olduğu için tahmin edilmez.
  - **e-Arşiv tam yol ölçüldü (`run AKN AK2`, `AK22026000000003`):** `Send` + numara, `Status` (100 `KUYRUĞA
    EKLENDİ`), PDF/HTML/XML `Render`, aynı ETTN ikinci gönderim 10009 `Duplicate`, `Cancel` başarılı, bilinmeyen ETTN
    STATUS 200 `NotFound`. İptalden sonra durum hemen 100 kalabiliyor, sonra 201 `İPTAL` (ayrı ölçüm).
- **Seri kullanıcıya bağlı:** aynı VKN'nin diğer kullanıcıları `OXP`, `LQD`, `LPF`, `IZB`... önekleriyle ardışık
  numara alıyor; bu önekler bizim kullanıcıda "tanımlı değil". Soru 9'un kalanı bu yüzden ölçülemedi.
- **İmza (`SIGN - FAILED`) — belge kaynaklı olmadığı ölçüldü:** İzibiz'in 26 Ekim'de kendisinin imzalayıp teslim
  ettiği bir fatura (`ESD2026000000139`, kendi gömülü XSLT'si ve tam adresli imza bloğuyla) `RunEBelgeLive.exe izibiz
  resend <dosya>` ile yalnız ETTN'si ve numarası değiştirilip gönderildi: o da `SIGN - FAILED ... Could not sign
  UblDocument document! vkn:4840847211` ile düştü. Sebep bu kullanıcının imza yetkisi (karar belgesi açık soru 16) ya
  da test ortamının imza servisi; ikisi de kütüphane dışında, ayırt etmek İzibiz'in sunucu kaydını ister.
- Seri tanımı imzayı değiştirmedi: `AKN` numaralı faturalar da `SIGN - FAILED`. **İzibiz'in kendi GitHub örnek
  e-Faturası** (`izibiz-java-soap-client/xml/draft-invoice.xml`) da aynı hatayla düştü (`AKN2026000000007`). Belge
  kaynaklı olmadığı artık kesin: imza İzibiz'e sorulacak tek açık iş. e-Arşiv imzası sorunsuz (e-Arşiv'i İzibiz
  ayrı imzalıyor).

**EDM test ortamı:** ölçülemedi. 2026-11-24 03:55 ile 06:09 arasında on bir denemenin hepsinde giriş Fault 20005
"...LoginService.svc is unavailable" döndü (servis kendi iç adresine ulaşamıyor); kütüphane bunu `NotSent` olarak
sınıfladı. 07:40'taki on ikinci deneme de aynı (HTTP 500, 101 ms); adres EDM dokümanındaki test adresiyle aynı
(`test.edmbilisim.com.tr/EFaturaEDM21ea/EFaturaEDM.svc`), sorun EDM'nin iç servisindeydi.

**EDM gelen kutusu ölçüldü (2026-11-25, servis döndükten sonra):**

- **Bulunan hata:** `EndDate` verilmeyince `END_DATE` hiç yazılmıyordu; EDM eksik bitişi açık uçlu sayıp 11098
  "START_DATE ve END_DATE arasındaki tarih aralığı 2 ayı geçemez" ile reddetti (İzibiz saymıyor). EDM sağlayıcısı
  artık `StartDate` verilip `EndDate` boşsa bugünü gönderir. Test genişletildi.
- **Sınır:** 59 günlük aralık kabul, 60 gün (26 Eylül – 25 Kasım) 11098 ile ret. Kütüphane aralığı bölmez; 11098
  `Rejected` döner.
- **Sonuç (30 gün):** 20 fatura, 20'si `TUblInvoice`'a uyarısız ve `Validate` hatasız aktarıldı. `MarkRead` READ
  sonrası fatura okunmamışlardan çıktı, UNREAD sonrası geri geldi (paylaşılan test hesabı eski hâline döndü).
- EDM başlığındaki `PROFILEID` iki faturada `0` geldi; UBL'deki `cbc:ProfileID` doğru. `TEBelgeIncoming.ProfileID`
  başlıktan gelir, kesin değer için UBL okunmalı.

**`RequestFault.ERROR_CODE`:** EDM dokümanı alanı "kullanılmıyor" diye yazıyor, ama ölçülen her Fault'ta dolu geldi
(11017, 11048, 11049, 20005). Sınıflandırma bu ölçüme dayanır; kod boş gelirse sınıflandırma boş döner ve temel
sınıf `Send`/`Cancel` için `Uncertain`, okuma için `NotSent` verir.

## 14. Kararlar (kullanıcıya sorulacak)

**On alt kararın hepsi önerildiği gibi onaylandı (kullanıcı, 2026-11-23: "Hepsine evet").** Alt karar 1
uygulandı (WSDL'ler indirildi, Bölüm 12 soru 11). Alt karar 2 ve 4'ün bilgi kısmı açık: test hesapları ve EDM
anahtarı/canlı adresi Faz 5 başlamadan sorulur; tasarımı değiştirmezler.

1. **WSDL'leri şimdi indirmek (soru 11).** Dört test adresinden yalnız `GET ...?wsdl` (EDM `singleWsdl`; İzibiz
   AuthenticationWS, EInvoiceWS, EArchiveWS). Hesap ve kimlik gönderilmez; dosyalar `src/test/data/ebelge/wsdl/`
   altına, git dışında. Zarf eleman adları, ad alanları ve `SOAPAction` bu fazda gerçek WSDL'le karşılaştırılır.
   **Öneri: evet.** Alternatif: Faz 5'in ilk işi.
2. **Test hesapları (soru 5, 6, 9).** Faz 5 ve 6 test ortamında iki ölçümle başlar: aynı ETTN'nin ikinci
   gönderimi ve bilinmeyen ETTN'nin durum sorgusu. EDM ve İzibiz test hesabınız var mı? **Öneri:** ölçümler
   Faz 5/6'nın ilk işi; hesap bilgisi koda ve repoya girmez, `OnGetSettings` ile verilir.
3. **Uygulama ve kanal adı.** `ApplicationName` bileşende (uygulamaya bağlı), `ChannelName` ayarda (şirkete
   bağlı); `HOSTNAME` ve `REASON` provider doldurur. **Öneri: evet.**
4. **`ApiKey` ve EDM canlı adresi.** Ayara isteğe bağlı `ApiKey` (EDM `SECRET_KEY`, maskelenir). EDM'nin canlı
   adresi dokümanda yok: kütüphane tahmin etmez; canlıda `Url` boşsa EDM provider'ı `Settings` döner. EDM size
   bir anahtar ve adres verdi mi? **Öneri: evet** (alan eklenir, canlı adres ayardan).
5. **Bileşenin biçimi.** Mantık `rad.ebelge.core`'da `TCustomRadEBelge`, giriş biriminde yalnız yayımlayan
   `TRadEBelge` (VCL `TCustomEdit`/`TEdit` deseni); olayların `Sender`'ı `TObject`; `Status`, `Cancel`, `Render`
   tür alır, `CheckUser` türü varsayılanla (`ekEFatura`) alır. **Öneri: evet.**
6. **`Render`'a imzalı XML (`efXml`).** ADR-4.3 yalnız PDF ve HTML diyor. İki entegratörde de aynı işlemin bir
   biçim değeri; giden faturanın imzalı aslı yasal kayıttır ve host saklamak isteyebilir. **Öneri: evet** (kapsamı
   genişletir, yeni işlem eklemez).
7. **İzibiz REST'in iki ucu.** İlk sürüme girmez; önizleme Faz 7'de isteğe bağlı `eoPreview` olarak.
   **Öneri: ertele** (gerekçe Bölüm 12).
8. **Provider'ın göndereceği XML'i host'a gösteren yardımcı.** Yok: `OnTrace` giden baytı zaten veriyor; XSD
   denetimi isteyen host modele kendi imza bloğunu koyar. **Öneri: ekleme** (tek ihtiyaç doğarsa sonra).
9. **`rad.core.pas`'taki dört kayıp karakter.** `ErrorCode` değişikliğiyle aynı fazda, ayrı commit'te onarılır
   (yorumlardaki Türkçe harfler; anlamı bağlamdan kesin). **Öneri: evet.**
10. **Uygulama ayrıntıları** (her biri Bölüm 3, 7, 9, 11'de gerekçeli): üç yeni birim; RESTRequest4D'nin yedi
    birimi `src/vendor/restrequest4d/`'ye kopya, RadKon'a `RESTComponents`; SOAP için `TUblWriter`'a
    `BeginDocument` aşırı yüklemesi ve `TUblReader`'ın yeniden kullanımı; `TResult<T>.ErrorCode` iki aşırı
    yüklemeyle; `TUblWriteOptions` ve `ToXml` aşırı yüklemesi (Faz 1'e geriye uyumlu public ek); numara kuralı
    (`ID` doluysa olduğu gibi, seri öneki yok sayılır); `Status`'ta bilinmeyen ETTN `NotFound` hata kodu.
    **Öneri: hepsi evet.**

Kullanıcıya ait açık sorular (karar belgesi Bölüm 9): **16** (EDM ve İzibiz hesaplarında entegratör mali
mührüyle imzalama izni açık mı) canlı kullanımdan önce yanıtlanmalı; **17** ERPPlus
entegrasyonunun işi.
