program HelpDbJsonTest;

{$APPTYPE CONSOLE}

{ Help.DB TDataSetHelper._ToJSONObject / _FromJson: metin alanı JSON dizgesi olarak (çift tırnaklı,
  kaçışlı) yazılmalı, çıktı katı bir JSON ayrıştırıcısından geçmeli ve geri okununca aynı değer gelmeli.
  2026-11-07'ye kadar metin tırnaksız yazılıyordu (AddJsonEscapeString tırnak eklemez). }

uses
  System.SysUtils,
  System.Variants,
  System.DateUtils,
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

// Probe top level: report the failure as text so the remaining checks still run.
function SqlStr(AType: TFieldType; const AValue: Variant; AInc: Integer): string;
begin
  try
    Result := FieldToSqlStr(AType, AValue, AInc);
  except
    on E: Exception do
      Result := E.ClassName + ': ' + E.Message;
  end;
end;

// rad.db builds BETWEEN's upper bound with AInc = 1; adding to the day field made '2026-01-32'.
procedure FieldToSqlStrKontrol;
begin
  Kontrol(SqlStr(ftDate, EncodeDate(2026, 1, 31), 1) = '''2026-02-01''', '7 ay sonu +1 gun sonraki aya gecer');
  Kontrol(SqlStr(ftDate, EncodeDate(2026, 12, 31), 1) = '''2027-01-01''', '8 yil sonu +1 gun');
  Kontrol(SqlStr(ftDateTime, EncodeDateTime(2026, 2, 28, 14, 5, 9, 0), 1) = '''2026-03-01 14:05:09''',
    '9 tarih-saat +1 gun');
  Kontrol(SqlStr(ftDate, EncodeDate(2026, 5, 10), 0) = '''2026-05-10''', '10 artis yoksa ayni gun');
  Writeln('  ay sonu: ', SqlStr(ftDate, EncodeDate(2026, 1, 31), 1));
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
  FieldToSqlStrKontrol;
  if Hata = 0 then
    Writeln('SONUC: GECTI')
  else
    Writeln('SONUC: ', Hata, ' HATA');
  ExitCode := Hata;
end.
