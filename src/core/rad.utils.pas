unit rad.utils;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes
  ,System.TypInfo
  , mormot.core.base, mormot.core.os,mormot.core.variants ,mormot.core.fmt
  , mormot.core.datetime
  , mormot.ui.controls
  ;

type
  TOptionsFileSettings = mormot.core.fmt.TSynJsonFileSettings;
  { TResult<T>: Operasyon sonuularını yönetmek için optimize edilmiş record.
    Bellek ayırma (allocation) maliyeti yoktur, stack üzerinde �al���r. }


  TUtils = class
  const
   Iso8601ToDateTime :function (const S: RawByteString): TDateTime = mormot.core.datetime.Iso8601ToDateTime;
     //Hash32      : function (const Text: RawByteString): cardinal = mormot.core.base.Hash32;
     //Join        : function (const Args: array of RawByteString): RawUtf8 = mormot.core.base.Join;
    private
    public

    class procedure InUI(AProc: TProc); static;
  end;

  TStr = class
  public
     class function ToFloat(v:string; const def:Double):Double;
  end;



  /// <summary>Sayıyı ve para tutarını Türkçe yazıya çevirir (makbuz, çek: "Bin İki Yüz Elli TL Elli Kr").</summary>
  TRadYazi = class abstract
  public
    /// <summary>Tam sayının okunuşu; 0 için 'Sıfır'. Negatifte mutlak değer okunur.</summary>
    class function Sayi(ADeger: Int64): string; static;
    /// <summary>Tutarın okunuşu: tam kısım + ABirim, varsa küçük birim kısmı + AKucukBirim. ABasamak küçük
    /// birimin hane sayısıdır (kuruş 2, yen 0). Negatifte mutlak değer okunur.</summary>
    class function Tutar(ADeger: Currency; ABasamak: Integer; const ABirim, AKucukBirim: string): string; static;
  end;

  /// TRadFluent.GenerateCode'un kendi hata tipi — generic Exception yerine.
  EFluentCodeGen = class(Exception);

  /// TRadFluent.GenerateCode üretim seçenekleri.
  ///   fgoInterfaceGuid       — üretilen interface'e gerçek bir ['{...}'] GUID koyar
  ///                            (Supports()/as çalışsın diye). Her çağrıda YENİ GUID
  ///                            üretilir; kodu yeniden üretirsen GUID değişir.
  ///   fgoPascalCaseAccessors — accessor adlarının ilk harfini büyütür
  ///                            (keyLength -> SetKeyLength). Gövdedeki üye referansı
  ///                            orijinal yazımıyla kalır.
  ///   fgoCollisionMarkers    — bir üye çakışma yüzünden yeniden adlandırıldıysa
  ///                            üretilen koda "// ÇAKIŞMA" yorumu düşer. Ad çözümü
  ///                            seçenekten bağımsızdır: gerçek metot adını korur,
  ///                            property erişimcisi Prop soneki alır (GetTextProp).
  ///   fgoHeaderReport        — üretilen kodun başına kapsam/atlama raporu ekler.
  ///   fgoNewFactory          — implementasyon class'ına bir
  ///                            "class function New(AInstance; AAutoFree): I<Isim>"
  ///                            ekler. Tek satırda zincirlemeyi sağlar:
  ///                              TAESEncryptionFluent.New(LAes).SetKeyLength(kl256)...
  ///                            Interface'ler class metodu taşıyamadığı için yalnızca
  ///                            implementasyon class'ında bulunur.
  ///   fgoQualifiedTypeNames  — tip adlarını TAM NİTELİKLİ üretir
  ///                            (CryptoConst.TAESKeyLength). Kısa ad, hedef unit'te
  ///                            aynı adı taşıyan başka bir tiple çakışırsa üretilen
  ///                            kod SESSİZCE yanlış tipe bağlanır; bu seçenek onu
  ///                            önler. TRadFluent.GenerateCode'da varsayılan KAPALI,
  ///                            TRadFluent.GenerateUnit'te AÇIK (CFluentUnitDefaultOptions).
  ///                            Nitelenmiş ad yalnızca bir unit'in interface
  ///                            bölümünde bildirilmiş tipler için elde edilebilir
  ///                            (diğerlerinde kısa ada düşülür).
  ///   fgoIncludeInherited    — atalardan gelen public/published üyeleri de üretir
  ///                            (TObject, TPersistent ve TInterfacedObject hariç).
  ///                            Her ad için en türemiş sınıftaki bildirimler alınır:
  ///                            aynı adlı ata overload'ları dışarıdan çağrılamaz.
  ///                            Varsayılan KAPALI: çıktı birkaç yüz üyeye çıkabilir.
  ///                            Kaynak taraması yalnızca AClass'a bakar; atadaki
  ///                            RTTI körlükleri raporlanmaz.
  TFluentGenOption = (
    fgoInterfaceGuid,
    fgoPascalCaseAccessors,
    fgoCollisionMarkers,
    fgoHeaderReport,
    fgoNewFactory,
    fgoQualifiedTypeNames,
    fgoIncludeInherited);

  TFluentGenOptions = set of TFluentGenOption;

  /// TRadFluent.GenerateUnit'in hedef dosya ZATEN VARKEN ne yapacağı.
  ///   fumFailIfExists — dosya varsa hiçbir şey yazmaz, EFluentCodeGen fırlatır.
  ///                     Varsayılan: diske yazan bir fonksiyonda kayıp riski
  ///                     taşıyan her davranış açık istek olmalıdır.
  ///   fumMergeRegions — dosyanın ÜSTÜNE YAZMAZ. Yalnızca bu sınıfa ait
  ///                     {$REGION ...} bloklarını günceller; blok yoksa uygun
  ///                     yerlere ekler. Dosyadaki diğer her şey (başka
  ///                     sınıfların blokları, elle yazılmış kod, uses'taki
  ///                     fazladan unit'ler) OLDUĞU GİBİ KALIR. Böylece tek bir
  ///                     unit birden çok sınıfın sarmalayıcısını taşıyabilir.
  ///   fumReplaceFile  — dosyayı bütünüyle yeniden yazar (içindekiler gider).
  TFluentUnitWriteMode = (fumFailIfExists, fumMergeRegions, fumReplaceFile);

