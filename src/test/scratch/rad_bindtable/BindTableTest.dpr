program BindTableTest;

{$APPTYPE CONSOLE}

{ Help.DB TBindTable: BindDBField verilen published property'ler, property'nin "index" değeri sırasıyla
  FFields'e bağlanır; TBindTable türünden published alt nesneler otomatik yaratılıp serbest bırakılır.
  Veri kümesi kapanıp açılınca (alanlar yeniden yaratılır) eski TField'a erişilmez. }

uses
  System.SysUtils,
  Data.DB,
  Datasnap.DBClient,
  MidasLib,
  help.DB in '..\..\..\core\help.DB.pas';

type
  TAdres = class(TBindTable)
  public
    destructor Destroy; override;
  published
    [BindDBFieldType(ftString, 'sehir', '', 20)]
    property Sehir: string index 0 read StrGet write StrSet;
  end;

  TKisi = class(TBindTable)
  private
    FAdres: TAdres;
  published
    // Bildirim sırası index sırasından farklı: eşleme index'e göre olmalı.
    [BindDBField('ad')]
    property Ad: string index 2 read StrGet write StrSet;
    [BindDBFieldType(ftString, 'kod', 'K0', 10)]
    property Kod: string index 0 read StrGet write StrSet;
    property Adres: TAdres read FAdres;
  end;

  TIndekssiz = class(TBindTable)
  private
    FX: string;
  published
    [BindDBField('ad')]
    property Ad: string read FX write FX;
  end;

  TCiftIndeks = class(TBindTable)
  published
    [BindDBField('ad')]
    property Ad: string index 0 read StrGet write StrSet;
    [BindDBField('kod')]
    property Kod: string index 0 read StrGet write StrSet;
  end;

  TYanlisAlan = class(TBindTable)
  published
    [BindDBField('yok_boyle_alan')]
    property Yok: string index 0 read StrGet write StrSet;
  end;

var
  Hata: Integer = 0;
  AdresSilinen: Integer = 0;

destructor TAdres.Destroy;
begin
  Inc(AdresSilinen);
  inherited;
end;

procedure Kontrol(AKosul: Boolean; const AAd: string);
begin
  if AKosul then
    Writeln('  OK   ', AAd)
  else
  begin
    Writeln('  HATA ', AAd);
    Inc(Hata);
  end;
end;

function Tablo: TClientDataSet;
begin
  Result := TClientDataSet.Create(nil);
  Result.FieldDefs.Add('kod', ftString, 10);
  Result.FieldDefs.Add('ad', ftString, 40);
  Result.FieldDefs.Add('sehir', ftString, 20);
  Result.CreateDataSet;
  Result.AppendRecord(['K1', 'Ali', 'Bursa']);
end;

/// AProc bir istisna fırlatmalı ve mesajı AParca içermeli.
procedure Firlatmali(const AAd, AParca: string; AProc: TProc);
begin
  try
    AProc;
    Kontrol(False, AAd + ' (istisna gelmedi)');
  except
    on E: Exception do
      Kontrol(Pos(AParca, E.Message) > 0, AAd + ' -> ' + E.ClassName + ': ' + E.Message);
  end;
end;

/// Kapatınca serbest kalan TField bloklarını doldurur: yeniden açılan veri kümesinin alanları başka
/// adreste yaratılır, eski işaretçi bu sahte (veri kümesiz) alanlara düşer. Bellek yöneticisi bloğu
/// aynı adrese geri verirse bayat işaretçi tesadüfen çalışırdı (Win64'te ölçüldü).
/// Dolgu nesneleri okumalar bitene kadar yaşamalı; çağıran ADolgu'yu sonra serbest bırakır.
procedure KapatAc(T: TClientDataSet; var ADolgu: TArray<TObject>);
var
  I: Integer;
begin
  T.Close;
  SetLength(ADolgu, 32);
  for I := 0 to High(ADolgu) do
    ADolgu[I] := TStringField.Create(nil);
  T.Open;
end;

procedure TemelTestler(T: TClientDataSet);
var
  K: TKisi;
  LDolgu: TArray<TObject>;
  LNesne: TObject;
begin
  K := TKisi.Create(T);
  try
    Kontrol(K.Kod = 'K1', '1 index 0 -> kod');
    Kontrol(K.Ad = 'Ali', '2 index 2 -> ad (bildirim sırasından bağımsız)');
    Kontrol(K.Adres <> nil, '3 alt nesne otomatik yaratıldı');
    Kontrol((K.Adres <> nil) and (K.Adres.Owner = K), '4 alt nesnenin Owner''ı üst nesne');
    Kontrol((K.Adres <> nil) and (K.Adres.Data = T), '5 alt nesne aynı veri kümesinde');
    Kontrol((K.Adres <> nil) and (K.Adres.Sehir = 'Bursa'), '6 alt nesne alanı okunur');
    T.Edit;
    K.Ad := 'Veli';
    T.Post;
    Kontrol(T.FieldByName('ad').AsString = 'Veli', '7 yazma veri kümesine gider');
    KapatAc(T, LDolgu);
    Kontrol(K.Ad = 'Veli', '8 kapat/aç sonrası yeni alanlar okunur');
    Kontrol((K.Adres <> nil) and (K.Adres.Sehir = 'Bursa'), '9 kapat/aç sonrası alt nesne de okur');
  finally
    K.Free;
    for LNesne in LDolgu do
      LNesne.Free;
  end;
  Kontrol(AdresSilinen = 1, '10 alt nesne üstle birlikte serbest bırakıldı');
end;

/// ForEach<T>: kendisi ve alt tabloları, bildirim sırasıyla; T'nin alt sınıfları da gelir.
procedure DolasmaTestleri;
var
  K: TKisi;
  LAdlar: string;
begin
  // Veri kümesi yok: alanları attribute'lardan kurmak için dolaşma, eşleme gerektirmemeli.
  K := TKisi.Create(nil);
  try
    LAdlar := '';
    K.ForEach<BindDBField>(procedure(A: BindDBField) begin LAdlar := LAdlar + A.Name + ','; end);
    Kontrol(LAdlar = 'ad,kod,sehir,', '14 ForEach<BindDBField> kendisi + alt tablo: ' + LAdlar);
    LAdlar := '';
    K.ForEach<BindDBFieldType>(
      procedure(A: BindDBFieldType)
      begin
        // Value Variant iken Delphi onu saklamıyor, sonraki argümanlar çöp okunuyordu (2026-11-08).
        LAdlar := LAdlar + Format('%s:%d:%d:%s,', [A.Name, Ord(A.FieldType), A.Size, A.Value]);
      end);
    Kontrol(LAdlar = Format('kod:%0:d:10:K0,sehir:%0:d:20:,', [Ord(ftString)]),
      '15 ForEach<BindDBFieldType> yalnız tipliler, tip/boyut/değer doğru: ' + LAdlar);
  finally
    K.Free;
  end;
end;

procedure HataTestleri(T: TClientDataSet);
begin
  Firlatmali('11 index''siz property', 'index',
    procedure
    var X: TIndekssiz;
    begin
      // Hiçbir erişim olmasa da kurucu reddetmeli.
      X := TIndekssiz.Create(T);
      X.Free;
    end);
  Firlatmali('12 aynı index iki kez', 'index',
    procedure
    var X: TCiftIndeks;
    begin
      X := TCiftIndeks.Create(T);
      try Writeln('     ', X.Ad); finally X.Free; end;
    end);
  Firlatmali('13 veri kümesinde olmayan alan', 'yok_boyle_alan',
    procedure
    var X: TYanlisAlan;
    begin
      X := TYanlisAlan.Create(T);
      try Writeln('     ', X.Yok); finally X.Free; end;
    end);
end;

var
  T: TClientDataSet;
begin
  ReportMemoryLeaksOnShutdown := True;
  T := Tablo;
  try
    try
      TemelTestler(T);
      DolasmaTestleri;
      HataTestleri(T);
    except
      on E: Exception do
      begin
        Writeln('  HATA beklenmeyen istisna: ', E.ClassName, ': ', E.Message);
        Inc(Hata);
      end;
    end;
  finally
    T.Free;
  end;
  Writeln;
  if Hata = 0 then
    Writeln('SONUC: TAMAM')
  else
    Writeln('SONUC: ', Hata, ' HATA');
  ExitCode := Ord(Hata > 0);
end.
