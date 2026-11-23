program RunEBelgeEdmLive;

{ EDM TEST ortami, canli: bes islem ve Bolum 12'nin soru 5 ve 6 olcumu (faz4-provider.md 13.2).
  Hesap koda ve repoya girmez: src\Bilgiler\test.json (kullanicinin klasoru, git disi), efatura.edm altinda
  username, password, vkn, url; istege bagli secretkey ve receiver (e-Fatura alicisi; yoksa hesabin kendisi).
  Her istek ve yanit maskeli olarak src\test\data\ebelge\responses\edm altina yazilir (git disi).
  Yalniz elle calistirilir: run_edm_live.bat. build.bat ag kullanmaz. }

{$APPTYPE CONSOLE}
{$STRONGLINKTYPES ON}

uses
  System.SysUtils, System.IOUtils, System.Classes, System.StrUtils, System.JSON,
  rad.ebelge in '..\..\..\component\rad.ebelge.pas',
  rad.ebelge.invoice.Tests in '..\..\unit\rad.ebelge.invoice.Tests.pas';

type
  TLive = class
  private
    FBelge: TRadEBelge;
    FVkn, FReceiver, FOut: string;
    FStep: Integer;
    FOptions: TEBelgeSendOptions;   // e-Fatura: the receiver's PK and the sender's GB alias from CheckUser
    function Alias(const AIdentifier, AType: string): string;
    procedure Cancel(const AUuid: string);
    procedure GetSettings(Sender: TObject; const AVkn: string; var ASettings: TEBelgeSettings;
      var AFound: Boolean);
    procedure Trace(Sender: TObject; const ATrace: TEBelgeTrace);
    function NewInvoice(AEArsiv: Boolean): TUblInvoice;
    procedure Show(const AName: string; AOk: Boolean; const ACode, AMsg, AInfo: string);
    function Send(AEArsiv: Boolean; const AUuid: string): string;
    procedure Status(AKind: TEBelgeKind; const AUuid: string; ATries: Integer);
    procedure Render(AKind: TEBelgeKind; const AUuid: string; AFormat: TEBelgeFormat);
  public
    constructor Create;
    destructor Destroy; override;
    procedure Run;
    procedure RunLater(const AUuid: string);
  end;

const
  CStates: array[TEBelgeState] of string = ('Unknown', 'Processing', 'Delivered', 'WaitingAnswer', 'Accepted',
    'Refused', 'Failed', 'Cancelled');
  CFormats: array[TEBelgeFormat] of string = ('pdf', 'html', 'xml');

var
  GAccount: TJSONObject;   // efatura.edm of src\Bilgiler\test.json

function Env(const AName: string): string;
const
  CMap: array[0..5, 0..1] of string = (('RAD_EDM_USER', 'username'), ('RAD_EDM_PASS', 'password'),
    ('RAD_EDM_VKN', 'vkn'), ('RAD_EDM_URL', 'url'), ('RAD_EDM_KEY', 'secretkey'), ('RAD_EDM_RECEIVER', 'receiver'));
var
  LIndex: Integer;
begin
  Result := '';
  if GAccount = nil then
    Exit;
  for LIndex := Low(CMap) to High(CMap) do
    if CMap[LIndex, 0] = AName then
      GAccount.TryGetValue<string>(CMap[LIndex, 1], Result);
end;

procedure LoadAccount;
var
  LFile: string;
  LRoot: TJSONValue;
  LEdm: TJSONValue;
begin
  LFile := TPath.GetFullPath(TPath.Combine(ExtractFilePath(ParamStr(0)), '..\..\..\..\Bilgiler\test.json'));
  if not TFile.Exists(LFile) then
    Exit;
  LRoot := TJSONObject.ParseJSONValue(TFile.ReadAllText(LFile, TEncoding.UTF8));
  try
    if LRoot <> nil then
    begin
      LEdm := LRoot.FindValue('efatura.edm');
      if LEdm is TJSONObject then
        GAccount := TJSONObject(LEdm.Clone);
    end;
  finally
    LRoot.Free;
  end;
