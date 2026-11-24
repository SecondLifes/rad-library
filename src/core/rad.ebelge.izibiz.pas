unit rad.ebelge.izibiz;

{ Izibiz provider: three JAX-WS SOAP 1.1 services (AuthenticationWS, EFaturaOIB, EIArchiveWS), one session.
  SOAPAction is empty, every child is unqualified, REQUEST_HEADER/SESSION_ID goes in every request, and an
  error may arrive as ERROR_TYPE inside an HTTP 200 body as well as a fault. e-Arsiv content travels zipped.
  Registers itself as 'izibiz'. Spec: docs/specs/e-belge/faz4-provider.md Sections 9.2, 10 and 13.4. }

interface

uses
  System.SysUtils, System.Classes,
  rad.ebelge.ubl, rad.ebelge.invoice, rad.ebelge.core;

type
  TEBelgeIzibiz = class(TEBelgeProvider)
  public const
    TestHost = 'https://efaturatest.izibiz.com.tr';
    // Live addresses: AkinSoft's units, in use in the field (one host per service).
    LiveAuthUrl = 'https://authenticationws.izibiz.com.tr/AuthenticationWS';
    LiveEFaturaUrl = 'https://efaturaws.izibiz.com.tr/EFaturaOIB';
    LiveEArsivUrl = 'https://earsivws.izibiz.com.tr/EIArchiveWS/EFaturaArchive';
    Namespace = 'http://schemas.i2i.com/ei/wsdl';
    ArchiveNamespace = 'http://schemas.i2i.com/ei/wsdl/archive';
    /// <summary>cac:Signature names the signer: Izibiz signs with its own seal (AkinSoft, faz4 Section 11).</summary>
    SignerVkn = '4840847211';
    /// <summary>XSLT_NAME when the document has no template of its own (Izibiz requires one).</summary>
    DefaultXslt = 'CUSTOMER_DEFAULT';
  private type
    TService = (isAuth, isEFatura, isEArsiv);
  private
    function ServiceUrl(AService: TService): string;
    function Call(AService: TService; const AOperation, ARequest: string; const AWriteBody: TProc<TUblWriter>;
      ACompressed: Boolean = False): TUblReader;
    procedure WriteHeader(AWriter: TUblWriter; AService: TService; const AReason: string; ACompressed: Boolean);
    function CheckError(const AResponse: TUblReader): string;
    procedure ReadUser(const AUser: TUblReader; var AResult: TEBelgeUser);
    function SendEFatura(const AVkn: string; ADoc: TUblInvoice; const AOptions: TEBelgeSendOptions;
      const AContent: TBytes; out ATxnId: string): string;
    function SendEArsiv(ADoc: TUblInvoice; const AOptions: TEBelgeSendOptions; const AContent: TBytes;
      out ATxnId: string): string;
    procedure ReadEFaturaStatus(const AStatus: TUblReader; var AResult: TEBelgeStatus);
    function EFaturaStatus(const AUuid: string): TEBelgeStatus;
    function EArsivStatus(const AUuid: string): TEBelgeStatus;
    function ClassifyBusiness(const AText: string): string;
    class function Placeholder(ADoc: TUblInvoice; const APrefix: string): string; static;
    class function XsltName(ADoc: TUblInvoice): string; static;
    class function MapEFatura(ACode, AGibCode: Integer; const AStatus: string): TEBelgeState; static;
    class function MapEArsiv(ACode: Integer): TEBelgeState; static;
    class function HasSendingType(ADoc: TUblInvoice): Boolean; static;
  protected
    procedure DoLogin; override;
    procedure DoLogout; override;
    function Classify(const AFault: TEBelgeFault): string; override;
    function SendProblem(ADoc: TUblInvoice; const AOptions: TEBelgeSendOptions; out ACode: string): string; override;
    function DoCheckUser(const AVkn, AIdentifier: string; AKind: TEBelgeKind): TEBelgeUser; override;
    function DoSend(const AVkn: string; ADoc: TUblInvoice; const AOptions: TEBelgeSendOptions): TEBelgeSent; override;
    function DoStatus(const AVkn: string; AKind: TEBelgeKind; const AUuid: string): TEBelgeStatus; override;
    function DoCancel(const AVkn: string; AKind: TEBelgeKind; const AUuid: string;
      const AOptions: TEBelgeCancelOptions): TEBelgeStatus; override;
    function DoRender(const AVkn: string; AKind: TEBelgeKind; const AUuid: string;
      AFormat: TEBelgeFormat): TBytes; override;
    function DoInbox(const AVkn: string; const AQuery: TEBelgeInboxQuery): TArray<TEBelgeIncoming>; override;
    procedure DoMarkRead(const AVkn: string; const AUuids: TArray<string>; ARead: Boolean); override;
  public
    function Id: string; override;
    function Supports(AKind: TEBelgeKind; AOperation: TEBelgeOperation): Boolean; override;
  end;

