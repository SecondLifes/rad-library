program RunEBelgeLive;

{ Entegrator TEST ortami, canli: bes islem ve Bolum 12'nin soru 5, 6 (ve Izibiz'de 9) olcumu (faz4-provider.md 13.2).
  Kullanim: RunEBelgeLive.exe <edm|izibiz> [run [<e-Fatura onegi> [<e-Arsiv onegi>]] | later <ETTN> | inbox [<gun>] | reread |
  resend <dosya> [<seri onegi>]]. resend: bir faturayi (gelen kutusundan ya da GIB orneginden) yeni ETTN ile,
  satici hesabin VKN'si yapilarak yeniden gonderir; onek verilirse numarayi entegrator atar.
  reread agsizdir: inbox'in daha once indirdigi data\ebelge\responses\live\<saglayici>-in-*.xml dosyalarini yeniden okur.
  Hesap koda ve repoya girmez: src\Bilgiler\test.json (kullanicinin klasoru, git disi), efatura.<saglayici> altinda
  username, password, vkn, url; istege bagli secretkey (ApiKey), receiver (e-Fatura alicisi; yoksa hesabin kendisi)
  ve series (seri oneki). Her istek ve yanit maskeli olarak src\test\data\ebelge\responses\<saglayici> altina
  yazilir (git disi). Yalniz elle calistirilir: run_live.bat. build.bat ag kullanmaz. }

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
    FProvider, FVkn, FReceiver, FOut: string;
    FStep: Integer;
    FOptions: TEBelgeSendOptions;   // e-Fatura: the receiver's PK alias from CheckUser, the series prefix
    FArsivPrefix: string;           // e-Arsiv series when it differs from e-Fatura's (run <efatura> <earsiv>)
    function Alias(const AIdentifier, AType: string): string;
    procedure Cancel(const AUuid, ANo: string; AAmount: Currency);
    procedure GetSettings(Sender: TObject; const AVkn: string; var ASettings: TEBelgeSettings;
      var AFound: Boolean);
    procedure Trace(Sender: TObject; const ATrace: TEBelgeTrace);
    function NewInvoice(AEArsiv: Boolean): TUblInvoice;
    class procedure AddSendingType(AInvoice: TUblInvoice); static;
    procedure Show(const AName: string; AOk: Boolean; const ACode, AMsg, AInfo: string);
    function Send(AEArsiv: Boolean; const AUuid: string; const AId: string = ''; const APrefix: string = '';
      ANoPrefix: Boolean = False): TEBelgeSentResult;
    function OwnNumber: string;
    procedure Status(AKind: TEBelgeKind; const AUuid: string; ATries: Integer);
    procedure Render(AKind: TEBelgeKind; const AUuid: string; AFormat: TEBelgeFormat);
  public
    constructor Create(const AProvider: string);
    destructor Destroy; override;
    procedure Run;
    procedure RunLater(const AUuid: string);
    procedure RunInbox;
    procedure Resend(const AFile: string);
    function Unread(const AUuid: string): Boolean;
    procedure Mark(const AUuid: string; ARead: Boolean);
  end;

const
  CStates: array[TEBelgeState] of string = ('Unknown', 'Processing', 'Delivered', 'WaitingAnswer', 'Accepted',
    'Refused', 'Failed', 'Cancelled');
  CFormats: array[TEBelgeFormat] of string = ('pdf', 'html', 'xml');

var
  GAccount: TJSONObject;   // efatura.<provider> of src\Bilgiler\test.json

function Account(const AKey: string): string;
begin
  Result := '';
  if GAccount <> nil then
    GAccount.TryGetValue<string>(AKey, Result);
end;

procedure LoadAccount(const AProvider: string);
var
  LFile: string;
  LRoot, LNode: TJSONValue;
begin
  LFile := TPath.GetFullPath(TPath.Combine(ExtractFilePath(ParamStr(0)), '..\..\..\..\Bilgiler\test.json'));
  if not TFile.Exists(LFile) then
    Exit;
  LRoot := TJSONObject.ParseJSONValue(TFile.ReadAllText(LFile, TEncoding.UTF8));
  try
    if LRoot <> nil then
    begin
      LNode := LRoot.FindValue('efatura.' + AProvider);
      if LNode is TJSONObject then
        GAccount := TJSONObject(LNode.Clone);
    end;
  finally
    LRoot.Free;
  end;