const
  /// TRadFluent.GenerateCode'un varsayılan seçenekleri (hepsi açık).
  CFluentGenDefaultOptions = [fgoInterfaceGuid, fgoPascalCaseAccessors,
    fgoCollisionMarkers, fgoHeaderReport, fgoNewFactory];

  /// TRadFluent.GenerateUnit'in varsayılanı: birim derlenmek içindir ve kısa ad uses
  /// sırasına göre başka tipe bağlanabilir (TBitmap: Vcl.Graphics <-> Winapi.Windows).
  CFluentUnitDefaultOptions = CFluentGenDefaultOptions + [fgoQualifiedTypeNames];




type
  /// <summary>Fluent wrapper generator.</summary>
  TRadFluent = class abstract
  public
    /// Verilen bir class'ı RTTI ile inceleyip, onu fluent/interface tabanlı bir sisteme
    /// çevirecek HAZIR PASCAL KAYNAK KODUNU (string olarak) üretir. Üretilen kod
    /// ÇALIŞTIRILMAZ/derlenmez — yalnızca metindir; gözden geçirip projeye elle eklemen gerekir.
    ///
    /// Kurallar:
    ///   - Interface adı: class adı 'T' ile başlıyorsa 'I' + (T'siz hali), değilse 'I' + ad.
    ///   - İmplementasyon class adı: class adı + 'Fluent'.
    ///   - Her zaman bir "AsInstance: <ClassName>" eklenir — sarmalanan ham örneğe kaçış kapısı.
    ///   - Class'ta DOĞRUDAN tanımlı (kalıtılmamış), public/published her BASİT property için:
    ///       function Set<Prop>(const a<Prop>: <Tip>): I<Isim>;  (fluent, zincire devam eder)
    ///       function Get<Prop>: <Tip>;
    ///     Event property'ler (TNotifyEvent gibi method-type) de aynı kurala tabidir.
    ///   - İNDEKSLİ (array) property'ler (ör. property Items[Index: Integer]: T) için:
    ///       function Set<Prop>(<index parametreleri>; const aValue: <Tip>): I<Isim>;
    ///       function Get<Prop>(<index parametreleri>): <Tip>;
    ///   - DOĞRUDAN tanımlı her public method (property accessor'ları hariç, onlar zaten
    ///     private/protected olduğu için otomatik elenir) AYNI isim ve imzayla pass-through
    ///     olarak eklenir (fluent DEĞİLDİR, orijinal dönüş tipini korur). Aynı isimde birden
    ///     fazla (overload) metod varsa üretilen kodda 'overload;' otomatik eklenir.
    ///   - Constructor'a AAutoFree: Boolean = False parametresi eklenir; True verilirse
    ///     wrapper'ın destructor'ı FInstance.Free çağırır (varsayılan False — sarmalanan
    ///     örneğin ömrü hâlâ çağıranın sorumluluğundadır).
    ///
    /// DİKKAT — Parametre/dönüş tipi adları: RTTI (TRttiType.Name) tabanlıdır ve TEST EDİLDİ
    /// (bkz. rad.utils.Tests.pas → GenerikArrayParametreliMetodDaUretilir): ör. TArray<TValue>
    /// gibi generic bir tip TAM NİTELİKLİ olarak üretilir (TArray<System.Rtti.TValue>) — bu
    /// hâlâ geçerli/derlenebilir Pascal'dır, sadece kısaltılmamıştır.
    ///
    /// DİKKAT — Private iç tip: public bir üye sınıfın private iç tipini kullanıyorsa
    /// (TStringBuilder.GetEnumerator) üretilen kod E2361 verir. RTTI bunu ayırt edemiyor:
    /// IsPublicType bu tipler için de True döner (ölçüldü). O üyeyi elle çıkar.
    ///
    /// DİKKAT — Class helper sızıntısı (RTTI seviyesinde DÜZELTİLEMEZ): AClass'ın DECLARE
    /// EDİLDİĞİ unit'te o an AKTİF olan bir class helper (ör. "TObjectHelper = class helper
    /// for TObject") varsa, derleyici o helper'ın metodlarını AClass'ın RTTI'sine SANKİ
    /// DOĞRUDAN TANIMLIYMIŞ GİBİ gömer — Meth.Parent bile AClass'ı gösterir, ayırt edilemez
    /// (gerçek derleme/testte doğrulandı: DUnitX.Utils.TObjectHelper.Log/Status/WriteLn,
    /// TDenemeSinifi hiç tanımlamadığı hâlde üretilen koda karıştı). Bu, üretici fonksiyonun
    /// bir kusuru değil, Delphi'nin derleme zamanında RTTI'ye "o anki görünür" tüm üyeleri
    /// gömmesinin doğal sonucu — çalışma zamanı RTTI'sinden ayıklanamaz. ÜRETİLEN KODU HER
    /// ZAMAN GÖZDEN GEÇİR; beklenmeyen fazladan metod görürsen elle çıkar.
    ///
    /// NOT: Record desteği (GenerateFluentCode(ATypeInfo: PTypeInfo)) denendi ve KALDIRILDI —
    /// gerçek derleme/testte (bkz. rad.utils.Tests.pas geçmişi) Delphi 13.1 Athens'in
    /// System.Rtti'sinde record property'lerinin TRttiProperty olarak HİÇ yansıtılmadığı
    /// (GetDeclaredProperties boş döndüğü) tespit edildi — en geniş {$RTTI} direktifiyle bile
    /// değişmedi. Yalnızca class destekleniyor.
    ///
    /// ===========================================================================
    /// DİKKAT — RTTI KÖRLÜĞÜ: enumeratorlarına AÇIK DEĞER atanmış enum tipleri
    /// ===========================================================================
    /// Delphi, şu şekildeki bir enum için HİÇ RTTI üretmez:
    ///
    ///   TAESKeyLength = (kl128 = 128, kl192 = 192, kl256 = 256);
    ///
    /// Derleyici bu tipte bir published property'yi KABUL EDER, ama o property için
    /// RTTI kaydı EMIT ETMEZ. Sonuç: property çalışma zamanında tamamen görünmezdir —
    /// ne GetDeclaredProperties, ne GetProperties, ne de TypInfo.GetPropList onu döndürür.
    /// Delphi 37.0 (Athens) ile derlenip ÇALIŞTIRILARAK doğrulanmıştır.
    ///
    /// Aynı kör nokta metodları da vurur:
    ///   - RTTI'siz tipte PARAMETRE alan metodun parametre listesi boş görünür
    ///     (üretilen kod derlenmez);
    ///   - RTTI'siz tip DÖNDÜREN fonksiyon mkProcedure + ReturnType=nil olarak görünür
    ///     (üretilen kod dönüş değerini sessizce düşürür).
    ///
    /// ÇÖZÜM: AUnitSourcePath ver — sınıfın bildirildiği .pas dosyasının yolu. O zaman
    /// üretici, RTTI'nin gördüğüyle kaynaktaki bildirimleri karşılaştırır, RTTI'nin
    /// göremediği public/published property'leri kaynaktan okuyup üretir ve üretilen
    /// koda "// [KAYNAK]" işaretiyle koyar. Parametre listesi şüpheli metodları da
    /// başlık raporunda listeler. Kaynak tarayıcı basit bir metin tarayıcıdır: iç içe
    /// tip bildirimi barındıran sınıflarda eksik/fazla okuyabilir — raporu oku.
    ///
    /// Parametreler:
    ///   AClass          — sarmalanacak sınıf (nil verilemez).
    ///   AUnitSourcePath — opsiyonel; sınıfın bildirildiği .pas dosyası. Boş bırakılırsa
    ///                     yalnızca RTTI kullanılır (eski davranış birebir korunur).
    ///   AOptions        — üretim seçenekleri; bkz. TFluentGenOption.
    class function GenerateCode(AClass: TClass; const AUnitSourcePath: string = '';
    AOptions: TFluentGenOptions = CFluentGenDefaultOptions): string; static;
    /// GenerateFluentCode ile AYNI üretimi yapar, ama sonucu elle yapıştırılacak bir
    /// parça olarak değil, DERLENMEYE HAZIR TAM BİR UNIT olarak AOutputPath'e yazar
    /// (UTF-8 + BOM — kitin delphi-encoding kuralı). Yazılan dosyanın yolunu döndürür.
    ///
    /// Unit adı DOSYA ADINDAN türetilir (Delphi'de ikisi aynı olmak zorundadır):
    /// "...\MyLib.AES.Fluent.pas" -> "unit MyLib.AES.Fluent;".
    ///
    /// BAĞIMLILIKLAR (uses) nasıl çözülür:
    ///   1. Sarmalanan sınıfın kendi unit'i — RTTI'nin QualifiedName'inden.
    ///   2. Üretilen her property/parametre/dönüş tipinin unit'i — aynı yoldan.
    ///      Generic tiplerin İÇİNDEKİ nitelenmiş adlar da taranır
    ///      (TArray<System.Rtti.TValue> -> System.Rtti).
    ///   3. RTTI'nin GÖREMEDİĞİ tipler (açık değer atanmış enum'lar) için unit bilgisi
    ///      RTTI'de YOKTUR. Bu durumda AUnitSourcePath verilmişse, sarmalanan sınıfın
    ///      kendi interface uses listesi olduğu gibi eklenir ve üretilen dosyaya bunun
    ///      neden yapıldığı yorum olarak yazılır. Bir kısmı gereksiz olabilir; derleyip
    ///      kullanılmayanları silmek çağırana kalır.
    ///      Kaynak taraması {$IFDEF} dallarını değerlendiremez; o yüzden yalnızca süreçte
    ///      gerçekten bağlı olan unit'ler alınır (Posix.* gibi etkin olmayan dallar elenir).
    ///   'System' örtük olduğu için hiçbir zaman listeye yazılmaz.
    ///
    /// ÜRETİLEN İÇERİK HER ZAMAN {$REGION} İÇİNDEDİR — taze dosyada da, birleştirmede
    /// de. İki blok üretilir ve sınıf adıyla anahtarlanır:
    ///   {$REGION 'RAD-FLUENT:<Sinif>:TYPES ...'}   -> interface, tip bildirimleri
    ///   {$REGION 'RAD-FLUENT:<Sinif>:IMPL ...'}    -> implementation, gövdeler
    /// fumMergeRegions modunda bu anahtarlar aranır: varsa İÇERİĞİ DEĞİŞTİRİLİR, yoksa
    /// TYPES bloğu 'implementation' satırından hemen önce, IMPL bloğu son 'end.'
    /// satırından hemen önce eklenir. Eksik uses girdileri mevcut uses cümlesinin
    /// sonuna eklenir. Yalnızca implementation uses'ta bulunan bir unit interface'e
    /// TAŞINIR (ikisinde birden E2004 verir); başka hiçbir şey silinmez.
    ///
    /// DİKKAT: bir bloğun İÇİNE elle yazdığın kod, yeniden üretimde KAYBOLUR — blok
    /// bütünüyle değiştirilir. Elle eklemelerini blokların DIŞINA yaz.
    ///
    /// Birleştirmede mevcut bloktaki GUID YENİDEN KULLANILIR; yeni GUID üretilmez.
    /// Aksi hâlde her çalıştırma GUID'i değiştirir (idempotent olmaz) ve o interface'i
    /// Supports()/as ile kullanan kod sessizce bozulur.
    ///
    /// Parametreler:
    ///   AOutputPath — yazılacak .pas dosyasının tam yolu. Klasör yoksa oluşturulur.
    ///   AWriteMode  — dosya zaten varsa ne yapılacağı; bkz. TFluentUnitWriteMode.
    class function GenerateUnit(AClass: TClass; const AOutputPath: string;
    const AUnitSourcePath: string = '';
    AOptions: TFluentGenOptions = CFluentUnitDefaultOptions;
    AWriteMode: TFluentUnitWriteMode = fumFailIfExists): string; static;
    /// Sınıf için üretilecek üye sayısı; çıktının ne kadar büyüyeceğini önceden göstermek için.
    class function CountMembers(AClass: TClass; AIncludeInherited: Boolean): Integer; static;
    /// Bir unit dosyasındaki TÜM RAD-FLUENT bölgelerinin ait olduğu sınıf adlarını
    /// döndürür (her sınıf bir kez, dosyadaki sırayla). Dosyaya dokunmaz.
    class function ListRegions(const AUnitPath: string): TArray<string>; static;
    /// ÖKSÜZ BÖLGE TEMİZLİĞİ: AKeepClassNames listesinde OLMAYAN her RAD-FLUENT
    /// bölgesini (TYPES + IMPL) siler. Kaynaktan kaldırılmış bir sınıfın sarmalayıcısı
    /// dosyada sonsuza kadar kalmasın diye; GenerateFluentUnit tek seferde yalnızca
    /// KENDİ sınıfının bölgesine baktığı için bunu fark edemez.
    ///
    /// ADryRun VARSAYILAN True — dosyaya HİÇBİR ŞEY yazılmaz, yalnızca silinecek sınıf
    /// adları döner. Gerçekten silmek için açıkça False ver: bu işlem geri alınamaz.
    ///
    /// uses cümlesine DOKUNULMAZ: silinen bölgenin getirdiği unit'ler listede kalır
    /// (hangi unit'in yalnızca o bölge için eklendiği güvenilir biçimde bilinemez).
    /// Derleyicinin "unit gereksiz" ipuçlarına bakıp elle temizle.
    class function PruneRegions(const AUnitPath: string;
    const AKeepClassNames: array of string; ADryRun: Boolean = True): TArray<string>; static;
  end;