implementation

uses
  System.DateUtils;

resourcestring
  SIzibizNoInvoice = 'İzibiz bu ETTN için belge döndürmedi: %s';
  SIzibizUnknownUuid = 'İzibiz bu ETTN''yi tanımıyor (%s): %s';
  SIzibizNoSeries = 'İzibiz numarayı yalnız seri önekinden atar: SeriesPrefix ya da ADoc.ID verin (önek yoksa ' +
    'cbc:ID''deki yer tutucuyu numara sayıyor)';
  SIzibizNoSendingType = 'İzibiz e-Arşiv faturasında gönderim şeklini ister: AdditionalDocumentReference ' +
    'DocumentTypeCode=SendingType, DocumentType=KAGIT ya da ELEKTRONIK (yoksa ayrıntısız 10003 döner)';

const
  CPaths: array[0..2] of string = ('/AuthenticationWS', '/EFaturaOIB', '/EIArchiveWS/EFaturaArchive');
  CFormats: array[TEBelgeFormat] of string = ('PDF', 'HTML', 'XML');
  CArchiveNotFound = 200;   // e-Arsiv STATUS "FATURA ID BULUNAMADI"
  CGibDelivered = 1300;

{ TEBelgeIzibiz - service plumbing }

function TEBelgeIzibiz.Id: string;
begin
  Result := 'izibiz';
end;

function TEBelgeIzibiz.Supports(AKind: TEBelgeKind; AOperation: TEBelgeOperation): Boolean;
begin
  case AOperation of
    eoCheckUser: Result := AKind = ekEFatura;   // the GIB user list is e-Fatura only
    eoCancel: Result := AKind = ekEArsiv;       // ADR-4.2; EFaturaOIB has no cancel either
    eoInbox: Result := AKind = ekEFatura;       // e-Arsiv is not delivered through an inbox
  else
    Result := True;
  end;
end;

function TEBelgeIzibiz.ServiceUrl(AService: TService): string;
const
  CLive: array[TService] of string = (LiveAuthUrl, LiveEFaturaUrl, LiveEArsivUrl);
var
  LBase: string;
  LPos: Integer;
begin
  // Url is a base address: only its scheme and host count, so a pasted WSDL address works too.
  LBase := FSettings.Url;
  if LBase <> '' then
  begin
    LPos := Pos('://', LBase);
    LPos := Pos('/', LBase, LPos + 3);
    if LPos > 0 then
      LBase := Copy(LBase, 1, LPos - 1);
    if Pos('?', LBase) > 0 then
      LBase := Copy(LBase, 1, Pos('?', LBase) - 1);
    Exit(LBase + CPaths[Ord(AService)]);
  end;
  if FSettings.Test then
    Result := TestHost + CPaths[Ord(AService)]
  else
    Result := CLive[AService];
end;

procedure TEBelgeIzibiz.WriteHeader(AWriter: TUblWriter; AService: TService; const AReason: string;
  ACompressed: Boolean);
const
  CFlag: array[Boolean] of string = ('N', 'Y');
begin
  AWriter.Open('REQUEST_HEADER');
  if FSession <> '' then
    AWriter.Leaf('SESSION_ID', FSession)
  else
    AWriter.Leaf('SESSION_ID', '0');   // required; what AkinSoft sends before login
  AWriter.Leaf('CLIENT_TXN_ID', NewTxnId);
  AWriter.Leaf('ACTION_DATE', DateToISO8601(Now, False));
  AWriter.Leaf('REASON', AReason);
  AWriter.Leaf('APPLICATION_NAME', FContext.ApplicationName);
  AWriter.Leaf('HOSTNAME', HostName);
  AWriter.Leaf('CHANNEL_NAME', FSettings.ChannelName);
  AWriter.Leaf('COMPRESSED', CFlag[ACompressed]);
  if AService <> isEArsiv then   // the archive header has no API_KEY element
    AWriter.Leaf('API_KEY', FSettings.ApiKey);
  AWriter.Close;
