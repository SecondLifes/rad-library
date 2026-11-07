program HelpDbJsonTest;

{$APPTYPE CONSOLE}

{ Help.DB TDataSetHelper._ToJSONObject / _FromJson: metin alanı JSON dizgesi olarak (çift tırnaklı,
  kaçışlı) yazılmalı, çıktı katı bir JSON ayrıştırıcısından geçmeli ve geri okununca aynı değer gelmeli.
  2026-11-07'ye kadar metin tırnaksız yazılıyordu (AddJsonEscapeString tırnak eklemez). }

uses
  System.SysUtils,
  System.Variants,
  Data.DB,
  Datasnap.DBClient,
  MidasLib,
  mormot.core.base,
  mormot.core.json,
  mormot.core.unicode,
  mormot.core.variants,
  help.DB in '..\..\..\core\help.DB.pas';

var
  Hata: Integer = 0;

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
  Result.FieldDefs.Add('ad', ftString, 40);
  Result.FieldDefs.Add('sayi', ftInteger);
  Result.FieldDefs.Add('bos', ftString, 10);
  Result.CreateDataSet;
end;

var
  T, G: TClientDataSet;
  J: RawUtf8;
  D: TDocVariantData;
begin
  T := Tablo;
  G := Tablo;
  try
    T.Append;
    T.FieldByName('ad').AsString := 'a"b\c Ğü';
    T.FieldByName('sayi').AsInteger := 7;
    T.Post;
    J := T._ToJSONObject;
    Writeln('  JSON ', Utf8ToString(J));
    Kontrol(D.InitJson(J, JSON_OPTIONS_FAST_STRICT), '1 katı JSON olarak ayrışır');
    Kontrol(D.U['ad'] = StringToUtf8('a"b\c Ğü'), '2 metin değeri aynen okunur');
    Kontrol(D.I['sayi'] = 7, '3 sayı değeri');
    Kontrol(Pos('"bos":""', Utf8ToString(J)) > 0, '4 boş metin "" yazılır');
    Kontrol(Pos('"sayi"', Utf8ToString(T._ToJSONObject(['sayi']))) = 0, '5 dışlanan alan yazılmaz');
    G.Append;
    G._FromJson(J);
    G.Post;
    Kontrol(G.FieldByName('ad').AsString = 'a"b\c Ğü', '6 _FromJson geri okur');
  finally
    G.Free;
    T.Free;
  end;
  if Hata = 0 then
    Writeln('SONUC: GECTI')
  else
    Writeln('SONUC: ', Hata, ' HATA');
  ExitCode := Hata;
end.