function GenerateFluentCode(AClass: TClass; const AUnitSourcePath: string = '';
  AOptions: TFluentGenOptions = CFluentGenDefaultOptions): string; deprecated 'Use TRadFluent.GenerateCode';
function GenerateFluentUnit(AClass: TClass; const AOutputPath: string;
  const AUnitSourcePath: string = '';
  AOptions: TFluentGenOptions = CFluentUnitDefaultOptions;
  AWriteMode: TFluentUnitWriteMode = fumFailIfExists): string; deprecated 'Use TRadFluent.GenerateUnit';
function ListFluentRegions(const AUnitPath: string): TArray<string>; deprecated 'Use TRadFluent.ListRegions';
function PruneFluentRegions(const AUnitPath: string;
  const AKeepClassNames: array of string; ADryRun: Boolean = True): TArray<string>; deprecated 'Use TRadFluent.PruneRegions';










type
  /// <summary>TDateTime comparison with a tolerance.</summary>

  TRadDate = class abstract

  public
    /// 1/10 ms toleranslı TDateTime karşılaştırma (float yuvarlama hatalarına karşı)
    /// Kaynak: vendor\gabr42\GpDelphiUnits\src\GpTimezone.pas (DateEQ/DateLT/.../DateGE)
    class function EQ(const ADate1, ADate2: TDateTime): Boolean; static;
    class function LT(const ADate1, ADate2: TDateTime): Boolean; static;
    class function LE(const ADate1, ADate2: TDateTime): Boolean; static;
    class function GT(const ADate1, ADate2: TDateTime): Boolean; static;
    class function GE(const ADate1, ADate2: TDateTime): Boolean; static;
    /// float yuvarlama hatalarını düzeltir (Trunc/Frac öncesi çağrılır)
    /// ör. FixDT(36463.99999999999) = 36464
    class function Fix(const ADate: TDateTime): TDateTime; static;
    /// "ayın N'inci X günü" tarihini hesaplar (ör. DayOfMonth2Date(2026,12,5,1) = Aralık'ın son Pazarı)
    /// AWeekInMonth: 1-4 (o ayın kaçıncı haftası) veya 5 (son hafta); ADayInWeek: 1=Pazar..7=Cumartesi
    class function DayOfMonth(AYear, AMonth, AWeekInMonth, ADayInWeek: Word): TDateTime; static;
  end;

  TRadConvert = class abstract
  public
    class function CurrencyFormat(const aCurrencyDecimals:Integer=2; const aSimge:string='default'): string;
  end;

