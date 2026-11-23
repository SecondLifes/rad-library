# Karar belgesi: Türkiye e-Belge entegrasyon sistemi (Faz 0)

Durum: **onaylandı (kullanıcı, 2026-11-23). Faz 0 tamamlandı.** Bölüm 6'daki kararların her biri karar
oturumunda tek tek, belgenin bütünü ve Bölüm 7'deki ekler de ayrıca onaylandı. Bu fazda kod yazılmadı,
hiçbir entegratör ya da GİB servisine istek gönderilmedi; yalnız doküman ve kod okundu. Bölüm 9'daki
sorular açıktır ve ilgili fazda yanıtlanır.

## 1. Amaç

1. GİB e-Belge düzenine özel entegratör üzerinden bağlanmak: e-Fatura, e-Arşiv Fatura, e-İrsaliye,
   e-Müstahsil Makbuzu, e-Gider Pusulası, e-Adisyon, e-SMM.
2. Entegratörden bağımsız çekirdek: yeni entegratör, çekirdeğe dokunmadan eklenen yeni bir provider birimidir.
3. Basit kullanım: tüketici tek birim ekler (`rad.ebelge`), veri modülüne tek bileşen bırakır, kurulum
   çağrısı yapmaz. Belge kurmada akıcı (fluent) katman.
4. UBL-TR 1.2.1 şemalarına ve şematronuna uygun XML.
5. Kütüphane ayar ve sır saklamaz; host olaylarla verir.

## 2. Kapsam

### İlk sürüm (Faz 1-6)

- Entegratörler: EDM ve İzibiz. Belgeler: e-Fatura ve e-Arşiv (ikisi de `Invoice` kökü).
- İşlemler: tek VKN/TCKN mükellef sorgusu, gönderim, durum sorgusu, e-Arşiv iptali, görüntünün (PDF, HTML)
  sunucudan indirilmesi, e-Arşiv'in alıcıya e-posta ile iletilmesi (gönderim seçeneği).

### Sonraki fazlar (Faz 7 ve sonrası)

- Gelen kutusu (listele, indir, alındı işaretle) ve ticari faturaya kabul/ret: Faz 7'nin ilk işi.
- Yerel XSLT ile görüntüleme, e-İrsaliye, e-Müstahsil, e-Gider Pusulası, e-Adisyon, e-SMM, ERPPlus
  entegrasyonu: sıra sonra belirlenir.

### Kapsam dışı

- e-Defter (belge değil, defter/berat sistemi).
- Doğrudan GİB entegrasyonu ve istemci tarafında imza (XAdES), kanonikleştirme, zarf (SBDH).
  İleride eklenirse kırdığı yer: provider'ın "imzayı ve zarfı sunucu kurar" varsayımı ve yazıcının imza
  yer tutucusu; belge modeli etkilenmez.
- e-Fatura iptal ve itiraz bildirimi (entegratör servisi değil, GİB portalı).
- e-Arşiv raporu (entegratör hazırlar).
- Tek çağrıda çoklu belge gönderimi, taslak yükleme, internet satışı alanları, tüm mükellef listesini
  indirip güncel tutma.
- e-Arşiv Portalı'nın belgelenmemiş uç noktalarını kullanan yollar.

## 3. Kaynak envanteri

| Kaynak | Durum | Ana bulgu |
|---|---|---|
| Resmi paket (`Döküman`, 135 dosya) | Okundu; 5 kılavuz yalnız anahtar kelimeyle; hiçbir şey çalıştırılmadı | 73 örnek XML; şematron XSLT 2.0 istiyor; imzasız fatura XSD'den geçmez; aynı ad alanı farklı öneklerle yazılmış |
| AkınSoft `aslib` | `asefatura` kökü, EDM, İzibiz, `aseortak` okundu; kalanı tarandı | UBL'yi istemci üretiyor, numarayı entegratör atıyor, istemcide imza yok; EDM/İzibiz yolunda okuma referansı yok |
| EDM ve İzibiz dokümanı, GİB mevzuatı | Okundu; EDM sayfaları özetleyiciden geçti, İzibiz'in bir bölümü doğrudan okundu | İki entegratörün farkları (ADR-3); imza dayanağı 509 Sıra No.lu VUK GT V.2 ve V.9 |
| İki yerel örnek (`HizlieFatura`, `eArsiv-eFatura`) | Okundu | İkisi de yarım; toplamı çağırana bırakmak ikisinde de hata üretmiş |
| Altı GitHub deposu | Okundu | Beşi e-Arşiv Portalı'nı resmi olmayan yoldan kullanıyor; yalnız `coderserdar/QNBFinansGIB` entegratör kanalında |
| `Entegre.Banka`, kit kuralları | Okundu | Kendini kaydeden provider iyi; karışık hata modeli ve sıralı string parametreler kötü |

