unit Entegre.Banka;

interface

uses
  System.SysUtils, ArrayHelper, rad.core, RESTRequest4D, REST.Types, mormot.core.variants;

type
  TAsBankaIslemDurum = (abdBekleniyor, abdEntegrasyonYok, abdBankaHR, abdCariHR);
  TBankaIslemTipi = (biGiris, biCikis);
  // Yeni değer yalnız sona eklenir: sıra numarası (ordinal) saklanmış olabilir.
  TBankaIslemTuru = (bitTransfer, bitVirman, bitPersonel, bitHGS, bitMasrafKomisyon, bitKartOdeme, bitKrediOdeme, bitDiger);

const
  cAsBankaIslemDurum: array [TAsBankaIslemDurum] of string = ('Bekleniyor', 'Entegrasyon Yok', 'Banka Transferi',
    'Cari Hareket');

  cBankaIslemTipi: array [TBankaIslemTipi] of string = ('Giriş', 'Çıkış');
  cBankaIslemTuru: array [TBankaIslemTuru] of string = ('TRANSFER', 'VIRMAN', 'PERSONEL', 'HGS', 'BANKA_MASRAF',
    'BANKA_ODEME_KART', 'BANKA_ODEME_KREDI', 'DIGER');
  cBankaIslemTuruAciklama: array [TBankaIslemTuru] of string = ('Bankalar Arası Transfer', 'Hesaplar Arası Transfer',
    'Personel Giderleri', 'HGS Ödemesi', 'Banka Masraf/ Komisyon', 'Debit/Kredi Kart Ödeme', 'Kredi Ödemesi', 'Diğer');