end;

function TEBelgeIzibiz.Call(AService: TService; const AOperation, ARequest: string;
  const AWriteBody: TProc<TUblWriter>; ACompressed: Boolean): TUblReader;
var
  LWriter: TUblWriter;
  LEnvelope: UTF8String;
  LNs: string;
begin
  if AService = isEArsiv then
    LNs := ArchiveNamespace
  else
    LNs := Namespace;
  LWriter := TUblWriter.Create('');
  try
    LWriter.BeginDocument('s:Envelope', ['s', SoapNs, 'tns', LNs]);   // children stay unqualified
    LWriter.Open('s:Body');
    LWriter.Open('tns:' + ARequest);
    WriteHeader(LWriter, AService, AOperation, ACompressed);
    if Assigned(AWriteBody) then
      AWriteBody(LWriter);
    LEnvelope := LWriter.EndDocument;
  finally
    LWriter.Free;
  end;
  Result := SoapCall(ServiceUrl(AService), AOperation, '', LEnvelope);
  CheckError(Result);
end;

function TEBelgeIzibiz.CheckError(const AResponse: TUblReader): string;
var
  LError, LReturn: TUblReader;
  LFault: TEBelgeFault;
  LCode: string;
begin
  // A fault is handled by the base. Izibiz may also answer HTTP 200 with ERROR_TYPE in the body, or a
  // non-zero RETURN_CODE: both are a refusal; an unknown code is Rejected (the request was answered).
  Result := '';
  LFault := Default(TEBelgeFault);
  if FindChild(AResponse, 'ERROR_TYPE', LError) then
  begin
    LFault.ErrorCode := ChildValue(LError, 'ERROR_CODE');
    LFault.ShortText := ChildValue(LError, 'ERROR_SHORT_DES');
    LFault.LongText := ChildValue(LError, 'ERROR_LONG_DES');
    LFault.TxnId := ChildValue(LError, 'INTL_TXN_ID');
  end
  else if FindChild(AResponse, 'REQUEST_RETURN', LReturn) then
  begin
    Result := ChildValue(LReturn, 'INTL_TXN_ID');
    LCode := ChildValue(LReturn, 'RETURN_CODE');
    if (LCode = '') or (LCode = '0') then
      Exit;
    LFault.ErrorCode := LCode;
    LFault.ShortText := FindDeep(LReturn, 'WARNINGS');
    LFault.TxnId := Result;
  end
  else
    Exit;
  LFault.HttpStatus := 200;
  LCode := Classify(LFault);
  if LCode = '' then
    LCode := TEBelgeErr.Rejected;
  Fail(LCode, FaultMessage(LFault));   // the raw code leads the message (ADR-8.1)
end;

function TEBelgeIzibiz.ClassifyBusiness(const AText: string): string;
begin
  // Code 2005 is Izibiz's general business error (measured: duplicate, missing template, unknown invoice,
  // undefined series all came as 2005), so only its text tells them apart. Unknown texts are Rejected.
  if (Pos('daha önce', AText) > 0) and (Pos('eşleş', AText) > 0) then
    Result := TEBelgeErr.Duplicate
  else if AText.StartsWith('fatura bulunamad') and (Operation in [eoStatus, eoRender]) then
    Result := TEBelgeErr.NotFound
  else if (Pos('seri ön eki', AText) > 0) and (Pos('tanım', AText) > 0) then
    Result := TEBelgeErr.Settings
  else
    Result := TEBelgeErr.Rejected;
end;

function TEBelgeIzibiz.Classify(const AFault: TEBelgeFault): string;
var
  LCode: Integer;
  LText: string;