Okunamayan ya da doğrulanmayanlar Bölüm 9'dadır. Ayrıntılı raporlar oturumun notlar klasöründe kaldı
(`faz0-resmi-paket.md`, `faz0-akinsoft.md`, `faz0-entegrator-gib-web.md`, `faz0-acik-kaynak.md`); repo
içeriği değildir.

Lisans notu: `GIB-Framework`, `eArsiv-eFatura-master` ve uparlayan `FluentXML` GPL-3.0; `HizlieFatura`
lisanssız. Hiçbirinden kod alınmaz. AkınSoft kodu yalnız davranış referansıdır.

## 4. Başlangıç tasarımının eleştirisi

| Başlangıç tasarımı | Değerlendirme | Sonuç |
|---|---|---|
| Her UBL belge türü için bir class | Doğru birim "kök eleman". e-Fatura ile e-Arşiv aynı `Invoice`; e-Müstahsil, e-Gider Pusulası ve e-Adisyon'un üçü `CreditNote`. | Beş kök class yedi belge türünü taşır (ADR-2). |
| Class kendini okur ve yazar | Yazma sırasını class'ın kodunda tutmak, AkınSoft'un 14.700 satırlık sıra tablosunu gereksiz kılar. Bedeli: model XML kütüphanesine bağlanır. | Korundu; class'lar yalnız dar bir okuyucu ve yazıcıyı görür (ADR-2). |
| Modelin kapsamı belirtilmemiş | Şemada 228 bileşen tipi var, fatura örnekleri 60'ını kullanıyor. Bilinmeyen eleman okunurken sessizce kaybolurdu. | Kapsam örnek setiyle sınırlandı; bilinmeyen eleman uyarı listesine yazılır (ADR-2). |
| Toplamları kimin hesapladığı belirtilmemiş | İki yerel örnek bunu çağırana bırakıp hata yapmış. | Açık değer esas, isteğe bağlı hesap, denetim (ADR-2). |
| Create/Free ile yönetim | İtiraz yok. Tuzak: isteğe bağlı parçaya okumak için erişmek boş eleman yazdırabilir. | Faz 1'de "veri taşımayan parça yazılmaz" kuralı. |
| Provider belgeyi nesne olarak alır | Öneri doğru. Gerekçesi iki yönden destekleniyor: entegratörler biraz farklı UBL istiyor, ve İzibiz'in REST arayüzü UBL değil JSON model alıyor. | Korundu (ADR-3). |
| Provider arayüzü: gönder, durum, indir, mükellef, yetenek | "İndir" üç adım; e-Arşiv iptali ve kabul/ret eksik; yetenek iki boyutlu olmalı; sonuç numarayı garanti edemez. | Arayüz genişletildi (ADR-3, ADR-4). |
| Login arayüzde yok | Doğru ama eksik: kapanışta oturum kapatma gerekiyor. | Arayüze `Close` eklendi (ADR-3). |
| İmzayı ve zarfı entegratör kurar | Doğrulandı. Koşulu: entegratör imzası varsayılan değil, mükellefin talebine bağlı. | XML imza ihtiyacı listeden düştü. |
| Faz 3: XSD ve şematrondan geçer | XSD imzasız faturayı kabul etmiyor; şematron XSLT 2.0 istiyor. | Ölçüt yeniden yazıldı (Bölüm 7). |
| Faz 7: XSLT ile HTML/PDF | Gömülü XSLT'lerin hepsi 2.0 bildiriyor; MSXML 1.0 çalıştırır. | İlk sürümde görüntü sunucudan; yerel dönüşüm önce ölçülür (ADR-4). |

## 5. Mimari özet

![e-Belge sistemi: katmanlar ve sorumluluklar](../../diagrams/ebelge-mimari.svg)

### Giriş birimi ve kurulum

- Tüketici yalnız `rad.ebelge` ekler; giriş birimi tipleri takma adla dışa verir.
- Kurulum çağrısı yoktur. Veri modülüne bir `TRadEBelge` bırakılır; ayarlar olayla verilir.
  `single-entry-facade.md` "tek kurulum çağrısı" ister; forma bırakılan bileşen o kuralın tanımlı
  istisnasıdır ve kullanıcının "basit bileşen, `Kur` çağrısı yok" kuralı burada geçerlidir.

```
object EBelge1: TRadEBelge
  ConnectTimeout = 15000
  ResponseTimeout = 120000
  OnGetSettings = EBelge1GetSettings
  OnTrace = EBelge1Trace
end
```

```pascal
procedure TDm.EBelge1GetSettings(Sender: TRadEBelge; const AVkn: string;
  var ASettings: TEBelgeSettings; var AFound: Boolean);
begin
  // Provider ('edm' | 'izibiz'), UserName, Password, Test, Url (isteğe bağlı taban adres)
end;

LUser := EBelge1.CheckUser(SirketVkn, AliciVkn);
LInv.UUID := KayitliEttn;                                // host üretmiş ve kaydetmiş
LSent := EBelge1.Send(SirketVkn, LInv, LOptions);
if LSent.IsSuccess then
  Kaydet(LSent.Value.No, LSent.Value.State)              // No boş olabilir
else if LSent.ErrorCode = TEBelgeErr.Uncertain then
  LStatus := EBelge1.Status(SirketVkn, ekFatura, LInv.UUID);   // yeniden gönderme, önce sor
```