type
  TBankTransaction = record
    BankaIslemTipi    : TBankaIslemTipi;
    // Hesap
    BankIBAN          : string;   // IBAN / hesap tablosundan

    // İşlem
    TransactionID     : string;   // Sağlayıcının kendi ID'si (Id / TransactionId)
    TransactionDate   : TDateTime;

    Amount            : Currency; // İşaretli: negatif = giden, pozitif = gelen. Para Double tutulmaz.
    CurrencyCode      : string;   // ISO 4217, büyük harf: 'TRY', 'USD', 'EUR'
    IBAN              : string;

    // Karşı taraf
    CounterVKN        : string;
    CounterIBAN       : string;

    TransactionType   : TBankaIslemTuru;   // Sağlayıcının hareket tipinden (Finmaks: TRFGEL, VIRMGEL ...)
    // Açıklama
    Description       : string;   // Aciklama / ExplanationField
    Description2      : string;   // IslemAciklama / Description
    ReceiptNo         : string;   // MakbuzNo / ReceiptNumber

    /// <summary>Metinleri kırpar, art arda boşlukları teke indirir, alan boylarına keser ve para birimi
    /// takma adlarını ISO koduna çevirir. Şirketin para birimini (KPB) varsaymaz.</summary>
    procedure Fix;
  end;

  ///<summary>
  ///Banka sağlayıcı katmanında (REST çağrısı başarısız, HTTP durum kodu 2xx
  ///dışında, sağlayıcının kendi hata alanı dolu, bozuk ayar vb.) oluşan hataları taşır.
  ///Çağıran taraf (asıl top-level sınır — örn. zamanlanmış görev veya UI
  ///olay işleyicisi) bunu yakalayıp loglamalı/kullanıcıya göstermelidir;
  ///bu katman kendi başına UI diyaloğu açmaz.
  ///</summary>
  EBankaProviderError = class(Exception);

  TBankaProviderInfo = record
    ID            : string;
    Name          : string;
    Description   : string;
    ParamArg      : TArray<string>;   // Ek parametrelerin ekranda görünen adları; uzunluğu parametre sayısıdır
    PencereGun    : Integer;          // Transactions bir çağrıda kaç günü verir; 0 = başlangıçtan bugüne
  end;

  ///<summary>
  ///Sağlayıcı ayarı: şirket kartında saklanan JSON ({"username", "password", "params": [...]}) ile
  ///sağlayıcının okuduğu biçim aynıdır.
  ///</summary>
  TBankaSetting = record
    UserName  : string;
    Password  : string;
    Params    : TArray<string>;
    /// <summary>AIndex'teki parametre; yoksa boş.</summary>
    function Param(AIndex: Integer): string;
    function ToJson: IDocDict;
    function ToJsonString: string;
    /// <summary>Boş metin boş ayar verir; JSON bozuksa EBankaProviderError fırlatır.</summary>
    procedure FromJson(const AJson: string);
  end;

  IBankaProvider = Interface
    ['{2C782DF3-6B46-47C7-9777-D522116376B2}']
    function Info: TBankaProviderInfo;
    function SetSetting(const aJsonString: string): IBankaProvider;
    function SetUser(const aUserName, aPassword: string; const aEkParam: array of string): IBankaProvider;
    /// <summary>Kimlik bilgisini sağlayıcıda dener. Ağ hatası dahil her hata başarısız sonuç olarak döner.</summary>
    function LoginTest: TResult<Boolean>;

    function Transactions(StartDate: TDateTime = 0): TResult<TArray<TBankTransaction>>;
  End;

  TBankaProviderBase = class(TInterfacedObject)
  public
    // Sınıf başvurusu (TBankaProviders) üzerinden kurulurken alt sınıfın kurucusu da çalışsın diye sanal.
    constructor Create; virtual;
    function Info: TBankaProviderInfo; virtual;
    class function GetInfo: TBankaProviderInfo; virtual; abstract;
  end;

  TBankaProviders = class of TBankaProviderBase;

  ///<summary>
  ///Sağlayıcı sınıflarının ortak temeli — kimlik bilgisi taşıma, REST
  ///çağrısı, hata fırlatma. Somut sağlayıcılar (ObiFin, FinClody, ...) kendi
  ///unit'lerinde bundan türetilir ve initialization bölümünde kendilerini
  ///TBankaEntegrasyon.Register ile kaydeder — bu çekirdek unit hiçbir somut
  ///sağlayıcıyı tanımaz (bağımlılık yönü: sağlayıcı → çekirdek, tersi değil).
  ///</summary>
  TBankaProvider = class(TBankaProviderBase, IBankaProvider)
  protected
    FUserName: string;
    FPassword: string;
    FArg: TArrayRecord<string>;
    FLastResul  : TResult<Boolean>;
    /// <summary>AIndex'teki ek parametre; yoksa boş.</summary>
    function Arg(AIndex: Integer): string;
    function NewRequest(const aUrl: string): IRequest; Virtual; Abstract;

    function DoLoad(const reg: IRequest; const aMethod: TRESTRequestMethod = rmPOST): IDocDict; Virtual;
    function DoLogin: TResult<Boolean>; Virtual; Abstract;
    function LoginTest: TResult<Boolean>;
    function Transactions(StartDate: TDateTime = 0): TResult<TArray<TBankTransaction>>; Virtual; Abstract;
  Public
    function GetJson: IDocDict;
    function SetSetting(const aJsonString: string): IBankaProvider; virtual;
    function SetUser(const aUserName, aPassword: string; const aEkParam: array of string): IBankaProvider; virtual;
  end;

  ///<summary>
  ///Sağlayıcı kayıt defteri (registry). Her sağlayıcı unit'i kendi
  ///initialization bölümünde Register çağırarak kendini tanıtır; New,
  ///sağlayıcının string ID'sinden (ör. 'obifin', 'fincloudy') örnek üretir.
  ///Yeni bir banka eklemek bu unit'e hiç dokunmadan mümkündür.
  ///</summary>
  TBankaEntegrasyon = class
  strict private
    class var FProviders: TArrayRecord<TBankaProviders>;
  Public
    class function FindIndex(const aID: string): Integer;
    class function Find(const aID: string): TBankaProviders;
    class procedure Register(AClass: TBankaProviders);
    class function AvailableProviders: TArray<TBankaProviders>;

    ///<summary>
    ///AProviderID (ör. 'obifin', 'fincloudy') ile kayıtlı sağlayıcıdan yeni
    ///bir örnek üretir ve aSetting'i (TBankaSetting JSON'u) verir. Kayıtlı değilse
    ///ya da ayar bozuksa EBankaProviderError fırlatır.
    ///</summary>
    class function New(const AProviderID: string; aSetting: string = ''): IBankaProvider;

    ///<summary>
    ///Sağlayıcının tutar metnini çözer: '1234.56', '1.234,56', '1,234.56', '-12,5'.
    ///Çözemezse EBankaProviderError fırlatır; sessizce 0 dönmez.
    ///</summary>
    class function ParseTutar(const AMetin: string): Currency; static;

    ///<summary>
    ///ABas ile ABit (dahil, saatiyle) arasındaki hareketleri sağlayıcıdan alır. Sağlayıcı bir çağrıda PencereGun
    ///kadar gün veriyorsa pencere pencere çağırır; aynı TransactionID bir kez döner, aralık dışı hareket atılır.
    ///DB'ye dokunmaz, iş parçacığında çalışabilir. Her hata (kayıtsız sağlayıcı, bozuk ayar, ağ) başarısız sonuç olarak
    ///döner, istisna fırlatmaz.
    ///</summary>
    class function Getir(const ASaglayici, AAyarJson: string; ABas, ABit: TDateTime): TResult<TArray<TBankTransaction>>;
      static;

    class function GetIslemTuru(const aIslemTuru: string; out v: TBankaIslemTuru): Boolean;
    class function GetIslemTuruAciklama(const aIslemTuru: TBankaIslemTuru): string;
  end;