function DateEQ(const ADate1, ADate2: TDateTime): Boolean; deprecated 'Use TRadDate.EQ';
function DateLT(const ADate1, ADate2: TDateTime): Boolean; deprecated 'Use TRadDate.LT';
function DateLE(const ADate1, ADate2: TDateTime): Boolean; deprecated 'Use TRadDate.LE';
function DateGT(const ADate1, ADate2: TDateTime): Boolean; deprecated 'Use TRadDate.GT';
function DateGE(const ADate1, ADate2: TDateTime): Boolean; deprecated 'Use TRadDate.GE';
function FixDT(const ADate: TDateTime): TDateTime; deprecated 'Use TRadDate.Fix';
function DayOfMonth2Date(AYear, AMonth, AWeekInMonth, ADayInWeek: Word): TDateTime; deprecated 'Use TRadDate.DayOfMonth';











implementation
uses
System.StrUtils,System.Rtti, System.Generics.Collections,
System.DateUtils, System.IOUtils
,mormot.core.text, mormot.core.unicode , mormot.core.json
;

{$Include rad.utils.fluent.inc}


const
  CDateTolerance: Double = 1.157407407407407E-9; // ~0.1 ms, TDateTime gün biriminde

class function TRadDate.EQ(const ADate1, ADate2: TDateTime): Boolean;
begin
  Result := Abs(ADate1 - ADate2) < CDateTolerance;