end;

constructor TLive.Create;
begin
  inherited Create;
  FVkn := Env('RAD_EDM_VKN');
  FReceiver := Env('RAD_EDM_RECEIVER');
  if FReceiver = '' then
    FReceiver := FVkn;
  // One folder per mode, emptied first: step numbers restart at 01 every run.
  FOut := TPath.GetFullPath(TPath.Combine(ExtractFilePath(ParamStr(0)), '..\..\..\data\ebelge\responses\edm\' +
    IfThen(SameText(ParamStr(1), 'later'), 'later', 'run')));
  if TDirectory.Exists(FOut) then
    TDirectory.Delete(FOut, True);
  TDirectory.CreateDirectory(FOut);
  TDirectory.CreateDirectory(TPath.Combine(FOut, '..\..\live'));
  FBelge := TRadEBelge.Create(nil);
  FBelge.ApplicationName := 'rad-library-faz5-test';
  FBelge.OnGetSettings := GetSettings;
  FBelge.OnTrace := Trace;
end;

destructor TLive.Destroy;
begin
  FBelge.Free;
  inherited;
end;

procedure TLive.GetSettings(Sender: TObject; const AVkn: string; var ASettings: TEBelgeSettings;
  var AFound: Boolean);
begin
  ASettings.Provider := 'edm';
  ASettings.UserName := Env('RAD_EDM_USER');
  ASettings.Password := Env('RAD_EDM_PASS');
  ASettings.ApiKey := Env('RAD_EDM_KEY');
  ASettings.Url := Env('RAD_EDM_URL');
  ASettings.Test := True;
  ASettings.ChannelName := 'rad-library test';
  AFound := (ASettings.UserName <> '') and (ASettings.Password <> '');
end;

procedure TLive.Trace(Sender: TObject; const ATrace: TEBelgeTrace);
var
  LBase: string;
begin
  Inc(FStep);
  LBase := TPath.Combine(FOut, Format('%.2d_%s', [FStep, ATrace.Operation]));
  TFile.WriteAllBytes(LBase + '.req.xml', ATrace.Request);
  TFile.WriteAllBytes(LBase + '.resp.xml', ATrace.Response);
  Writeln(Format('    [%.2d %s] HTTP %d, %d ms%s', [FStep, ATrace.Operation, ATrace.HttpStatus, ATrace.ElapsedMs,
    IfThen(ATrace.Error <> '', ' hata: ' + ATrace.Error, '')]));
end;

procedure TLive.Show(const AName: string; AOk: Boolean; const ACode, AMsg, AInfo: string);
begin
  if AOk then
    Writeln('  ', AName, ': OK ', AInfo)
  else
    Writeln('  ', AName, ': HATA ErrorCode=', ACode, ' Msg=', AMsg);
end;

function TLive.NewInvoice(AEArsiv: Boolean): TUblInvoice;
begin
  Result := TUblInvoice.Create;
  TUblWriteTests.BuildInvoice(Result);
  Result.ID := '';                         // EDM numaralar
  Result.UUID := TRadEBelge.NewUuid;
  Result.IssueDate := Date;
  Result.AccountingSupplierParty.PartyIdentification.Clear;
  Result.AccountingSupplierParty.Vkn(FVkn);
  if AEArsiv then
    Result.ProfileID := TUblProfile.EArsivFatura
  else
  begin
    Result.ProfileID := TUblProfile.TemelFatura;
    Result.AccountingCustomerParty.PartyIdentification.Clear;
    Result.AccountingCustomerParty.Vkn(FReceiver).Name('rad-library test alıcı');
  end;
end;

function TLive.Send(AEArsiv: Boolean; const AUuid: string): string;
var
  LInv: TUblInvoice;
  LSent: TEBelgeSentResult;