implementation

uses
  System.StrUtils, System.DateUtils, System.Generics.Collections, mormot.core.base, mormot.core.unicode,
  mormot.core.json;

resourcestring
  SSaglayiciYok = 'Kayıtlı sağlayıcı bulunamadı: %s';
  SAyarBozuk = 'Açık bankacılık ayarı okunamadı: JSON geçersiz.';
  SCevapBozuk = 'Sağlayıcı geçersiz bir cevap döndü (JSON değil).';
  SHttpHata = 'Hata (%d): %s';
  SYontemYok = 'Desteklenmeyen HTTP yöntemi: %d';
  SKullaniciBos = 'Kullanıcı adı boş olamaz.';
  SSifreBos = 'Şifre boş olamaz.';
  STutarGecersiz = 'Tutar okunamadı: "%s"';
  SAralikGecersiz = 'Bitiş tarihi başlangıçtan önce olamaz.';

{ TBankaEntegrasyon }

class function TBankaEntegrasyon.AvailableProviders: TArray<TBankaProviders>;
begin
  Result := FProviders.Items;
end;

class function TBankaEntegrasyon.FindIndex(const aID: string): Integer;
var
  i: Integer;
begin
  for i := 0 to FProviders.Count - 1 do
    if SameText(FProviders[i].GetInfo.ID, aID) then
      Exit(i);
  Result := -1;
end;

class function TBankaEntegrasyon.Getir(const ASaglayici, AAyarJson: string; ABas, ABit: TDateTime): TResult<TArray<TBankTransaction>>;
var
  LSaglayici: IBankaProvider;
  LPencere: Integer;
  LGun, LSinir: TDateTime;
  LCagri: TResult<TArray<TBankTransaction>>;
  LHareket: TBankTransaction;
  LListe: TArrayRecord<TBankTransaction>;
  LGorulen: THashSet<string>;
begin
  ABas := DateOf(ABas);
  LSinir := IncDay(DateOf(ABit));   // bitiş günü saatiyle dahil
  if LSinir <= ABas then
    Exit(TResult<TArray<TBankTransaction>>.Failure(SAralikGecersiz));
  LGorulen := THashSet<string>.Create;
  try
    try
      LSaglayici := New(ASaglayici, AAyarJson);
      LPencere := LSaglayici.Info.PencereGun;
      LGun := ABas;
      repeat
        LCagri := LSaglayici.Transactions(LGun);
        if not LCagri.IsSuccess then
          Exit(TResult<TArray<TBankTransaction>>.Failure(LCagri.ErrorMsg));
        for LHareket in LCagri.Value do
          if (LHareket.TransactionDate >= ABas) and (LHareket.TransactionDate < LSinir)
            and ((LHareket.TransactionID = '') or LGorulen.Add(LHareket.TransactionID)) then
            LListe.Add(LHareket);
        if LPencere <= 0 then
          Break;
        LGun := IncDay(LGun, LPencere);
      until LGun >= LSinir;
      Result := TResult<TArray<TBankTransaction>>.Success(LListe.Items);
    except
      on E: Exception do
        Result := TResult<TArray<TBankTransaction>>.FromException(E);
    end;
  finally
    LGorulen.Free;
  end;
end;

class function TBankaEntegrasyon.GetIslemTuru(const aIslemTuru: string; out v: TBankaIslemTuru): Boolean;
var
  i: Integer;
begin
  i := AnsiIndexText(aIslemTuru, cBankaIslemTuru);
  Result := i > -1;
  if Result then
    v := TBankaIslemTuru(i);