begin
  // Codes: faz4-provider.md Section 10. The text test is AkinSoft's session check, kept as a fallback.
  LText := Trim(AFault.ShortText).ToLower;   // ToLower: Turkish letters, not ASCII only
  if (Pos('aktif session', LText) > 0) and (Pos('bulunamad', LText) > 0) then
    Exit(SessionLost);
  if not TryStrToInt(AFault.ErrorCode, LCode) then
    Exit('');
  case LCode of
    10004:
      Result := SessionLost;   // in the login itself the base turns it into Settings
    10002, 10005, 10006, 10012, 10016, 10018:
      Result := TEBelgeErr.Settings;
    2005:
      Result := ClassifyBusiness(LText);
    10009, 10011, 10017:
      Result := TEBelgeErr.Duplicate;
    10008:
      if Operation in [eoStatus, eoRender] then
        Result := ''   // measured: e-Arsiv status of an accepted, queued invoice; not proof it is missing
      else
        Result := TEBelgeErr.Rejected;
    10013:
      if (Pos('seri ön eki', LText) > 0) or (Pos('seri önek', LText) > 0) then
        Result := TEBelgeErr.Settings   // measured: 10013 "Seri ön eki sistemde bulunamadı" (e-Arsiv)
      else if Operation in [eoStatus, eoRender] then
        Result := TEBelgeErr.NotFound
      else
        Result := TEBelgeErr.Rejected;
    10003, 10007, 10010, 10014:
      Result := TEBelgeErr.Rejected;
    -1, 10001:
      Result := TransportCode;   // "unexpected error": a Send may have been applied before it
  else
    Result := '';
  end;
end;

function TEBelgeIzibiz.SendProblem(ADoc: TUblInvoice; const AOptions: TEBelgeSendOptions;
  out ACode: string): string;
begin
  // Measured: without SERI_PREFIX Izibiz takes the cbc:ID placeholder as the number, so every such
  // invoice would get the same number. Refused before any request instead.
  ACode := '';
  Result := '';
  if (ADoc.ID = '') and (AOptions.SeriesPrefix = '') then
    Result := SIzibizNoSeries
  else if (KindOf(ADoc) = ekEArsiv) and not HasSendingType(ADoc) then
    Result := SIzibizNoSendingType;
  if Result <> '' then
    ACode := TEBelgeErr.Rejected;
end;

class function TEBelgeIzibiz.HasSendingType(ADoc: TUblInvoice): Boolean;
var
  LRef: TUblDocumentReference;
begin
  // Measured: an e-Arsiv invoice without it gets 10003 with no detail; the same invoice with it is accepted.
  // Paper or electronic delivery is the seller's fact, so it is checked, not guessed.
  for LRef in ADoc.AdditionalDocumentReference do
    if SameText(LRef.DocumentTypeCode, 'SendingType') and (LRef.DocumentType <> '') then
      Exit(True);
  Result := False;
end;

{ TEBelgeIzibiz - session and user }

procedure TEBelgeIzibiz.DoLogin;
var
  LResponse: TUblReader;
begin
  LResponse := Call(isAuth, 'Login', 'LoginRequest',
    procedure(AWriter: TUblWriter)
    begin
      AWriter.Leaf('USER_NAME', FSettings.UserName);
      AWriter.Leaf('PASSWORD', FSettings.Password);
    end);
  FSession := ChildValue(LResponse, 'SESSION_ID');
end;

procedure TEBelgeIzibiz.DoLogout;
begin
  Call(isAuth, 'Logout', 'LogoutRequest', nil);
end;

procedure TEBelgeIzibiz.ReadUser(const AUser: TUblReader; var AResult: TEBelgeUser);
var
  LAlias: TEBelgeAlias;
  LType: string;
begin
  LType := ChildValue(AUser, 'DOCUMENT_TYPE');
  if (LType <> '') and not SameText(LType, 'INVOICE') then
    Exit;
  if SameText(ChildValue(AUser, 'DELETED'), 'Y') or (ChildValue(AUser, 'ALIAS_DELETION_TIME') <> '') then
    Exit;   // a deleted alias stays listed (DELETED, ALIAS_DELETION_TIME)
  AResult.Title := ChildValue(AUser, 'TITLE');
  AResult.UserType := ChildValue(AUser, 'TYPE');
  if AResult.RegisteredAt = 0 then
    AResult.RegisteredAt := ParseDateTime(ChildValue(AUser, 'REGISTER_TIME'));
  LAlias.Alias := ChildValue(AUser, 'ALIAS');
  LAlias.AliasType := ChildValue(AUser, 'UNIT');
  LAlias.CreatedAt := ParseDateTime(ChildValue(AUser, 'ALIAS_CREATION_TIME'));
  AResult.Aliases := AResult.Aliases + [LAlias];
