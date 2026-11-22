unit rad.utils.Tests;

interface

uses
  DUnitX.TestFramework,
  System.SysUtils,
  System.Classes,
  System.Rtti,
  rad.utils;

type
  // GenerateFluentCode'u sınamak için kullanılan basit test sınıfı. Kullanıcının
  // orijinal örneğiyle (TBilinmeyenClass/IBilinmeyenClass) aynı desende: basit property
  // (Adi), accessor'lı property (Yasi), event property (OnTikla), pass-through metod
  // (Calistir/DegerAl) ve overload (Coklu).
  TDenemeSinifi = class
  private
    FAdi: string;
    FOnTikla: TNotifyEvent;
    function GetYasi: Integer;
    procedure SetYasi(const Value: Integer);
  public
    property Adi: string read FAdi write FAdi;
    property Yasi: Integer read GetYasi write SetYasi;
    property OnTikla: TNotifyEvent read FOnTikla write FOnTikla;

    procedure Calistir(const aParam: string);
    function DegerAl(const arg: Integer): Integer;
    // Kullanıcının orijinal örneğindeki imzayla birebir aynı — TArray<TValue>/TValue
    // gibi generic bir parametre/dönüş tipinin RTTI'de nasıl adlandırıldığını (ve
    // üretilen kodun derlenip derlenmediğini) sınamak için.
    function DegerAlGenerik(const arg: TArray<TValue>): TValue;

    procedure Coklu(const aDeger: Integer); overload;
    procedure Coklu(const aDeger: string); overload;
  end;

  // İndeksli (array) property'yi sınamak için ayrı bir test sınıfı.
  TSalYaziciSinifi = class
  private
    function GetOge(Index: Integer): string;
    procedure SetOge(Index: Integer; const Value: string);
  public
    property Oge[Index: Integer]: string read GetOge write SetOge;
  end;

  [TestFixture]
  TGenerateFluentCodeTestleri = class
  public
    [Test]
    procedure NilClassVerilirseExceptionFirlatir;

    [Test]
    procedure InterfaceAdiTOnekiDusurulupIEklenerekUretilir;

    [Test]
    procedure ImplementasyonClassAdiFluentEkiyleUretilir;

    [Test]
    procedure BasitPropertyIcinSetVeGetFluentImzasiUretilir;

    [Test]
    procedure AccessorMetoduIleYazilmisPropertyDeUretilir;

    [Test]
    procedure EventPropertyIcinDeSetVeGetUretilir;

    [Test]
    procedure PublicMetodAyniImzaIlePassThroughUretilir;

    [Test]
    procedure GenerikArrayParametreliMetodDaUretilir;

    [Test]
    procedure AyniIsimliOverloadMetodlaraOverloadEklenir;

    [Test]
    procedure AsInstanceHerZamanUretilir;

    [Test]
    [Category('AutoFree')]
    procedure AutoFreeParametresiVeDestructorUretilir;

    [Test]
    [Category('Indeksli Property')]
    procedure IndeksliPropertyIcinIndexParametreliSetGetUretilir;
  end;

implementation

{ TDenemeSinifi }

function TDenemeSinifi.GetYasi: Integer;
begin
  Result := 0;
end;

procedure TDenemeSinifi.SetYasi(const Value: Integer);
begin
  // test amaçlı boş
end;

procedure TDenemeSinifi.Calistir(const aParam: string);
begin
  // test amaçlı boş
end;

function TDenemeSinifi.DegerAl(const arg: Integer): Integer;
begin
  Result := arg;
end;

function TDenemeSinifi.DegerAlGenerik(const arg: TArray<TValue>): TValue;
begin
  if Length(arg) > 0 then
    Result := arg[0]
  else
    Result := TValue.Empty;
end;

procedure TDenemeSinifi.Coklu(const aDeger: Integer);
begin
  // test amaçlı boş
end;

procedure TDenemeSinifi.Coklu(const aDeger: string);
begin
  // test amaçlı boş
