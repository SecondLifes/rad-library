unit rad.ebelge.izibiz.Tests;

{ Faz 6, network-free (faz4-provider.md Section 13.1): the Izibiz envelopes against the services' own
  XSDs, the three endpoints, ERROR_TYPE in an HTTP 200 body, the nested e-Arsiv fault, the ZIP both ways,
  status mapping and masking, through the fake IEBelgeHttp of rad.ebelge.edm.Tests. The canned responses
  follow the XSDs; recordings from the Izibiz test service are under src/test/data/ebelge/responses/izibiz. }

interface

uses
  DUnitX.TestFramework,
  System.SysUtils, System.Classes, System.Generics.Collections,
  rad.core, rad.ebelge, rad.ebelge.edm.Tests;

type
  [TestFixture]
  TEBelgeIzibizTests = class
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
    procedure Reply(const ARequest, AInner: string; AArchive: Boolean = False);
    function NewInvoice(AEArsiv: Boolean): TUblInvoice;
    class procedure AddSendingType(AInvoice: TUblInvoice); static;
    function RequestOf(const AAction: string): string;
    class function Envelope(const AInner: string): string; static;
    class function Response(const AName, AInner: string; AArchive: Boolean = False): string; static;
    class function ErrorType(const ACode, AText: string): string; static;
    class function Fault(const ACode, AText: string; AArchive: Boolean): string; static;
    class function Between(const AText, AStart, AEnd: string): string; static;
    class function Unzip(const ABytes: TBytes; out AName: string): TBytes; static;
    class function Zip(const AData: string): TBytes; static;
    class function ZipBytes(const AData: TBytes): TBytes; static;
    class function SchemaErrors(const ARequest: TEBelgeHttpRequest): TArray<string>; static;
  public
    [SetupFixture] procedure SetupFixture;
    [TearDownFixture] procedure TearDownFixture;
    [Setup] procedure Setup;
    [TearDown] procedure TearDown;
    [Test] procedure Envelopes_EveryOperation_MatchTheServiceSchemas;
    [Test] procedure Url_TestLiveAndBase_PickTheService;
    [Test] procedure Send_EFatura_PlaceholderPrefixSignerAndNumber;
    [Test] procedure Send_FilledId_SendsItWithoutPrefix;
    [Test] procedure Send_FirstSeriesNumber_IsKept_PlaceholderEchoIsNot;
    [Test] procedure Send_NoIdNoPrefix_IsRejected_Fault2005_IsDuplicate;
    [Test] procedure Send_EArsivWithoutSendingType_IsRejectedBeforeLogin;
    [Test] procedure Send_EArsiv_ZippedCompressedWithEmail;
    [Test] procedure ErrorType_InHttp200_IsClassifiedNotSuccess;
    [Test] procedure ReturnCode_NonZero_IsRejected;
    [Test] procedure Fault_NestedArchive_SessionLostRetriesOnce;
    [Test] procedure Fault_UnexpectedError_UncertainInSend_NotSentInRead;
    [Test] procedure Login_ErrorTypeIsSettings_SessionTravelsInHeader;
    [Test] procedure Status_EFatura_CodesMapToStateAndFinal;
    [Test] procedure Status_EArsiv_200IsNotFound_10008IsNot_201IsCancelled;
    [Test] procedure Render_ZippedOrPlain_IsUnpacked_EmptyIsNotFound;
    [Test] procedure Cancel_EArsiv_SendsDateAmountAndNote;
    [Test] procedure CheckUser_InvoiceAliasesOnly;
    [Test] procedure Trace_PasswordApiKeyAndSession_AreMasked;
    [Test] procedure Inbox_ZippedAndPlainUbl_LoadIntoTUblInvoice;
    [Test] procedure MarkRead_ReadAndUnread_EnvelopesMatchTheSchema;
  end;

implementation

uses
  System.IOUtils, System.NetEncoding, System.Zip, Winapi.ActiveX, Winapi.msxml,
  rad.ebelge.invoice.Tests;

const
  CVkn = '1234567890';
  CSession = 'IZ-SES-51c0';
  CPassword = 'p@ss<&>w0rd';
  CApiKey = 'KEY-9d2e';
  CUuid = 'F47AC10B-58CC-4372-A567-0E02B2C3D479';
  CSoapNs = 'http://schemas.xmlsoap.org/soap/envelope/';
  CWsdlNs = 'http://schemas.i2i.com/ei/wsdl';
  CArchiveNs = 'http://schemas.i2i.com/ei/wsdl/archive';

{ TEBelgeIzibizTests - fixture }

procedure TEBelgeIzibizTests.SetupFixture;
begin
  FComResult := CoInitializeEx(nil, COINIT_APARTMENTTHREADED);
end;

procedure TEBelgeIzibizTests.TearDownFixture;
begin
  if Succeeded(FComResult) then
    CoUninitialize;
end;

procedure TEBelgeIzibizTests.Setup;
begin
  FHttp := TFakeHttp.Create;
  FHttpRef := FHttp;
  FTraces := TList<TEBelgeTrace>.Create;
  FSettings := Default(TEBelgeSettings);
  FSettings.Provider := 'izibiz';
  FSettings.UserName := 'izuser';
  FSettings.Password := CPassword;
  FSettings.Test := True;
  FSettings.ChannelName := 'Test A.Ş.';
  FBelge := TRadEBelge.Create(nil);
  FBelge.Http := FHttpRef;
  FBelge.OnGetSettings := GetSettings;
  FBelge.OnTrace := Trace;
end;

procedure TEBelgeIzibizTests.TearDown;
begin
  if FBelge <> nil then
    FBelge.OnTrace := nil;
  FreeAndNil(FBelge);
  FreeAndNil(FTraces);
  FHttpRef := nil;
end;

procedure TEBelgeIzibizTests.GetSettings(Sender: TObject; const AVkn: string; var ASettings: TEBelgeSettings;
  var AFound: Boolean);
begin
  ASettings := FSettings;
  AFound := True;
end;

procedure TEBelgeIzibizTests.Trace(Sender: TObject; const ATrace: TEBelgeTrace);
begin
  FTraces.Add(ATrace);
end;

{ TEBelgeIzibizTests - helpers }

class function TEBelgeIzibizTests.Envelope(const AInner: string): string;
begin
  Result := '<S:Envelope xmlns:S="' + CSoapNs + '"><S:Body>' + AInner + '</S:Body></S:Envelope>';
end;

class function TEBelgeIzibizTests.Response(const AName, AInner: string; AArchive: Boolean): string;
const
  CNs: array[Boolean] of string = (CWsdlNs, CArchiveNs);
begin
  // JAX-WS shape: the wrapper prefixed, its children unqualified.
  Result := Envelope('<ns2:' + AName + ' xmlns:ns2="' + CNs[AArchive] + '">' + AInner + '</ns2:' + AName + '>');
end;