Bu belgedeki imzalar taslaktır; kesin imzalar Faz 1 ve Faz 4 spec'lerinde yazılır.

## 6. Kararlar

Her kararın onayı: kullanıcı, 2026-11-23.

### ADR-1: ERP verisinden belge modeline eşleme

- **Bağlam:** AkınSoft ürün adaptörlerini kütüphanenin içine koymuş; iki adaptörün 487 satırından 426'sı ortak.
- **Seçenekler:** (A) host eşler; (B) kütüphane dataset ve alan eşleme tablosuyla eşler.
- **Karar: A. Onaylandı.**
- **Sonuç:** ERPPlus bir eşleme birimi yazar. Numara, ETTN ve durum kaydı host'tadır. Doğrulama hataları
  model alan adıyla gelir. Dataset yardımcısı ileride A'nın üstüne eklenebilir.

### ADR-2: Belge modeli ve akıcı katman

- **Bağlam:** Şemada 228 bileşen tipi; 28 fatura örneği 60 bileşen ve 84 temel eleman kullanıyor. Şematron
  belge toplamlarını ve vergi tutarını 2, kuru 6 ondalıkla sınırlıyor; birim fiyat için sınır yok. Kod
  listeleri 2025'te 5, 2026'da 3 kez değişti.
- **Kararlar (hepsi onaylandı):**
  - **Kök başına class.** Her UBL kök elemanı için bir class; e-Fatura ve e-Arşiv tek `Invoice` class'ı.
    Üç örnek çiftinde eleman dizisi birebir aynı; değişen `ProfileID` ve `InvoiceTypeCode` değerleridir
    (senaryo değişince tip kodu da değişebilir).
  - **2.1 Kapsam:** örnek setinin kullandığı alt küme. Bilinmeyen eleman okumada atlanır, adı uyarı
    listesine yazılır. Class ve özellik adları UBL eleman adlarını izler. Gelen belgenin özgün baytını
    host saklar; imzalı belge modelden yeniden üretilmez.
  - **2.2 Serileştirme:** her class kendi `ToUbl`/`FromUbl`'unu taşır, XML kütüphanesini değil dar bir
    yazıcı ve okuyucuyu görür. Reddedilenler: ayrı yazıcı sınıfları, RTTI ile otomatik eşleme.
  - **2.3 Toplamlar:** açık değerler esastır; isteğe bağlı `CalculateTotals` başlık toplamlarını
    satırlardan doldurur; `Validate` uyumsuzluğu bildirir. ERP toplamını kullanan host `CalculateTotals`
    çağırmaz.
  - **2.4 Kod listeleri:** metin olarak tutulur, bilinenler için adlandırılmış sabit verilir; tanınmayan
    kod okurken korunur. Yazım hatasını `Validate` yakalar.
  - **2.5 Sayı tipleri:** tutarlar `Currency`; birim fiyat, miktar, kur ve oran `Double`, yazarken en çok
    8 hane ve sondaki sıfırlar atılır. Kitin "para `Double` tutulmaz" alışkanlığına bilinçli istisnadır;
    yasal tutar olan satır toplamı `Currency` kalır.
- **Sonuç:** Faz 3'ün gidiş-dönüş ölçütü "modelin kapsadığı alanlar için aynı veri" olur.

### ADR-3: Provider arayüzü

- **Bağlam:** EDM tek SOAP servisi; İzibiz üç SOAP servisi ve ayrıca REST. e-Arşiv EDM'de aynı gönderim
  ve bir bayrak, İzibiz'de ayrı servis ve zip. EDM numara için fatura numarası alanında özel değer,
  İzibiz içi boş `cac:Signature` ve gömülü XSLT bekliyor. Hata kodları çakışıyor, anlamları farklı.
- **Kararlar (hepsi onaylandı):**
  - **3.1 Girdi:** provider belge nesnesini alır, yazma seçeneklerini kendi belirler, `ToUbl`'u kendi
    çağırır. Nesnede yalnız atanan numarayı yazar.
  - **3.2 Biçim:** tek arayüz, `Supports(tür, işlem)` ve "desteklenmiyor" döndüren bir taban sınıf.
  - **3.3 e-Fatura mı e-Arşiv mi:** host karar verir (`CheckUser`, sonra senaryo ve tip kodu). `Send`
    senaryoya göre yönlendirir, kendiliğinden sorgu yapmaz, belgeyi dönüştürmez.
  - **3.4 Numara:** entegratör atar; host seri önekini verir. Numara sonuçta döner, boş da gelebilir.
  - **3.5 Ayarlar:** `OnGetSettings` her işlemde tetiklenir. Oturum (entegratör, kullanıcı, ortam)
    üçlüsüne göre bellekte tutulur; ayar değişmişse yeni oturum açılır.
  - Arayüzde `Close` vardır. Ayar provider'a kurucuda verilir. Her işlemin ilk parametresi şirket VKN'sidir.