end;

class function TRadDate.LT(const ADate1, ADate2: TDateTime): Boolean;
begin
  Result := (ADate2 - ADate1) >= CDateTolerance;
end;

class function TRadDate.LE(const ADate1, ADate2: TDateTime): Boolean;
begin
  Result := not TRadDate.GT(ADate1, ADate2);
end;

class function TRadDate.GT(const ADate1, ADate2: TDateTime): Boolean;
begin
  Result := (ADate1 - ADate2) >= CDateTolerance;
end;

class function TRadDate.GE(const ADate1, ADate2: TDateTime): Boolean;
begin
  Result := not TRadDate.LT(ADate1, ADate2);
end;

class function TRadDate.Fix(const ADate: TDateTime): TDateTime;
begin
  Result := Round(ADate * MSecsPerDay) / MSecsPerDay;
end;

class function TRadDate.DayOfMonth(AYear, AMonth, AWeekInMonth, ADayInWeek: Word): TDateTime;
var
  LFirstOfMonth, LLastOfMonth, LResult: TDateTime;
  LFirstDow: Word;
  LOffset: Integer;
begin
  LFirstOfMonth := EncodeDate(AYear, AMonth, 1);
  LFirstDow := DayOfWeek(LFirstOfMonth); // 1=Pazar..7=Cumartesi
  LOffset := ADayInWeek - LFirstDow;
  if LOffset < 0 then
    Inc(LOffset, 7);
  LResult := LFirstOfMonth + LOffset; // ayın ilk ADayInWeek günü

  if AWeekInMonth = 5 then
  begin
    LLastOfMonth := EncodeDate(AYear, AMonth, DaysInAMonth(AYear, AMonth));
    while LResult + 7 <= LLastOfMonth do
      LResult := LResult + 7;
  end
  else
    LResult := LResult + 7 * (AWeekInMonth - 1);

  Result := LResult;