end;

class function TBankaEntegrasyon.GetIslemTuruAciklama(const aIslemTuru: TBankaIslemTuru): string;
begin
  Result := cBankaIslemTuruAciklama[aIslemTuru];
end;

class function TBankaEntegrasyon.Find(const aID: string): TBankaProviders;
var
  i: Integer;
begin
  i := FindIndex(aID);
  if i > -1 then
    Result := FProviders[i]
  else
    Result := nil;
end;

class function TBankaEntegrasyon.New(const AProviderID: string; aSetting: string): IBankaProvider;
var
  LIdx: Integer;
begin
  LIdx := FindIndex(AProviderID);
  if LIdx = -1 then
    raise EBankaProviderError.CreateFmt(SSaglayiciYok, [AProviderID]);

  Result := FProviders[LIdx].Create as IBankaProvider;
  Result.SetSetting(aSetting);
end;

class function TBankaEntegrasyon.ParseTutar(const AMetin: string): Currency;
var
  LMetin: string;
  LNokta, LVirgul: Integer;
begin
  LMetin := System.SysUtils.Trim(AMetin).Replace(' ', '');
  LNokta := LMetin.LastIndexOf('.');
  LVirgul := LMetin.LastIndexOf(',');
  if (LNokta >= 0) and (LVirgul >= 0) then
  begin
    // Sondaki ayırıcı ondalıktır, öbürü binlik.
    if LVirgul > LNokta then
      LMetin := LMetin.Replace('.', '').Replace(',', '.')
    else
      LMetin := LMetin.Replace(',', '');
  end
  else if LVirgul >= 0 then
    LMetin := LMetin.Replace(',', '.');
  if not TryStrToCurr(LMetin, Result, TFormatSettings.Invariant) then
    raise EBankaProviderError.CreateFmt(STutarGecersiz, [AMetin]);
end;

class procedure TBankaEntegrasyon.Register(AClass: TBankaProviders);
begin
  if FindIndex(AClass.GetInfo.ID) = -1 then
    FProviders.Add(AClass);
end;

{ TBankaProviderBase }

constructor TBankaProviderBase.Create;
begin
  inherited Create;
end;

function TBankaProviderBase.Info: TBankaProviderInfo;
begin
  Result := GetInfo;
end;

{ TBankaProvider }

function TBankaProvider.Arg(AIndex: Integer): string;
begin
  if (AIndex >= 0) and (AIndex < FArg.Count) then
    Result := FArg[AIndex]
  else
    Result := '';
end;

function TBankaProvider.DoLoad(const reg: IRequest; const aMethod: TRESTRequestMethod): IDocDict;
var
  LCevap: IResponse;
  LIcerik: RawUtf8;
begin
  Result := nil;
  case aMethod of
    rmPOST:   LCevap := reg.Post;
    rmGET:    LCevap := reg.Get;
    rmPUT:    LCevap := reg.Put;
    rmDELETE: LCevap := reg.Delete;
    rmPATCH:  LCevap := reg.Patch;
  else
    raise EBankaProviderError.CreateFmt(SYontemYok, [Ord(aMethod)]);
  end;

  if (LCevap.StatusCode < 200) or (LCevap.StatusCode > 299) then
  begin
    FLastResul := TResult<Boolean>.Failure(Format(SHttpHata, [LCevap.StatusCode, LCevap.StatusText]));
    Exit;
  end;

  LIcerik := StringToUtf8(LCevap.Content);
  if not IsValidJson(LIcerik) then
  begin
    FLastResul := TResult<Boolean>.Failure(SCevapBozuk);
    Exit;
  end;
  FLastResul := TResult<Boolean>.Success(True);
  Result := DocDict(LIcerik);
end;

function TBankaProvider.GetJson: IDocDict;
var
  LAyar: TBankaSetting;
begin
  LAyar.UserName := FUserName;
  LAyar.Password := FPassword;
  LAyar.Params := FArg.Items;
  Result := LAyar.ToJson;
end;

function TBankaProvider.LoginTest: TResult<Boolean>;
begin
  if FUserName = '' then
    Exit(TResult<Boolean>.Failure(SKullaniciBos));
  if FPassword = '' then
    Exit(TResult<Boolean>.Failure(SSifreBos));
  // Sınır: ağ ve sağlayıcı hataları sonuç olarak döner, çağırana istisna gitmez.
  try
    Result := DoLogin;
  except
    on E: Exception do
      Result := TResult<Boolean>.FromException(E);
  end;