end;

function TEBelgeIzibiz.DoCheckUser(const AVkn, AIdentifier: string; AKind: TEBelgeKind): TEBelgeUser;
var
  LResponse, LUsers: TUblReader;
begin
  LResponse := Call(isAuth, 'CheckUser', 'CheckUserRequest',
    procedure(AWriter: TUblWriter)
    begin
      AWriter.Open('USER');
      AWriter.Leaf('IDENTIFIER', AIdentifier);
      AWriter.Close;
      AWriter.Leaf('DOCUMENT_TYPE', 'INVOICE');
    end);
  Result := Default(TEBelgeUser);
  Result.Identifier := AIdentifier;
  LUsers := LResponse.Children;
  while LUsers.Next do
    if LocalName(LUsers.Name) = 'USER' then
      ReadUser(LUsers, Result);
  Result.Registered := Length(Result.Aliases) > 0;   // "an empty result: not an e-Fatura user"
end;

{ TEBelgeIzibiz - send }

class function TEBelgeIzibiz.Placeholder(ADoc: TUblInvoice; const APrefix: string): string;
begin
  // cbc:ID while Izibiz numbers the invoice: GIB's pattern (3 + year + 9 digits); the prefix goes separately.
  // Sequence 0, never assigned: a reply equal to it is an echo. With ...001 the series' first real number
  // looked like an echo and was dropped (measured, AKN2026000000001). SendProblem guarantees a prefix.
  Result := APrefix + FormatDateTime('yyyy', ADoc.IssueDate) + '000000000';
end;

class function TEBelgeIzibiz.XsltName(ADoc: TUblInvoice): string;
var
  LRef: TUblDocumentReference;
begin
  // Measured: Izibiz refuses an invoice without a view template (2005 / 10013 XSLT_NOT_FOUND_IN_DOCUMENT).
  // A document carrying its own XSLT keeps it; otherwise the account's default template on Izibiz is named.
  for LRef in ADoc.AdditionalDocumentReference do
    if SameText(LRef.DocumentType, 'XSLT') then
      Exit('');
  Result := DefaultXslt;
end;

function TEBelgeIzibiz.SendEFatura(const AVkn: string; ADoc: TUblInvoice; const AOptions: TEBelgeSendOptions;
  const AContent: TBytes; out ATxnId: string): string;
var
  LResponse: TUblReader;
  LReceiver, LContent: string;
begin
  LReceiver := PartyTaxId(ADoc.AccountingCustomerParty);
  LContent := Base64Encode(AContent);
  LResponse := Call(isEFatura, 'SendInvoice', 'SendInvoiceRequest',
    procedure(AWriter: TUblWriter)
    begin
      AWriter.LeafAttrs('SENDER', '', ['vkn', AVkn, 'alias', AOptions.SenderAlias]);
      AWriter.LeafAttrs('RECEIVER', '', ['vkn', LReceiver, 'alias', AOptions.ReceiverAlias]);
      AWriter.Leaf('XSLT_NAME', XsltName(ADoc));
      if ADoc.ID = '' then
        AWriter.Leaf('SERI_PREFIX', AOptions.SeriesPrefix);
      AWriter.Open('INVOICE');
      AWriter.Leaf('CONTENT', LContent);
      AWriter.Close;
    end);
  ATxnId := CheckError(LResponse);
  Result := ChildValue(LResponse, 'INVOICE_ID');
end;

function TEBelgeIzibiz.SendEArsiv(ADoc: TUblInvoice; const AOptions: TEBelgeSendOptions; const AContent: TBytes;
  out ATxnId: string): string;
var
  LResponse: TUblReader;
  LContent: string;
