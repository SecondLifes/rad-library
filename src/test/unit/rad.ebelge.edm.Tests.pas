unit rad.ebelge.edm.Tests;

{ Faz 5, network-free (faz4-provider.md Section 13.1): TResult.ErrorCode, the writer additions,
  the write options, the EDM envelopes against the WSDL's own schema, response translation through a
  fake IEBelgeHttp, and the component's session cache. The canned responses are written from the WSDL;
  recordings from the EDM test service replace them once there is an account (Section 13.2). }

interface

uses
  DUnitX.TestFramework,
  System.SysUtils, System.Classes, System.Generics.Collections,
  rad.core, rad.ebelge;

type
  /// <summary>IEBelgeHttp that records every request and answers from a queue per action: the SOAPAction,
  /// or the request element's name when the action is empty (Izibiz).</summary>
  TFakeHttp = class(TInterfacedObject, IEBelgeHttp)
  private
    FRequests: TList<TEBelgeHttpRequest>;
    FReplies: TObjectDictionary<string, TQueue<TEBelgeHttpResponse>>;
    class function ActionOf(const ARequest: TEBelgeHttpRequest): string; static;
  public
    constructor Create;
    destructor Destroy; override;
    function Post(const ARequest: TEBelgeHttpRequest): TEBelgeHttpResponse;
    procedure Reply(const AAction: string; AStatus: Integer; const ABody: string);
    procedure ReplyBytes(const AAction: string; AStatus: Integer; const ABody: TBytes);
    procedure Fail(const AAction, AError: string);
    function Count(const AAction: string): Integer;
    function Body(AIndex: Integer): string;
    property Requests: TList<TEBelgeHttpRequest> read FRequests;
  end;

  [TestFixture]
  TEBelgeEdmTests = class
  private
    FComResult: HResult;
    FHttp: TFakeHttp;
    FHttpRef: IEBelgeHttp;
    FBelge: TRadEBelge;
    FSettings: TEBelgeSettings;
    FTraces: TList<TEBelgeTrace>;
    procedure GetSettings(Sender: TObject; const AVkn: string; var ASettings: TEBelgeSettings;
      var AFound: Boolean);
    procedure Trace(Sender: TObject; const ATrace: TEBelgeTrace);
    procedure ReplyLogin;
    function NewInvoice: TUblInvoice;
    class function PkOptions: TEBelgeSendOptions; static;
    class function Envelope(const AInner: string): string; static;
    class function Fault(const ACode, AText: string): string; static;
    class function SchemaErrors(const ABody: string): TArray<string>; static;
  public
    [SetupFixture] procedure SetupFixture;
    [TearDownFixture] procedure TearDownFixture;
    [Setup] procedure Setup;
    [TearDown] procedure TearDown;
    [Test] procedure ErrorCode_FailureSuccessAndSetFailure_KeepOrClearTheCode;
    [Test] procedure Writer_NamespacePairsAndAttributes_WriteNoDefaultNamespace;
    [Test] procedure ToXml_IdOption_WritesPlaceholderAndKeepsTheModel;
    [Test] procedure ToXml_SignatureVkn_PassesXsdOnlyWhenModelHasNone;
    [Test] procedure Envelopes_EveryOperation_MatchTheWsdlSchema;
    [Test] procedure Trace_PasswordAndSession_AreMasked;
    [Test] procedure Send_EmptyId_SendsPlaceholderAndPrefixAndStoresTheNumber;
    [Test] procedure Send_FilledId_SendsItWithoutPrefix;
    [Test] procedure Send_Fault11048_IsDuplicate;
    [Test] procedure Send_TransportError_IsUncertain;
    [Test] procedure Send_Http404NotUtf8_IsSettingsAndTraceKeepsTheBytes;
    [Test] procedure Send_InvalidDocumentOrPrefix_IsRejectedWithoutARequest;
    [Test] procedure Send_Email_IsUnsupported;
    [Test] procedure Send_EFaturaWithoutReceiverAlias_IsRejectedWithoutARequest;
    [Test] procedure Send_EArsiv_SendsNoReceiverAlias;
    [Test] procedure Status_TransportError_IsNotSent;
    [Test] procedure Status_Codes_MapToStateAndFinal;
    [Test] procedure Status_Fault11017_IsNotFound;
    [Test] procedure SessionLost_LogsInOnceAndRetries;
    [Test] procedure SessionLost_Twice_IsNotSent;
    [Test] procedure Login_FaultIsSettings_TransportIsNotSent;
    [Test] procedure CheckUser_Aliases_InvoiceOnly;
    [Test] procedure Unsupported_KindOrOperation_SendsNothing;
    [Test] procedure Render_Content_IsDecoded_EmptyIsNotFound;
    [Test] procedure Cancel_EArsiv_ReturnsCancelled;
    [Test] procedure Component_NoHandlerOrNotFoundOrUnknownProvider_IsSettings;
    [Test] procedure Component_SameSettings_ReuseProvider_ChangedSettings_CloseOld;
    [Test] procedure Component_LiveWithoutUrl_IsSettings;
    [Test] procedure Component_Destroy_FailedLogout_DoesNotRaise;
    [Test] procedure Inbox_AndMarkRead_MatchTheWsdl_ContentLoads;
  end;

implementation

uses
  System.IOUtils, System.NetEncoding, Winapi.ActiveX, Winapi.msxml,
  rad.ebelge.xsd, rad.ebelge.invoice.Tests;

const
  CVkn = '1234567890';
  CSession = 'SES-7f3a9c';
  CPassword = 'p@ss<&>w0rd';
  CTempuri = 'http://tempuri.org/';
  CSoapNs = 'http://schemas.xmlsoap.org/soap/envelope/';
  // Known deviations (faz4-provider.md Section 9.2): fields EDM fills, required in the schema,
  // left out as AkinSoft does in the field. Any other schema error fails the test.
  CDeviations: array[0..2] of string = ('EARCHIVE_REPORT_SENDDATE', 'CANCEL_EARCHIVE_REPORT_SENDDATE',
    'OTHER_ENTEGRATION');

{ TFakeHttp }

constructor TFakeHttp.Create;
begin
  inherited Create;
  FRequests := TList<TEBelgeHttpRequest>.Create;
  FReplies := TObjectDictionary<string, TQueue<TEBelgeHttpResponse>>.Create([doOwnsValues]);
end;

destructor TFakeHttp.Destroy;
begin
  FReplies.Free;
  FRequests.Free;
  inherited;
end;