end;

function TBankaProvider.SetSetting(const aJsonString: string): IBankaProvider;
var
  LAyar: TBankaSetting;
begin
  LAyar.FromJson(aJsonString);
  Result := SetUser(LAyar.UserName, LAyar.Password, LAyar.Params);
end;

function TBankaProvider.SetUser(const aUserName, aPassword: string;
  const aEkParam: array of string): IBankaProvider;
var
  LParam: string;
begin
  Result := Self;
  FUserName := System.SysUtils.Trim(aUserName);
  FPassword := System.SysUtils.Trim(aPassword);
  FArg.Clear;
  for LParam in aEkParam do
    FArg.Add(System.SysUtils.Trim(LParam));
end;

{ TBankTransaction }

procedure TBankTransaction.Fix;

  function Temizle(const AMetin: string; AMaxUzunluk: Integer): string;
  begin
    Result := System.SysUtils.Trim(AMetin);
    while Result.Contains('  ') do
      Result := Result.Replace('  ', ' ');
    if Length(Result) > AMaxUzunluk then
      Result := Copy(Result, 1, AMaxUzunluk);
  end;

  // IBAN elektronik biçimde boşluksuz ve büyük harf tutulur (ISO 13616, en çok 34 karakter). 30'a kesmek
  // boşluklu gösterim biçimini (32 karakter) ve 31-34 karakterlik yabancı IBAN'ları bozuyordu.
  function IbanSade(const AMetin: string): string;
  begin
    Result := System.SysUtils.UpperCase(System.SysUtils.Trim(AMetin)).Replace(' ', '', [rfReplaceAll]);
  end;

begin
  BankIBAN      := IbanSade(BankIBAN);
  // Kimlik kesilmez: kesik UUID başka işlemin kimliğiyle çakışabilir.
  TransactionID := System.SysUtils.Trim(TransactionID);
  CurrencyCode  := System.SysUtils.UpperCase(Temizle(CurrencyCode, 3));
  IBAN          := IbanSade(IBAN);
  CounterVKN    := Temizle(CounterVKN, 30);
  CounterIBAN   := IbanSade(CounterIBAN);
  ReceiptNo     := Temizle(ReceiptNo, 30);
  Description   := Temizle(Description, 250);
  Description2  := Temizle(Description2, 250);
  // Sağlayıcıların Türk lirası için kullandığı takma adlar ISO koduna çevrilir. Şirketin para birimiyle (KPB)
  // karşılaştırmayı tüketici yapar; burada kod boşaltılmaz.
  if MatchText(CurrencyCode, ['TL', '56']) then
    CurrencyCode := 'TRY';
end;

{ TBankaSetting }

procedure TBankaSetting.FromJson(const AJson: string);
var
  LJson: IDocDict;
  LListe: IDocList;
  LUtf8: RawUtf8;
  i: Integer;
begin
  Self := Default(TBankaSetting);
  if System.SysUtils.Trim(AJson) = '' then
    Exit;
  LUtf8 := StringToUtf8(System.SysUtils.Trim(AJson));
  if not IsValidJson(LUtf8) then
    raise EBankaProviderError.Create(SAyarBozuk);
  LJson := DocDict(LUtf8);
  UserName := LJson.S['username'];
  Password := LJson.S['password'];
  // 'arg': 2026-11-22'den önce TBankaProvider.GetJson'un yazdığı ad, eski kayıtlar okunsun diye.
  if LJson.Get('params', LListe) or LJson.Get('arg', LListe) then
  begin
    SetLength(Params, LListe.Len);
    for i := 0 to LListe.Len - 1 do
      Params[i] := LListe.S[i];
  end;
end;

function TBankaSetting.Param(AIndex: Integer): string;
begin
  if (AIndex >= 0) and (AIndex < Length(Params)) then
    Result := Params[AIndex]
  else
    Result := '';
end;

function TBankaSetting.ToJson: IDocDict;
var
  LListe: IDocList;
  LParam: string;
begin
  Result := DocDict(['username', UserName, 'password', Password]);
  LListe := DocList;
  for LParam in Params do
    LListe.Append(StringToUtf8(LParam));
  Result.A['params'] := LListe;
end;

function TBankaSetting.ToJsonString: string;
begin
  Result := Utf8ToString(ToJson.Json);
end;

end.
