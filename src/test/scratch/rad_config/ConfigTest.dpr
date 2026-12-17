program ConfigTest;

{$APPTYPE CONSOLE}

{ TRadConfig sondasi: Get overload'lari, alt nesne omru, kayit/yukleme, bozuk dosya. }

uses
  Winapi.Windows,
  System.SysUtils,
  System.Classes,
  System.IOUtils,
  rad.core   in '..\..\..\core\rad.core.pas',
  rad.config in '..\..\..\core\rad.config.pas';

type
  TDepoOptions = class(TRadOptions)
  private
    FDepoAdi: string;
  public
    class var Made, Freed: Integer;
    constructor Create; override;
    destructor Destroy; override;
  published
    property DepoAdi: string read FDepoAdi write FDepoAdi;
  end;

  TConfigGenel = class(TRadConfig)
  private
    FDepo: TDepoOptions;
  published
    property Depo: TDepoOptions read FDepo write FDepo;
  end;

  { Kayit surerken dosyayi okur; bos ya da yarim icerik gorurse sayar. Okuma tum paylasim
    bayraklariyla acilir: kaydin yeniden adlandirmasini engellemesin. }
  TYirtikOkur = class(TThread)
  private
    FYol: string;
  protected
    procedure Execute; override;
  public
    Okuma, Yirtik: Integer;
    constructor Create(const AYol: string);
  end;

var
  GOk, GFail: Integer;
  GFile: string;

constructor TDepoOptions.Create;
begin
  inherited;
  Inc(Made);
end;

destructor TDepoOptions.Destroy;
begin
  Inc(Freed);
  inherited;
end;

constructor TYirtikOkur.Create(const AYol: string);
begin
  FYol := AYol;
  inherited Create(False);
end;

procedure TYirtikOkur.Execute;
var
  LH: THandle;
  LBuf: TBytes;
  LOkunan: DWORD;
  LBoy: Integer;
begin
  SetLength(LBuf, 4 * 1024 * 1024);
  while not Terminated do
  begin
    LH := CreateFile(PChar(FYol), GENERIC_READ, FILE_SHARE_READ or FILE_SHARE_WRITE or FILE_SHARE_DELETE,
      nil, OPEN_EXISTING, 0, 0);
    if LH = INVALID_HANDLE_VALUE then
      Continue;
    try
      if not ReadFile(LH, LBuf[0], Length(LBuf), LOkunan, nil) then
        Continue;
    finally
      CloseHandle(LH);
    end;
    Inc(Okuma);
    LBoy := LOkunan;
    while (LBoy > 0) and (LBuf[LBoy - 1] <= 32) do
      Dec(LBoy);
    if (LBoy = 0) or (LBuf[LBoy - 1] <> Ord('}')) then
      Inc(Yirtik);
  end;
end;

procedure Chk(ADogru: Boolean; const AMesaj: string);
begin
  if ADogru then
  begin
    Inc(GOk);
    Writeln('  [GECTI] ', AMesaj);
  end
  else
  begin
    Inc(GFail);
    Writeln('  [KALDI] ', AMesaj);
  end;
end;

procedure DosyaSil;
begin
  if TFile.Exists(GFile) then
    TFile.Delete(GFile);
end;

procedure GetOverloadlari;
var
  LAyar: TConfigGenel;
begin
  Writeln;
  Writeln('=== Get overload''lari ===');
  DosyaSil;
  LAyar := TConfigGenel.Create;
  try
    Chk(LAyar.Get('yok', 'x') = 'x', '01 string varsayilani');
    Chk(LAyar.Get('yok', 5) = 5, '02 Integer literali belirsiz degil');
    Chk(LAyar.Get('yok', Int64(7)) = 7, '03 Int64');
    Chk(LAyar.Get('yok', True), '04 Boolean');
    Chk(LAyar.Get('yok', 1.5) = 1.5, '05 Double literali belirsiz degil');
    Chk(LAyar.GetDateTime('yok', 2.0) = 2.0, '06 GetDateTime');
    LAyar.SetV('adi', 'Emrah').SetV('n', 7);
    Chk(LAyar.Get('adi', '') = 'Emrah', '07 SetV/Get string');
    Chk(LAyar.Get('n', 0) = 7, '08 SetV/Get Integer, zincirleme');
    Chk(LAyar.SetJson('x', '{"a":1}') = LAyar, '09 SetJson Self dondurur');
  finally
    LAyar.Free;
  end;
end;

procedure OmurVeKayit;
var
  LAyar: TConfigGenel;
begin
  Writeln;
  Writeln('=== Alt nesne omru, kayit, yukleme ===');
  DosyaSil;
  TDepoOptions.Made := 0;
  TDepoOptions.Freed := 0;
  LAyar := TConfigGenel.Create;
  Chk(TDepoOptions.Made = 1, '10 alt nesne bir kez yaratildi');
  LAyar.SetV('adi', 'Emrah');
  LAyar.Depo.DepoAdi := 'Merkez';
  LAyar.Json.Item['kayip'] := 'x';
  Chk(Pos('kayip', LAyar.Json.ToString) = 0, '11 Json anlik goruntu: yazma kaybolur');
  Chk(Pos('Merkez', LAyar.Json.ToString) > 0, '12 Json yayinlanmis alani icerir');
  Chk(LAyar.SaveIfNeeded, '14 SaveIfNeeded kaydeder');
  LAyar.Free;
  Chk(TDepoOptions.Freed = 1, '13 alt nesne bir kez yikildi (Free hatasiz)');
  Chk(TFile.Exists(GFile), '14b dosya yazildi');
  LAyar := TConfigGenel.Create;
  try
    Chk(LAyar.Get('adi', '') = 'Emrah', '15 yeniden yukleme: serbest anahtar');
    Chk(LAyar.Depo.DepoAdi = 'Merkez', '16 yeniden yukleme: alt nesne');
  finally
    LAyar.Free;
  end;
end;

procedure FreeKaydetmez;
var
  LAyar: TConfigGenel;
begin
  Writeln;
  Writeln('=== Free tek basina KAYDETMEZ (acik SaveIfNeeded gerekir) ===');
  DosyaSil;
  LAyar := TConfigGenel.Create;
  LAyar.SetV('adi', 'x');
  LAyar.Free;
  Chk(not TFile.Exists(GFile), '20 SaveIfNeeded cagrilmadan Free dosya yazmaz');
end;

procedure BozukDosya;
var
  LAyar: TConfigGenel;
  LHata: Boolean;
begin
  Writeln;
  Writeln('=== Bozuk / bos dosya ===');
  TFile.WriteAllText(GFile, '{ bozuk json "');
  LHata := False;
  try
    LAyar := TConfigGenel.Create;
    LAyar.Free;
  except
    on ERadConfig do
      LHata := True;
  end;
  Chk(LHata, '17 bozuk dosya ERadConfig firlatir');
  Chk(TFile.ReadAllText(GFile) = '{ bozuk json "', '18 bozuk dosyanin uzerine yazilmadi');

  TFile.WriteAllText(GFile, '');
  LHata := False;
  try
    LAyar := TConfigGenel.Create;
    LAyar.Free;
  except
    LHata := True;
  end;
  Chk(not LHata, '19 bos dosya sorunsuz acilir');
end;

{ SRC-10: bir dosyanın biçimi sonrakine taşınmamalı. SRC-11: var olan ama okunamayan dosyayı doğrudan
  LoadFromFile ile açmak yazma hedefini o dosyaya çevirmemeli (sonraki kayıt üzerine yazardı). }
procedure BicimVeHedef;
var
  LAyar: TConfigGenel;
  LIni, LJson, LBozuk: string;
begin
  Writeln;
  Writeln('=== Bicim ve yazma hedefi ===');
  DosyaSil;
  LIni := ChangeFileExt(GFile, '.bicim.ini');
  LJson := ChangeFileExt(GFile, '.bicim.json');
  LBozuk := ChangeFileExt(GFile, '.bozuk.json');
  TFile.WriteAllText(LIni, '[Main]' + sLineBreak + 'Depo.DepoAdi=ini' + sLineBreak);
  TFile.WriteAllText(LJson, '{"Depo":{"DepoAdi":"json"}}');
  TFile.WriteAllText(LBozuk, '{ bozuk json "');
  LAyar := TConfigGenel.Create;
  try
    Chk(LAyar.LoadFromFile(LIni), '21 INI okunur');
    Chk(LAyar.LoadFromFile(LJson), '22 JSON okunur');
    LAyar.Depo.DepoAdi := 'yeni';
    LAyar.SaveIfNeeded;
    Chk(TFile.ReadAllText(LJson).TrimLeft.StartsWith('{'), '23 JSON dosyasi JSON olarak kaydedilir (onceki INI bicimi tasinmaz)');
    Chk(not LAyar.LoadFromFile(LBozuk), '24 bozuk dosya False doner');
    LAyar.Depo.DepoAdi := 'bir daha';
    LAyar.SaveIfNeeded;
    Chk(TFile.ReadAllText(LBozuk) = '{ bozuk json "', '25 okunamayan dosyanin uzerine yazilmadi');
    Chk(TFile.ReadAllText(LJson).Contains('bir daha'), '26 kayit onceki gecerli dosyaya gider');
  finally
    LAyar.Free;
    TFile.Delete(LIni);
    TFile.Delete(LJson);
    TFile.Delete(LBozuk);
  end;
end;

{ Okunamayan dosyadan sonra gecerli dosya yuklenince kayit yeniden acilmali. Bayrak hic temizlenmiyordu:
  SaveIfNeeded sessizce False donuyordu, ayarlar diske hic yazilmiyordu. }
procedure BozukSonrasiKayit;
var
  LAyar: TConfigGenel;
  LYol, LIyi: string;
  LHata: Boolean;
begin
  Writeln;
  Writeln('=== Bozuk dosyadan sonra kayit ===');
  DosyaSil;
  LYol := ChangeFileExt(GFile, '.sonra.json');
  LIyi := ChangeFileExt(GFile, '.iyi.json');
  TFile.WriteAllText(LYol, '{ bozuk json "');
  LAyar := TConfigGenel.Create;
  try
    LHata := False;
    try
      LAyar.FileName := LYol;
    except
      on ERadConfig do
        LHata := True;
    end;
    Chk(LHata, '27 bozuk dosya ERadConfig');
    TFile.WriteAllText(LYol, '{"Depo":{"DepoAdi":"duzeldi"}}');
    Chk(LAyar.LoadFromFile(LYol), '28 duzeltilen dosya okunur');
    LAyar.Depo.DepoAdi := 'yeni deger';
    Chk(LAyar.SaveIfNeeded, '29 duzeltilen dosyaya yeniden kaydeder');
    Chk(TFile.ReadAllText(LYol).Contains('yeni deger'), '30 deger diske yazildi');
    TFile.WriteAllText(LYol, '{ bozuk json "');
    try
      LAyar.FileName := LYol;
    except
      on ERadConfig do ;
    end;
    LAyar.FileName := LIyi;
    LAyar.Depo.DepoAdi := 'baska dosya';
    Chk(LAyar.SaveIfNeeded and TFile.ReadAllText(LIyi).Contains('baska dosya'),
      '31 FileName gecerli dosyaya donunce kayit acilir');
  finally
    LAyar.Free;
    TFile.Delete(LYol);
    if TFile.Exists(LIyi) then
      TFile.Delete(LIyi);
  end;
end;

{ Yanlis tipte deger varsayilana duser; yalniz donusum hatasi yakalanir (EVariantError, ESynVariant). }
procedure YanlisTip;
var
  LAyar: TConfigGenel;
begin
  Writeln;
  Writeln('=== Yanlis tipte deger ===');
  DosyaSil;
  LAyar := TConfigGenel.Create;
  try
    LAyar.SetV('s', 'abc');
    LAyar.SetV('buyuk', Int64($7FFFFFFFFF));
    LAyar.SetJson('o', '{"a":1}');
    Chk(LAyar.Get('s', 5) = 5, '32 metin -> Integer varsayilan');
    Chk(LAyar.Get('s', Int64(6)) = 6, '33 metin -> Int64 varsayilan');
    Chk(LAyar.Get('s', 1.5) = 1.5, '34 metin -> Double varsayilan');
    Chk(LAyar.Get('s', True), '35 metin -> Boolean varsayilan');
    Chk(LAyar.GetDateTime('s', 2.0) = 2.0, '36 metin -> TDateTime varsayilan');
    Chk(LAyar.Get('buyuk', 7) = 7, '37 tasan Int64 -> Integer varsayilan');
    Chk(LAyar.Get('o', 8) = 8, '38 nesne -> Integer varsayilan (ESynVariant)');
    Chk(not LAyar.Get('o', False), '39 nesne -> Boolean varsayilan (ESynVariant)');
  finally
    LAyar.Free;
  end;
end;

{ RLC-12: kayit dosyayi kesip yeniden yaziyordu; arada cokme ya da okuma bos/yarim dosya gorur.
  Gecici dosyaya yazip yerine tasimak bunu kapatir: okur hep eski ya da yeni tam dosyayi gorur. }
procedure AtomikKayit;
var
  LAyar: TConfigGenel;
  LOkur: TYirtikOkur;
  LYuk: string;
  I, LBasarili: Integer;
begin
  Writeln;
  Writeln('=== Atomik kayit ===');
  DosyaSil;
  LYuk := StringOfChar('x', 512 * 1024);
  LAyar := TConfigGenel.Create;
  try
    LAyar.SetV('yuk', LYuk);
    Chk(LAyar.SaveIfNeeded, '40 ilk kayit');
    LBasarili := 0;
    LOkur := TYirtikOkur.Create(GFile);
    try
      for I := 1 to 200 do
      begin
        LAyar.SetV('i', Int64(I));
        if LAyar.SaveIfNeeded then
          Inc(LBasarili);
      end;
    finally
      LOkur.Terminate;
      LOkur.WaitFor;
      Writeln(Format('  okuma=%d yirtik=%d kayit=%d/200', [LOkur.Okuma, LOkur.Yirtik, LBasarili]));
      Chk(LOkur.Okuma > 0, '41 okur dosyayi okudu');
      Chk(LOkur.Yirtik = 0, '42 okur hic bos ya da yarim dosya gormedi');
      LOkur.Free;
    end;
    LAyar.SetV('i', Int64(1000));
    Chk(LAyar.SaveIfNeeded, '43 okur yokken kayit basarili');
    Chk(TFile.ReadAllText(GFile).Contains('1000'), '44 son deger dosyada');
    Chk(Length(TDirectory.GetFiles(ExtractFilePath(GFile), ExtractFileName(GFile) + '*.tmp')) = 0,
      '45 gecici dosya kalmadi');
  finally
    LAyar.Free;
  end;
end;

{ /yaz <dosya>: oldurulene kadar buyuk bir ayari tekrar tekrar kaydeder (cokme sondasi). }
procedure YazarDongusu(const AYol: string);
var
  LAyar: TConfigGenel;
  I: Int64;
begin
  LAyar := TConfigGenel.Create;
  try
    LAyar.FileName := AYol;
    LAyar.SetV('yuk', StringOfChar('y', 16 * 1024 * 1024));
    I := 0;
    while True do
    begin
      Inc(I);
      LAyar.SetV('i', I);
      LAyar.SaveIfNeeded;
    end;
  finally
    LAyar.Free;
  end;
end;

function TamJson(const AYol: string): Boolean;
var
  LBytes: TBytes;
  LBoy: Integer;
begin
  LBytes := TFile.ReadAllBytes(AYol);
  LBoy := Length(LBytes);
  while (LBoy > 0) and (LBytes[LBoy - 1] <= 32) do
    Dec(LBoy);
  Result := (LBoy > 16 * 1024 * 1024) and (LBytes[LBoy - 1] = Ord('}'));
end;

{ RLC-12: yazan surec kayit ortasinda olurse dosya bos/yarim kalmamali (cokme, elektrik kesintisi). }
procedure CokmeSonrasiDosya;
const
  TUR = 30;
var
  LYol, LKomut: string;
  LSi: TStartupInfo;
  LPi: TProcessInformation;
  K, LYirtik, LVar: Integer;
begin
  Writeln;
  Writeln('=== Kayit ortasinda olen surec ===');
  LYol := ChangeFileExt(GFile, '.cokme.json');
  LYirtik := 0;
  LVar := 0;
  for K := 1 to TUR do
  begin
    LKomut := Format('"%s" /yaz "%s"', [ParamStr(0), LYol]);
    UniqueString(LKomut);
    FillChar(LSi, SizeOf(LSi), 0);
    LSi.cb := SizeOf(LSi);
    if not CreateProcess(nil, PChar(LKomut), nil, nil, False, 0, nil, nil, LSi, LPi) then
      RaiseLastOSError;
    try
      Sleep(600 + K * 37);
      TerminateProcess(LPi.hProcess, 9);
      WaitForSingleObject(LPi.hProcess, 10000);
    finally
      CloseHandle(LPi.hThread);
      CloseHandle(LPi.hProcess);
    end;
    if TFile.Exists(LYol) then
    begin
      Inc(LVar);
      if not TamJson(LYol) then
        Inc(LYirtik);
    end;
  end;
  Writeln(Format('  tur=%d dosya=%d yirtik=%d', [TUR, LVar, LYirtik]));
  Chk(LVar > 0, '46 olen surec dosyayi en az bir kez yazmisti');
  Chk(LYirtik = 0, '47 olen surecin dosyasi hic bos ya da yarim kalmadi');
  if TFile.Exists(LYol) then
    TFile.Delete(LYol);
  for LKomut in TDirectory.GetFiles(ExtractFilePath(LYol), ExtractFileName(LYol) + '*') do
    TFile.Delete(LKomut);
end;

begin
  if ParamStr(1) = '/yaz' then
  begin
    YazarDongusu(ParamStr(2));
    Exit;
  end;
  GOk := 0;
  GFail := 0;
  GFile := ChangeFileExt(ParamStr(0), '.setting.json');
  try
    GetOverloadlari;
    OmurVeKayit;
    FreeKaydetmez;
    BozukDosya;
    BicimVeHedef;
    BozukSonrasiKayit;
    YanlisTip;
    AtomikKayit;
    CokmeSonrasiDosya;
  except
    on E: Exception do
    begin
      Inc(GFail);
      Writeln('  [PATLADI] ', E.ClassName, ': ', E.Message);
    end;
  end;
  DosyaSil;
  Writeln;
  Writeln(Format('SONUC: %d gecti, %d kaldi.', [GOk, GFail]));
  if GFail > 0 then
    ExitCode := 1;
end.