procedure TFakeHttp.Reply(const AAction: string; AStatus: Integer; const ABody: string);
begin
  ReplyBytes(AAction, AStatus, TEncoding.UTF8.GetBytes(ABody));
end;

procedure TFakeHttp.ReplyBytes(const AAction: string; AStatus: Integer; const ABody: TBytes);
var
  LResponse: TEBelgeHttpResponse;
begin
  if not FReplies.ContainsKey(AAction) then
    FReplies.Add(AAction, TQueue<TEBelgeHttpResponse>.Create);
  LResponse := Default(TEBelgeHttpResponse);
  LResponse.Status := AStatus;
  LResponse.ContentType := 'text/xml; charset=utf-8';
  LResponse.Body := Copy(ABody);
  FReplies[AAction].Enqueue(LResponse);
end;

procedure TFakeHttp.Fail(const AAction, AError: string);
var
  LResponse: TEBelgeHttpResponse;
begin
  if not FReplies.ContainsKey(AAction) then
    FReplies.Add(AAction, TQueue<TEBelgeHttpResponse>.Create);
  LResponse := Default(TEBelgeHttpResponse);
  LResponse.Error := AError;
  FReplies[AAction].Enqueue(LResponse);
end;

class function TFakeHttp.ActionOf(const ARequest: TEBelgeHttpRequest): string;
const
  CBody = ':Body><';
var
  LBody: string;
  LStart, LEnd: Integer;
begin
  Result := ARequest.SoapAction;
  if Result <> '' then
    Exit;
  LBody := TEncoding.UTF8.GetString(ARequest.Body);
  LStart := Pos(CBody, LBody);
  if LStart = 0 then
    Exit;
  LStart := LStart + Length(CBody);
  LEnd := LStart;
  while (LEnd <= Length(LBody)) and not CharInSet(LBody[LEnd], [' ', '>', '/']) do
    Inc(LEnd);
  Result := Copy(LBody, LStart, LEnd - LStart);
  Result := Copy(Result, Pos(':', Result) + 1, MaxInt);   // drop the prefix
end;

function TFakeHttp.Post(const ARequest: TEBelgeHttpRequest): TEBelgeHttpResponse;
var
  LQueue: TQueue<TEBelgeHttpResponse>;
begin
  FRequests.Add(ARequest);
  if FReplies.TryGetValue(ActionOf(ARequest), LQueue) and (LQueue.Count > 0) then
    Exit(LQueue.Dequeue);
  Result := Default(TEBelgeHttpResponse);
  Result.Error := 'fake: no reply for ' + ActionOf(ARequest);
end;

function TFakeHttp.Count(const AAction: string): Integer;
var
  LRequest: TEBelgeHttpRequest;
begin
  Result := 0;
  for LRequest in FRequests do
    if ActionOf(LRequest) = AAction then
      Inc(Result);
end;

function TFakeHttp.Body(AIndex: Integer): string;
begin
  Result := TEncoding.UTF8.GetString(FRequests[AIndex].Body);
end;

{ TEBelgeEdmTests - fixture }

procedure TEBelgeEdmTests.SetupFixture;
begin
  FComResult := CoInitializeEx(nil, COINIT_APARTMENTTHREADED);
end;

procedure TEBelgeEdmTests.TearDownFixture;
begin
  if Succeeded(FComResult) then
    CoUninitialize;
end;

procedure TEBelgeEdmTests.Setup;
begin
  FHttp := TFakeHttp.Create;
  FHttpRef := FHttp;
  FTraces := TList<TEBelgeTrace>.Create;
  FSettings := Default(TEBelgeSettings);
  FSettings.Provider := 'edm';
  FSettings.UserName := 'testuser';
  FSettings.Password := CPassword;
  FSettings.Test := True;
  FSettings.ChannelName := 'Test A.Ş.';
  FBelge := TRadEBelge.Create(nil);
  FBelge.Http := FHttpRef;
  FBelge.OnGetSettings := GetSettings;
  FBelge.OnTrace := Trace;
end;

procedure TEBelgeEdmTests.TearDown;
begin
  if FBelge <> nil then
    FBelge.OnTrace := nil;
  FreeAndNil(FBelge);
  FreeAndNil(FTraces);
  FHttpRef := nil;
end;

procedure TEBelgeEdmTests.GetSettings(Sender: TObject; const AVkn: string; var ASettings: TEBelgeSettings;
  var AFound: Boolean);
begin
  ASettings := FSettings;
  AFound := FSettings.Provider <> '';
end;

procedure TEBelgeEdmTests.Trace(Sender: TObject; const ATrace: TEBelgeTrace);
begin
  FTraces.Add(ATrace);
end;

class function TEBelgeEdmTests.PkOptions: TEBelgeSendOptions;
begin
  // EDM e-Fatura needs the receiver's PK alias (11059 without it, measured on the test service).
  Result := Default(TEBelgeSendOptions);
  Result.ReceiverAlias := 'urn:mail:defaultpk@x.com';
end;

class function TEBelgeEdmTests.Envelope(const AInner: string): string;
begin
  Result := '<s:Envelope xmlns:s="' + CSoapNs + '"><s:Body>' + AInner + '</s:Body></s:Envelope>';
end;

class function TEBelgeEdmTests.Fault(const ACode, AText: string): string;
begin
  // WCF shape: RequestFault in tempuri, its unqualified children reset the default namespace.
  Result := Envelope('<s:Fault><faultcode>s:Client</faultcode><faultstring xml:lang="tr-TR">' + AText +
    '</faultstring><detail><RequestFault xmlns="' + CTempuri + '"><INTL_TXN_ID xmlns="">77</INTL_TXN_ID>' +
    '<ERROR_CODE xmlns="">' + ACode + '</ERROR_CODE><ERROR_SHORT_DES xmlns="">' + AText +
    '</ERROR_SHORT_DES></RequestFault></detail></s:Fault>');
end;

procedure TEBelgeEdmTests.ReplyLogin;
begin
  FHttp.Reply('LoginRequest', 200, Envelope('<LoginResponse xmlns="' + CTempuri + '"><REQUEST_RETURN xmlns="">' +
    '<INTL_TXN_ID>1</INTL_TXN_ID><RETURN_CODE>0</RETURN_CODE></REQUEST_RETURN><SESSION_ID xmlns="">' + CSession +
    '</SESSION_ID></LoginResponse>'));
end;

function TEBelgeEdmTests.NewInvoice: TUblInvoice;
begin
  Result := TUblInvoice.Create;
  try
    TUblWriteTests.BuildInvoice(Result);
  except
    Result.Free;
    raise;
  end;