end;


{ TUtils }

class procedure TUtils.InUI(AProc: TProc);
begin
  if TThread.CurrentThread.ThreadID = MainThreadID then
    AProc()
  else
    TThread.ForceQueue(nil, procedure begin AProc() end);
end;




{ Deprecated names }

function GenerateFluentCode(AClass: TClass; const AUnitSourcePath: string = '';
  AOptions: TFluentGenOptions = CFluentGenDefaultOptions): string;
begin
  Result := TRadFluent.GenerateCode(AClass, AUnitSourcePath, AOptions);
end;

function GenerateFluentUnit(AClass: TClass; const AOutputPath: string;
  const AUnitSourcePath: string = '';
  AOptions: TFluentGenOptions = CFluentUnitDefaultOptions;
  AWriteMode: TFluentUnitWriteMode = fumFailIfExists): string;
begin
  Result := TRadFluent.GenerateUnit(AClass, AOutputPath, AUnitSourcePath, AOptions, AWriteMode);
end;

function ListFluentRegions(const AUnitPath: string): TArray<string>;
begin
  Result := TRadFluent.ListRegions(AUnitPath);
end;

function PruneFluentRegions(const AUnitPath: string;
  const AKeepClassNames: array of string; ADryRun: Boolean = True): TArray<string>;