begin
  LInv := NewInvoice(AEArsiv);
  try
    if AUuid <> '' then
      LInv.UUID := AUuid;
    Result := LInv.UUID;
    if AEArsiv then
      LSent := FBelge.Send(FVkn, LInv, Default(TEBelgeSendOptions))
    else
      LSent := FBelge.Send(FVkn, LInv, FOptions);
    if LSent.IsSuccess then
      Show('Send ' + IfThen(AEArsiv, 'e-Arşiv', 'e-Fatura'), True, '', '',
        Format('ETTN=%s No=%s State=%s TxnId=%s', [Result, LSent.Value.No, CStates[LSent.Value.State],
        LSent.Value.TxnId]))
    else
      Show('Send ' + IfThen(AEArsiv, 'e-Arşiv', 'e-Fatura'), False, LSent.ErrorCode, LSent.ErrorMsg, '');
  finally
    LInv.Free;
  end;
end;

procedure TLive.Status(AKind: TEBelgeKind; const AUuid: string; ATries: Integer);
var
  LStatus: TEBelgeStatusResult;
  LTry: Integer;
begin
  for LTry := 1 to ATries do
  begin
    LStatus := FBelge.Status(FVkn, AKind, AUuid);
    if not LStatus.IsSuccess then
    begin
      Show('Status', False, LStatus.ErrorCode, LStatus.ErrorMsg, '');
      Exit;
    end;
    Show('Status', True, '', '', Format('State=%s Final=%s No=%s Code=%s Text=%s Resp=%s %s',
      [CStates[LStatus.Value.State], BoolToStr(LStatus.Value.Final, True), LStatus.Value.No, LStatus.Value.Code,
      LStatus.Value.Text, LStatus.Value.ResponseCode, LStatus.Value.ResponseText]));
    if LStatus.Value.Final or (LTry = ATries) then
      Exit;
    Sleep(5000);
  end;
end;

procedure TLive.Render(AKind: TEBelgeKind; const AUuid: string; AFormat: TEBelgeFormat);
var
  LBytes: TEBelgeBytesResult;
  LFile: string;