- **Sonuç:** nesne `Send` dönene kadar yaşamalıdır (ADR-7'yi belirledi). Host yanlış senaryo yazarsa hatayı
  entegratör verir.

### ADR-4: İlk sürümün işlem kapsamı

- **Kararlar (hepsi onaylandı):**
  - **4.1** Mükellef sorgusu yalnız tek VKN/TCKN.
  - **4.2** e-Arşiv iptali ilk sürümde.
  - **4.3** Görüntü ilk sürümde sunucudan (PDF, HTML). Yerel XSLT dönüşümü Faz 7'de; başlamadan önce
    gömülü XSLT'lerin MSXML'de çalışıp çalışmadığı ölçülür.
  - **4.4** Gelen kutusu ve kabul/ret Faz 7'nin ilk işi.
  - **4.5** e-SMM kapsamda, sıranın sonunda; kök elemanı doğrulanmadan modele girmez.
- **Sonuç:** e-Fatura mükellefi şirket, gelen faturalarını ve 8 günlük yanıt süresini Faz 7'ye kadar
  entegratör portalından yönetir. Belge entegratöre ulaşmadan önizleme yapılamaz.

### ADR-5: Taşıma

- **Bağlam:** AkınSoft `THTTPRIO` ve WSDL importer kullanıyor; importer birimleri 40.965 satır ve çıktısı
  gönderilmeden önce `StringReplace` ile yamalanıyor (`AsEFatura_EDMU.pas:944-956`). EDM adresi bayiye
  özel olabiliyor. `Entegre.Banka` RESTRequest4D kullanıyor ama hiçbir pakette değil.
- **Kararlar (hepsi onaylandı):**
  - **5.1** SOAP zarfı elle kurulur; WSDL importer ürüne girmez.
  - **5.2** HTTP istemcisi **RESTRequest4D** (kullanıcının tercihi; önerim `THTTPClient` idi).
  - **5.3** Ortak katman yalnız küçük bir HTTP yardımcısıdır; İzibiz'e SOAP ile bağlanılır. REST'te hazır
    UBL ile e-Fatura gönderimi yalnız taslak olarak var ve tek VKN sorgusu yalnız SOAP'ta listeli.
  - **5.4** Kütüphane diske yazmaz. `OnTrace` işlem adını ve baytları verir; şifre ve oturum kimliği
    maskelenir.
- **Sonuç:**
  - RESTRequest4D birimleri `RadKon.bpl` içine gömülür, `RESTComponents` bağımlılığı eklenir; sürüm
    sabitlenir (`6f42c43`, 2026-11-02, MIT). Aynı birimleri içeren başka bir paket kurulursa IDE
    ikincisini yüklemez.
  - Yardımcı boş değerli başlığı kendisi denetler (RESTRequest4D sessizce atıyor); `Retry()` kullanılmaz.
  - Her işlemin zarfı Faz 4'te gerçek WSDL'e karşı doğrulanır; yanlış eleman adını derleyici yakalamaz.

### ADR-6: XML

- **Bağlam:** Okuma ad alanını URI ile çözmek zorunda. XSD için süreç içi tek seçenek MSXML. Şematron
  XSLT 2.0 istiyor; makinede Java 8 ve 21 kurulu.

| Aday | Okur | Ad alanı (URI) | COM | Engel |
|---|---|---|---|---|
| Delphi'nin gömülü OmniXML'i (`xmlrtl`) | Evet | Var | Yok | Örneklerle ölçülmedi |
| mORMot2 `TXmlParser` | Evet | Yok | Yok | Temmuz 2026'da eklendi; ad alanı katmanı bizde kalır |
| MSXML | Evet | Var | Var | Her thread'de COM |
| qxml (QDAC 3.0) | Evet | Yok | Yok | Yaklaşık 20 bin satır, GBK kaynak, birim düzeyinde değişkenler |
| JclSimpleXml | Evet | Yok | Yok | Yalnız önek tutuyor |
| FluentXML (uparlayan) | Hayır | Yok | Yok | GPL-3.0, yalnız yazar |
| OXml, NativeXml | İncelenmedi | | | Kurulu değil |

- **Kararlar (hepsi onaylandı):**
  - **6.1 Okuma:** gömülü OmniXML; küresel varsayılan DOM ayarına dokunulmaz. Örnekleri okuyamazsa
    `TXmlParser`'a dönülür.
  - **6.2 Yazma:** kendi dar yazıcımız; önekler sabit (`cac`, `cbc`, `ext`).
  - **6.3 XSD:** MSXML6 ile, ayrı birimde, isteğe bağlı. Şema klasörünü host verir. MSXML'in UBL-TR şema
    setini yüklediği Faz 3'ün ilk işi olarak ölçülür; yüklemezse XSD yalnız testte kalır.
  - **6.4 Şematron:** yalnız testte, Saxon ile; kütüphaneye girmez. Entegratör test ortamının ret kodu
    Faz 5-6'da çapraz kontroldür.
- **Sonuç:** RadKon'a `xmlrtl` eklenir. COM yalnız XSD biriminde kalır.

### ADR-7: Thread modeli

- **Kararlar (hepsi onaylandı):**
  - **7.1** Senkron API; kütüphane thread yaratmaz. Arka planda çalıştırmak isteyen host
    `EBelge1.Provider(Vkn)` ile provider'ı ana thread'de alır, işlemleri kendi görevinde çağırır.
  - **7.2** Olaylar çağıran thread'de tetiklenir; kütüphane hiçbir olayı ana thread'e taşımaz.
  - **7.3** Bir provider örneği aynı anda tek çağrı işler; farklı şirketler paralel çalışır.
- **Kurallar (onaylandı):** `Send` döndükten sonra belgeye başvuru tutulmaz. Kütüphanede zamanlayıcı
  yoktur. Bileşen yok edilirken oturumları kapatır; host görevlerini önce bitirir. XSD doğrulamayı arka
  plandan çağıran host o thread'de COM'u başlatır.
- **Sonuç:** kısa yolu (`EBelge1.Send`) arka plandan çağıran host, `OnGetSettings` işleyicisini veri setine
  dokunmayacak şekilde yazmak zorundadır.

### ADR-8: Hata, yeniden deneme, mükerrer koruması, durum, ortam

- **Kararlar (hepsi onaylandı):**
  - **8.1** Her işlem sonuç döndürür; beklenen hata istisna fırlatmaz. `rad.core`'daki `TResult<T>`'ye
    genel bir `ErrorCode: string` alanı eklenir. Hata türleri: kesin gitmedi, sonuç belirsiz, mükerrer,
    içerik reddedildi, ayar ya da kimlik hatası, desteklenmiyor. Ham entegratör kodu `ErrorMsg`'de taşınır.
  - **8.2** Otomatik yeniden deneme yalnız oturum düşmesinde, bir kez. Ağ hatası ve zaman aşımı "sonuç
    belirsiz" döner.
  - **8.3** `Send` boş ETTN'yi reddeder. Host `NewUuid` ile üretir, kaydeder, sonra gönderir. Belirsiz
    sonuçta aynı ETTN ile durum sorulur.
  - **8.4** Küçük ortak durum kümesi, ham kod ve metin, `Final` bayrağı. Kümenin üyeleri Faz 4'te belirlenir.
  - **8.5** Ayarda `Test` bayrağı ve isteğe bağlı taban adres; oturumlar ortama göre ayrı.
- **Kurallar (onaylandı):** `Send` önce yerel denetimi çalıştırır. Seri öneki boşsa entegratörün varsayılan
  serisi kullanılır. Kütüphane hata yutmaz, arayüz açmaz.
- **Sonuç:** `rad.core` değişikliği e-Belge birimleri dışındaki tek değişikliktir.

### ADR-9: Adlandırma

- **Bağlam:** Kayıtlı 47 bileşenin 45'i `TRad` yazıyor; kit kural metni `TRAD` diyor. `Entegre.Banka`
  `rad.` önekini kullanmayan tek sistem.
- **Kararlar (hepsi onaylandı):**
  - **9.1** Birim öneki `rad.ebelge.*`.
  - **9.2** Bileşen adı `TRadEBelge`.
  - **9.3** İngilizce API (`Send`, `Status`, `CheckUser`, `Cancel`, `Render`), UBL adlarıyla model.
  - Tip önekleri `TUbl*` ve `TEBelge*`; sağlayıcı kimlikleri `'edm'`, `'izibiz'`; olaylar `OnGetSettings`,
    `OnTrace`; çalışma zamanı birimleri RadKon'da, palet kaydı RadKonD'de.
- **Örnek birim planı (kesin liste Faz 1 ve Faz 4'te):** `rad.ebelge` (giriş), `rad.ebelge.core`
  (bileşen, provider arayüzü, tipler, HTTP ve SOAP yardımcısı), `rad.ebelge.ubl` (okuyucu, yazıcı, ortak
  parçalar), `rad.ebelge.invoice`, `rad.ebelge.edm`, `rad.ebelge.izibiz`, `rad.ebelge.xsd`.

## 7. Faz planı

Her faz kendi oturumunda yürür; bir faz ölçütünü karşılamadan sonrakine geçilmez.

| Faz | İş | Bitti ölçütü |
|---|---|---|
| 0 | Karar belgesi | Karar ağacında açık dal yok ve kullanıcı bu belgeyi onayladı. |
| 1 | Ortak UBL class tasarımı; yalnız `Invoice` uygulanır | Spec onaylandı ve `Invoice` class'ları derleniyor. |
| 2 | UBL okuma | Her fatura örneği hatasız okunur, seçilmiş alanlar beklenen değerlerle eşleşir, uyarı listesi boştur. |
| 3 | UBL yazma | Okunan her örnek yeniden yazılır; yer tutuculu çıktı XSD'den ve şematrondan geçer; tekrar okunduğunda modelin kapsadığı alanlar aynı veriyi verir. Elle kurulan en az bir fatura aynı kontrollerden geçer. |
| 4 | Ortak provider tasarımı | Spec onaylandı ve Bölüm 9'daki entegratör soruları yanıtlandı. |
| 5 | EDM provider | İlk sürümün beş işlemi EDM test ortamında çalışır. |
| 6 | İzibiz provider | Aynı beş işlem İzibiz test ortamında çalışır; arayüz değiştiyse EDM'ye geri uygulanmıştır. |
| 7+ | Önce gelen kutusu ve kabul/ret; sonra sırası belirlenecek işler | Her işin ölçütü kendi spec'inde. |

Faz içi notlar:

- **Faz 1:** "veri taşımayan parça yazılmaz" kuralı; `CalculateTotals`'ın yuvarlama kuralı; `Validate`'in
  kapsamı; `CustomizationID` değerinin şematrona karşı doğrulanması.
- **Faz 2:** test seti Temel, Ticari, İade, İstisna, Tevkifat, ÖTV, Özel Matrah, İhracat, Yolcu Beraber,
  HKS, Hastane, IDIS, Şarj ve YTB e-Fatura/e-Arşiv örnekleri; `_ZARF` örnekleri hariç. OmniXML burada ölçülür.
  **Tamamlandı (2026-11-23):** 35 fatura örneği (UBL-TR paketinin 28'i + e-Fatura paketinin eski 7
  faturası), Win32 ve Win64, `-$Q+ -$R+`. Örnekler GİB dağıtım izni vermediği için git dışında
  (`src/test/data/ebelge/gib`, kullanıcı kararı); beklenen değerler aynı klasörde bağımsız Python dökümü.
  Okuyucuya eklenen tek davranış `currencyID` uyarısı.
- **Faz 3:** ilk iş MSXML'in şema setini yükleyip yüklemediğini ölçmek. Şematronu XSLT'ye derleyen araç
  zinciri kurulur. Zarfa bakan ve desen dışı kalan kurallar için beklenen sonuç tanımlanır. Belgeye gömülen
  XSLT bir veri alanıdır; yazma onu taşır (doğrulandı).
  **Tamamlandı (2026-11-23):** 35 örnek ve elle kurulan fatura yeniden yazılıyor, XSD'den geçiyor
  (`rad.ebelge.xsd`, MSXML6), tekrar okununca bağımsız dökümle aynı veriyi veriyor ve şematrona yeni bulgu
  eklemiyor (elle kurulan fatura sıfır bulgu); Win32 ve Win64. Ölçüm yazıcıda iki kusur buldu ve Faz 1'in
  kap kuralı düzeltildi. Şematron yalnız testte, Saxon-HE ve SchXslt ile (ADR-6.4); GİB dosyası olduğu gibi
  derlenmiyor, üç yama gerekiyor. Ayrıntı: `faz3-ubl-yazma.md`.
- **Faz 4:** **Tamamlandı (2026-11-23):** `faz4-provider.md` onaylandı (on alt karar). Entegratör soruları 7, 8,
  10, 11 yanıtlandı; 5 ve 9 kısmen; 6 ve kalan kısımlar test ortamı gerektirdiği için Faz 5-6'nın ilk işi
  (gerekçe spec Bölüm 12). WSDL'ler kullanıcı izniyle test adreslerinden indirildi; başka istek yok. Faz 0'ın bir
  varsayımı düzeltildi: İzibiz'in `cac:Signature` bloğu satıcıyı değil imzalayan entegratörü adlandırır
  (spec Bölüm 11).
- **Faz 5:** **Ölçütün dört işlemi tamam, iptal bekliyor (2026-11-23).** `CheckUser`, e-Fatura ve e-Arşiv
  `Send`, `Status`, PDF/HTML/XML `Render` EDM test ortamında çalıştı. Soru 5 ve 6 ölçüldü: aynı ETTN'nin ikinci
  gönderimi iki türde de 11048 (`Duplicate`), bilinmeyen ETTN'nin durum sorgusu iki türde de 11017 (`NotFound`);
  reddedilen gönderim EDM'de saklanmıyor (ardından durum yine 11017). **ADR-8.3 ölçümle tutuyor; yeniden açılmaz.**
  e-Arşiv `Cancel` 11049 döndü: EDM dokümanına göre iptal yalnız taslak, başarısız ve `SEND-SUCCEED` durumunda,
  test ortamında faturalar `PACKAGE-PROCESSING`'den çıkmadı. Ayrıntı: `faz4-provider.md` Bölüm 13.3.
- **Faz 6:** İzibiz arayüzü kırarsa bu planlı bir revizyondur.
- **Faz 7:** e-Müstahsil, e-Gider Pusulası ve e-Adisyon örnekleri yerel pakette yok; `CreditNote` şeması
  budanmamış.

Plana eklenenler (onaylandı):

- Faz 2'den önce GİB'den güncel paketler indirilir. GİB'de e-Fatura Paketi'nin son hali 24.08.2026 tarihli;
  yerel şematronun son kaydı 01.07.2026.
- `7_UYGULAMA_YANITI_IADE.xml` iyi biçimli değil; uygulama yanıtı test setine alınmaz.
- İzibiz REST'teki "Şema-Şematron Kontrolü" ve "Sistemde Olmayan Belge Önizleme (UBL)" uçları Faz 4'te
  değerlendirilir; ikincisi "göndermeden önizleme yok" bedelini kaldırabilir.

## 8. Riskler

| Risk | Etki | Önlem |
|---|---|---|
| Entegratörler aynı ETTN'yi reddetmiyor ya da durum sorgusu "bulunamadı"yı ayırt etmiyor olabilir | Mükerrer koruması (ADR-8.3) çalışmaz, çift fatura kesilebilir | Faz 4-5'te test ortamında ölçülür; tutmazsa ADR-8.3 yeniden açılır |
| OmniXML örnekleri doğru okumayabilir | Faz 2 gecikir | Okuyucu tek birimde; `TXmlParser` ve kendi ad alanı katmanımıza dönülür |
| MSXML UBL-TR şema setini yüklemeyebilir | Çalışma anında XSD doğrulama olmaz | XSD yalnız testte, harici araçla |
| Gömülü XSLT'ler MSXML'de çalışmayabilir | Yerel görüntüleme yapılamaz | Görüntü sunucudan alınmaya devam eder |
| RESTRequest4D'nin RadKon'a gömülmesi | Aynı birimleri içeren başka paketle çakışma; iki katmanın davranışı bizde değil | Kullanım tek yardımcı birimde; gerekirse `THTTPClient`'a bir birimde dönülür |
| Elle kurulan SOAP zarfı | Yanlış eleman adı ancak test ortamında görülür | Faz 4'te her işlem WSDL'e karşı doğrulanır |
| İzibiz tek VKN sorgusuna sıklık sınırı koyuyor olabilir (listenin 2 saatte bir çekilmesini öneriyor) | Toplu faturalamada sorgu reddedilir | Faz 4'te doğrulanır; sınır varsa liste indirme kapsama döner |
| Kod listeleri yılda birkaç kez değişiyor | Sabitler eskir | Kodlar metin; tanınmayan kod korunur, yalnız uyarı üretir |
| Entegratör imzası mükellefin talebine bağlı | Anlaşmada yoksa belge imzalanmaz | Kullanıcı EDM ve İzibiz hesaplarında bu iznin açık olduğunu doğrular |
| EDM dokümanı eski (sürüm notu 2020) ve özetleyiciden okundu | Alan adları ve kodlar hatalı olabilir | Faz 4'te WSDL ve test ortamı esas alınır |
| `rad.core` `TResult<T>` değişikliği | Kitin tamamı yeniden derlenir | Alan eklemek geriye uyumlu; mevcut testler çalıştırılır |

## 9. Açık sorular ve doğrulanacaklar

Ölçümle yanıtlanacaklar:

1. OmniXML 73 örneği ad alanlarıyla doğru okuyor mu? (Faz 2) — **Yanıtlandı:** fatura olan 35 örneğin
   hepsi Win32 ve Win64'te uyarısız okunuyor ve her alan bağımsız bir ayrıştırıcının (Python ElementTree)
   değeriyle eşleşiyor. Kalan 38 dosya zarf, uygulama yanıtı ya da irsaliye; `Invoice` okuyucusunun işi değil.
2. MSXML UBL-TR şema setini göreli `xsd:import`'larıyla yüklüyor mu? (Faz 3) — **Yanıtlandı:** yüklüyor.
   Tek engel xmldsig şemasının iç DTD'si; o şema önce DTD izniyle ayrıca eklenince 13 ad alanı yükleniyor.
   GİB'in 35 örneğinden 33'ü geçiyor (`HKS-Ornek1/2`'de `ExtensionContent` boş). `faz3-ubl-yazma.md` Bölüm 2.
3. Gömülü XSLT'ler (hepsi `version="2.0"`) MSXML'de çalışıyor mu? (Faz 7 öncesi)
4. Desen dışında kalan 9 genel şematron kuralı derlenince çalışıyor mu? (Faz 3) — **Yanıtlandı:** hayır,
   SchXslt onları hata vermeden atıyor. Koşucu 9 kuralı kendi deseninde toplayınca çalışıyorlar (örneklerde
   98 `currencyID` ve 10 `unitCode` bulgusu bunlardan). `faz3-ubl-yazma.md` Bölüm 6.

Entegratörle yanıtlanacaklar (Faz 4-5):

Durumları ve yanıtları: `faz4-provider.md` Bölüm 12.

5. Aynı ETTN ikinci kez gönderilince ne dönüyor? Mükerrer kodlarının (EDM 11048/11056, İzibiz
   10009/10017/10011) tam anlamı nedir? — **Kısmen (Faz 4):** kodların anlamı dokümandan; davranış Faz 5-6'da.
   **EDM ölçüldü (Faz 5):** aynı ETTN ikinci kez → 11048, e-Fatura ve e-Arşiv'de. İzibiz Faz 6'da.
6. Durum sorgusu bilinmeyen ETTN için ne dönüyor? — **EDM ölçüldü (Faz 5):** 11017 Fault'u, e-Fatura ve
   e-Arşiv'de; bilinen ETTN'de başarılı yanıt. Ayırt edilebiliyor. İzibiz Faz 6'da.
7. EDM'nin test adresi, oturum süresi ve toplu gönderim sınırı nedir? — **Yanıtlandı (Faz 4):** test adresi
   belgeli; diğer ikisi belgesiz ve tasarımı etkilemiyor.
8. İzibiz tek VKN sorgusunda sıklık sınırı var mı? — **Yanıtlandı (Faz 4):** belgelenmemiş.
9. İzibiz'de fatura numarası ile seri öneki birlikte verilince hangisi geçerli? — **Kısmen (Faz 4):** tasarım
   ikisini birlikte göndermiyor; numarasız `cbc:ID`'nin yer tutucusu Faz 6'da.
10. Giden ticari faturanın kabul/ret sonucunu EDM'nin durum sorgusu veriyor mu? (İzibiz için doğrulandı:
    112 ve 120.) — **Yanıtlandı (Faz 4): evet**, `RESPONSE_CODE`/`RESPONSE_DESCRIPTION`.
11. SOAP alan adları gerçek WSDL ile uyuşuyor mu? — **Yanıtlandı (Faz 4):** dört test WSDL'i indirildi,
    sözleşme spec Bölüm 9.2'de; zarfın şemaya karşı testi zarf koduyla Faz 5'te.

Belgeyle yanıtlanacaklar:

12. Faturada `CustomizationID` `TR1.2` mi `TR1.2.1` mi? Yerel kılavuz (Fatura s.12) ve örnekler `TR1.2`
    diyor, web raporu `TR1.2.1`; şematron ikisini de kabul ediyor.
13. e-SMM'nin kök elemanı nedir?
14. 573 ve 589 sayılı değişiklik tebliğleri belge türleri ve imza bulgularını değiştiriyor mu?
15. Yerel paket GİB'deki güncel paketle aynı mı? — **Yanıtlandı (2026-11-23): aynı.** GİB'den indirilen
    `e-FaturaPaketi (29).zip` (678.655 bayt, sunucu tarihi 24.08.2026) ve `UBL-TR1.2.1_Paketi.zip`
    (1.052.004 bayt, 12.01.2026) yereldeki zip'lerle SHA-256 olarak aynı; açılmış içerikleri `Döküman`
    klasörüyle `diff -r` farksız.

Kullanıcının yanıtlayacağı:

16. EDM ve İzibiz hesaplarında entegratör mali mührüyle imzalama izni açık mı?
17. ERPPlus'ta ETTN, numara ve durum hangi tablolarda tutulacak? (ERPPlus entegrasyonunun işi.)

## 10. Bu işin dışında kalan, ayrı ele alınacak işler

- `Entegre.Banka`'nın `rad.banka` yapılması ve HTTP katmanının e-Belge yardımcısıyla birleştirilmesi.
- Kit kural metnindeki `TRAD` önekinin uygulamayla (`TRad`) uzlaştırılması.
- "Basit bileşen, `Kur` çağrısı yok" kuralının kitin kural dosyalarına yazılması; bugün yalnız bu belgede
  ve oturum belleğinde duruyor.

## 11. Kullanılan kaynaklar ve sürümler

- Delphi 37.0 kurulu kaynağı: `source\soap`, `source\xml`, `source\rtl\net`, `source\data\rest`.
- mORMot2 `883701d6a` (2026-11-20), `src/core/mormot.core.fmt.pas`.
- RESTRequest4Delphi `6f42c43` (2026-11-02).
- QDAC 3.0 `f297d61` (2026-07-21); FluentXML (uparlayan) `74606aa` (2026-07-26).
- GİB yerel paketi: UBL-TR 1.2.1 Paketi ve Kılavuzları, e-Fatura Paketi (şematron son kaydı 01.07.2026),
  Kod Listeleri V1.43 (27.07.2026).
- İzibiz geliştirici portalı (dev.izibiz.com.tr), EDM API dokümanı, ebelge.gib.gov.tr; 2026-11-23'te okundu.
- Context7: OXml için kayıt yok; başka kütüphane için kullanılmadı.