begin
  LContent := Base64Encode(Zip(ADoc.UUID + '.xml', AContent));   // 10007: the request must hold a ZIP
  LResponse := Call(isEArsiv, 'WriteToArchiveExtended', 'ArchiveInvoiceExtendedRequest',
    procedure(AWriter: TUblWriter)
    begin
      AWriter.Open('ArchiveInvoiceExtendedContent');
      AWriter.Open('INVOICE_PROPERTIES');
      AWriter.Leaf('EARSIV_FLAG', 'Y');
      AWriter.Open('EARSIV_PROPERTIES');
      AWriter.Leaf('EARSIV_TYPE', 'NORMAL');   // internet sales are out of scope
      if AOptions.Email <> '' then
      begin
        AWriter.Leaf('EARSIV_EMAIL_FLAG', 'Y');
        AWriter.Leaf('EARSIV_EMAIL', AOptions.Email);
      end;
      AWriter.Leaf('SUB_STATUS', 'NEW');
      if ADoc.ID = '' then
        AWriter.Leaf('SERI', AOptions.SeriesPrefix);
      AWriter.Leaf('XSLT_NAME', XsltName(ADoc));
      AWriter.Close;
      AWriter.Leaf('INVOICE_CONTENT', LContent);
      AWriter.Close;
      AWriter.Close;
    end, True);
  ATxnId := CheckError(LResponse);
  Result := ChildValue(LResponse, 'INVOICE_ID');
end;

function TEBelgeIzibiz.DoSend(const AVkn: string; ADoc: TUblInvoice; const AOptions: TEBelgeSendOptions): TEBelgeSent;
var
  LWrite: TUblWriteOptions;
  LContent: TBytes;
  LNo, LTxn: string;
begin
  // Number rule (Section 11): a filled ID goes as it is; an empty one gets a placeholder and the prefix.
  LWrite := Default(TUblWriteOptions);
  LWrite.SignatureVkn := SignerVkn;
  if ADoc.ID = '' then
    LWrite.ID := Placeholder(ADoc, AOptions.SeriesPrefix);
  LContent := BytesOf(RawByteString(ADoc.ToXml(LWrite)));
  if KindOf(ADoc) = ekEArsiv then
    LNo := SendEArsiv(ADoc, AOptions, LContent, LTxn)
  else
    LNo := SendEFatura(AVkn, ADoc, AOptions, LContent, LTxn);
  if LNo = LWrite.ID then
    LNo := '';   // the placeholder echoed back is not a number
  Result := Default(TEBelgeSent);
  Result.Uuid := ADoc.UUID;
  Result.No := LNo;
  Result.State := esProcessing;
  Result.TxnId := LTxn;
  if (LNo <> '') and (ADoc.ID = '') then
    ADoc.ID := LNo;   // ADR-3.1: the only field Send changes
end;

{ TEBelgeIzibiz - status, cancel, render }

class function TEBelgeIzibiz.MapEFatura(ACode, AGibCode: Integer; const AStatus: string): TEBelgeState;
begin
  // STATUS is STAGE - RESULT; the number alone is the stage (measured: 106 came as SIGN - FAILED).
  if Trim(UpperCase(Copy(AStatus, LastDelimiter('-', AStatus) + 1, MaxInt))).StartsWith('FAIL') then
    Exit(esFailed);
  case ACode of
    100..104, 106, 107, 109, 110, 135, 137, 140, 141: Result := esProcessing;
    111: Result := esWaitingAnswer;
    112: Result := esAccepted;
    120: Result := esRefused;
    105, 134, 136, 139: Result := esFailed;
  else
    Result := esUnknown;
  end;
  if not (Result in [esProcessing, esUnknown]) then
    Exit;
  // GIB's own code settles what Izibiz still calls processing: 1300 done; 11xx/12xx other than the
  // three progress codes (1100 processing, 1200 processed by GIB) are failures.
  if AGibCode = CGibDelivered then
    Result := esDelivered
  else if ((AGibCode > 1100) and (AGibCode < 1200)) or ((AGibCode > 1200) and (AGibCode < CGibDelivered)) then
    Result := esFailed;
end;

class function TEBelgeIzibiz.MapEArsiv(ACode: Integer): TEBelgeState;
begin
  case ACode of
    100, 105, 110, 115: Result := esProcessing;
    120, 130, 140: Result := esDelivered;   // to be reported / reported: the integrator's job
    150, 201: Result := esCancelled;   // 201 "İPTAL" measured after CancelEArchiveInvoice
  else
    Result := esUnknown;
  end;
end;

procedure TEBelgeIzibiz.ReadEFaturaStatus(const AStatus: TUblReader; var AResult: TEBelgeStatus);
var
  LGib: Integer;