class function TEBelgeIzibizTests.ErrorType(const ACode, AText: string): string;
begin
  Result := '<ERROR_TYPE><INTL_TXN_ID>91</INTL_TXN_ID><ERROR_CODE>' + ACode + '</ERROR_CODE><ERROR_SHORT_DES>' +
    AText + '</ERROR_SHORT_DES></ERROR_TYPE>';
end;

class function TEBelgeIzibizTests.Fault(const ACode, AText: string; AArchive: Boolean): string;
var
  LError: string;
begin
  LError := '<INTL_TXN_ID>92</INTL_TXN_ID><ERROR_CODE>' + ACode + '</ERROR_CODE><ERROR_SHORT_DES>' + AText +
    '</ERROR_SHORT_DES>';
  if AArchive then   // e-Arsiv nests the error one level deeper (RequestFaultType)
    LError := '<ns2:RequestFault xmlns:ns2="' + CArchiveNs + '"><RequestFaultResponse>' + LError +
      '</RequestFaultResponse></ns2:RequestFault>'
  else
    LError := '<ns2:RequestFault xmlns:ns2="' + CWsdlNs + '">' + LError + '</ns2:RequestFault>';
  Result := Envelope('<S:Fault><faultcode>S:Server</faultcode><faultstring>' + AText + '</faultstring><detail>' +
    LError + '</detail></S:Fault>');
end;

procedure TEBelgeIzibizTests.Reply(const ARequest, AInner: string; AArchive: Boolean);
begin
  FHttp.Reply(ARequest, 200, Response(StringReplace(ARequest, 'Request', 'Response', []), AInner, AArchive));
end;

procedure TEBelgeIzibizTests.ReplyLogin;
begin
  Reply('LoginRequest', '<SESSION_ID>' + CSession + '</SESSION_ID>');
end;

function TEBelgeIzibizTests.NewInvoice(AEArsiv: Boolean): TUblInvoice;
begin
  Result := TUblInvoice.Create;
  try
    TUblWriteTests.BuildInvoice(Result);
    AddSendingType(Result);   // required by Izibiz on e-Arsiv, harmless on e-Fatura
    if AEArsiv then
      Result.ProfileID := TUblProfile.EArsivFatura;
  except
    Result.Free;
    raise;
  end;
end;

class procedure TEBelgeIzibizTests.AddSendingType(AInvoice: TUblInvoice);
var
  LRef: TUblDocumentReference;
begin
  LRef := TUblDocumentReference.Create;
  AInvoice.AdditionalDocumentReference.Add(LRef);
  LRef.ID := '1';
  LRef.IssueDate := AInvoice.IssueDate;
  LRef.DocumentTypeCode := 'SendingType';
  LRef.DocumentType := 'KAGIT';
end;

function TEBelgeIzibizTests.RequestOf(const AAction: string): string;
var
  LIndex: Integer;
begin
  for LIndex := FHttp.Requests.Count - 1 downto 0 do
    if Pos(':' + AAction, FHttp.Body(LIndex)) > 0 then
      Exit(FHttp.Body(LIndex));
  Result := '';
end;

class function TEBelgeIzibizTests.Between(const AText, AStart, AEnd: string): string;
var
  LStart, LEnd: Integer;
begin
  LStart := Pos(AStart, AText);
  if LStart = 0 then
    Exit('');
  LStart := LStart + Length(AStart);
  LEnd := Pos(AEnd, AText, LStart);
  Result := Copy(AText, LStart, LEnd - LStart);
end;

class function TEBelgeIzibizTests.Unzip(const ABytes: TBytes; out AName: string): TBytes;
var
  LStream: TBytesStream;
  LZip: TZipFile;
begin
  LStream := TBytesStream.Create(ABytes);
  try
    LZip := TZipFile.Create;
    try
      LZip.Open(LStream, zmRead);
      Assert.AreEqual(1, LZip.FileCount, 'one entry');
      AName := LZip.FileName[0];
      LZip.Read(0, Result);
    finally
      LZip.Free;
    end;
  finally
    LStream.Free;
  end;
end;

class function TEBelgeIzibizTests.Zip(const AData: string): TBytes;
begin
  Result := ZipBytes(TEncoding.UTF8.GetBytes(AData));
end;

class function TEBelgeIzibizTests.ZipBytes(const AData: TBytes): TBytes;
var
  LStream: TBytesStream;
  LZip: TZipFile;
begin
  LStream := TBytesStream.Create;
  try
    LZip := TZipFile.Create;
    try
      LZip.Open(LStream, zmWrite);
      LZip.Add(AData, 'doc.xml');
      LZip.Close;
    finally
      LZip.Free;
    end;
    Result := Copy(LStream.Bytes, 0, LStream.Size);
  finally
    LStream.Free;
  end;
end;

class function TEBelgeIzibizTests.SchemaErrors(const ARequest: TEBelgeHttpRequest): TArray<string>;
var
  LFolder, LService, LNs, LBody, LInner, LLine, LFile: string;
  LStart, LEnd, LIndex: Integer;
  LCache: IXMLDOMSchemaCollection2;
  LDoc: IXMLDOMDocument3;
  LAll: IXMLDOMParseErrorCollection;