end;

{ TSalYaziciSinifi }

function TSalYaziciSinifi.GetOge(Index: Integer): string;
begin
  Result := '';
end;

procedure TSalYaziciSinifi.SetOge(Index: Integer; const Value: string);
begin
  // test amaçlı boş
end;

{ TGenerateFluentCodeTestleri }

procedure TGenerateFluentCodeTestleri.NilClassVerilirseExceptionFirlatir;
begin
  Assert.WillRaise(
    procedure begin TRadFluent.GenerateCode(TClass(nil)); end,
    EFluentCodeGen,
    'AClass=nil için anlamlı bir exception bekleniyordu');
end;

procedure TGenerateFluentCodeTestleri.InterfaceAdiTOnekiDusurulupIEklenerekUretilir;
var
  Kod: string;
begin
  Kod := TRadFluent.GenerateCode(TDenemeSinifi);
  Assert.IsTrue(Kod.Contains('IDenemeSinifi = interface'),
    'Interface adı "T"siz + "I" önekiyle üretilmemiş: ' + Kod);
end;

procedure TGenerateFluentCodeTestleri.ImplementasyonClassAdiFluentEkiyleUretilir;
var
  Kod: string;
begin
  Kod := TRadFluent.GenerateCode(TDenemeSinifi);
  Assert.IsTrue(Kod.Contains('TDenemeSinifiFluent = class(TInterfacedObject, IDenemeSinifi)'),
    'İmplementasyon class adı ClassName+Fluent olarak üretilmemiş: ' + Kod);
end;

procedure TGenerateFluentCodeTestleri.BasitPropertyIcinSetVeGetFluentImzasiUretilir;
var
  Kod: string;
begin
  Kod := TRadFluent.GenerateCode(TDenemeSinifi);
  Assert.IsTrue(Kod.Contains('function SetAdi(const aAdi: string): IDenemeSinifi;'),
    'SetAdi fluent imzası beklenen şekilde üretilmemiş: ' + Kod);
  Assert.IsTrue(Kod.Contains('function GetAdi: string;'),
    'GetAdi imzası üretilmemiş: ' + Kod);
  Assert.IsTrue(Kod.Contains('FInstance.Adi := aAdi;'),
    'SetAdi gövdesi FInstance.Adi''ye yazmıyor: ' + Kod);
  Assert.IsTrue(Kod.Contains('Result := FInstance.Adi;'),
    'GetAdi gövdesi FInstance.Adi''den okumuyor: ' + Kod);
end;

procedure TGenerateFluentCodeTestleri.AccessorMetoduIleYazilmisPropertyDeUretilir;
var
  Kod: string;
begin
  // Yasi: private GetYasi/SetYasi accessor'ları ile yazılmış (Adi gibi doğrudan field'a
  // bağlı DEĞİL).
  Kod := TRadFluent.GenerateCode(TDenemeSinifi);
  Assert.IsTrue(Kod.Contains('function SetYasi(const aYasi: Integer): IDenemeSinifi;'),
    'Accessor metodlu (Yasi) property için Set üretilmemiş: ' + Kod);
  Assert.IsTrue(Kod.Contains('function GetYasi: Integer;'),
    'Accessor metodlu (Yasi) property için Get üretilmemiş: ' + Kod);
end;

procedure TGenerateFluentCodeTestleri.EventPropertyIcinDeSetVeGetUretilir;
var
  Kod: string;
begin
  Kod := TRadFluent.GenerateCode(TDenemeSinifi);
  Assert.IsTrue(Kod.Contains('function SetOnTikla(const aOnTikla: TNotifyEvent): IDenemeSinifi;'),
    'Event property (OnTikla) için Set üretilmemiş: ' + Kod);
  Assert.IsTrue(Kod.Contains('function GetOnTikla: TNotifyEvent;'),
    'Event property (OnTikla) için Get üretilmemiş: ' + Kod);