begin
  // Measured: STATUS_CODE is the number, STATUS the short STAGE - RESULT text, STATUS_DESCRIPTION the long
  // one (AkinSoft's 2020 code read them the other way round).
  if AStatus.Attr('UUID') <> '' then
    AResult.Uuid := AStatus.Attr('UUID');
  AResult.No := AStatus.Attr('ID');
  AResult.Code := ChildValue(AStatus, 'STATUS_CODE');
  AResult.Text := ChildValue(AStatus, 'STATUS_DESCRIPTION');
  if AResult.Text = '' then
    AResult.Text := ChildValue(AStatus, 'STATUS');
  AResult.ResponseCode := ChildValue(AStatus, 'RESPONSE_CODE');
  AResult.ResponseText := ChildValue(AStatus, 'RESPONSE_DESCRIPTION');
  LGib := StrToIntDef(ChildValue(AStatus, 'GIB_STATUS_CODE'), 0);   // -1: GIB not asked yet
  if (AResult.ResponseCode = '') and (LGib > 0) then
  begin
    AResult.ResponseCode := IntToStr(LGib);
    AResult.ResponseText := ChildValue(AStatus, 'GIB_STATUS_DESCRIPTION');
  end;
  AResult.State := MapEFatura(StrToIntDef(AResult.Code, -1), LGib, ChildValue(AStatus, 'STATUS'));
  AResult.Final := IsFinal(AResult.State);
end;

function TEBelgeIzibiz.EFaturaStatus(const AUuid: string): TEBelgeStatus;
var
  LResponse, LStatus: TUblReader;
begin
  LResponse := Call(isEFatura, 'GetInvoiceStatus', 'GetInvoiceStatusRequest',
    procedure(AWriter: TUblWriter)
    begin
      AWriter.Open('INVOICE', ['UUID', AUuid]);
      AWriter.Close;
    end);
  Result := Default(TEBelgeStatus);
  Result.Uuid := AUuid;
  // No INVOICE_STATUS stays esUnknown, not NotFound: NotFound tells the host to send again (ADR-8.3).
  if FindChild(LResponse, 'INVOICE_STATUS', LStatus) then
    ReadEFaturaStatus(LStatus, Result);
end;

function TEBelgeIzibiz.EArsivStatus(const AUuid: string): TEBelgeStatus;
var
  LResponse, LInvoice, LHeader: TUblReader;
begin
  LResponse := Call(isEArsiv, 'GetEArchiveInvoiceStatus', 'GetEArchiveInvoiceStatusRequest',
    procedure(AWriter: TUblWriter)
    begin
      AWriter.Leaf('UUID', AUuid);
    end);
  Result := Default(TEBelgeStatus);
  Result.Uuid := AUuid;
  if not FindChild(LResponse, 'INVOICE', LInvoice) or not FindChild(LInvoice, 'HEADER', LHeader) then
    Exit;
  Result.No := ChildValue(LHeader, 'INVOICE_ID');
  Result.Code := ChildValue(LHeader, 'STATUS');
  Result.Text := ChildValue(LHeader, 'STATUS_DESC');
  if StrToIntDef(Result.Code, -1) = CArchiveNotFound then
    Fail(TEBelgeErr.NotFound, Format(SIzibizUnknownUuid, [Result.Code, Result.Text]));
  Result.State := MapEArsiv(StrToIntDef(Result.Code, -1));
  Result.Final := IsFinal(Result.State);
end;

function TEBelgeIzibiz.DoStatus(const AVkn: string; AKind: TEBelgeKind; const AUuid: string): TEBelgeStatus;
begin
  if AKind = ekEArsiv then
    Result := EArsivStatus(AUuid)
  else
    Result := EFaturaStatus(AUuid);
end;

function TEBelgeIzibiz.DoCancel(const AVkn: string; AKind: TEBelgeKind; const AUuid: string;
  const AOptions: TEBelgeCancelOptions): TEBelgeStatus;
var
  LDate: TDate;