end;

class function TEBelgeEdmTests.SchemaErrors(const ABody: string): TArray<string>;
var
  LFolder, LInner, LError: string;
  LStart, LEnd, LIndex: Integer;
  LCache: IXMLDOMSchemaCollection2;
  LDoc: IXMLDOMDocument3;
  LAll: IXMLDOMParseErrorCollection;
  LKnown: Boolean;
  LDeviation: string;
begin
  LFolder := TUblWriteTests.DataFolder('wsdl\edm');
  if not TFile.Exists(TPath.Combine(LFolder, 'schema0.xsd')) then
    Assert.Fail('EDM şemaları yok: build.bat ebelge_wsdl_schemas.py ile üretir (' + LFolder + ')');
  // The body's request element alone; its schema is the WSDL's tempuri schema.
  LStart := Pos('<s:Body>', ABody) + Length('<s:Body>');
  LEnd := Pos('</s:Body>', ABody);
  LInner := Copy(ABody, LStart, LEnd - LStart);
  LInner := StringReplace(LInner, '>', ' xmlns:tns="' + CTempuri + '">', []);
  LCache := CoXMLSchemaCache60.Create;
  for LIndex := 6 downto 0 do   // imports first; the tempuri schema (schema0) imports the rest
    LCache.add(TFile.ReadAllLines(TPath.Combine(LFolder, 'index.txt'))[LIndex].Split([#9])[0],
      TPath.Combine(LFolder, TFile.ReadAllLines(TPath.Combine(LFolder, 'index.txt'))[LIndex].Split([#9])[1]));
  LDoc := CoDOMDocument60.Create;
  LDoc.async := False;
  LDoc.setProperty('MultipleErrorMessages', True);
  LDoc.schemas := LCache;
  LDoc.validateOnParse := True;
  Result := nil;
  if LDoc.loadXML(LInner) then
    Exit;
  LAll := (LDoc.parseError as IXMLDOMParseError2).allErrors;
  for LIndex := 0 to LAll.length - 1 do
  begin
    LError := Trim(LAll.item[LIndex].reason) + ' [' + LAll.item[LIndex].errorXPath + ']';
    LKnown := False;
    for LDeviation in CDeviations do
      LKnown := LKnown or (Pos(LDeviation, LError) > 0);
    if not LKnown then
      Result := Result + [LError];
  end;
end;

{ Tests: rad.core and the writer }

procedure TEBelgeEdmTests.ErrorCode_FailureSuccessAndSetFailure_KeepOrClearTheCode;
var
  LResult: TResult<Integer>;
begin
  LResult := TResult<Integer>.Failure('m', 'X');
  Assert.AreEqual('X', LResult.ErrorCode);
  Assert.AreEqual('m', LResult.ErrorMsg);
  LResult := TResult<Integer>.Success(1);   // the same variable: Result may alias it
  Assert.AreEqual('', LResult.ErrorCode);
  LResult.SetFailure('m2', 'Y');
  Assert.AreEqual('Y', LResult.ErrorCode);
  LResult.SetFailure('m3');
  Assert.AreEqual('', LResult.ErrorCode);
  LResult := TResult<Integer>.Failure('m', 'X');
  LResult := TResult<Integer>.Failure('m4');
  Assert.AreEqual('', LResult.ErrorCode, 'old code survived the one-argument Failure');
  LResult.SetFailure('m', 'Z');
  LResult.SetSuccess(2);
  Assert.AreEqual('', LResult.ErrorCode);
end;

procedure TEBelgeEdmTests.Writer_NamespacePairsAndAttributes_WriteNoDefaultNamespace;
var
  LWriter: TUblWriter;
begin
  LWriter := TUblWriter.Create('');
  try
    LWriter.BeginDocument('s:Envelope', ['s', CSoapNs, 'tns', CTempuri]);
    LWriter.Open('s:Body');
    LWriter.Open('INVOICE', ['TRXID', '0', 'UUID', '', 'ID', 'a"b']);
    LWriter.Close;
    Assert.AreEqual('<?xml version="1.0" encoding="UTF-8"?><s:Envelope xmlns:s="' + CSoapNs + '" xmlns:tns="' +
      CTempuri + '"><s:Body><INVOICE TRXID="0" ID="a&quot;b"></INVOICE></s:Body></s:Envelope>',
      UTF8ToString(LWriter.EndDocument));
  finally
    LWriter.Free;
  end;
end;

procedure TEBelgeEdmTests.ToXml_IdOption_WritesPlaceholderAndKeepsTheModel;
var
  LInvoice: TUblInvoice;
  LOptions: TUblWriteOptions;
  LPlain, LWritten: string;
begin
  LInvoice := NewInvoice;
  try
    LPlain := UTF8ToString(LInvoice.ToXml);
    LOptions := Default(TUblWriteOptions);
    LOptions.ID := 'ABC2009123456789';
    LWritten := UTF8ToString(LInvoice.ToXml(LOptions));
    Assert.Contains(LWritten, '<cbc:ID>ABC2009123456789</cbc:ID>');
    Assert.DoesNotContain(LWritten, 'RAD2026000000001');
    Assert.AreEqual('RAD2026000000001', LInvoice.ID);
    Assert.AreEqual(LPlain, UTF8ToString(LInvoice.ToXml), 'options leaked into a later ToXml');
  finally
    LInvoice.Free;
  end;
end;

procedure TEBelgeEdmTests.ToXml_SignatureVkn_PassesXsdOnlyWhenModelHasNone;
var
  LInvoice: TUblInvoice;
  LOptions: TUblWriteOptions;
  LXml: UTF8String;
begin
  LInvoice := NewInvoice;
  try
    LOptions := Default(TUblWriteOptions);
    LOptions.SignatureVkn := '4840847211';
    LInvoice.Signature.Clear;
    Assert.IsTrue(Length(TUblSchema.Validate(TUblWriteTests.SchemaFolder, LInvoice.ToXml)) > 0,
      'an unsigned invoice must fail the XSD, or this test proves nothing');
    LXml := LInvoice.ToXml(LOptions);
    Assert.AreEqual('', string.Join(sLineBreak, TUblSchema.Validate(TUblWriteTests.SchemaFolder, LXml)), 'XSD');
    Assert.Contains(UTF8ToString(LXml), '<cbc:ID schemeID="VKN_TCKN">4840847211</cbc:ID>');
    Assert.AreEqual(0, LInvoice.Signature.Count, 'the model changed');
    TUblWriteTests.BuildInvoice(LInvoice);   // adds the model's own signature again
    LXml := LInvoice.ToXml(LOptions);
    Assert.DoesNotContain(UTF8ToString(LXml), '4840847211', 'placeholder written next to the model signature');
  finally
    LInvoice.Free;
  end;
end;

{ Tests: envelopes and translation }

procedure TEBelgeEdmTests.Envelopes_EveryOperation_MatchTheWsdlSchema;
var
  LInvoice: TUblInvoice;
  LCancel: TEBelgeCancelOptions;
  LIndex: Integer;
  LReport: TStringList;
  LErrors: TArray<string>;
begin
  ReplyLogin;
  FHttp.Reply('CheckUserRequest', 200, Envelope('<CheckUserResponse xmlns="' + CTempuri + '"/>'));
  FHttp.Reply('SendInvoiceRequest', 200, Envelope('<SendInvoiceResponse xmlns="' + CTempuri + '"/>'));
  FHttp.Reply('GetInvoiceStatusRequest', 200, Envelope('<GetInvoiceStatusResponse xmlns="' + CTempuri + '"/>'));
  FHttp.Reply('CancelInvoiceRequest', 200, Envelope('<CancelInvoiceResponse xmlns="' + CTempuri + '"/>'));
  FHttp.Reply('GetInvoiceRequest', 200, Envelope('<GetInvoiceResponse xmlns="' + CTempuri + '"/>'));
  FHttp.Reply('LogoutRequest', 200, Envelope('<LogoutResponse xmlns="' + CTempuri + '"/>'));
  FBelge.CheckUser(CVkn, '1111111111');
  LInvoice := NewInvoice;
  try
    LInvoice.ID := '';
    FBelge.Send(CVkn, LInvoice, PkOptions);
    LInvoice.ProfileID := TUblProfile.EArsivFatura;
    FBelge.Send(CVkn, LInvoice, PkOptions);
  finally
    LInvoice.Free;
  end;
  FBelge.Status(CVkn, ekEFatura, 'F47AC10B-58CC-4372-A567-0E02B2C3D479');
  LCancel := Default(TEBelgeCancelOptions);
  LCancel.InvoiceNo := 'ABC2026000000001';
  FBelge.Cancel(CVkn, ekEArsiv, 'F47AC10B-58CC-4372-A567-0E02B2C3D479', LCancel);
  FBelge.Render(CVkn, ekEFatura, 'F47AC10B-58CC-4372-A567-0E02B2C3D479', efPdf);
  FBelge.CloseSessions;
  Assert.AreEqual(8, FHttp.Requests.Count, 'login + 7 operations + logout expected');
  LReport := TStringList.Create;
  try
    for LIndex := 0 to FHttp.Requests.Count - 1 do
    begin
      Assert.AreEqual('text/xml; charset=utf-8', FHttp.Requests[LIndex].ContentType);
      LErrors := SchemaErrors(FHttp.Body(LIndex));
      if Length(LErrors) > 0 then
        LReport.Add(FHttp.Requests[LIndex].SoapAction + ': ' + string.Join(sLineBreak + '  ', LErrors));
    end;
    Assert.AreEqual('', LReport.Text);
  finally
    LReport.Free;
  end;
end;

procedure TEBelgeEdmTests.Trace_PasswordAndSession_AreMasked;
var
  LTrace: TEBelgeTrace;
  LText: string;
begin
  ReplyLogin;
  FHttp.Reply('GetInvoiceStatusRequest', 200, Envelope('<GetInvoiceStatusResponse xmlns="' + CTempuri + '"/>'));
  FBelge.Status(CVkn, ekEFatura, 'X');
  Assert.AreEqual(2, FTraces.Count);
  Assert.Contains(FHttp.Body(0), 'p@ss&lt;&amp;&gt;w0rd', 'the request itself carries the real password');
  for LTrace in FTraces do
  begin
    LText := TEncoding.UTF8.GetString(LTrace.Request) + TEncoding.UTF8.GetString(LTrace.Response);
    Assert.DoesNotContain(LText, 'w0rd');
    Assert.DoesNotContain(LText, CSession);
    Assert.AreEqual('edm', LTrace.Provider);
  end;
  Assert.AreEqual('Login', FTraces[0].Operation);
  Assert.Contains(TEncoding.UTF8.GetString(FTraces[0].Response), '<SESSION_ID xmlns="">***</SESSION_ID>');
end;

procedure TEBelgeEdmTests.Send_EmptyId_SendsPlaceholderAndPrefixAndStoresTheNumber;
var
  LInvoice: TUblInvoice;
  LOptions: TEBelgeSendOptions;
  LSent: TResult<TEBelgeSent>;
  LBody, LContent: string;
begin
  ReplyLogin;
  FHttp.Reply('SendInvoiceRequest', 200, Envelope('<SendInvoiceResponse xmlns="' + CTempuri + '"><REQUEST_RETURN ' +
    'xmlns=""><INTL_TXN_ID>555</INTL_TXN_ID><RETURN_CODE>0</RETURN_CODE></REQUEST_RETURN><INVOICE xmlns="" ' +
    'TRXID="0" ID="ABC2026000000123" UUID="f47ac10b-58cc-4372-a567-0e02b2c3d479"><HEADER><STATUS>SEND - PROCESSING' +
    '</STATUS></HEADER></INVOICE></SendInvoiceResponse>'));
  LInvoice := NewInvoice;
  try
    LInvoice.ID := '';
    LOptions := PkOptions;
    LOptions.SeriesPrefix := 'ABC';
    LSent := FBelge.Send(CVkn, LInvoice, LOptions);
    Assert.IsTrue(LSent.IsSuccess, LSent.ErrorMsg);
    Assert.AreEqual('ABC2026000000123', LSent.Value.No);
    Assert.AreEqual('ABC2026000000123', LInvoice.ID, 'the assigned number goes back into the model');
    Assert.AreEqual('555', LSent.Value.TxnId);
    Assert.IsTrue(LSent.Value.State = esProcessing);
  finally
    LInvoice.Free;
  end;
  LBody := FHttp.Body(1);
  Assert.AreEqual('SendInvoiceRequest', FHttp.Requests[1].SoapAction);
  Assert.Contains(LBody, '<INVOICESERIAL_REQUESTED>ABC</INVOICESERIAL_REQUESTED>');
  Assert.Contains(LBody, '<SESSION_ID>' + CSession + '</SESSION_ID>');
  Assert.Contains(LBody, '<RECEIVER vkn="11111111111" alias="urn:mail:defaultpk@x.com"/>');
  LContent := Copy(LBody, Pos('<CONTENT>', LBody) + 9, Pos('</CONTENT>', LBody) - Pos('<CONTENT>', LBody) - 9);
  Assert.Contains(TEncoding.UTF8.GetString(TNetEncoding.Base64.DecodeStringToBytes(LContent)),
    '<cbc:ID>ABC2009123456789</cbc:ID>');
end;

procedure TEBelgeEdmTests.Send_FilledId_SendsItWithoutPrefix;
var
  LInvoice: TUblInvoice;
  LOptions: TEBelgeSendOptions;
  LBody: string;
begin
  ReplyLogin;
  FHttp.Reply('SendInvoiceRequest', 200, Envelope('<SendInvoiceResponse xmlns="' + CTempuri + '"/>'));
  LInvoice := NewInvoice;
  try
    LOptions := PkOptions;
    LOptions.SeriesPrefix := 'ABC';
    Assert.IsTrue(FBelge.Send(CVkn, LInvoice, LOptions).IsSuccess);
    Assert.AreEqual('RAD2026000000001', LInvoice.ID);
  finally
    LInvoice.Free;
  end;
  LBody := FHttp.Body(1);
  Assert.DoesNotContain(LBody, 'INVOICESERIAL_REQUESTED');
end;

procedure TEBelgeEdmTests.Send_Fault11048_IsDuplicate;
var
  LInvoice: TUblInvoice;
  LSent: TResult<TEBelgeSent>;
begin
  ReplyLogin;
  FHttp.Reply('SendInvoiceRequest', 500, Fault('11048', 'Daha önce gönderdiğiniz faturayı tekrar göndermeye çalıştınız'));
  LInvoice := NewInvoice;
  try
    LSent := FBelge.Send(CVkn, LInvoice, PkOptions);
  finally
    LInvoice.Free;
  end;
  Assert.IsFalse(LSent.IsSuccess);
  Assert.AreEqual(TEBelgeErr.Duplicate, LSent.ErrorCode);
  Assert.StartsWith('11048: ', LSent.ErrorMsg);
end;

procedure TEBelgeEdmTests.Send_TransportError_IsUncertain;
var
  LInvoice: TUblInvoice;
  LSent: TResult<TEBelgeSent>;
begin
  ReplyLogin;
  FHttp.Fail('SendInvoiceRequest', 'timeout');
  LInvoice := NewInvoice;
  try
    LSent := FBelge.Send(CVkn, LInvoice, PkOptions);
  finally
    LInvoice.Free;
  end;
  Assert.AreEqual(TEBelgeErr.Uncertain, LSent.ErrorCode);
  Assert.AreEqual(1, FHttp.Count('SendInvoiceRequest'), 'a state-changing call is never retried');
end;

procedure TEBelgeEdmTests.Send_Http404NotUtf8_IsSettingsAndTraceKeepsTheBytes;
const
  CPage: array[0..2] of string = ('<html><body>Sayfa bulunamad', '</body></html>', 'Sayfa bulunamadı');
var
  LBody: TBytes;
  LInvoice: TUblInvoice;
  LSent: TResult<TEBelgeSent>;
  LTraced: Boolean;
begin
  // A Windows-1254 error page: $FD is 'ı' there and not valid UTF-8. The 404 must stay Settings (nothing
  // was processed), not turn into Uncertain through an EEncodingError while masking or quoting the page.
  LBody := TEncoding.ASCII.GetBytes(CPage[0]) + [$FD] + TEncoding.ASCII.GetBytes(CPage[1]);
  for LTraced in [True, False] do
  begin
    if not LTraced then
      FBelge.OnTrace := nil;
    FTraces.Clear;
    ReplyLogin;
    FHttp.ReplyBytes('SendInvoiceRequest', 404, LBody);
    LInvoice := NewInvoice;
    try
      LSent := FBelge.Send(CVkn, LInvoice, PkOptions);
    finally
      LInvoice.Free;
    end;
    Assert.AreEqual(TEBelgeErr.Settings, LSent.ErrorCode, LSent.ErrorMsg);
    Assert.Contains(LSent.ErrorMsg, CPage[2]);
    if LTraced then
      Assert.AreEqual<Byte>(LBody, FTraces[FTraces.Count - 1].Response, 'the trace keeps the bytes as sent');
  end;
end;

procedure TEBelgeEdmTests.Send_InvalidDocumentOrPrefix_IsRejectedWithoutARequest;
var
  LInvoice: TUblInvoice;
  LOptions: TEBelgeSendOptions;
  LSent: TResult<TEBelgeSent>;
begin
  LInvoice := NewInvoice;
  try
    LOptions := PkOptions;
    LOptions.SeriesPrefix := 'Ab1';
    LSent := FBelge.Send(CVkn, LInvoice, LOptions);
    Assert.AreEqual(TEBelgeErr.Rejected, LSent.ErrorCode);
    LInvoice.UUID := '';
    LSent := FBelge.Send(CVkn, LInvoice, PkOptions);
    Assert.AreEqual(TEBelgeErr.Rejected, LSent.ErrorCode);
    Assert.Contains(LSent.ErrorMsg, 'UUID');
  finally
    LInvoice.Free;
  end;
  Assert.AreEqual(0, FHttp.Requests.Count);
  Assert.WillRaise(
    procedure
    begin
      FBelge.Send(CVkn, nil, PkOptions);
    end, EArgumentNilException);
end;

procedure TEBelgeEdmTests.Send_Email_IsUnsupported;
var
  LInvoice: TUblInvoice;
  LOptions: TEBelgeSendOptions;
begin
  ReplyLogin;
  LInvoice := NewInvoice;
  try
    LOptions := PkOptions;
    LOptions.Email := 'a@b.com';
    Assert.AreEqual(TEBelgeErr.Unsupported, FBelge.Send(CVkn, LInvoice, LOptions).ErrorCode);
  finally
    LInvoice.Free;
  end;
  Assert.AreEqual(0, FHttp.Requests.Count, 'a provider rule is checked before the login');
end;

procedure TEBelgeEdmTests.Send_EFaturaWithoutReceiverAlias_IsRejectedWithoutARequest;
var
  LInvoice: TUblInvoice;
  LSent: TResult<TEBelgeSent>;
begin
  LInvoice := NewInvoice;
  try
    LSent := FBelge.Send(CVkn, LInvoice, Default(TEBelgeSendOptions));
  finally
    LInvoice.Free;
  end;
  Assert.AreEqual(TEBelgeErr.Rejected, LSent.ErrorCode);
  Assert.Contains(LSent.ErrorMsg, 'PK');
  Assert.AreEqual(0, FHttp.Requests.Count);
end;

procedure TEBelgeEdmTests.Send_EArsiv_SendsNoReceiverAlias;
var
  LInvoice: TUblInvoice;
  LBody: string;
begin
  ReplyLogin;
  FHttp.Reply('SendInvoiceRequest', 200, Envelope('<SendInvoiceResponse xmlns="' + CTempuri + '"/>'));
  LInvoice := NewInvoice;
  try
    LInvoice.ProfileID := TUblProfile.EArsivFatura;
    Assert.IsTrue(FBelge.Send(CVkn, LInvoice, PkOptions).IsSuccess);
  finally
    LInvoice.Free;
  end;
  LBody := FHttp.Body(1);
  Assert.DoesNotContain(LBody, 'defaultpk');
  Assert.Contains(LBody, '<EARCHIVE>true</EARCHIVE>');
end;

procedure TEBelgeEdmTests.Status_TransportError_IsNotSent;
begin
  ReplyLogin;
  FHttp.Fail('GetInvoiceStatusRequest', 'refused');
  Assert.AreEqual(TEBelgeErr.NotSent, FBelge.Status(CVkn, ekEFatura, 'X').ErrorCode);
end;

procedure TEBelgeEdmTests.Status_Codes_MapToStateAndFinal;
const
  CCodes: array[0..5] of string = ('SEND - SUCCEED', 'SEND-WAIT_APPLICATION_RESPONSE', 'PACKAGE-PROCESSING',
    'SEND-FAILED', 'ACCEPTED-SUCCEED', 'SOMETHING-NEW');
  CStates: array[0..5] of TEBelgeState = (esDelivered, esWaitingAnswer, esProcessing, esFailed, esAccepted,
    esUnknown);
  CFinal: array[0..5] of Boolean = (True, False, False, True, True, False);
var
  LIndex: Integer;
  LStatus: TResult<TEBelgeStatus>;
begin
  ReplyLogin;
  for LIndex := 0 to High(CCodes) do
    FHttp.Reply('GetInvoiceStatusRequest', 200, Envelope('<GetInvoiceStatusResponse xmlns="' + CTempuri + '">' +
      '<INVOICE_STATUS xmlns="" TRXID="0" UUID="U1" ID="ABC2026000000009"><STATUS>' + CCodes[LIndex] +
      '</STATUS><STATUS_DESCRIPTION>açıklama</STATUS_DESCRIPTION><GIB_STATUS_CODE>1300</GIB_STATUS_CODE>' +
      '</INVOICE_STATUS></GetInvoiceStatusResponse>'));
  for LIndex := 0 to High(CCodes) do
  begin
    LStatus := FBelge.Status(CVkn, ekEFatura, 'U1');
    Assert.IsTrue(LStatus.IsSuccess, LStatus.ErrorMsg);
    Assert.IsTrue(LStatus.Value.State = CStates[LIndex], CCodes[LIndex]);
    Assert.AreEqual(CFinal[LIndex], LStatus.Value.Final, CCodes[LIndex]);
    Assert.AreEqual(CCodes[LIndex], LStatus.Value.Code);
    Assert.AreEqual('ABC2026000000009', LStatus.Value.No);
    Assert.AreEqual('1300', LStatus.Value.ResponseCode);
  end;
end;

procedure TEBelgeEdmTests.Status_Fault11017_IsNotFound;
var
  LStatus: TResult<TEBelgeStatus>;
  LInvoice: TUblInvoice;
begin
  ReplyLogin;
  FHttp.Reply('GetInvoiceStatusRequest', 500, Fault('11017', 'Fatura bulunamadı'));
  LStatus := FBelge.Status(CVkn, ekEFatura, 'X');
  Assert.AreEqual(TEBelgeErr.NotFound, LStatus.ErrorCode);
  // The same code on Send is a business-rule rejection, not NotFound.
  FHttp.Reply('SendInvoiceRequest', 500, Fault('11017', 'Fatura bulunamadı'));
  LInvoice := NewInvoice;
  try
    Assert.AreEqual(TEBelgeErr.Rejected, FBelge.Send(CVkn, LInvoice, PkOptions).ErrorCode);
  finally
    LInvoice.Free;
  end;
end;

procedure TEBelgeEdmTests.SessionLost_LogsInOnceAndRetries;
var
  LUser: TResult<TEBelgeUser>;
begin
  ReplyLogin;
  ReplyLogin;
  FHttp.Reply('CheckUserRequest', 500, Fault('10011', 'Oturum geçersiz'));
  FHttp.Reply('CheckUserRequest', 200, Envelope('<CheckUserResponse xmlns="' + CTempuri + '"/>'));
  LUser := FBelge.CheckUser(CVkn, '1111111111');
  Assert.IsTrue(LUser.IsSuccess, LUser.ErrorMsg);
  Assert.AreEqual(2, FHttp.Count('LoginRequest'));
  Assert.AreEqual(2, FHttp.Count('CheckUserRequest'));
end;

procedure TEBelgeEdmTests.SessionLost_Twice_IsNotSent;
var
  LInvoice: TUblInvoice;
begin
  ReplyLogin;
  ReplyLogin;
  FHttp.Reply('SendInvoiceRequest', 500, Fault('10011', 'Oturum geçersiz'));
  FHttp.Reply('SendInvoiceRequest', 500, Fault('10011', 'Oturum geçersiz'));
  LInvoice := NewInvoice;
  try
    Assert.AreEqual(TEBelgeErr.NotSent, FBelge.Send(CVkn, LInvoice, PkOptions).ErrorCode);
  finally
    LInvoice.Free;
  end;
  Assert.AreEqual(2, FHttp.Count('SendInvoiceRequest'));
end;

procedure TEBelgeEdmTests.Login_FaultIsSettings_TransportIsNotSent;
var
  LInvoice: TUblInvoice;
begin
  FHttp.Reply('LoginRequest', 500, Fault('10003', 'Kullanıcı adı veya şifre hatalı'));
  Assert.AreEqual(TEBelgeErr.Settings, FBelge.Status(CVkn, ekEFatura, 'X').ErrorCode);
  FHttp.Fail('LoginRequest', 'refused');
  LInvoice := NewInvoice;
  try
    // Even for Send: the document never left, only the login failed.
    Assert.AreEqual(TEBelgeErr.NotSent, FBelge.Send(CVkn, LInvoice, PkOptions).ErrorCode);
  finally
    LInvoice.Free;
  end;
  Assert.AreEqual(0, FHttp.Count('SendInvoiceRequest'));
end;

procedure TEBelgeEdmTests.CheckUser_Aliases_InvoiceOnly;
var
  LUser: TResult<TEBelgeUser>;
begin
  ReplyLogin;
  FHttp.Reply('CheckUserRequest', 200, Envelope('<CheckUserResponse xmlns="' + CTempuri + '">' +
    '<USER xmlns=""><IDENTIFIER>1111111111</IDENTIFIER><ALIAS>urn:mail:defaultpk@x.com</ALIAS><TITLE>Alıcı A.Ş.' +
    '</TITLE><TYPE>OZEL</TYPE><REGISTER_TIME>2015-03-17T16:50:16</REGISTER_TIME><UNIT>PK</UNIT><DOCUMENTTYPE>INVOICE</DOCUMENTTYPE>' +
    '</USER><USER xmlns=""><IDENTIFIER>1111111111</IDENTIFIER><ALIAS>urn:mail:irsaliyepk@x.com</ALIAS>' +
    '<DOCUMENTTYPE>DESPATCHADVICE</DOCUMENTTYPE></USER></CheckUserResponse>'));
  FHttp.Reply('CheckUserRequest', 200, Envelope('<CheckUserResponse xmlns="' + CTempuri + '"/>'));
  LUser := FBelge.CheckUser(CVkn, '1111111111');
  Assert.IsTrue(LUser.Value.Registered);
  Assert.AreEqual(1, Integer(Length(LUser.Value.Aliases)));
  Assert.AreEqual('urn:mail:defaultpk@x.com', LUser.Value.Aliases[0].Alias);
  Assert.AreEqual('PK', LUser.Value.Aliases[0].AliasType, 'EDM gives PK/GB in UNIT (measured)');
  Assert.AreEqual('Alıcı A.Ş.', LUser.Value.Title);
  Assert.AreEqual(EncodeDate(2015, 3, 17), Trunc(LUser.Value.RegisteredAt), 0);
  LUser := FBelge.CheckUser(CVkn, '2222222222');
  Assert.IsTrue(LUser.IsSuccess);
  Assert.IsFalse(LUser.Value.Registered, 'not a user is a result, not an error');
end;

procedure TEBelgeEdmTests.Unsupported_KindOrOperation_SendsNothing;
begin
  Assert.AreEqual(TEBelgeErr.Unsupported, FBelge.CheckUser(CVkn, '1', ekEArsiv).ErrorCode);
  Assert.AreEqual(TEBelgeErr.Unsupported, FBelge.Cancel(CVkn, ekEFatura, 'X',
    Default(TEBelgeCancelOptions)).ErrorCode);
  Assert.IsFalse(FBelge.Supports(CVkn, ekEFatura, eoCancel));
  Assert.IsTrue(FBelge.Supports(CVkn, ekEArsiv, eoCancel));
  Assert.AreEqual(0, FHttp.Requests.Count, 'an unsupported call must not even log in');
end;

procedure TEBelgeEdmTests.Render_Content_IsDecoded_EmptyIsNotFound;
var
  LBytes: TResult<TBytes>;
begin
  ReplyLogin;
  FHttp.Reply('GetInvoiceRequest', 200, Envelope('<GetInvoiceResponse xmlns="' + CTempuri + '"><INVOICE xmlns="" ' +
    'TRXID="0"><CONTENT>JVBERi0xLjQK</CONTENT></INVOICE></GetInvoiceResponse>'));
  FHttp.Reply('GetInvoiceRequest', 200, Envelope('<GetInvoiceResponse xmlns="' + CTempuri + '"/>'));
  LBytes := FBelge.Render(CVkn, ekEFatura, 'X', efPdf);
  Assert.IsTrue(LBytes.IsSuccess, LBytes.ErrorMsg);
  Assert.AreEqual('%PDF-1.4'#10, TEncoding.ANSI.GetString(LBytes.Value));
  Assert.Contains(FHttp.Body(1), '<INVOICE_CONTENT_TYPE>PDF</INVOICE_CONTENT_TYPE>');
  Assert.AreEqual(TEBelgeErr.NotFound, FBelge.Render(CVkn, ekEFatura, 'X', efHtml).ErrorCode);
  Assert.Contains(FHttp.Body(2), '<INVOICE_CONTENT_TYPE>HTML</INVOICE_CONTENT_TYPE>');
end;

procedure TEBelgeEdmTests.Cancel_EArsiv_ReturnsCancelled;
var
  LStatus: TResult<TEBelgeStatus>;
  LOptions: TEBelgeCancelOptions;
begin
  ReplyLogin;
  FHttp.Reply('CancelInvoiceRequest', 200, Envelope('<CancelInvoiceResponse xmlns="' + CTempuri + '"><REQUEST_RETURN ' +
    'xmlns=""><INTL_TXN_ID>9</INTL_TXN_ID><RETURN_CODE>0</RETURN_CODE></REQUEST_RETURN></CancelInvoiceResponse>'));
  LOptions := Default(TEBelgeCancelOptions);
  LOptions.InvoiceNo := 'ABC2026000000001';
  LStatus := FBelge.Cancel(CVkn, ekEArsiv, 'U1', LOptions);
  Assert.IsTrue(LStatus.IsSuccess, LStatus.ErrorMsg);
  Assert.IsTrue(LStatus.Value.State = esCancelled);
  Assert.IsTrue(LStatus.Value.Final);
  Assert.Contains(FHttp.Body(1), '<INVOICE TRXID="0" UUID="U1" ID="ABC2026000000001">');
end;

{ Tests: component }

procedure TEBelgeEdmTests.Component_NoHandlerOrNotFoundOrUnknownProvider_IsSettings;
begin
  FSettings.Provider := '';
  Assert.AreEqual(TEBelgeErr.Settings, FBelge.Status(CVkn, ekEFatura, 'X').ErrorCode);
  FSettings.Provider := 'yok';
  Assert.AreEqual(TEBelgeErr.Settings, FBelge.Status(CVkn, ekEFatura, 'X').ErrorCode);
  FBelge.OnGetSettings := nil;
  Assert.AreEqual(TEBelgeErr.Settings, FBelge.Status(CVkn, ekEFatura, 'X').ErrorCode);
  Assert.AreEqual(0, FHttp.Requests.Count);
end;

procedure TEBelgeEdmTests.Component_SameSettings_ReuseProvider_ChangedSettings_CloseOld;
var
  LFirst, LSecond: IEBelgeProvider;
begin
  ReplyLogin;
  FHttp.Reply('GetInvoiceStatusRequest', 200, Envelope('<GetInvoiceStatusResponse xmlns="' + CTempuri + '"/>'));
  FHttp.Reply('LogoutRequest', 200, Envelope('<LogoutResponse xmlns="' + CTempuri + '"/>'));
  LFirst := FBelge.Provider(CVkn).Value;
  Assert.IsTrue(LFirst.Status(CVkn, ekEFatura, 'X').IsSuccess);
  LSecond := FBelge.Provider(CVkn).Value; 
  Assert.IsTrue(LFirst = LSecond, 'same settings must reuse the logged-in provider');
  FSettings.Password := 'yeni';
  LSecond := FBelge.Provider(CVkn).Value; 
  Assert.IsFalse(LFirst = LSecond, 'a changed password must give a new provider');
  Assert.AreEqual(1, FHttp.Count('LogoutRequest'), 'the old session is closed');
  FBelge.CloseSessions;
  Assert.AreEqual(1, FHttp.Count('LogoutRequest'), 'the new provider never logged in: nothing to close');
  FBelge.CloseSessions;
end;

procedure TEBelgeEdmTests.Component_LiveWithoutUrl_IsSettings;
var
  LStatus: TResult<TEBelgeStatus>;
begin
  FSettings.Test := False;
  LStatus := FBelge.Status(CVkn, ekEFatura, 'X');
  Assert.AreEqual(TEBelgeErr.Settings, LStatus.ErrorCode);
  Assert.AreEqual(0, FHttp.Requests.Count);
  FSettings.Url := 'https://bayi.example/EFaturaEDM.svc?singleWsdl';   // a WSDL address pasted into settings
  FHttp.Fail('LoginRequest', 'refused');
  FBelge.Status(CVkn, ekEFatura, 'X');
  Assert.AreEqual('https://bayi.example/EFaturaEDM.svc', FHttp.Requests[0].Url);
end;

procedure TEBelgeEdmTests.Component_Destroy_FailedLogout_DoesNotRaise;
begin
  ReplyLogin;
  FHttp.Reply('GetInvoiceStatusRequest', 200, Envelope('<GetInvoiceStatusResponse xmlns="' + CTempuri + '"/>'));
  FHttp.Fail('LogoutRequest', 'refused');
  Assert.IsTrue(FBelge.Status(CVkn, ekEFatura, 'X').IsSuccess);
  FreeAndNil(FBelge);
  Assert.AreEqual(1, FHttp.Count('LogoutRequest'));
  Assert.AreEqual('Logout', FTraces.Last.Operation, 'the failed logout reaches OnTrace');
  Assert.AreEqual(0, FTraces.Last.HttpStatus);
end;

procedure TEBelgeEdmTests.Inbox_AndMarkRead_MatchTheWsdl_ContentLoads;
var
  LSource, LRead: TUblInvoice;
  LInbox: TResult<TArray<TEBelgeIncoming>>;
  LIndex: Integer;
  LReport: TStringList;
  LErrors: TArray<string>;
  LQuery: TEBelgeInboxQuery;
begin
  LQuery := Default(TEBelgeInboxQuery);
  LQuery.StartDate := EncodeDate(2026, 10, 1);   // no EndDate: EDM needs one (11098, measured), today is sent
  LSource := NewInvoice;
  try
    ReplyLogin;
    FHttp.Reply('GetInvoiceRequest', 200, Envelope('<GetInvoiceResponse xmlns="' + CTempuri + '"><INVOICE ' +
      'xmlns="" ID="' + LSource.ID + '" UUID="' + LSource.UUID + '"><HEADER><SENDER>1234567890</SENDER>' +
      '<SUPPLIER>Satıcı A.Ş.</SUPPLIER><ISSUE_DATE>2026-11-20</ISSUE_DATE><PROFILEID>TEMELFATURA</PROFILEID>' +
      '</HEADER><CONTENT>' + TNetEncoding.Base64.EncodeBytesToString(BytesOf(RawByteString(LSource.ToXml))) +
      '</CONTENT></INVOICE></GetInvoiceResponse>'));
    FHttp.Reply('MarkInvoiceRequest', 200, Envelope('<MarkInvoiceResponse xmlns="' + CTempuri + '"/>'));
    LInbox := FBelge.Inbox(CVkn, LQuery);
    Assert.IsTrue(LInbox.IsSuccess, LInbox.ErrorMsg);
    Assert.AreEqual(1, Length(LInbox.Value));
    Assert.AreEqual('1234567890', LInbox.Value[0].SenderVkn);
    LRead := TUblInvoice.Create;
    try
      Assert.AreEqual(0, Length(LRead.LoadFromXml(LInbox.Value[0].Xml)), 'reader warnings');
      Assert.AreEqual(LSource.UUID, LRead.UUID);
    finally
      LRead.Free;
    end;
    Assert.IsTrue(FBelge.MarkRead(CVkn, [LSource.UUID]).IsSuccess);
  finally
    LSource.Free;
  end;
  Assert.Contains(FHttp.Body(1), '<START_DATE>2026-10-01</START_DATE><END_DATE>' +
    FormatDateTime('yyyy-mm-dd', Date) + '</END_DATE>');
  Assert.Contains(FHttp.Body(1), '<READ_INCLUDED>false</READ_INCLUDED><DIRECTION>IN</DIRECTION>' +
    '</INVOICE_SEARCH_KEY><HEADER_ONLY>N</HEADER_ONLY><INVOICE_CONTENT_TYPE>XML</INVOICE_CONTENT_TYPE>');
  Assert.Contains(FHttp.Body(2), '<MARK value="READ"><INVOICE TRXID="0" UUID="');
  LReport := TStringList.Create;
  try
    for LIndex := 1 to 2 do
    begin
      LErrors := SchemaErrors(FHttp.Body(LIndex));
      if Length(LErrors) > 0 then
        LReport.Add(FHttp.Requests[LIndex].SoapAction + ': ' + string.Join(sLineBreak + '  ', LErrors));
    end;
    Assert.AreEqual('', LReport.Text);
  finally
    LReport.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TEBelgeEdmTests);

end.