begin
  Result := TRadFluent.PruneRegions(AUnitPath, AKeepClassNames, ADryRun);
end;

function DateEQ(const ADate1, ADate2: TDateTime): Boolean;
begin
  Result := TRadDate.EQ(ADate1, ADate2);
end;

function DateLT(const ADate1, ADate2: TDateTime): Boolean;
begin
  Result := TRadDate.LT(ADate1, ADate2);
end;

function DateLE(const ADate1, ADate2: TDateTime): Boolean;
begin
  Result := TRadDate.LE(ADate1, ADate2);
end;

function DateGT(const ADate1, ADate2: TDateTime): Boolean;
begin
  Result := TRadDate.GT(ADate1, ADate2);
end;

function DateGE(const ADate1, ADate2: TDateTime): Boolean;
begin
  Result := TRadDate.GE(ADate1, ADate2);
end;

function FixDT(const ADate: TDateTime): TDateTime;
begin
  Result := TRadDate.Fix(ADate);
end;

function DayOfMonth2Date(AYear, AMonth, AWeekInMonth, ADayInWeek: Word): TDateTime;
begin
  Result := TRadDate.DayOfMonth(AYear, AMonth, AWeekInMonth, ADayInWeek);
end;

{ TRadYazi }

const
  YaziBirler: array[0..9] of string = ('', 'Bir', 'İki', 'Üç', 'Dört', 'Beş', 'Altı', 'Yedi', 'Sekiz', 'Dokuz');
  YaziOnlar: array[0..9] of string = ('', 'On', 'Yirmi', 'Otuz', 'Kırk', 'Elli', 'Altmış', 'Yetmiş', 'Seksen', 'Doksan');
  YaziBolukler: array[0..6] of string = ('', 'Bin', 'Milyon', 'Milyar', 'Trilyon', 'Katrilyon', 'Kentilyon');

// 0..999 arası; "Bir Yüz" değil "Yüz" denir.
function YaziUcHane(ADeger: Integer): string;
var
  LYuz: Integer;
begin
  Result := '';
  LYuz := ADeger div 100;
  if LYuz > 1 then
    Result := YaziBirler[LYuz] + ' Yüz'
  else if LYuz = 1 then
    Result := 'Yüz';
  if YaziOnlar[(ADeger div 10) mod 10] <> '' then
    Result := Trim(Result + ' ' + YaziOnlar[(ADeger div 10) mod 10]);
  if YaziBirler[ADeger mod 10] <> '' then
    Result := Trim(Result + ' ' + YaziBirler[ADeger mod 10]);
end;

class function TRadYazi.Sayi(ADeger: Int64): string;
var
  LBoluk, LUc: Integer;
  LParca: string;
  LKalan: UInt64;
begin
  if ADeger = 0 then
    Exit('Sıfır');
  LKalan := Abs(ADeger);
  Result := '';
  LBoluk := 0;
  while LKalan > 0 do
  begin
    LUc := LKalan mod 1000;
    if LUc > 0 then
    begin
      // "Bir Bin" değil "Bin" denir; "Bir Milyon" doğrudur.
      if (LBoluk = 1) and (LUc = 1) then
        LParca := 'Bin'
      else
        LParca := Trim(YaziUcHane(LUc) + ' ' + YaziBolukler[LBoluk]);
      Result := Trim(LParca + ' ' + Result);
    end;
    LKalan := LKalan div 1000;
    Inc(LBoluk);
  end;
