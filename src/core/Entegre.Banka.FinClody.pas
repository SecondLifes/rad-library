unit Entegre.Banka.FinClody;

interface

uses
  System.SysUtils, ArrayHelper, rad.core, RESTRequest4D, REST.Types, mormot.core.variants,
  Entegre.Banka;

type
  ///<summary>
  ///FinCloudy banka entegrasyon sağlayıcısı. Kendini TBankaEntegrasyon'a
  ///initialization bölümünde kaydeder — bu unit'i uses etmek yeterlidir.
  ///</summary>
  TBankaProviderFinClody = class(TBankaProvider)
  strict private
    FSifreliPassword: string;
    function SifreliParola(const AUrl: string): string;
    function HareketOku(const ASatir: IDocDict; const AIban, ADoviz: string; ATur: TBankaIslemTuru): TBankTransaction;
  public
    class function GetInfo: TBankaProviderInfo; Override;
    /// <summary>FinmaksProcessType'ın karşılığı; tanınmayan tür bitDiger (hareket atlanmaz).</summary>
    class function Tur(const AFinmaksTip: string): TBankaIslemTuru; static;
  protected
    function NewRequest(const aUrl: string): IRequest; Override;
    function DoLoad(const reg: IRequest; const aMethod: TRESTRequestMethod = rmPOST): IDocDict; Override;
    function DoLogin: TResult<Boolean>; Override;
    function Transactions(StartDate: TDateTime = 0): TResult<TArray<TBankTransaction>>; Override;
  end;

implementation

uses
  System.StrUtils, rad.utils;

resourcestring
  SSifrelemeHata = 'FinCloudy parolası şifrelenemedi. %s';
  SKurumBos = 'Kullanıcı adı, kurum kodu ve kurum ID boş olamaz.';
  SSirketSorgu = 'Şirket kayıtları sorgulanamadı.';
  SSirketYok = 'Şirket kaydı bulunamadı.';
  SHataKodu = 'Hata Kodu (%s): %s';

const
  // Sağlayıcının FinmaksProcessType değerleri ve karşılıkları; iki dizi aynı sıradadır.
  cFinmaksTip: array [0..8] of string = ('TRFGEL', 'TRFGID', 'VIRMGEL', 'VIRMGID', 'PERSODE', 'OGSHGS', 'MASRKOM',
    'KARTODE', 'KRDODE');
  cFinmaksTur: array [0..8] of TBankaIslemTuru = (bitTransfer, bitTransfer, bitVirman, bitVirman, bitPersonel, bitHGS,
    bitMasrafKomisyon, bitKartOdeme, bitKrediOdeme);

type
  TBank = record
    BankAccountId   : Integer;
    IBAN            : string;
    Currency        : string;
  end;

{ TBankaProviderFinClody }

class function TBankaProviderFinClody.GetInfo: TBankaProviderInfo;
begin
  Result := Default(TBankaProviderInfo);
  Result.ID := 'fincloudy';
  Result.Name := 'FinCloudy';
  Result.Description := 'Tüm şirketlerinize ait tüm hesaplardaki tüm hareketleri; EFT, havale, masraf, hesap işletim ' +
    'ücreti, çek ve senet vs. hareketlerini gösterebilir. Hareketlerin hangi kanaldan (ATM, İnternet Şubesi, Şube) ' +
    'yapıldığını anlar ve iş ortaklarınızla eşleştirir.';
  Result.ParamArg := ['Kurum Kodu', 'Kurum ID'];
  Result.PencereGun := 0;   // /Transactions startDate'ten bugüne verir
end;

class function TBankaProviderFinClody.Tur(const AFinmaksTip: string): TBankaIslemTuru;
var
  i: Integer;
begin
  i := AnsiIndexText(AFinmaksTip, cFinmaksTip);
  if i < 0 then
    Result := bitDiger
  else
    Result := cFinmaksTur[i];
end;

function TBankaProviderFinClody.SifreliParola(const AUrl: string): string;
var
  LJson: IDocDict;
begin
  if FSifreliPassword = '' then
  begin
    LJson := DoLoad(TRequest.New.BaseURL(AUrl + '/EncryptPass').AddParam('pass', FPassword));
    if LJson <> nil then
      FSifreliPassword := LJson.S['Message'];
    // Abort kullanılmaz: kullanıcı nedenini görmeli.
    if FSifreliPassword = '' then
      raise EBankaProviderError.CreateFmt(SSifrelemeHata, [FLastResul.ErrorMsg]);
  end;
  Result := FSifreliPassword;
end;

function TBankaProviderFinClody.NewRequest(const aUrl: string): IRequest;
var
  LUrl: string;
begin
  {$IFDEF DEBUG}
  LUrl := 'https://testapi.fincloudy.com';
  {$ELSE}
  LUrl := 'https://portalapi.fincloudy.com';
  {$ENDIF}

  Result := TRequest.New.BaseURL(LUrl + aUrl)
    .ContentType('application/json')
    .AddParam('username', FUserName)
    .AddParam('password', SifreliParola(LUrl))
    .AddParam('institutionCode', Arg(0))
    .AddParam('institutionId', Arg(1));
end;

function TBankaProviderFinClody.DoLoad(const reg: IRequest; const aMethod: TRESTRequestMethod): IDocDict;
var
  LBaslik: IDocDict;
