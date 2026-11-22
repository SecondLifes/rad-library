unit Entegre.Banka.ObiFin;

interface

uses
  System.SysUtils, ArrayHelper, rad.core, RESTRequest4D, REST.Types, mormot.core.variants,
  Entegre.Banka;

type
  ///<summary>
  ///ObiFin banka entegrasyon sağlayıcısı. Kendini TBankaEntegrasyon'a
  ///initialization bölümünde kaydeder — bu unit'i uses etmek yeterlidir.
  ///</summary>
  TBankaProviderObiFin = class(TBankaProvider)
  strict private
    FUrl: string;
    function HareketOku(const AJson: IDocDict; ATur: TBankaIslemTuru): TBankTransaction;
  public
    class function GetInfo: TBankaProviderInfo; Override;
    /// <summary>OrtakIslemTipi'nin karşılığı; tanınmayan tür bitDiger (hareket atlanmaz).</summary>
    class function Tur(const AOrtakIslemTipi: string): TBankaIslemTuru; static;
  protected
    function NewRequest(const aUrl: string): IRequest; Override;
    function DoLoad(const reg: IRequest; const aMethod: TRESTRequestMethod = rmPOST): IDocDict; Override;
    function DoLogin: TResult<Boolean>; Override;
    function Transactions(StartDate: TDateTime = 0): TResult<TArray<TBankTransaction>>; Override;
  end;

implementation

uses
  System.StrUtils, rad.utils;

const
  // Sağlayıcının OrtakIslemTipi değerleri ve karşılıkları; iki dizi aynı sıradadır.
  cObiFinIslemTipi: array [0..2] of string = ('BankaHareketi', 'Virman', 'Masraf');
  cObiFinTur: array [0..2] of TBankaIslemTuru = (bitTransfer, bitVirman, bitMasrafKomisyon);

{ TBankaProviderObiFin }

// S'de Start'tan sonraki ilk Stop'a kadar olan parça (ikisi hariç); yoksa boş.
function StrBetween(const S: string; const Start, Stop: Char): string;
var
  LBas, LSon: Integer;
begin
  LBas := Pos(Start, S);
  if LBas = 0 then
    Exit('');
  LSon := PosEx(Stop, S, LBas + 1);
  if LSon = 0 then
    Exit('');
  Result := Copy(S, LBas + 1, LSon - LBas - 1);
end;

function TBankaProviderObiFin.DoLoad(const reg: IRequest; const aMethod: TRESTRequestMethod): IDocDict;
var
  LHata: IDocList;
begin
  Result := inherited DoLoad(reg, aMethod);
  // 'Hata' alanı yoksa A['Hata'] istisna fırlatır (mORMot): Get ile sorulur.
  if (Result <> nil) and Result.Get('Hata', LHata) and (LHata.Len > 0) then
  begin
    FLastResul := TResult<Boolean>.Failure('Hata: ' + LHata.S[0]);
    Result := nil;
  end;
end;

class function TBankaProviderObiFin.GetInfo: TBankaProviderInfo;
begin
  Result := Default(TBankaProviderInfo);
  Result.ID := 'obifin';
  Result.Name := 'Obifin';
  Result.Description := 'Obifin Bankacılık';
  Result.ParamArg := ['Api Key', 'Kurum ID'];
  Result.PencereGun := 30;   // Transactions BaslangicTarihi..+30 gün ister
end;

class function TBankaProviderObiFin.Tur(const AOrtakIslemTipi: string): TBankaIslemTuru;
var
  i: Integer;
begin
  i := AnsiIndexText(AOrtakIslemTipi, cObiFinIslemTipi);
  if i < 0 then
    Result := bitDiger
  else
    Result := cObiFinTur[i];
end;

function TBankaProviderObiFin.DoLogin: TResult<Boolean>;
begin
  if DoLoad(NewRequest('/webservis/hesaplar/hesaplistesi/')) <> nil then
    Result := TResult<Boolean>.Success(True)
  else
    Result := FLastResul;
end;

function TBankaProviderObiFin.NewRequest(const aUrl: string): IRequest;
begin
  if FUrl = '' then
  begin
    // Canlı sunucu numarası kullanıcı adının '-' ile '@' arasındaki kısmıdır; sayı değilse test sunucusu.
    FUrl := StrBetween(FUserName, '-', '@');
    if StrToIntDef(FUrl, -1) = -1 then
      FUrl := 'https://testapix.obifin.com'
    else
      FUrl := 'https://prodapio' + FUrl + '.obifin.com';
  end;

  Result := TRequest.New;
  Result.BaseURL(FUrl + aUrl)
    .AcceptEncoding('application/json').AcceptCharset('utf-8')
    .AddHeader('KullaniciAdi', FUserName, [poDoNotEncode])
    .AddHeader('Sifre', FPassword, [poDoNotEncode])
    .AddHeader('APIKey', Arg(0), [poDoNotEncode]);
end;

function TBankaProviderObiFin.HareketOku(const AJson: IDocDict; ATur: TBankaIslemTuru): TBankTransaction;
begin
  Result := Default(TBankTransaction);
  Result.BankIBAN        := AJson.S['IBAN'];
  Result.TransactionID   := AJson.S['Id'];
  Result.TransactionDate := TUtils.Iso8601ToDateTime(AJson.U['IslemZamaniDT']);
  Result.Amount          := TBankaEntegrasyon.ParseTutar(AJson.S['TutarEksiArti']);
  Result.CurrencyCode    := AJson.S['ParaBirimi'];
  Result.Description     := AJson.S['Aciklama'];
  Result.Description2    := AJson.S['DekontAlacakAciklama'];
  Result.ReceiptNo       := AJson.S['IslemNo'];
  Result.TransactionType := ATur;
  Result.CounterVKN      := AJson.S['VKN'];
  Result.CounterIBAN     := AJson.S['KarsiHesapIBAN'];
  if Result.Amount < 0 then
    Result.BankaIslemTipi := biCikis
  else
    Result.BankaIslemTipi := biGiris;
  Result.Fix;
end;

function TBankaProviderObiFin.Transactions(StartDate: TDateTime): TResult<TArray<TBankTransaction>>;
var
  i: Integer;
  LJson: IDocDict;
  LListe: IDocList;
  LHareketler: TArrayRecord<TBankTransaction>;
  LIstek: IRequest;
begin
  try
    if StartDate = 0 then
      StartDate := Date;

    LIstek := NewRequest('/webservis/hesaphareketleri/hesaphareketleriliste/')
      .AddParam('BaslangicTarihi', FormatDateTime('yyyy-MM-dd', StartDate))
      .AddParam('BitisTarihi', FormatDateTime('yyyy-MM-dd', StartDate + 30));
    if Arg(1) <> '' then
      LIstek.AddParam('HesapGrupId', Arg(1));

    LJson := DoLoad(LIstek);
    if LJson = nil then
      Exit(TResult<TArray<TBankTransaction>>.Failure(FLastResul.ErrorMsg));

    if LJson.Get('Liste', LListe) then
      for i := 0 to LListe.Len - 1 do
      begin
        LHareketler.Add(HareketOku(LListe.D[i], Tur(LListe.D[i].S['OrtakIslemTipi'])));
      end;

    Result := TResult<TArray<TBankTransaction>>.Success(LHareketler.Items);
  except
    on E: Exception do
      Result := TResult<TArray<TBankTransaction>>.FromException(E);
  end;
end;

initialization
  TBankaEntegrasyon.Register(TBankaProviderObiFin);

end.