begin
  LBytes := FBelge.Render(FVkn, AKind, AUuid, AFormat);
  if not LBytes.IsSuccess then
  begin
    Show('Render ' + CFormats[AFormat], False, LBytes.ErrorCode, LBytes.ErrorMsg, '');
    Exit;
  end;
  LFile := TPath.Combine(FOut, '..\..\live\' + AUuid + '.' + CFormats[AFormat]);
  TFile.WriteAllBytes(LFile, LBytes.Value);
  Show('Render ' + CFormats[AFormat], True, '', '', Format('%d bayt, ilk 8: %s -> %s',
    [Length(LBytes.Value), TEncoding.ANSI.GetString(LBytes.Value, 0, 8), LFile]));
end;

function TLive.Alias(const AIdentifier, AType: string): string;
var
  LUser: TEBelgeUserResult;
  LAlias: TEBelgeAlias;
begin
  // The host's job (Send does not query): take a mailbox alias of the wanted type.
  Result := '';
  LUser := FBelge.CheckUser(FVkn, AIdentifier);
  if not LUser.IsSuccess then
  begin
    Show('CheckUser ' + AIdentifier, False, LUser.ErrorCode, LUser.ErrorMsg, '');
    Exit;
  end;
  for LAlias in LUser.Value.Aliases do
    if (LAlias.AliasType = AType) and StartsText('urn:mail:', LAlias.Alias) then
      Exit(LAlias.Alias);
end;

procedure TLive.Cancel(const AUuid: string);
var
  LCancel: TEBelgeStatusResult;
begin
  LCancel := FBelge.Cancel(FVkn, ekEArsiv, AUuid, Default(TEBelgeCancelOptions));
  if LCancel.IsSuccess then
    Show('Cancel', True, '', '', 'State=' + CStates[LCancel.Value.State])
  else
    Show('Cancel', False, LCancel.ErrorCode, LCancel.ErrorMsg, '');
end;

procedure TLive.RunLater(const AUuid: string);
begin
  // Second visit to an e-Arsiv invoice sent earlier: EDM cancels only after SEND-SUCCEED (docs).
  Writeln('e-Arsiv ', AUuid, ': Status + Cancel + Status');
  Status(ekEArsiv, AUuid, 1);
  Cancel(AUuid);
  Status(ekEArsiv, AUuid, 1);
  FBelge.CloseSessions;
end;

procedure TLive.Run;
var
  LUser: TEBelgeUserResult;
  LUuid, LArsiv: string;
  LFormat: TEBelgeFormat;
begin
  Writeln('1. CheckUser');
  LUser := FBelge.CheckUser(FVkn, FReceiver);
  if LUser.IsSuccess then
    Show('CheckUser ' + FReceiver, True, '', '', Format('Registered=%s Title=%s Type=%s Aliases=%d',
      [BoolToStr(LUser.Value.Registered, True), LUser.Value.Title, LUser.Value.UserType,
      Length(LUser.Value.Aliases)]))
  else
    Show('CheckUser', False, LUser.ErrorCode, LUser.ErrorMsg, '');
  FOptions := Default(TEBelgeSendOptions);
  FOptions.ReceiverAlias := Alias(FReceiver, 'PK');
  // SenderAlias stays empty: EDM takes the session's GB alias; another one of the same VKN is 11023 (measured).
  Writeln('  ReceiverAlias=', FOptions.ReceiverAlias, ' SenderAlias=', FOptions.SenderAlias);

  Writeln('2. e-Fatura Send + Status');
  LUuid := Send(False, '');
  Status(ekEFatura, LUuid, 4);

  Writeln('3. Soru 5: ayni ETTN ikinci gonderim');
  Send(False, LUuid);

  Writeln('4. Soru 6: bilinmeyen ETTN durum sorgusu');
  Status(ekEFatura, TRadEBelge.NewUuid, 1);

  Writeln('5. Render (e-Fatura)');
  for LFormat := Low(TEBelgeFormat) to High(TEBelgeFormat) do
    Render(ekEFatura, LUuid, LFormat);

  Writeln('6. e-Arsiv Send + Status + Render + Cancel + Status');
  LArsiv := Send(True, '');
  Status(ekEArsiv, LArsiv, 4);
  for LFormat := Low(TEBelgeFormat) to High(TEBelgeFormat) do
    Render(ekEArsiv, LArsiv, LFormat);
  Writeln('  Soru 5, e-Arsiv: ayni ETTN ikinci gonderim');
  Send(True, LArsiv);
  Cancel(LArsiv);
  Status(ekEArsiv, LArsiv, 1);
  Writeln('  Sonra iptal icin: RunEBelgeEdmLive.exe later ', LArsiv);

  Writeln('7. Soru 6, e-Arsiv: bilinmeyen ETTN');
  Status(ekEArsiv, TRadEBelge.NewUuid, 1);

  FBelge.CloseSessions;
  Writeln('Kayitlar: ', FOut);
end;

var
  LLive: TLive;
begin
  LoadAccount;
  if (Env('RAD_EDM_USER') = '') or (Env('RAD_EDM_PASS') = '') or (Env('RAD_EDM_VKN') = '') then
  begin
    Writeln('src\Bilgiler\test.json icinde efatura.edm.username, password ve vkn gerekli.');
    System.ExitCode := 2;
    Exit;
  end;
  LLive := TLive.Create;
  try
    try
      if SameText(ParamStr(1), 'later') then
        LLive.RunLater(ParamStr(2))
      else
        LLive.Run;
    except
      on E: Exception do
      begin
        Writeln('BEKLENMEYEN ', E.ClassName, ': ', E.Message);
        System.ExitCode := 1;
      end;
    end;
  finally
    LLive.Free;
    GAccount.Free;
  end;
end.