end;

class function TRadYazi.Tutar(ADeger: Currency; ABasamak: Integer; const ABirim, AKucukBirim: string): string;
var
  LMutlak: Currency;
  LTam, LKucuk, LCarpan: Int64;
  i: Integer;
begin
  LMutlak := Abs(ADeger);
  LCarpan := 1;
  for i := 1 to ABasamak do
    LCarpan := LCarpan * 10;
  LTam := Trunc(LMutlak);
  // Currency 4 haneli tamsayıdır; yarım küçük birim yukarı yuvarlanır (0,125 -> 13 Kr).
  LKucuk := Trunc((LMutlak - LTam) * LCarpan + 0.5);
  if LKucuk >= LCarpan then
  begin
    Inc(LTam);
    LKucuk := 0;
  end;
  if (LTam = 0) and (LKucuk > 0) then
    Result := ''
  else
    Result := Trim(Sayi(LTam) + ' ' + ABirim);
  if (ABasamak > 0) and (LKucuk > 0) then
    Result := Trim(Result + ' ' + Sayi(LKucuk) + ' ' + AKucukBirim);
end;

{ TRadConvert }

class function TRadConvert.CurrencyFormat(const aCurrencyDecimals: Integer; const aSimge: string): string;
  function GetPositiveCurrencyFormat(const AFormat, ACurrStr: string): string;
  begin
    case FormatSettings.CurrencyFormat of
      0: Result := ACurrStr + AFormat; { '$1' }
      1: Result := AFormat + ACurrStr; { '1$' }
      2: Result := ACurrStr + ' ' + AFormat; { '$ 1' }
      3: Result := AFormat + ' ' + ACurrStr; { '1 $' }
    end;
  end;

  function GetNegativeCurrencyFormat(const AFormat, ACurrStr: string): string;
  begin
    case FormatSettings.NegCurrFormat of
      0: Result := '(' + ACurrStr + AFormat + ')';
      1: Result := '-' + ACurrStr + AFormat;
      2: Result := ACurrStr + '-' + AFormat;
      3: Result := ACurrStr + AFormat + '-';
      4: Result := '(' + AFormat + ACurrStr + ')';
      5: Result := '-' + AFormat + ACurrStr;
      6: Result := AFormat + '-' + ACurrStr;
      7: Result := AFormat + ACurrStr + '-';
      8: Result := '-' + AFormat + ' ' + ACurrStr;
      9: Result := '-' + ACurrStr + ' ' + AFormat;
      10: Result := AFormat + ' ' + ACurrStr + '-';
      11: Result := ACurrStr + ' ' + AFormat + '-';
      12: Result := ACurrStr + ' ' + '-' + AFormat;
      13: Result := AFormat + '-' + ' ' + ACurrStr;
      14: Result := '(' + ACurrStr + ' ' + AFormat + ')';
      15: Result := '(' + AFormat + ' ' + ACurrStr + ')';
    end;
  end;

var
  ACurrStr,TempSimge: string;
begin

  if aCurrencyDecimals > 0 then
    Result := DupeString('0', aCurrencyDecimals)
  else
    Result := '';
  Result := ',0.' + Result;
  ACurrStr := '';
  if SameText(aSimge,'default') then
   TempSimge :=FormatSettings.CurrencyString
  else
   TempSimge :=Trim(aSimge);

  // Simgenin tamamı literal: yalnız ',' ve '.' kaçırılırsa '#', '0', ';', 'E+' gibi karakterler biçim
  // gramerine karışır ('CO#' -> 'CO1.234,50'). İçinde çift tırnak varsa tek tırnakla sarılır.
  if TempSimge = '' then
    ACurrStr := ''
  else if Pos('"', TempSimge) = 0 then
    ACurrStr := '"' + TempSimge + '"'
  else
    ACurrStr := '''' + TempSimge + '''';
  Result := GetPositiveCurrencyFormat(Result, ACurrStr) + ';' + GetNegativeCurrencyFormat(Result, ACurrStr);

end;


{ TStr }

class function TStr.ToFloat(v: string; const def: Double): Double;
begin
  v := StringReplace(v, ',', '.', [rfReplaceAll]);
  Result := StrToFloatDef(v, 0, TFormatSettings.Invariant);
end;

Initialization


finalization


end.