begin
  if ARequest.Url.EndsWith('/AuthenticationWS') then
    LService := 'auth'
  else if ARequest.Url.EndsWith('/EFaturaOIB') then
    LService := 'efatura'
  else
    LService := 'earsiv';
  if LService = 'earsiv' then
    LNs := CArchiveNs
  else
    LNs := CWsdlNs;
  LFolder := TUblWriteTests.DataFolder('wsdl\izibiz\' + LService);
  if not TFile.Exists(TPath.Combine(LFolder, 'index.txt')) then
    Assert.Fail('İzibiz şemaları yok: build.bat ebelge_wsdl_schemas.py izibiz ile üretir (' + LFolder + ')');
  LFile := '';
  for LLine in TFile.ReadAllLines(TPath.Combine(LFolder, 'index.txt')) do
    if LLine.Split([#9])[0] = LNs then
      LFile := TPath.Combine(LFolder, LLine.Split([#9])[1]);
  // The request element alone; the service schema imports the entity and common schemas itself.
  LBody := TEncoding.UTF8.GetString(ARequest.Body);
  LStart := Pos('<s:Body>', LBody) + Length('<s:Body>');
  LEnd := Pos('</s:Body>', LBody);
  LInner := Copy(LBody, LStart, LEnd - LStart);
  LInner := StringReplace(LInner, '>', ' xmlns:tns="' + LNs + '">', []);
  LCache := CoXMLSchemaCache60.Create;
  LCache.add(LNs, LFile);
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
    Result := Result + [Trim(LAll.item[LIndex].reason) + ' [' + LAll.item[LIndex].errorXPath + ']'];
end;

{ Tests: envelopes and addresses }

procedure TEBelgeIzibizTests.Envelopes_EveryOperation_MatchTheServiceSchemas;
var
  LInvoice: TUblInvoice;
  LCancel: TEBelgeCancelOptions;
  LOptions: TEBelgeSendOptions;
  LIndex: Integer;
  LReport: TStringList;
  LErrors: TArray<string>;
  LRequest: TEBelgeHttpRequest;
begin
  FSettings.ApiKey := CApiKey;
  ReplyLogin;
  Reply('CheckUserRequest', '');
  Reply('SendInvoiceRequest', '');
  Reply('ArchiveInvoiceExtendedRequest', '', True);
  Reply('GetInvoiceStatusRequest', '');
  Reply('GetEArchiveInvoiceStatusRequest', '', True);
  Reply('CancelEArchiveInvoiceRequest', '', True);
  Reply('GetInvoiceWithTypeRequest', '<INVOICE><CONTENT>QQ==</CONTENT></INVOICE>');
  Reply('ArchiveInvoiceReadRequest', '<INVOICE>QQ==</INVOICE>', True);
  Reply('LogoutRequest', '');
  FBelge.CheckUser(CVkn, '1111111111');
  LOptions := Default(TEBelgeSendOptions);
  LOptions.SeriesPrefix := 'RAD';
  LOptions.ReceiverAlias := 'urn:mail:defaultpk@x.com';
  LOptions.Email := 'alici@example.com';
  LInvoice := NewInvoice(False);
  try
    LInvoice.ID := '';
    FBelge.Send(CVkn, LInvoice, LOptions);
    LInvoice.ProfileID := TUblProfile.EArsivFatura;
    FBelge.Send(CVkn, LInvoice, LOptions);
  finally
    LInvoice.Free;
  end;
  FBelge.Status(CVkn, ekEFatura, CUuid);
  FBelge.Status(CVkn, ekEArsiv, CUuid);
  LCancel := Default(TEBelgeCancelOptions);
  LCancel.InvoiceNo := 'RAD2026000000001';
  LCancel.TotalAmount := 118.5;
  LCancel.Note := 'İade';
  FBelge.Cancel(CVkn, ekEArsiv, CUuid, LCancel);
  FBelge.Render(CVkn, ekEFatura, CUuid, efPdf);
  FBelge.Render(CVkn, ekEArsiv, CUuid, efHtml);
  FBelge.CloseSessions;
  Assert.AreEqual(10, FHttp.Requests.Count, 'login + 8 operations + logout expected');
  // The validator must bite, or this test proves nothing: the header after the body content is invalid.
  LRequest := FHttp.Requests[1];
  LRequest.Body := TEncoding.UTF8.GetBytes(StringReplace(TEncoding.UTF8.GetString(LRequest.Body), '<USER>',
    '<USER><IDENTIFIERX/>', []));
  Assert.IsTrue(Length(SchemaErrors(LRequest)) > 0, 'a broken CheckUser body passed the schema');
  LRequest := FHttp.Requests[5];   // e-Arsiv status: archive schema
  LRequest.Body := TEncoding.UTF8.GetBytes(StringReplace(TEncoding.UTF8.GetString(LRequest.Body), '<UUID>',
    '<API_KEY>x</API_KEY><UUID>', []));
  Assert.IsTrue(Length(SchemaErrors(LRequest)) > 0, 'API_KEY passed the archive schema');
  LReport := TStringList.Create;
  try
    for LIndex := 0 to FHttp.Requests.Count - 1 do
    begin
      Assert.AreEqual('', FHttp.Requests[LIndex].SoapAction, 'Izibiz SOAPAction is empty');
      Assert.AreEqual('text/xml; charset=utf-8', FHttp.Requests[LIndex].ContentType);
      LErrors := SchemaErrors(FHttp.Requests[LIndex]);
      if Length(LErrors) > 0 then
        LReport.Add(FHttp.Requests[LIndex].Url + ': ' + string.Join(sLineBreak + '  ', LErrors));
    end;
    Assert.AreEqual('', LReport.Text);
  finally
    LReport.Free;
  end;
end;

procedure TEBelgeIzibizTests.Url_TestLiveAndBase_PickTheService;
begin
  ReplyLogin;
  Reply('GetInvoiceStatusRequest', '');
  Reply('GetEArchiveInvoiceStatusRequest', '', True);
  FBelge.Status(CVkn, ekEFatura, CUuid);
  FBelge.Status(CVkn, ekEArsiv, CUuid);
  Assert.AreEqual('https://efaturatest.izibiz.com.tr/AuthenticationWS', FHttp.Requests[0].Url);
  Assert.AreEqual('https://efaturatest.izibiz.com.tr/EFaturaOIB', FHttp.Requests[1].Url);
  Assert.AreEqual('https://efaturatest.izibiz.com.tr/EIArchiveWS/EFaturaArchive', FHttp.Requests[2].Url);
  // A pasted WSDL address is a base: its host serves all three.
  FSettings.Url := 'https://efaturatest.izibiz.com.tr:443/EFaturaOIB?wsdl';
  ReplyLogin;
  Reply('GetEArchiveInvoiceStatusRequest', '', True);
  FBelge.Status(CVkn, ekEArsiv, CUuid);
  Assert.AreEqual('https://efaturatest.izibiz.com.tr:443/AuthenticationWS', FHttp.Requests[3].Url);
  Assert.AreEqual('https://efaturatest.izibiz.com.tr:443/EIArchiveWS/EFaturaArchive', FHttp.Requests[4].Url);
  // Live without Url: one host per service (AkinSoft's addresses).
  FSettings.Url := '';
  FSettings.Test := False;
  ReplyLogin;
  Reply('GetInvoiceStatusRequest', '');
  FBelge.Status(CVkn, ekEFatura, CUuid);
  Assert.AreEqual('https://authenticationws.izibiz.com.tr/AuthenticationWS', FHttp.Requests[5].Url);
  Assert.AreEqual('https://efaturaws.izibiz.com.tr/EFaturaOIB', FHttp.Requests[6].Url);
end;

{ Tests: send }

procedure TEBelgeIzibizTests.Send_EFatura_PlaceholderPrefixSignerAndNumber;
var
  LInvoice: TUblInvoice;
  LOptions: TEBelgeSendOptions;
  LSent: TResult<TEBelgeSent>;
  LBody, LXml, LYear: string;
begin
  ReplyLogin;
  Reply('SendInvoiceRequest', '<REQUEST_RETURN><INTL_TXN_ID>555</INTL_TXN_ID><RETURN_CODE>0</RETURN_CODE>' +
    '</REQUEST_RETURN><INVOICE_ID>RAD2026000000321</INVOICE_ID>');
  LOptions := Default(TEBelgeSendOptions);
  LOptions.SeriesPrefix := 'RAD';
  LOptions.ReceiverAlias := 'urn:mail:defaultpk@x.com';
  LInvoice := NewInvoice(False);
  try
    LInvoice.ID := '';
    LInvoice.Signature.Clear;
    LYear := FormatDateTime('yyyy', LInvoice.IssueDate);
    LSent := FBelge.Send(CVkn, LInvoice, LOptions);
    Assert.IsTrue(LSent.IsSuccess, LSent.ErrorMsg);
    Assert.AreEqual('RAD2026000000321', LSent.Value.No);
    Assert.AreEqual('555', LSent.Value.TxnId);
    Assert.AreEqual('RAD2026000000321', LInvoice.ID, 'the number is written back');
    Assert.AreEqual(0, LInvoice.Signature.Count, 'the model changed');
  finally
    LInvoice.Free;
  end;
  LBody := RequestOf('SendInvoiceRequest');
  Assert.Contains(LBody, '<SERI_PREFIX>RAD</SERI_PREFIX>');
  Assert.Contains(LBody, '<SENDER vkn="' + CVkn + '"');
  Assert.Contains(LBody, 'alias="urn:mail:defaultpk@x.com"');
  Assert.Contains(LBody, '<COMPRESSED>N</COMPRESSED>');
  LXml := TEncoding.UTF8.GetString(TNetEncoding.Base64.DecodeStringToBytes(Between(LBody, '<CONTENT>',
    '</CONTENT>')));
  Assert.Contains(LXml, '<cbc:ID>RAD' + LYear + '000000000</cbc:ID>',
    'placeholder in GIB''s number pattern');
  Assert.Contains(LXml, '<cbc:ID schemeID="VKN_TCKN">4840847211</cbc:ID>', 'signer block');
end;

procedure TEBelgeIzibizTests.Send_FirstSeriesNumber_IsKept_PlaceholderEchoIsNot;
var
  LInvoice: TUblInvoice;
  LOptions: TEBelgeSendOptions;
  LSent: TResult<TEBelgeSent>;
begin
  // Measured: the first invoice of series AKN got AKN2026000000001, which the old ...001 placeholder hid.
  ReplyLogin;
  Reply('SendInvoiceRequest', '<INVOICE_ID>AKN2026000000001</INVOICE_ID>');
  Reply('SendInvoiceRequest', '<INVOICE_ID>AKN2026000000000</INVOICE_ID>');
  LOptions := Default(TEBelgeSendOptions);
  LOptions.SeriesPrefix := 'AKN';
  LInvoice := NewInvoice(False);
  try
    LInvoice.ID := '';
    LInvoice.IssueDate := EncodeDate(2026, 11, 24);
    LSent := FBelge.Send(CVkn, LInvoice, LOptions);
    Assert.IsTrue(LSent.IsSuccess, LSent.ErrorMsg);
    Assert.AreEqual('AKN2026000000001', LSent.Value.No, 'the series'' first number');
    Assert.AreEqual('AKN2026000000001', LInvoice.ID);
    LInvoice.ID := '';
    LInvoice.UUID := 'A1B2C3D4-0000-4000-8000-000000000002';
    LSent := FBelge.Send(CVkn, LInvoice, LOptions);
    Assert.IsTrue(LSent.IsSuccess, LSent.ErrorMsg);
    Assert.AreEqual('', LSent.Value.No, 'the placeholder echoed back is not a number');
    Assert.AreEqual('', LInvoice.ID);
    // A digit is valid in a series (GIB pattern [A-Z0-9]{3}); the user's e-Arsiv series is AK2.
    Reply('ArchiveInvoiceExtendedRequest', '<INVOICE_ID>AK22026000000001</INVOICE_ID>', True);
    LInvoice.ProfileID := TUblProfile.EArsivFatura;
    LOptions.SeriesPrefix := 'AK2';
    LSent := FBelge.Send(CVkn, LInvoice, LOptions);
    Assert.IsTrue(LSent.IsSuccess, LSent.ErrorMsg);
    Assert.Contains(RequestOf('ArchiveInvoiceExtendedRequest'), '<SERI>AK2</SERI>');
  finally
    LInvoice.Free;
  end;
end;

procedure TEBelgeIzibizTests.Send_FilledId_SendsItWithoutPrefix;
var
  LInvoice: TUblInvoice;
  LOptions: TEBelgeSendOptions;
  LSent: TResult<TEBelgeSent>;
begin
  ReplyLogin;
  Reply('SendInvoiceRequest', '<INVOICE_ID>RAD2026000000001</INVOICE_ID>');
  LOptions := Default(TEBelgeSendOptions);
  LOptions.SeriesPrefix := 'XYZ';
  LInvoice := NewInvoice(False);
  try
    LSent := FBelge.Send(CVkn, LInvoice, LOptions);
    Assert.IsTrue(LSent.IsSuccess, LSent.ErrorMsg);
    Assert.AreEqual('RAD2026000000001', LInvoice.ID);
  finally
    LInvoice.Free;
  end;
  Assert.DoesNotContain(RequestOf('SendInvoiceRequest'), 'SERI_PREFIX');
end;

procedure TEBelgeIzibizTests.Send_EArsivWithoutSendingType_IsRejectedBeforeLogin;
var
  LInvoice: TUblInvoice;
  LSent: TResult<TEBelgeSent>;
begin
  // Measured: without it Izibiz answers 10003 with no detail; the same invoice with it was accepted.
  LInvoice := NewInvoice(True);
  try
    LInvoice.AdditionalDocumentReference.Clear;
    LSent := FBelge.Send(CVkn, LInvoice, Default(TEBelgeSendOptions));
    Assert.AreEqual(TEBelgeErr.Rejected, LSent.ErrorCode);
    Assert.Contains(LSent.ErrorMsg, 'SendingType');
    Assert.AreEqual(0, FHttp.Requests.Count, 'refused before login');
  finally
    LInvoice.Free;
  end;
end;

procedure TEBelgeIzibizTests.Send_NoIdNoPrefix_IsRejected_Fault2005_IsDuplicate;
var
  LInvoice: TUblInvoice;
  LSent: TResult<TEBelgeSent>;
begin
  // Measured: without SERI_PREFIX Izibiz numbers the invoice with the cbc:ID placeholder itself.
  LInvoice := NewInvoice(False);
  try
    LInvoice.ID := '';
    LSent := FBelge.Send(CVkn, LInvoice, Default(TEBelgeSendOptions));
    Assert.AreEqual(TEBelgeErr.Rejected, LSent.ErrorCode);
    Assert.AreEqual(0, FHttp.Requests.Count, 'refused before login');
    // Measured: the test service answers a reused UUID or ID with fault 2005.
    ReplyLogin;
    FHttp.Reply('SendInvoiceRequest', 500, Fault('2005', 'Fatura UUID/ID daha önce gönderilmiş bir faturayla ' +
      'eşleşmektedir!', False));
    LInvoice.ID := 'RAD2026000000001';
    Assert.AreEqual(TEBelgeErr.Duplicate, FBelge.Send(CVkn, LInvoice, Default(TEBelgeSendOptions)).ErrorCode);
    // Measured on e-Arsiv: an undefined series comes as ERROR_TYPE 10013; it is a settings problem.
    Reply('ArchiveInvoiceExtendedRequest', ErrorType('10013', 'Geçersiz istek. Seri ön eki sistemde bulunamadı. ' +
      'Seri ön eki :OXP'), True);
    LInvoice.ProfileID := TUblProfile.EArsivFatura;
    Assert.AreEqual(TEBelgeErr.Settings, FBelge.Send(CVkn, LInvoice, Default(TEBelgeSendOptions)).ErrorCode);
  finally
    LInvoice.Free;
  end;
end;

procedure TEBelgeIzibizTests.Send_EArsiv_ZippedCompressedWithEmail;
var
  LInvoice: TUblInvoice;
  LOptions: TEBelgeSendOptions;
  LSent: TResult<TEBelgeSent>;
  LBody, LName, LUuid: string;
  LXml: TBytes;
begin
  FSettings.ApiKey := CApiKey;
  ReplyLogin;
  Reply('ArchiveInvoiceExtendedRequest', '<REQUEST_RETURN><INTL_TXN_ID>7</INTL_TXN_ID><RETURN_CODE>0' +
    '</RETURN_CODE></REQUEST_RETURN><INVOICE_ID>EAR2026000000009</INVOICE_ID>', True);
  LOptions := Default(TEBelgeSendOptions);
  LOptions.SeriesPrefix := 'EAR';
  LOptions.ReceiverAlias := 'urn:mail:ignored@x.com';
  LOptions.Email := 'alici@example.com';
  LInvoice := NewInvoice(True);
  try
    LInvoice.ID := '';
    LUuid := LInvoice.UUID;
    LSent := FBelge.Send(CVkn, LInvoice, LOptions);
    Assert.IsTrue(LSent.IsSuccess, LSent.ErrorMsg);
    Assert.AreEqual('EAR2026000000009', LInvoice.ID);
  finally
    LInvoice.Free;
  end;
  LBody := RequestOf('ArchiveInvoiceExtendedRequest');
  Assert.Contains(LBody, '<COMPRESSED>Y</COMPRESSED>');
  Assert.DoesNotContain(LBody, 'API_KEY', 'the archive header has no API_KEY');
  Assert.Contains(LBody, '<EARSIV_TYPE>NORMAL</EARSIV_TYPE>');
  Assert.Contains(LBody, '<EARSIV_EMAIL_FLAG>Y</EARSIV_EMAIL_FLAG><EARSIV_EMAIL>alici@example.com</EARSIV_EMAIL>');
  Assert.Contains(LBody, '<SERI>EAR</SERI>');
  Assert.DoesNotContain(LBody, 'ignored@x.com', 'no receiver alias on e-Arsiv');
  LXml := Unzip(TNetEncoding.Base64.DecodeStringToBytes(Between(LBody, '<INVOICE_CONTENT>', '</INVOICE_CONTENT>')),
    LName);
  Assert.AreEqual(LUuid + '.xml', LName);
  Assert.Contains(TEncoding.UTF8.GetString(LXml), '<cbc:ProfileID>EARSIVFATURA</cbc:ProfileID>');
  Assert.Contains(RequestOf('LoginRequest'), '<API_KEY>' + CApiKey + '</API_KEY>', 'API_KEY on the other services');
end;

{ Tests: errors }

procedure TEBelgeIzibizTests.ErrorType_InHttp200_IsClassifiedNotSuccess;
var
  LInvoice: TUblInvoice;
  LSent: TResult<TEBelgeSent>;
  LStatus: TResult<TEBelgeStatus>;
begin
  ReplyLogin;
  Reply('SendInvoiceRequest', ErrorType('10009', 'Gönderilen belge daha önce gönderilmiş'));
  Reply('SendInvoiceRequest', ErrorType('19999', 'yeni kod'));
  Reply('GetInvoiceStatusRequest', ErrorType('10013', 'Gönderilen kritere uygun fatura bulunamadı'));
  LInvoice := NewInvoice(False);
  try
    LSent := FBelge.Send(CVkn, LInvoice, Default(TEBelgeSendOptions));
    Assert.IsFalse(LSent.IsSuccess, 'ERROR_TYPE in a 200 body taken for success');
    Assert.AreEqual(TEBelgeErr.Duplicate, LSent.ErrorCode);
    Assert.StartsWith('10009: ', LSent.ErrorMsg);
    LSent := FBelge.Send(CVkn, LInvoice, Default(TEBelgeSendOptions));
    Assert.AreEqual(TEBelgeErr.Rejected, LSent.ErrorCode, 'answered with an unknown code: refused');
  finally
    LInvoice.Free;
  end;
  LStatus := FBelge.Status(CVkn, ekEFatura, CUuid);
  Assert.AreEqual(TEBelgeErr.NotFound, LStatus.ErrorCode);
end;

procedure TEBelgeIzibizTests.ReturnCode_NonZero_IsRejected;
var
  LResult: TResult<TEBelgeStatus>;
begin
  ReplyLogin;
  Reply('CancelEArchiveInvoiceRequest', '<REQUEST_RETURN><INTL_TXN_ID>8</INTL_TXN_ID><RETURN_CODE>3</RETURN_CODE>' +
    '<WARNINGS>iptal edilemez</WARNINGS></REQUEST_RETURN>', True);
  LResult := FBelge.Cancel(CVkn, ekEArsiv, CUuid, Default(TEBelgeCancelOptions));
  Assert.AreEqual(TEBelgeErr.Rejected, LResult.ErrorCode);
  Assert.Contains(LResult.ErrorMsg, 'iptal edilemez');
end;

procedure TEBelgeIzibizTests.Fault_NestedArchive_SessionLostRetriesOnce;
var
  LStatus: TResult<TEBelgeStatus>;
begin
  ReplyLogin;
  ReplyLogin;
  FHttp.Reply('GetEArchiveInvoiceStatusRequest', 500, Fault('10004', 'Geçersiz oturum', True));
  Reply('GetEArchiveInvoiceStatusRequest', '<INVOICE><HEADER><INVOICE_ID>EAR2026000000009</INVOICE_ID><STATUS>130' +
    '</STATUS><STATUS_DESC>RAPORLANDI</STATUS_DESC></HEADER></INVOICE>', True);
  LStatus := FBelge.Status(CVkn, ekEArsiv, CUuid);
  Assert.IsTrue(LStatus.IsSuccess, LStatus.ErrorMsg);
  Assert.AreEqual(2, FHttp.Count('LoginRequest'), 'one re-login');
  Assert.AreEqual(Ord(esDelivered), Ord(LStatus.Value.State));
  Assert.AreEqual('EAR2026000000009', LStatus.Value.No);
  // A nested content fault is read too: 10003 schematron is Rejected.
  FHttp.Reply('CancelEArchiveInvoiceRequest', 500, Fault('10003', 'Şematron', True));
  Assert.AreEqual(TEBelgeErr.Rejected, FBelge.Cancel(CVkn, ekEArsiv, CUuid,
    Default(TEBelgeCancelOptions)).ErrorCode);
end;

procedure TEBelgeIzibizTests.Fault_UnexpectedError_UncertainInSend_NotSentInRead;
var
  LInvoice: TUblInvoice;
begin
  ReplyLogin;
  FHttp.Reply('SendInvoiceRequest', 500, Fault('-1', 'Beklenmedik bir hata', False));
  FHttp.Reply('GetInvoiceStatusRequest', 500, Fault('10001', 'Sistemde beklenmedik bir hata', False));
  LInvoice := NewInvoice(False);
  try
    Assert.AreEqual(TEBelgeErr.Uncertain, FBelge.Send(CVkn, LInvoice, Default(TEBelgeSendOptions)).ErrorCode);
  finally
    LInvoice.Free;
  end;
  Assert.AreEqual(TEBelgeErr.NotSent, FBelge.Status(CVkn, ekEFatura, CUuid).ErrorCode);
end;

procedure TEBelgeIzibizTests.Login_ErrorTypeIsSettings_SessionTravelsInHeader;
var
  LStatus: TResult<TEBelgeStatus>;
begin
  Reply('LoginRequest', ErrorType('10012', 'Kullanıcı aktif değil'));
  LStatus := FBelge.Status(CVkn, ekEFatura, CUuid);
  Assert.AreEqual(TEBelgeErr.Settings, LStatus.ErrorCode);
  Assert.Contains(FHttp.Body(0), '<REQUEST_HEADER><SESSION_ID>0</SESSION_ID>', 'login header');
  ReplyLogin;
  Reply('GetInvoiceStatusRequest', '');
  FBelge.Status(CVkn, ekEFatura, CUuid);
  Assert.Contains(RequestOf('GetInvoiceStatusRequest'), '<SESSION_ID>' + CSession + '</SESSION_ID>');
end;

{ Tests: status, render, cancel, user }

procedure TEBelgeIzibizTests.Status_EFatura_CodesMapToStateAndFinal;
const
  // Code, GIB code, STATUS text, expected. 106 + SIGN - FAILED and GIB -1 are a recorded test-service answer.
  CCases: array[0..9, 0..3] of string = (
    ('101', '-1', 'LOAD - SUCCEED', 'P'), ('111', '', 'X', 'W'), ('112', '', 'X', 'A'), ('120', '', 'X', 'R'),
    ('136', '', 'X', 'F'), ('109', '1300', 'X', 'D'), ('109', '1160', 'X', 'F'), ('117', '', 'X', 'U'),
    ('106', '-1', 'SIGN - FAILED', 'F'), ('109', '1200', 'X', 'P'));
  CStates: array[TEBelgeState] of string = ('U', 'P', 'D', 'W', 'A', 'R', 'F', 'C');
var
  LIndex: Integer;
  LStatus: TResult<TEBelgeStatus>;
  LGib: string;
begin
  ReplyLogin;
  for LIndex := Low(CCases) to High(CCases) do
  begin
    LGib := '';
    if CCases[LIndex, 1] <> '' then
      LGib := '<GIB_STATUS_CODE>' + CCases[LIndex, 1] + '</GIB_STATUS_CODE>';
    Reply('GetInvoiceStatusRequest', '<INVOICE_STATUS ID="RAD2026000000001" UUID="' + CUuid + '">' +
      '<STATUS>' + CCases[LIndex, 2] + '</STATUS><STATUS_DESCRIPTION>uzun açıklama</STATUS_DESCRIPTION>' + LGib +
      '<STATUS_CODE>' + CCases[LIndex, 0] + '</STATUS_CODE></INVOICE_STATUS>');
    LStatus := FBelge.Status(CVkn, ekEFatura, CUuid);
    Assert.IsTrue(LStatus.IsSuccess, LStatus.ErrorMsg);
    Assert.AreEqual(CCases[LIndex, 3], CStates[LStatus.Value.State], CCases[LIndex, 0] + '/' + CCases[LIndex, 1]);
    Assert.AreEqual(Pos(CStates[LStatus.Value.State], 'UPW') = 0, LStatus.Value.Final, 'Final');
  end;
  Assert.AreEqual('RAD2026000000001', LStatus.Value.No);
  Assert.AreEqual('109', LStatus.Value.Code);
  Assert.AreEqual('uzun açıklama', LStatus.Value.Text);
  Assert.AreEqual('1200', LStatus.Value.ResponseCode);
  // GIB -1 means not asked yet: no response code.
  Reply('GetInvoiceStatusRequest', '<INVOICE_STATUS UUID="' + CUuid + '"><STATUS>LOAD - SUCCEED</STATUS>' +
    '<STATUS_DESCRIPTION>x</STATUS_DESCRIPTION><GIB_STATUS_CODE>-1</GIB_STATUS_CODE><STATUS_CODE>101</STATUS_CODE>' +
    '</INVOICE_STATUS>');
  Assert.AreEqual('', FBelge.Status(CVkn, ekEFatura, CUuid).Value.ResponseCode);
end;

procedure TEBelgeIzibizTests.Status_EArsiv_200IsNotFound_10008IsNot_201IsCancelled;
var
  LStatus: TResult<TEBelgeStatus>;
begin
  ReplyLogin;
  Reply('GetEArchiveInvoiceStatusRequest', '<INVOICE><HEADER><UUID>' + CUuid + '</UUID><STATUS>200</STATUS>' +
    '<STATUS_DESC>FATURA ID BULUNAMADI</STATUS_DESC></HEADER></INVOICE>', True);
  Reply('GetEArchiveInvoiceStatusRequest', '<INVOICE><HEADER><STATUS>150</STATUS></HEADER></INVOICE>', True);
  LStatus := FBelge.Status(CVkn, ekEArsiv, CUuid);
  Assert.AreEqual(TEBelgeErr.NotFound, LStatus.ErrorCode);
  LStatus := FBelge.Status(CVkn, ekEArsiv, CUuid);
  Assert.AreEqual(Ord(esCancelled), Ord(LStatus.Value.State));
  Assert.IsTrue(LStatus.Value.Final);
  // Measured: 10008 came for an accepted, queued invoice; NotFound would make the host send it again.
  Reply('GetEArchiveInvoiceStatusRequest', ErrorType('10008', 'Aradığınız kriterlere uygun belge ' +
    'bulunmamaktadır.'), True);
  LStatus := FBelge.Status(CVkn, ekEArsiv, CUuid);
  Assert.IsFalse(LStatus.IsSuccess);
  Assert.AreNotEqual(TEBelgeErr.NotFound, LStatus.ErrorCode);
  // Measured: 201 "İPTAL" after CancelEArchiveInvoice.
  Reply('GetEArchiveInvoiceStatusRequest', '<INVOICE><HEADER><STATUS>201</STATUS></HEADER></INVOICE>', True);
  LStatus := FBelge.Status(CVkn, ekEArsiv, CUuid);
  Assert.AreEqual(Ord(esCancelled), Ord(LStatus.Value.State));
  Assert.Contains(RequestOf('GetEArchiveInvoiceStatusRequest'), '<UUID>' + CUuid + '</UUID>');
end;

procedure TEBelgeIzibizTests.Render_ZippedOrPlain_IsUnpacked_EmptyIsNotFound;
var
  LBytes: TResult<TBytes>;
begin
  ReplyLogin;
  Reply('GetInvoiceWithTypeRequest', '<INVOICE><CONTENT>' + TNetEncoding.Base64.EncodeBytesToString(Zip('%PDF-1')) +
    '</CONTENT></INVOICE>');
  Reply('ArchiveInvoiceReadRequest', '<INVOICE>' + TNetEncoding.Base64.EncodeBytesToString(
    TEncoding.UTF8.GetBytes('<html/>')) + '</INVOICE>', True);
  Reply('ArchiveInvoiceReadRequest', '<REQUEST_RETURN><INTL_TXN_ID>1</INTL_TXN_ID><RETURN_CODE>0</RETURN_CODE>' +
    '</REQUEST_RETURN>', True);
  LBytes := FBelge.Render(CVkn, ekEFatura, CUuid, efPdf);
  Assert.IsTrue(LBytes.IsSuccess, LBytes.ErrorMsg);
  Assert.AreEqual('%PDF-1', TEncoding.UTF8.GetString(LBytes.Value));
  Assert.Contains(RequestOf('GetInvoiceWithTypeRequest'), '<TYPE>PDF</TYPE><READ_INCLUDED>true</READ_INCLUDED>' +
    '<DIRECTION>OUT</DIRECTION>');
  LBytes := FBelge.Render(CVkn, ekEArsiv, CUuid, efHtml);
  Assert.AreEqual('<html/>', TEncoding.UTF8.GetString(LBytes.Value));
  Assert.Contains(RequestOf('ArchiveInvoiceReadRequest'), '<INVOICEID>' + CUuid + '</INVOICEID>' +
    '<PORTAL_DIRECTION>OUT</PORTAL_DIRECTION><PROFILE>HTML</PROFILE>');
  Assert.AreEqual(TEBelgeErr.NotFound, FBelge.Render(CVkn, ekEArsiv, CUuid, efXml).ErrorCode);
end;

procedure TEBelgeIzibizTests.Cancel_EArsiv_SendsDateAmountAndNote;
var
  LOptions: TEBelgeCancelOptions;
  LResult: TResult<TEBelgeStatus>;
  LBody: string;
begin
  ReplyLogin;
  Reply('CancelEArchiveInvoiceRequest', '<REQUEST_RETURN><INTL_TXN_ID>8</INTL_TXN_ID><RETURN_CODE>0</RETURN_CODE>' +
    '</REQUEST_RETURN>', True);
  LOptions := Default(TEBelgeCancelOptions);
  LOptions.InvoiceNo := 'EAR2026000000009';
  LOptions.CancelDate := EncodeDate(2026, 11, 23);
  LOptions.TotalAmount := 1180;
  LOptions.Note := 'Hatalı tutar';
  LResult := FBelge.Cancel(CVkn, ekEArsiv, CUuid, LOptions);
  Assert.IsTrue(LResult.IsSuccess, LResult.ErrorMsg);
  Assert.AreEqual(Ord(esCancelled), Ord(LResult.Value.State));
  LBody := RequestOf('CancelEArchiveInvoiceRequest');
  Assert.Contains(LBody, '<FATURA_UUID>' + CUuid + '</FATURA_UUID><FATURA_ID>EAR2026000000009</FATURA_ID>' +
    '<IPTAL_TARIHI>2026-11-23</IPTAL_TARIHI><TOPLAM_TUTAR>1180.00</TOPLAM_TUTAR><IPTAL_NOTU>Hatalı tutar</IPTAL_NOTU>');
  Assert.AreEqual(TEBelgeErr.Unsupported, FBelge.Cancel(CVkn, ekEFatura, CUuid, LOptions).ErrorCode);
end;

procedure TEBelgeIzibizTests.CheckUser_InvoiceAliasesOnly;
var
  LUser: TResult<TEBelgeUser>;
begin
  ReplyLogin;
  Reply('CheckUserRequest', '<USER><IDENTIFIER>1111111111</IDENTIFIER><ALIAS>urn:mail:defaultpk@x.com</ALIAS>' +
    '<TITLE>ALICI A.Ş.</TITLE><TYPE>OZEL</TYPE><REGISTER_TIME>2020-01-02T10:00:00</REGISTER_TIME><UNIT>PK</UNIT>' +
    '<DOCUMENT_TYPE>INVOICE</DOCUMENT_TYPE></USER>' +
    '<USER><IDENTIFIER>1111111111</IDENTIFIER><ALIAS>urn:mail:irsaliyepk@x.com</ALIAS><UNIT>PK</UNIT>' +
    '<DOCUMENT_TYPE>DESPATCHADVICE</DOCUMENT_TYPE></USER>' +
    '<USER><IDENTIFIER>1111111111</IDENTIFIER><ALIAS>urn:mail:eskipk@x.com</ALIAS><UNIT>PK</UNIT>' +
    '<ALIAS_DELETION_TIME>2024-05-01T00:00:00</ALIAS_DELETION_TIME></USER>' +
    '<USER><IDENTIFIER>1111111111</IDENTIFIER><ALIAS>urn:mail:silinenpk@x.com</ALIAS><UNIT>PK</UNIT>' +
    '<DELETED>Y</DELETED><DOCUMENT_TYPE>INVOICE</DOCUMENT_TYPE></USER>');
  Reply('CheckUserRequest', '');
  LUser := FBelge.CheckUser(CVkn, '1111111111');
  Assert.IsTrue(LUser.IsSuccess, LUser.ErrorMsg);
  Assert.Contains(RequestOf('CheckUserRequest'), '<USER><IDENTIFIER>1111111111</IDENTIFIER></USER>' +
    '<DOCUMENT_TYPE>INVOICE</DOCUMENT_TYPE>');
  Assert.IsTrue(LUser.Value.Registered);
  Assert.AreEqual(1, Length(LUser.Value.Aliases));
  Assert.AreEqual('PK', LUser.Value.Aliases[0].AliasType);
  Assert.AreEqual('ALICI A.Ş.', LUser.Value.Title);
  LUser := FBelge.CheckUser(CVkn, '2222222222');
  Assert.IsTrue(LUser.IsSuccess, LUser.ErrorMsg);
  Assert.IsFalse(LUser.Value.Registered, 'an empty result: not an e-Fatura user');
end;

procedure TEBelgeIzibizTests.Trace_PasswordApiKeyAndSession_AreMasked;
var
  LTrace: TEBelgeTrace;
  LText: string;
begin
  FSettings.ApiKey := CApiKey;
  ReplyLogin;
  Reply('GetInvoiceStatusRequest', '');
  FBelge.Status(CVkn, ekEFatura, CUuid);
  Assert.AreEqual(2, FTraces.Count);
  for LTrace in FTraces do
  begin
    LText := TEncoding.UTF8.GetString(LTrace.Request) + TEncoding.UTF8.GetString(LTrace.Response);
    Assert.DoesNotContain(LText, 'w0rd');
    Assert.DoesNotContain(LText, CApiKey);
    Assert.DoesNotContain(LText, CSession);
    Assert.AreEqual('izibiz', LTrace.Provider);
  end;
  Assert.AreEqual('Login', FTraces[0].Operation);
  Assert.AreEqual('GetInvoiceStatus', FTraces[1].Operation);
end;

procedure TEBelgeIzibizTests.Inbox_ZippedAndPlainUbl_LoadIntoTUblInvoice;
var
  LSource, LRead: TUblInvoice;
  LUbl: TBytes;
  LQuery: TEBelgeInboxQuery;
  LInbox: TResult<TArray<TEBelgeIncoming>>;
  LWarnings: TArray<string>;
  LBody: string;
begin
  LSource := NewInvoice(False);
  try
    LUbl := BytesOf(RawByteString(LSource.ToXml));
    ReplyLogin;
    // Izibiz may zip the content; the second item comes plain.
    Reply('GetInvoiceRequest', '<INVOICE ID="' + LSource.ID + '" UUID="' + LSource.UUID + '"><HEADER>' +
      '<SENDER>1234567890</SENDER><SUPPLIER>Satıcı A.Ş.</SUPPLIER><ISSUE_DATE>2026-11-20+03:00</ISSUE_DATE>' +
      '<PROFILEID>TICARIFATURA</PROFILEID></HEADER><CONTENT>' +
      TNetEncoding.Base64.EncodeBytesToString(TEBelgeIzibizTests.ZipBytes(LUbl)) + '</CONTENT></INVOICE>' +
      '<INVOICE UUID="' + CUuid + '"><CONTENT>' + TNetEncoding.Base64.EncodeBytesToString(LUbl) +
      '</CONTENT></INVOICE>');
    LQuery := Default(TEBelgeInboxQuery);
    LQuery.StartDate := EncodeDate(2026, 11, 1);
    LQuery.Limit := 50;
    LInbox := FBelge.Inbox(CVkn, LQuery);
    Assert.IsTrue(LInbox.IsSuccess, LInbox.ErrorMsg);
    Assert.AreEqual(2, Length(LInbox.Value));
    Assert.AreEqual(LSource.UUID, LInbox.Value[0].Uuid);
    Assert.AreEqual(LSource.ID, LInbox.Value[0].No);
    Assert.AreEqual('1234567890', LInbox.Value[0].SenderVkn);
    Assert.AreEqual('Satıcı A.Ş.', LInbox.Value[0].SenderTitle);
    Assert.AreEqual('TICARIFATURA', LInbox.Value[0].ProfileID);
    Assert.AreEqual(EncodeDate(2026, 11, 20), LInbox.Value[0].IssueDate);
    Assert.AreEqual(Length(LUbl), Length(LInbox.Value[0].Xml), 'zipped content unpacked');
    Assert.AreEqual(Length(LUbl), Length(LInbox.Value[1].Xml), 'plain content kept');
    // The import itself: the host reads the bytes with the Faz 2 reader.
    LRead := TUblInvoice.Create;
    try
      LWarnings := LRead.LoadFromXml(LInbox.Value[0].Xml);
      Assert.AreEqual('', string.Join(sLineBreak, LWarnings), 'reader warnings');
      Assert.AreEqual(LSource.UUID, LRead.UUID);
      Assert.AreEqual(LSource.ID, LRead.ID);
      Assert.AreEqual(LSource.LegalMonetaryTotal.PayableAmount, LRead.LegalMonetaryTotal.PayableAmount);
    finally
      LRead.Free;
    end;
  finally
    LSource.Free;
  end;
  LBody := RequestOf('GetInvoiceRequest');
  Assert.Contains(LBody, '<INVOICE_SEARCH_KEY><LIMIT>50</LIMIT><START_DATE>2026-11-01</START_DATE>' +
    '<READ_INCLUDED>false</READ_INCLUDED><DIRECTION>IN</DIRECTION></INVOICE_SEARCH_KEY><HEADER_ONLY>N</HEADER_ONLY>');
  Assert.AreEqual('', string.Join(sLineBreak, SchemaErrors(FHttp.Requests[1])), 'GetInvoice schema');
  Assert.IsTrue(FBelge.Supports(CVkn, ekEFatura, eoInbox));
  Assert.IsFalse(FBelge.Supports(CVkn, ekEArsiv, eoInbox), 'e-Arsiv has no inbox');
end;

procedure TEBelgeIzibizTests.MarkRead_ReadAndUnread_EnvelopesMatchTheSchema;
var
  LResult: TResult<Boolean>;
begin
  ReplyLogin;
  Reply('MarkInvoiceRequest', '<REQUEST_RETURN><INTL_TXN_ID>1</INTL_TXN_ID><RETURN_CODE>0</RETURN_CODE>' +
    '</REQUEST_RETURN>');
  Reply('MarkInvoiceRequest', ErrorType('10013', 'geçersiz'));
  LResult := FBelge.MarkRead(CVkn, [CUuid, 'A1B2C3D4-0000-4000-8000-000000000001']);
  Assert.IsTrue(LResult.IsSuccess, LResult.ErrorMsg);
  Assert.Contains(RequestOf('MarkInvoiceRequest'), '<MARK value="READ"><INVOICE UUID="' + CUuid + '"></INVOICE>' +
    '<INVOICE UUID="A1B2C3D4-0000-4000-8000-000000000001"></INVOICE></MARK>');
  Assert.AreEqual('', string.Join(sLineBreak, SchemaErrors(FHttp.Requests[1])), 'MarkInvoice schema');
  LResult := FBelge.MarkRead(CVkn, [CUuid], False);
  Assert.AreEqual(TEBelgeErr.Rejected, LResult.ErrorCode, 'ERROR_TYPE in a 200 body');
  Assert.Contains(RequestOf('MarkInvoiceRequest'), '<MARK value="UNREAD">');
  Assert.IsTrue(FBelge.MarkRead(CVkn, nil).IsSuccess, 'nothing to mark: no request');
  Assert.AreEqual(3, FHttp.Requests.Count);
end;

end.