end;

procedure TGenerateFluentCodeTestleri.PublicMetodAyniImzaIlePassThroughUretilir;
var
  Kod: string;
begin
  Kod := TRadFluent.GenerateCode(TDenemeSinifi);
  Assert.IsTrue(Kod.Contains('procedure Calistir(const aParam: string);'),
    'Calistir pass-through imzası üretilmemiş: ' + Kod);
  Assert.IsTrue(Kod.Contains('FInstance.Calistir(aParam);'),
    'Calistir gövdesi FInstance''a yönlendirmiyor: ' + Kod);
  Assert.IsTrue(Kod.Contains('function DegerAl(const arg: Integer): Integer;'),
    'DegerAl pass-through imzası üretilmemiş: ' + Kod);
  Assert.IsTrue(Kod.Contains('Result := FInstance.DegerAl(arg);'),
    'DegerAl gövdesi FInstance''a yönlendirmiyor: ' + Kod);
end;

procedure TGenerateFluentCodeTestleri.GenerikArrayParametreliMetodDaUretilir;
var
  Kod: string;
begin
  // Kullanıcının orijinal DegerAl(arg:TArray<TValue>):Tvalue örneğiyle aynı desen —
  // RTTI'nin TArray<TValue>/TValue için ürettiği tip adının gerçekten DERLENEBİLİR
  // olup olmadığını (bu testin kendisinin derlenmiş/geçmiş olması) doğrular.
  Kod := TRadFluent.GenerateCode(TDenemeSinifi);
  Assert.IsTrue(Kod.Contains('DegerAlGenerik'),
    'DegerAlGenerik hiç üretilmemiş: ' + Kod);
  // RTTI, TArray<TValue> için TAM NİTELİKLİ adı üretiyor (System.Rtti.TValue) — bu hâlâ
  // geçerli/derlenebilir Pascal'dır, sadece kısaltılmamış.
  Assert.IsTrue(Kod.Contains('function DegerAlGenerik(const arg: TArray<System.Rtti.TValue>): TValue;'),
    'DegerAlGenerik imzası beklenen metinle üretilmemiş: ' + Kod);
  Assert.IsTrue(Kod.Contains('Result := FInstance.DegerAlGenerik(arg);'),
    'DegerAlGenerik gövdesi FInstance''a yönlendirmiyor: ' + Kod);
end;

procedure TGenerateFluentCodeTestleri.AyniIsimliOverloadMetodlaraOverloadEklenir;
var
  Kod: string;
  SayimIndex, Bulunan: Integer;
begin
  Kod := TRadFluent.GenerateCode(TDenemeSinifi);

  Bulunan := 0;
  SayimIndex := Kod.IndexOf('procedure Coklu(');
  while SayimIndex >= 0 do
  begin
    Inc(Bulunan);
    SayimIndex := Kod.IndexOf('procedure Coklu(', SayimIndex + 1);
  end;
  // Interface + impl class tanımında (gövdeler hariç, çünkü gövdede 'overload;' yazılmaz)
  // ikişer kez, yani en az 4 kez 'procedure Coklu(' geçmeli.
  Assert.IsTrue(Bulunan >= 4, Format('Coklu overload''ları beklenen sıklıkta üretilmemiş (%d bulundu): %s', [Bulunan, Kod]));
  Assert.IsTrue(Kod.Contains('procedure Coklu(const aDeger: Integer); overload;'),
    'Coklu(Integer) overload'' işaretiyle üretilmemiş: ' + Kod);
  Assert.IsTrue(Kod.Contains('procedure Coklu(const aDeger: string); overload;'),
    'Coklu(string) overload'' işaretiyle üretilmemiş: ' + Kod);
end;

procedure TGenerateFluentCodeTestleri.AsInstanceHerZamanUretilir;
var
  Kod: string;