end;

constructor TLive.Create(const AProvider: string);
begin
  inherited Create;
  FProvider := AProvider;
  FVkn := Account('vkn');
  FReceiver := Account('receiver');
  if FReceiver = '' then
    FReceiver := FVkn;
  // One folder per mode, emptied first: step numbers restart at 01 every run.
  FOut := TPath.GetFullPath(TPath.Combine(ExtractFilePath(ParamStr(0)), '..\..\..\data\ebelge\responses\' +
    FProvider + '\' + IfThen(ParamStr(2) <> '', LowerCase(ParamStr(2)), 'run')));
  if TDirectory.Exists(FOut) then
    TDirectory.Delete(FOut, True);
  TDirectory.CreateDirectory(FOut);
  TDirectory.CreateDirectory(TPath.Combine(FOut, '..\..\live'));
  FBelge := TRadEBelge.Create(nil);
  FBelge.ApplicationName := 'rad-library-test';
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
  ASettings.Provider := FProvider;
  ASettings.UserName := Account('username');
  ASettings.Password := Account('password');
  ASettings.ApiKey := Account('secretkey');
  ASettings.Url := Account('url');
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
  Result.ID := '';                         // the integrator numbers it
  Result.UUID := TRadEBelge.NewUuid;
  Result.IssueDate := Date;
  Result.AccountingSupplierParty.PartyIdentification.Clear;
  Result.AccountingSupplierParty.Vkn(FVkn);
  if SameText(FProvider, 'izibiz') then
    Result.Signature.Clear;   // a host leaves it out: Izibiz signs and the provider writes the signer block
  if AEArsiv then
  begin
    Result.ProfileID := TUblProfile.EArsivFatura;
    AddSendingType(Result);
  end
  else
  begin
    Result.ProfileID := TUblProfile.TemelFatura;
    Result.AccountingCustomerParty.PartyIdentification.Clear;
    Result.AccountingCustomerParty.Vkn(FReceiver).Name('rad-library test alıcı');
  end;
end;

class procedure TLive.AddSendingType(AInvoice: TUblInvoice);
var
  LRef: TUblDocumentReference;
begin
  // Izibiz refuses an e-Arsiv invoice without the delivery form (10003, measured); paper here.
  LRef := TUblDocumentReference.Create;
  AInvoice.AdditionalDocumentReference.Add(LRef);
  LRef.ID := '1';
  LRef.IssueDate := AInvoice.IssueDate;
  LRef.DocumentTypeCode := 'SendingType';
  LRef.DocumentType := 'KAGIT';
end;

function TLive.OwnNumber: string;
begin
  // A host-assigned number (ADoc.ID filled): random, so runs do not collide in the shared test account.
  Result := 'RAD' + FormatDateTime('yyyy', Date) + Format('%.9d', [Random(900000000) + 1]);
end;

function TLive.Send(AEArsiv: Boolean; const AUuid, AId, APrefix: string; ANoPrefix: Boolean): TEBelgeSentResult;
var
  LInv: TUblInvoice;
  LName: string;
  LOptions: TEBelgeSendOptions;
begin
  LInv := NewInvoice(AEArsiv);
  try
    if AUuid <> '' then
      LInv.UUID := AUuid;
    LInv.ID := AId;
    LOptions := FOptions;
    if AEArsiv and (FArsivPrefix <> '') then
      LOptions.SeriesPrefix := FArsivPrefix;
    if APrefix <> '' then
      LOptions.SeriesPrefix := APrefix;
    if ANoPrefix then
      LOptions.SeriesPrefix := '';
    if AEArsiv then
      LOptions.ReceiverAlias := '';
    LName := 'Send ' + IfThen(AEArsiv, 'e-Arşiv', 'e-Fatura') + IfThen(AId <> '', ' ID=' + AId, '') +
      IfThen(AId = '', ' Prefix=' + LOptions.SeriesPrefix, '');
    Result := FBelge.Send(FVkn, LInv, LOptions);
    if Result.IsSuccess then
      Show(LName, True, '', '', Format('ETTN=%s No=%s State=%s TxnId=%s Tutar=%s', [LInv.UUID, Result.Value.No,
        CStates[Result.Value.State], Result.Value.TxnId, CurrToStr(LInv.LegalMonetaryTotal.PayableAmount)]))
    else
    begin
      Show(LName, False, Result.ErrorCode, Result.ErrorMsg, '');
      Writeln('    ETTN=', LInv.UUID);
    end;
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
  LFile := TPath.Combine(FOut, '..\..\live\' + FProvider + '-' + AUuid + '.' + CFormats[AFormat]);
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

procedure TLive.Cancel(const AUuid, ANo: string; AAmount: Currency);
var
  LOptions: TEBelgeCancelOptions;
  LCancel: TEBelgeStatusResult;
begin
  LOptions := Default(TEBelgeCancelOptions);
  LOptions.InvoiceNo := ANo;
  LOptions.TotalAmount := AAmount;
  LCancel := FBelge.Cancel(FVkn, ekEArsiv, AUuid, LOptions);
  if LCancel.IsSuccess then
    Show('Cancel', True, '', '', 'State=' + CStates[LCancel.Value.State])
  else
    Show('Cancel', False, LCancel.ErrorCode, LCancel.ErrorMsg, '');
end;

function TLive.Unread(const AUuid: string): Boolean;
var
  LQuery: TEBelgeInboxQuery;
  LInbox: TEBelgeInboxResult;
  LItem: TEBelgeIncoming;
begin
  LQuery := Default(TEBelgeInboxQuery);
  LQuery.StartDate := Date - StrToIntDef(ParamStr(3), 60);
  LInbox := FBelge.Inbox(FVkn, LQuery);
  Result := False;
  if not LInbox.IsSuccess then
  begin
    Show('Inbox (okunmamis)', False, LInbox.ErrorCode, LInbox.ErrorMsg, '');
    Exit;
  end;
  for LItem in LInbox.Value do
    if SameText(LItem.Uuid, AUuid) then
      Exit(True);
end;

procedure TLive.Mark(const AUuid: string; ARead: Boolean);
var
  LMark: TEBelgeBoolResult;
begin
  LMark := FBelge.MarkRead(FVkn, [AUuid], ARead);
  if LMark.IsSuccess then
    Show(IfThen(ARead, 'MarkRead READ', 'MarkRead UNREAD'), True, '', '', AUuid)
  else
    Show(IfThen(ARead, 'MarkRead READ', 'MarkRead UNREAD'), False, LMark.ErrorCode, LMark.ErrorMsg, '');
end;

procedure TLive.RunInbox;
var
  LQuery: TEBelgeInboxQuery;
  LInbox: TEBelgeInboxResult;
  LItem: TEBelgeIncoming;
  LInv: TUblInvoice;
  LWarnings: TArray<string>;
  LIssue: TUblIssue;
  LErrors, LLoaded: Integer;
  LWasUnread: Boolean;
begin
  // Incoming e-Fatura: list (read ones too), import every UBL into TUblInvoice, then mark one READ and
  // back (the user allowed marking in the shared test account as long as it is restored).
  Writeln('1. Inbox: son ', StrToIntDef(ParamStr(3), 60), ' gun, okunmuslar dahil, en cok 20');
  LQuery := Default(TEBelgeInboxQuery);
  LQuery.StartDate := Date - StrToIntDef(ParamStr(3), 60);
  LQuery.IncludeRead := True;
  LQuery.Limit := 20;
  LInbox := FBelge.Inbox(FVkn, LQuery);
  if not LInbox.IsSuccess then
  begin
    Show('Inbox', False, LInbox.ErrorCode, LInbox.ErrorMsg, '');
    FBelge.CloseSessions;
    Exit;
  end;
  Writeln('  ', Length(LInbox.Value), ' fatura');
  LLoaded := 0;
  for LItem in LInbox.Value do
  begin
    TFile.WriteAllBytes(TPath.Combine(FOut, '..\..\live\' + FProvider + '-in-' + LItem.Uuid + '.xml'), LItem.Xml);
    LInv := TUblInvoice.Create;
    try
      try
        LWarnings := LInv.LoadFromXml(LItem.Xml);
        LErrors := 0;
        for LIssue in LInv.Validate do
          if LIssue.Severity = usError then
            Inc(LErrors);
        Inc(LLoaded);
        Writeln(Format('  %s No=%s Gonderen=%s Profil=%s Tarih=%s | UBL: ID=%s Tutar=%s Satir=%d ' +
          'okumaUyarisi=%d validateHata=%d', [LItem.Uuid, LItem.No, LItem.SenderVkn, LItem.ProfileID,
          DateToStr(LItem.IssueDate), LInv.ID, CurrToStr(LInv.LegalMonetaryTotal.PayableAmount),
          LInv.InvoiceLine.Count, Length(LWarnings), LErrors]));
        if Length(LWarnings) > 0 then
          Writeln('    ilk uyari: ', LWarnings[0]);
      except
        on E: Exception do
          Writeln(Format('  %s OKUNAMADI %s: %s (%d bayt)', [LItem.Uuid, E.ClassName, E.Message, Length(LItem.Xml)]));
      end;
    finally
      LInv.Free;
    end;
  end;
  Writeln(Format('  TUblInvoice''a aktarilan: %d / %d', [LLoaded, Length(LInbox.Value)]));
  if Length(LInbox.Value) = 0 then
  begin
    FBelge.CloseSessions;
    Exit;
  end;
  LItem := LInbox.Value[0];
  Writeln('2. MarkRead olcumu: ', LItem.Uuid);
  LWasUnread := Unread(LItem.Uuid);
  Writeln('  okunmamislar listesinde (once): ', BoolToStr(LWasUnread, True));
  Mark(LItem.Uuid, True);
  Writeln('  READ sonrasi okunmamislarda: ', BoolToStr(Unread(LItem.Uuid), True), ' (False beklenir)');
  Mark(LItem.Uuid, False);
  Writeln('  UNREAD sonrasi okunmamislarda: ', BoolToStr(Unread(LItem.Uuid), True), ' (True beklenir)');
  if not LWasUnread then
    Mark(LItem.Uuid, True);   // restore: it was read before the test
  FBelge.CloseSessions;
  Writeln('Kayitlar: ', FOut);
end;

procedure TLive.Resend(const AFile: string);
var
  LInv: TUblInvoice;
  LWarnings: TArray<string>;
  LOptions: TEBelgeSendOptions;
  LSent: TEBelgeSentResult;
begin
  // An invoice the integrator already signed once (an inbox file), sent again with a new ETTN and number:
  // if this one fails to sign too, the cause is the account, not our document.
  LInv := TUblInvoice.Create;
  try
    LWarnings := LInv.LoadFromXml(TFile.ReadAllBytes(AFile));
    Writeln('Kaynak: ', ExtractFileName(AFile), ' okumaUyarisi=', Length(LWarnings), ' imzaBlogu=', LInv.Signature.Count,
      ' ekBelge=', LInv.AdditionalDocumentReference.Count);
    LInv.UUID := TRadEBelge.NewUuid;
    LInv.IssueDate := Date;
    LInv.AccountingSupplierParty.PartyIdentification.Clear;
    LInv.AccountingSupplierParty.Vkn(FVkn);   // a GIB sample names another seller
    if (LInv.Signature.Count > 0) and (LInv.Signature[0].ID <> FVkn) and not SameText(ParamStr(5), 'keepsig') then
      LInv.Signature.Clear;   // its signer block too: the provider writes the integrator's
    LOptions := Default(TEBelgeSendOptions);
    LOptions.SeriesPrefix := UpperCase(ParamStr(4));   // given: the integrator numbers it from this series
    if LOptions.SeriesPrefix = '' then
      LInv.ID := OwnNumber
    else
      LInv.ID := '';
    if not SameText(LInv.ProfileID, TUblProfile.EArsivFatura) then
      LOptions.ReceiverAlias := Alias(FReceiver, 'PK');
    LSent := FBelge.Send(FVkn, LInv, LOptions);
    if LSent.IsSuccess then
      Show('Send (yeniden)', True, '', '', Format('ETTN=%s No=%s', [LInv.UUID, LSent.Value.No]))
    else
      Show('Send (yeniden)', False, LSent.ErrorCode, LSent.ErrorMsg, '');
    if LSent.IsSuccess and SameText(LInv.ProfileID, TUblProfile.EArsivFatura) then
      Status(ekEArsiv, LInv.UUID, 6)
    else if LSent.IsSuccess then
      Status(ekEFatura, LInv.UUID, 6);
  finally
    LInv.Free;
  end;
  FBelge.CloseSessions;
  Writeln('Kayitlar: ', FOut);
end;

procedure TLive.RunLater(const AUuid: string);
begin
  // Second visit to an e-Arsiv invoice sent earlier: EDM cancels only after SEND-SUCCEED (docs).
  Writeln('e-Arsiv ', AUuid, ': Status + Cancel + Status');
  Status(ekEArsiv, AUuid, 1);
  Cancel(AUuid, '', 0);
  Status(ekEArsiv, AUuid, 1);
  FBelge.CloseSessions;
end;

procedure TLive.Run;
var
  LUser: TEBelgeUserResult;
  LSent: TEBelgeSentResult;
  LUuid, LArsiv, LArsivNo: string;
  LFormat: TEBelgeFormat;
  LInv: TUblInvoice;
  LAmount: Currency;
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
  FOptions.SeriesPrefix := Account('series');
  if SameText(ParamStr(2), 'run') and (ParamStr(3) <> '') then
    FOptions.SeriesPrefix := UpperCase(ParamStr(3));   // a series defined in the account's portal
  if SameText(ParamStr(2), 'run') then
    FArsivPrefix := UpperCase(ParamStr(4));
  // SenderAlias stays empty: EDM takes the session's GB alias; another one of the same VKN is 11023 (measured).
  Writeln('  ReceiverAlias=', FOptions.ReceiverAlias, ' SenderAlias=', FOptions.SenderAlias, ' Series=',
    FOptions.SeriesPrefix);

  Writeln('2. e-Fatura Send + Status');
  if (FOptions.SeriesPrefix = '') and SameText(FProvider, 'izibiz') then
    LSent := Send(False, '', OwnNumber)   // no series known for the test account: the host numbers
  else
    LSent := Send(False, '');
  LUuid := '';
  if LSent.IsSuccess then
    LUuid := LSent.Value.Uuid;
  if LUuid <> '' then
    Status(ekEFatura, LUuid, 4);

  if LUuid <> '' then
  begin
    Writeln('3. Soru 5: ayni ETTN ikinci gonderim');
    Send(False, LUuid, IfThen(SameText(FProvider, 'izibiz'), OwnNumber, ''));
  end;

  Writeln('4. Soru 6: bilinmeyen ETTN durum sorgusu');
  Status(ekEFatura, TRadEBelge.NewUuid, 1);

  if LUuid <> '' then
  begin
    Writeln('5. Render (e-Fatura)');
    for LFormat := Low(TEBelgeFormat) to High(TEBelgeFormat) do
      Render(ekEFatura, LUuid, LFormat);
  end;

  if SameText(FProvider, 'izibiz') then
  begin
    Writeln('5b. Soru 9: numara bos, seri oneki yok (istek gitmeden Rejected beklenir), sonra tahmini onek ABC');
    Send(False, '', '', '', True);
    Send(False, '', '', IfThen(FOptions.SeriesPrefix <> '', FOptions.SeriesPrefix, 'ABC'));
  end;

  Writeln('6. e-Arsiv Send + Status + Render + Cancel + Status');
  if (FOptions.SeriesPrefix = '') and SameText(FProvider, 'izibiz') then
    LSent := Send(True, '', OwnNumber)
  else
    LSent := Send(True, '');
  LArsiv := '';
  LArsivNo := '';
  if LSent.IsSuccess then
  begin
    LArsiv := LSent.Value.Uuid;
    LArsivNo := LSent.Value.No;
  end;
  LInv := NewInvoice(True);
  try
    LAmount := LInv.LegalMonetaryTotal.PayableAmount;
  finally
    LInv.Free;
  end;
  if LArsiv <> '' then
  begin
    Status(ekEArsiv, LArsiv, 4);
    for LFormat := Low(TEBelgeFormat) to High(TEBelgeFormat) do
      Render(ekEArsiv, LArsiv, LFormat);
    Writeln('  Soru 5, e-Arsiv: ayni ETTN ikinci gonderim');
    Send(True, LArsiv, IfThen(SameText(FProvider, 'izibiz'), OwnNumber, ''));
    Cancel(LArsiv, LArsivNo, LAmount);
    Status(ekEArsiv, LArsiv, 1);
    Writeln('  Sonra iptal icin: RunEBelgeLive.exe ', FProvider, ' later ', LArsiv);
  end;

  Writeln('7. Soru 6, e-Arsiv: bilinmeyen ETTN');
  Status(ekEArsiv, TRadEBelge.NewUuid, 1);

  FBelge.CloseSessions;
  Writeln('Kayitlar: ', FOut);
end;

procedure Reread(const AProvider: string);
var
  LFile: string;
  LInv: TUblInvoice;
  LWarnings: TArray<string>;
  LCount, LClean: Integer;
begin
  // Offline: the incoming invoices an earlier inbox run saved, read again by the current reader.
  LCount := 0;
  LClean := 0;
  for LFile in TDirectory.GetFiles(TPath.GetFullPath(TPath.Combine(ExtractFilePath(ParamStr(0)),
    '..\..\..\data\ebelge\responses\live')), AProvider + '-in-*.xml') do
  begin
    Inc(LCount);
    LInv := TUblInvoice.Create;
    try
      LWarnings := LInv.LoadFromXml(TFile.ReadAllBytes(LFile));
      if Length(LWarnings) = 0 then
        Inc(LClean)
      else
        Writeln(ExtractFileName(LFile), ': ', string.Join(' | ', LWarnings));
    finally
      LInv.Free;
    end;
  end;
  Writeln(Format('%d dosya, %d uyarisiz', [LCount, LClean]));
end;

var
  LLive: TLive;
  LProvider: string;
begin
  Randomize;
  LProvider := LowerCase(ParamStr(1));
  if (LProvider <> 'edm') and (LProvider <> 'izibiz') then
  begin
    Writeln('Kullanim: RunEBelgeLive.exe <edm|izibiz> [run [<seri onegi>] | later <ETTN> | inbox [<gun>] | reread]');
    System.ExitCode := 2;
    Exit;
  end;
  // An unknown mode must stop here: falling through to Run sends live requests (it did once, 2026-11-24).
  if not MatchText(ParamStr(2), ['', 'run', 'later', 'inbox', 'reread', 'resend']) then
  begin
    Writeln('Bilinmeyen mod: ', ParamStr(2), ' (run | later <ETTN> | inbox | reread)');
    System.ExitCode := 2;
    Exit;
  end;
  if SameText(ParamStr(2), 'reread') then
  begin
    Reread(LProvider);
    Exit;
  end;
  LoadAccount(LProvider);
  if (Account('username') = '') or (Account('password') = '') or (Account('vkn') = '') then
  begin
    Writeln('src\Bilgiler\test.json icinde efatura.', LProvider, '.username, password ve vkn gerekli.');
    System.ExitCode := 2;
    GAccount.Free;
    Exit;
  end;
  LLive := TLive.Create(LProvider);
  try
    try
      if SameText(ParamStr(2), 'later') then
        LLive.RunLater(ParamStr(3))
      else if SameText(ParamStr(2), 'inbox') then
        LLive.RunInbox
      else if SameText(ParamStr(2), 'resend') then
        LLive.Resend(ParamStr(3))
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