begin
  Result := inherited DoLoad(reg, aMethod);
  if Result = nil then
    Exit;

  // Eksik alan A[]/O[]/I[] ile okunursa mORMot istisna fırlatır: önce Exists/Get ile sorulur.
  if Result.Exists('Status') and (Result.I['Status'] <> 200) then
  begin
    FLastResul := TResult<Boolean>.Failure(Format('%s (%s): %s',
      [Result.S['ResponseCode'], Result.S['Status'], Result.S['ResponseMessage']]));
    Exit(nil);
  end;

  if Result.Get('Header', LBaslik) and LBaslik.Exists('Status') and (LBaslik.I['Status'] > 0) and
    (LBaslik.I['Status'] <> 200) then
  begin
    FLastResul := TResult<Boolean>.Failure(Format('%s (%s): %s',
      [LBaslik.S['ResponseCode'], LBaslik.S['Status'], LBaslik.S['ResponseMessage']]));
    Exit(nil);
  end;
end;

function TBankaProviderFinClody.DoLogin: TResult<Boolean>;
var
  LJson, LBaslik: IDocDict;
  LSirketler: IDocList;
begin
  if (FUserName = '') or (Arg(0) = '') or (Arg(1) = '') then
    Exit(TResult<Boolean>.Failure(SKurumBos));

  LJson := DoLoad(NewRequest('/Institutions'), rmGET);
  if LJson = nil then
    Exit(TResult<Boolean>.Failure(SSirketSorgu + sLineBreak + FLastResul.ErrorMsg));

  if LJson.Get('Institutions', LSirketler) and (LSirketler.Len > 0) then
    Exit(TResult<Boolean>.Success(True));

  if (not LJson.Get('Header', LBaslik)) or (not LBaslik.Exists('Status')) or (LBaslik.I['Status'] = 0) then
    Result := TResult<Boolean>.Failure(SSirketYok)
  else
    Result := TResult<Boolean>.Failure(Format(SHataKodu, [LBaslik.S['ResponseCode'], LBaslik.S['ResponseMessage']]));
end;

function TBankaProviderFinClody.HareketOku(const ASatir: IDocDict; const AIban, ADoviz: string;
  ATur: TBankaIslemTuru): TBankTransaction;
begin
  Result := Default(TBankTransaction);
  Result.BankIBAN        := AIban;
  Result.TransactionID   := ASatir.S['TransactionId'];
  Result.TransactionDate := TUtils.Iso8601ToDateTime(ASatir.U['TransactionDate']);
  Result.Amount          := TBankaEntegrasyon.ParseTutar(ASatir.S['Amount']);
  Result.CurrencyCode    := ADoviz;
  Result.Description     := ASatir.S['ExplanationField'];
  Result.Description2    := ASatir.S['Description'];
  Result.ReceiptNo       := ASatir.S['ReceiptNumber'];
  Result.TransactionType := ATur;
  if Result.Amount < 0 then
  begin
    Result.BankaIslemTipi := biCikis;
    Result.CounterVKN := ASatir.S['ReceiverVKN'];
    Result.CounterIBAN := ASatir.S['ReceiverIBAN'];
  end
  else
  begin
    Result.BankaIslemTipi := biGiris;
    Result.CounterVKN := ASatir.S['SenderVKN'];
    Result.CounterIBAN := ASatir.S['SenderIBAN'];
  end;
  Result.Fix;
end;

function TBankaProviderFinClody.Transactions(StartDate: TDateTime): TResult<TArray<TBankTransaction>>;
var
  i, j: Integer;
  LBanka: TBank;
  LBankalar: TArrayRecord<TBank>;
  LJson, LSatir: IDocDict;
  LListe: IDocList;
  LHareketler: TArrayRecord<TBankTransaction>;

  function BankaIndex(ABankaId: Int64): Integer;
  var
    k: Integer;
  begin
    for k := 0 to LBankalar.Count - 1 do
      if LBankalar[k].BankAccountId = ABankaId then
        Exit(k);
    Result := -1;
  end;

begin
  try
    LJson := DoLoad(NewRequest('/BankAccounts'), rmGET);
    if LJson = nil then
      Exit(TResult<TArray<TBankTransaction>>.Failure(FLastResul.ErrorMsg));

    if LJson.Get('InstitutionBankAccounts', LListe) then
      for i := 0 to LListe.Len - 1 do
      begin
        LSatir := LListe.D[i];
        LBanka := Default(TBank);
        LBanka.BankAccountId := LSatir.I['BankAccountId'];
        LBanka.IBAN := LSatir.S['IBAN'];
        LBanka.Currency := LSatir.S['Currency'];
        LBankalar.Add(LBanka);
      end;

    if StartDate = 0 then
      StartDate := Now;

    LJson := DoLoad(NewRequest('/Transactions').AddParam('startDate', FormatDateTime('yyyy-MM-dd', StartDate)), rmGET);
    if LJson = nil then
      Exit(TResult<TArray<TBankTransaction>>.Failure(FLastResul.ErrorMsg));

    if LJson.Get('BankTransactionList', LListe) then
      for i := 0 to LListe.Len - 1 do
      begin
        LSatir := LListe.D[i];
        j := BankaIndex(LSatir.I['InstitutionBankAccountId']);
        // Tanınmayan hesabın IBAN'ı ve dövizi bilinmez, hareketi yazılamaz.
        if j < 0 then
          Continue;
        LHareketler.Add(HareketOku(LSatir, LBankalar[j].IBAN, LBankalar[j].Currency, Tur(LSatir.S['FinmaksProcessType'])));
      end;

    Result := TResult<TArray<TBankTransaction>>.Success(LHareketler.Items);
  except
    on E: Exception do
      Result := TResult<TArray<TBankTransaction>>.FromException(E);
  end;
end;

initialization
  TBankaEntegrasyon.Register(TBankaProviderFinClody);

end.