begin
  Kod := TRadFluent.GenerateCode(TDenemeSinifi);
  Assert.IsTrue(Kod.Contains('function AsInstance: TDenemeSinifi;'),
    'AsInstance imzası üretilmemiş: ' + Kod);
  Assert.IsTrue(Kod.Contains('Result := FInstance;'),
    'AsInstance gövdesi FInstance''ı döndürmüyor: ' + Kod);
end;

procedure TGenerateFluentCodeTestleri.AutoFreeParametresiVeDestructorUretilir;
var
  Kod: string;
begin
  Kod := TRadFluent.GenerateCode(TDenemeSinifi);
  Assert.IsTrue(Kod.Contains('constructor Create(AInstance: TDenemeSinifi; AAutoFree: Boolean = False);'),
    'Constructor''a AAutoFree parametresi eklenmemiş: ' + Kod);
  Assert.IsTrue(Kod.Contains('destructor Destroy; override;'),
    'Destructor tanımı üretilmemiş: ' + Kod);
  Assert.IsTrue(Kod.Contains('if FAutoFree then') and Kod.Contains('FInstance.Free;'),
    'Destructor gövdesi AutoFree kontrolüyle FInstance.Free çağırmıyor: ' + Kod);
end;

procedure TGenerateFluentCodeTestleri.IndeksliPropertyIcinIndexParametreliSetGetUretilir;
var
  Kod: string;
begin
  Kod := TRadFluent.GenerateCode(TSalYaziciSinifi);
  Assert.IsTrue(Kod.Contains('function SetOge(Index: Integer; const aValue: string): ISalYaziciSinifi;'),
    'İndeksli property (Oge) için index parametreli Set üretilmemiş: ' + Kod);
  Assert.IsTrue(Kod.Contains('function GetOge(Index: Integer): string;'),
    'İndeksli property (Oge) için index parametreli Get üretilmemiş: ' + Kod);
  Assert.IsTrue(Kod.Contains('FInstance.Oge[Index] := aValue;'),
    'SetOge gövdesi FInstance.Oge[Index]''e yazmıyor: ' + Kod);
  Assert.IsTrue(Kod.Contains('Result := FInstance.Oge[Index];'),
    'GetOge gövdesi FInstance.Oge[Index]''den okumuyor: ' + Kod);
end;

type
  [TestFixture]
  TRadYaziTestleri = class
  public
    [Test]
    procedure Sifir;
    [Test]
    procedure Birler_Onlar_Yuzler;
    [Test]
    procedure BirBin_BinDenir_BirMilyon_BirDenir;
    [Test]
    procedure Buyuk_Sayilar;
    [Test]
    procedure Tutar_Kurusla;
    [Test]
    procedure Tutar_KurussuzVeYalnizKurus;
    [Test]
    procedure Tutar_YuvarlamaVeNegatif;
    [Test]
    procedure Tutar_KucukBirimsizPara;
  end;

procedure TRadYaziTestleri.Sifir;
begin
  Assert.AreEqual('Sıfır', TRadYazi.Sayi(0));
end;

procedure TRadYaziTestleri.Birler_Onlar_Yuzler;
begin
  Assert.AreEqual('Yedi', TRadYazi.Sayi(7));
  Assert.AreEqual('On', TRadYazi.Sayi(10));
  Assert.AreEqual('Kırk İki', TRadYazi.Sayi(42));
  Assert.AreEqual('Yüz', TRadYazi.Sayi(100));
  Assert.AreEqual('Yüz Bir', TRadYazi.Sayi(101));
  Assert.AreEqual('İki Yüz Elli', TRadYazi.Sayi(250));
  Assert.AreEqual('Dokuz Yüz Doksan Dokuz', TRadYazi.Sayi(999));
end;