begin
  LDate := AOptions.CancelDate;
  if LDate = 0 then
    LDate := Date;
  Call(isEArsiv, 'CancelEArchiveInvoice', 'CancelEArchiveInvoiceRequest',
    procedure(AWriter: TUblWriter)
    begin
      AWriter.Open('CancelEArsivInvoiceContent');
      AWriter.Leaf('FATURA_UUID', AUuid);
      AWriter.Leaf('FATURA_ID', AOptions.InvoiceNo);
      AWriter.Date('IPTAL_TARIHI', LDate);
      if AOptions.TotalAmount <> 0 then
        AWriter.Leaf('TOPLAM_TUTAR', TUblMath.CurrencyText(AOptions.TotalAmount));
      AWriter.Leaf('IPTAL_NOTU', AOptions.Note);
      AWriter.Close;
    end);
  Result := Default(TEBelgeStatus);
  Result.Uuid := AUuid;
  Result.No := AOptions.InvoiceNo;
  Result.State := esCancelled;
  Result.Final := True;   // the reply has no status: RETURN_CODE 0 is the confirmation
end;

function TEBelgeIzibiz.DoRender(const AVkn: string; AKind: TEBelgeKind; const AUuid: string;
  AFormat: TEBelgeFormat): TBytes;
var
  LResponse, LInvoice: TUblReader;
begin
  Result := nil;
  if AKind = ekEArsiv then
  begin
    LResponse := Call(isEArsiv, 'ReadFromArchive', 'ArchiveInvoiceReadRequest',
      procedure(AWriter: TUblWriter)
      begin
        AWriter.Leaf('INVOICEID', AUuid);
        AWriter.Leaf('PORTAL_DIRECTION', 'OUT');
        AWriter.Leaf('PROFILE', CFormats[AFormat]);
      end);
    Result := Base64Decode(ChildValue(LResponse, 'INVOICE'));
  end
  else
  begin
    LResponse := Call(isEFatura, 'GetInvoiceWithType', 'GetInvoiceWithTypeRequest',
      procedure(AWriter: TUblWriter)
      begin
        AWriter.Open('INVOICE_SEARCH_KEY');
        AWriter.Leaf('UUID', AUuid);
        AWriter.Leaf('TYPE', CFormats[AFormat]);
        AWriter.Bool('READ_INCLUDED', True);
        AWriter.Leaf('DIRECTION', 'OUT');   // the default IN would search the inbox
        AWriter.Close;
        AWriter.Leaf('HEADER_ONLY', 'N');
      end);
    if FindChild(LResponse, 'INVOICE', LInvoice) then
      Result := Base64Decode(ChildValue(LInvoice, 'CONTENT'));
  end;
  Result := Unzip(Result);
  if Length(Result) = 0 then
    Fail(TEBelgeErr.NotFound, Format(SIzibizNoInvoice, [AUuid]));
end;

function TEBelgeIzibiz.DoInbox(const AVkn: string; const AQuery: TEBelgeInboxQuery): TArray<TEBelgeIncoming>;
var
  LResponse: TUblReader;
begin
  LResponse := Call(isEFatura, 'GetInvoice', 'GetInvoiceRequest',
    procedure(AWriter: TUblWriter)
    begin
      AWriter.Open('INVOICE_SEARCH_KEY');
      if AQuery.Limit > 0 then
        AWriter.Leaf('LIMIT', IntToStr(AQuery.Limit));
      AWriter.Date('START_DATE', AQuery.StartDate);
      AWriter.Date('END_DATE', AQuery.EndDate);
      AWriter.Bool('READ_INCLUDED', AQuery.IncludeRead);
      AWriter.Leaf('DIRECTION', 'IN');
      AWriter.Close;
      AWriter.Leaf('HEADER_ONLY', 'N');
    end);
  Result := nil;
  LResponse := LResponse.Children;
  while LResponse.Next do
    if LocalName(LResponse.Name) = 'INVOICE' then
      Result := Result + [ReadIncoming(LResponse)];
end;

procedure TEBelgeIzibiz.DoMarkRead(const AVkn: string; const AUuids: TArray<string>; ARead: Boolean);
const
  CMark: array[Boolean] of string = ('UNREAD', 'READ');
begin
  Call(isEFatura, 'MarkInvoice', 'MarkInvoiceRequest',
    procedure(AWriter: TUblWriter)
    var
      LUuid: string;
    begin
      AWriter.Open('MARK', ['value', CMark[ARead]]);
      for LUuid in AUuids do
      begin
        AWriter.Open('INVOICE', ['UUID', LUuid]);
        AWriter.Close;
      end;
      AWriter.Close;
    end);
end;

initialization
  TEBelgeProvider.RegisterProvider('izibiz', TEBelgeIzibiz);

end.
