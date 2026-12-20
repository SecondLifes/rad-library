unit rad.numara;

(* Telefon, IBAN, VKN ve TCKN: saklanan biçime çevirme, doğrulama ve gösterim. VCL'siz; web istemcisi aynı
   kuralları uygular (IBAN'ın geçerliliği veritabanında: fn_iban_gecerli). Saklanan biçim: telefon uluslararası,
   '+' olmadan, yalnız rakam (905555575595); IBAN boşluksuz büyük harf; VKN 10, TCKN 11 rakam. Gösterim yalnız
   ekrandır, saklanmaz. *)

interface

type
  /// <summary>Rakam yardımcıları.</summary>
  TRadNumara = class
  public
    /// <summary>Metindeki rakamlar, sırasıyla.</summary>
    class function Rakamlar(const AMetin: string): string; static;
  end;

  /// <summary>Telefon numarası (E.164, '+' olmadan saklanır).</summary>
  TRadTelefon = class
  public
    /// <summary>Yazılanı saklanan biçime çevirir. '+' ya da '00' ile başlayan numara uluslararasıdır; '0' ile ya
    /// da en çok 10 rakamla yazılan numara ulusaldır ve önüne AUlkeKodu (90 gibi) eklenir. Boş metin boş döner;
    /// ulusal numara için AUlkeKodu boşsa ya da sonuç geçerli değilse boş döner (çağıran hatayı söyler).</summary>
    class function Normalize(const AMetin, AUlkeKodu: string): string; static;
    /// <summary>Saklanan biçimde mi: 8-15 rakam, ilki 0 değil.</summary>
    class function Gecerli(const ANumara: string): Boolean; static;
    /// <summary>Gösterim: Türkiye numarası '+90 555 557 55 95', başkası '+' ve rakamlar (gruplama ülkeye göre
    /// değişir, bilinmeyen ülkede bölünmez). Saklanan biçimde olmayan metin olduğu gibi döner.</summary>
    class function Bicimle(const ANumara: string): string; static;
  end;

  /// <summary>IBAN (ISO 13616).</summary>
  /// IBAN'ın geçerliliği veritabanındadır (fn_iban_gecerli, Rad-DB): iki istemci aynı kuralı oradan alır.
  TRadIban = class
  public
    /// <summary>Boşluksuz büyük harf.</summary>
    class function Sade(const AMetin: string): string; static;
    /// <summary>Gösterim: dörderli gruplar, boşlukla.</summary>
    class function Bicimle(const AIban: string): string; static;
  end;

  /// <summary>Vergi kimlik numarası (VKN, 10 hane) ve T.C. kimlik numarası (TCKN, 11 hane).</summary>
  TRadVergiNo = class
  public
    /// <summary>VKN kontrol hanesi (GİB algoritması).</summary>
    class function VknGecerli(const AVkn: string): Boolean; static;
    /// <summary>TCKN kontrol haneleri (11 rakam, ilk hane 0 değil, 10. ve 11. hane).</summary>
    class function TcknGecerli(const ATckn: string): Boolean; static;
  end;

implementation

uses
  System.SysUtils;

const
  TrUlkeKodu = '90';   // yalnız gösterim gruplaması için; hiçbir numaraya kendiliğinden eklenmez

function YalnizRakam(const AMetin: string): Boolean;
var
  C: Char;
begin
  Result := AMetin <> '';
  for C in AMetin do
    if not CharInSet(C, ['0'..'9']) then
      Exit(False);
end;

{ TRadNumara }

class function TRadNumara.Rakamlar(const AMetin: string): string;
var
  C: Char;
begin
  Result := '';
  for C in AMetin do
    if CharInSet(C, ['0'..'9']) then
      Result := Result + C;
end;

{ TRadTelefon }

class function TRadTelefon.Normalize(const AMetin, AUlkeKodu: string): string;
var
  LMetin, LRakam: string;
begin
  LMetin := Trim(AMetin);
  LRakam := TRadNumara.Rakamlar(LMetin);
  if LRakam = '' then
    Exit('');
  if LMetin.StartsWith('+') then
    Result := LRakam
  else if LRakam.StartsWith('00') then
    Result := Copy(LRakam, 3, MaxInt)
  else if LRakam.StartsWith('0') or (Length(LRakam) <= 10) then
  begin
    // Ulusal numara: başındaki tek 0 (şehirlerarası öneki) atılır, ülke kodu eklenir.
    if not YalnizRakam(AUlkeKodu) then
      Exit('');
    if LRakam.StartsWith('0') then
      LRakam := Copy(LRakam, 2, MaxInt);
    Result := AUlkeKodu + LRakam;
  end
  else
    Result := LRakam;
  if not Gecerli(Result) then
    Result := '';
end;

class function TRadTelefon.Gecerli(const ANumara: string): Boolean;
begin
  Result := YalnizRakam(ANumara) and (Length(ANumara) in [8..15]) and (ANumara[1] <> '0');
end;

class function TRadTelefon.Bicimle(const ANumara: string): string;
begin
  if not Gecerli(ANumara) then
    Exit(ANumara);
  if ANumara.StartsWith(TrUlkeKodu) and (Length(ANumara) = 12) then
    Result := Format('+%s %s %s %s %s', [Copy(ANumara, 1, 2), Copy(ANumara, 3, 3), Copy(ANumara, 6, 3),
      Copy(ANumara, 9, 2), Copy(ANumara, 11, 2)])
  else
    Result := '+' + ANumara;
end;

{ TRadIban }

class function TRadIban.Sade(const AMetin: string): string;
begin
  Result := UpperCase(Trim(AMetin)).Replace(' ', '', [rfReplaceAll]);
end;

class function TRadIban.Bicimle(const AIban: string): string;
var
  I: Integer;
begin
  Result := '';
  for I := 1 to Length(AIban) do
  begin
    if (I > 1) and ((I - 1) mod 4 = 0) then
      Result := Result + ' ';
    Result := Result + AIban[I];
  end;
end;

{ TRadVergiNo }

class function TRadVergiNo.VknGecerli(const AVkn: string): Boolean;
var
  I, LAra, LDeger, LToplam: Integer;
begin
  Result := (Length(AVkn) = 10) and YalnizRakam(AVkn);
  if not Result then
    Exit;
  // İlk dokuz hane: t = (hane + 9 - i) mod 10, v = t * 2^(9 - i) mod 9 (t sıfır değilken v = 0 ise 9);
  // onuncu hane (10 - toplam mod 10) mod 10'dur. i sıfırdan sayılır.
  LToplam := 0;
  for I := 0 to 8 do
  begin
    LAra := (Ord(AVkn[I + 1]) - Ord('0') + 9 - I) mod 10;
    if LAra = 0 then
      Continue;
    LDeger := (LAra * (1 shl (9 - I))) mod 9;
    if LDeger = 0 then
      LDeger := 9;
    Inc(LToplam, LDeger);
  end;
  Result := (10 - LToplam mod 10) mod 10 = Ord(AVkn[10]) - Ord('0');
end;

class function TRadVergiNo.TcknGecerli(const ATckn: string): Boolean;
var
  D: array[1..11] of Integer;
  I, LTek, LCift, LToplam: Integer;
begin
  Result := (Length(ATckn) = 11) and YalnizRakam(ATckn) and (ATckn[1] <> '0');
  if not Result then
    Exit;
  for I := 1 to 11 do
    D[I] := Ord(ATckn[I]) - Ord('0');
  LTek := D[1] + D[3] + D[5] + D[7] + D[9];
  LCift := D[2] + D[4] + D[6] + D[8];
  LToplam := 0;
  for I := 1 to 10 do
    Inc(LToplam, D[I]);
  // 10. hane: (tek sıralar x 7 - çift sıralar) mod 10; 11. hane: ilk on hanenin toplamı mod 10.
  Result := ((((LTek * 7) - LCift) mod 10 + 10) mod 10 = D[10]) and (LToplam mod 10 = D[11]);
end;

end.