procedure TRadYaziTestleri.BirBin_BinDenir_BirMilyon_BirDenir;
begin
  Assert.AreEqual('Bin', TRadYazi.Sayi(1000));
  Assert.AreEqual('Bin İki Yüz Elli', TRadYazi.Sayi(1250));
  Assert.AreEqual('İki Bin', TRadYazi.Sayi(2000));
  Assert.AreEqual('Yüz Bir Bin', TRadYazi.Sayi(101000));
  Assert.AreEqual('Bir Milyon', TRadYazi.Sayi(1000000));
  Assert.AreEqual('Bir Milyon Bin', TRadYazi.Sayi(1001000));
end;

procedure TRadYaziTestleri.Buyuk_Sayilar;
begin
  Assert.AreEqual('İki Milyar Üç Yüz Milyon Kırk Beş', TRadYazi.Sayi(2300000045));
  Assert.AreEqual('Yedi', TRadYazi.Sayi(-7), 'negatifte mutlak değer');
end;

procedure TRadYaziTestleri.Tutar_Kurusla;
begin
  Assert.AreEqual('Bin İki Yüz Elli TL Elli Kr', TRadYazi.Tutar(1250.50, 2, 'TL', 'Kr'));
  Assert.AreEqual('Bir TL Bir Kr', TRadYazi.Tutar(1.01, 2, 'TL', 'Kr'));
end;

procedure TRadYaziTestleri.Tutar_KurussuzVeYalnizKurus;
begin
  Assert.AreEqual('Yüz TL', TRadYazi.Tutar(100, 2, 'TL', 'Kr'));
  Assert.AreEqual('Elli Kr', TRadYazi.Tutar(0.50, 2, 'TL', 'Kr'));
  Assert.AreEqual('Sıfır TL', TRadYazi.Tutar(0, 2, 'TL', 'Kr'));
end;

procedure TRadYaziTestleri.Tutar_YuvarlamaVeNegatif;
begin
  Assert.AreEqual('On İki Kr', TRadYazi.Tutar(0.1249, 2, 'TL', 'Kr'));
  Assert.AreEqual('On Üç Kr', TRadYazi.Tutar(0.125, 2, 'TL', 'Kr'));
  Assert.AreEqual('İki TL', TRadYazi.Tutar(1.996, 2, 'TL', 'Kr'), 'kuruş 100''e yuvarlanırsa liraya eklenir');
  Assert.AreEqual('Beş TL', TRadYazi.Tutar(-5, 2, 'TL', 'Kr'));
end;

procedure TRadYaziTestleri.Tutar_KucukBirimsizPara;
begin
  Assert.AreEqual('Yüz Yen', TRadYazi.Tutar(100.40, 0, 'Yen', ''));
end;

{ SRC-17: TRadConvert.CurrencyFormat — simgenin içindeki biçim karakterleri (# 0 ; " ' E+) literal kalmalı. }
type
  [TestFixture]
  TCurrencyFormatTests = class
  public
    [Test] procedure SimgeBicimKarakteriIcerse_AynenYazilir;
    [Test] procedure OlaganSimge_Degismez;
  end;

procedure TCurrencyFormatTests.SimgeBicimKarakteriIcerse_AynenYazilir;
var
  LMask: string;
begin
  LMask := TRadConvert.CurrencyFormat(2, 'CO#');
  Assert.Contains(FormatFloat(LMask, 1234.5), 'CO#', LMask);
  Assert.Contains(FormatFloat(LMask, -1234.5), 'CO#', LMask);
  LMask := TRadConvert.CurrencyFormat(0, 'A;0');
  Assert.Contains(FormatFloat(LMask, 7), 'A;0', LMask);
end;

procedure TCurrencyFormatTests.OlaganSimge_Degismez;
begin
  Assert.Contains(FormatFloat(TRadConvert.CurrencyFormat(2, 'TL'), 1234.5), 'TL');
end;

initialization
  TDUnitX.RegisterTestFixture(TCurrencyFormatTests);
  TDUnitX.RegisterTestFixture(TGenerateFluentCodeTestleri);
  TDUnitX.RegisterTestFixture(TRadYaziTestleri);

end.
