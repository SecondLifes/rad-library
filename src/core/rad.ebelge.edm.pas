unit rad.ebelge.edm;

{ EDM Bilisim provider: one WCF SOAP 1.1 service (EFaturaEDM.svc), document/literal. The request
  wrapper is in tempuri.org, every child is unqualified, the session travels in REQUEST_HEADER and
  SOAPAction is the bare request element name. Registers itself as 'edm'.
  Spec: docs/specs/e-belge/faz4-provider.md Sections 9.2 and 10. }

interface

uses
  System.SysUtils, System.Classes,
  rad.ebelge.ubl, rad.ebelge.invoice, rad.ebelge.core;

type
  TEBelgeEdm = class(TEBelgeProvider)
  public const
    TestUrl = 'https://test.edmbilisim.com.tr/EFaturaEDM21ea/EFaturaEDM.svc';
    Namespace = 'http://tempuri.org/';
    /// <summary>cbc:ID when EDM assigns the number (EDM documentation and AkinSoft use this value).</summary>
    NumberPlaceholder = 'ABC2009123456789';
  private
    function Envelope(const ARequest: string; const AWriteBody: TProc<TUblWriter>): UTF8String;
    procedure WriteHeader(AWriter: TUblWriter; const AReason: string);
    function CheckReturn(const AResponse: TUblReader): string;
    procedure ReadUser(const AUser: TUblReader; var AResult: TEBelgeUser);
    procedure ReadStatus(const AStatus: TUblReader; var AResult: TEBelgeStatus);
    function Number(const AValue: string): string;
    class function MapStatus(const ACode: string): TEBelgeState; static;
    class function ContentType(AFormat: TEBelgeFormat): string; static;
  protected
    function Url: string; override;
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
  SEdmNoLiveUrl = 'EDM canlı adresi dokümanda yok: ayardaki Url verilmeli';
  SEdmEmail = 'EDM e-Arşiv faturayı alıcıya e-postayla göndermez: Email boş bırakılmalı; e-postayı uygulama ' +
    'gönderir (ör. Render ile alınan PDF)';
  SEdmReceiverAlias = 'EDM e-Fatura alıcının PK etiketini ister (11059): CheckUser''ın döndüğü PK etiketini ' +
    'ReceiverAlias''a verin';
  SEdmNoInvoice = 'EDM bu ETTN için belge döndürmedi: %s';
  SEdmReturn = '%s: %s';

{ TEBelgeEdm }

function TEBelgeEdm.Id: string;
begin
  Result := 'edm';
end;

function TEBelgeEdm.Supports(AKind: TEBelgeKind; AOperation: TEBelgeOperation): Boolean;
begin
  case AOperation of
    eoCheckUser: Result := AKind = ekEFatura;   // the GIB user list is e-Fatura only
    eoCancel: Result := AKind = ekEArsiv;       // ADR-4.2: first release cancels e-Arsiv only
    eoInbox: Result := AKind = ekEFatura;       // e-Arsiv is not delivered through an inbox
  else
    Result := True;
  end;
end;

function TEBelgeEdm.Url: string;
begin
  Result := FSettings.Url;
  if Pos('?', Result) > 0 then
    Result := Copy(Result, 1, Pos('?', Result) - 1);   // a pasted WSDL address (...svc?singleWsdl) is the service
  if Result <> '' then
    Exit;
  if not FSettings.Test then
    Fail(TEBelgeErr.Settings, SEdmNoLiveUrl);
  Result := TestUrl;
end;

function TEBelgeEdm.Envelope(const ARequest: string; const AWriteBody: TProc<TUblWriter>): UTF8String;
var
  LWriter: TUblWriter;
begin
  LWriter := TUblWriter.Create('');
  try
    // No default namespace: the children must stay unqualified (form="unqualified" in the WSDL).
    LWriter.BeginDocument('s:Envelope', ['s', SoapNs, 'tns', Namespace]);
    LWriter.Open('s:Body');
    LWriter.Open('tns:' + ARequest);
    WriteHeader(LWriter, ARequest);
    if Assigned(AWriteBody) then
      AWriteBody(LWriter);
    Result := LWriter.EndDocument;
  finally
    LWriter.Free;
  end;
end;

procedure TEBelgeEdm.WriteHeader(AWriter: TUblWriter; const AReason: string);
begin
  AWriter.Open('REQUEST_HEADER');
  if FSession <> '' then
    AWriter.Leaf('SESSION_ID', FSession)
  else
    AWriter.Leaf('SESSION_ID', '0');   // what AkinSoft sends before login
  AWriter.Leaf('CLIENT_TXN_ID', NewTxnId);
  AWriter.Leaf('ACTION_DATE', DateToISO8601(Now, False));   // EDM refuses a stale clock (10005)
  AWriter.Leaf('REASON', AReason);
  AWriter.Leaf('APPLICATION_NAME', FContext.ApplicationName);
  AWriter.Leaf('HOSTNAME', HostName);
  AWriter.Leaf('CHANNEL_NAME', FSettings.ChannelName);
  AWriter.Leaf('COMPRESSED', 'N');
  AWriter.Close;
end;

function TEBelgeEdm.CheckReturn(const AResponse: TUblReader): string;
var
  LReturn: TUblReader;
  LFault: TEBelgeFault;
  LCode: string;
begin
  // A refused request normally arrives as a SOAP fault; a non-zero RETURN_CODE is treated the same way.
  Result := '';
  if not FindChild(AResponse, 'REQUEST_RETURN', LReturn) then
    Exit;
  Result := ChildValue(LReturn, 'INTL_TXN_ID');
  LCode := ChildValue(LReturn, 'RETURN_CODE');
  if (LCode = '') or (LCode = '0') then
    Exit;
  LFault := Default(TEBelgeFault);
  LFault.ErrorCode := LCode;
  LFault.ShortText := FindDeep(LReturn, 'WARNINGS');
  LFault.TxnId := Result;
  LCode := Classify(LFault);
  if LCode = '' then
    LCode := TEBelgeErr.Rejected;
  Fail(LCode, Format(SEdmReturn, [LFault.ErrorCode, LFault.ShortText]));
end;

function TEBelgeEdm.Classify(const AFault: TEBelgeFault): string;
var
  LCode: Integer;
  LText: string;
begin
  // Codes: faz4-provider.md Section 10. The text test is AkinSoft's session check, kept as a fallback.
  LText := LowerCase(AFault.ShortText + ' ' + AFault.LongText);
  if (Pos('aktif', LText) > 0) and (Pos('session', LText) > 0) and (Pos('bulunamad', LText) > 0) then
    Exit(SessionLost);
  if not TryStrToInt(AFault.ErrorCode, LCode) then
    Exit('');
  if (LCode = 10011) or (LCode = 11006) or (LCode = 11075) then
    Result := SessionLost
  else if ((LCode >= 10003) and (LCode <= 10009)) or (LCode = 11003) then
    Result := TEBelgeErr.Settings
  else if (LCode = 11048) or (LCode = 11056) then
    Result := TEBelgeErr.Duplicate
  else if (LCode = 11017) and (Operation in [eoStatus, eoRender]) then
    Result := TEBelgeErr.NotFound
  else if (LCode >= 11000) and (LCode <= 11099) then
    Result := TEBelgeErr.Rejected
  else
    Result := '';   // unknown: the base answers Uncertain for Send/Cancel, NotSent for a read
end;

procedure TEBelgeEdm.DoLogin;
var
  LResponse: TUblReader;
begin
  LResponse := SoapCall('Login', 'LoginRequest', Envelope('LoginRequest',
    procedure(AWriter: TUblWriter)
    begin
      AWriter.Leaf('USER_NAME', FSettings.UserName);
      AWriter.Leaf('PASSWORD', FSettings.Password);
      AWriter.Leaf('SECRET_KEY', FSettings.ApiKey);
    end));
  CheckReturn(LResponse);
  FSession := ChildValue(LResponse, 'SESSION_ID');
end;

procedure TEBelgeEdm.DoLogout;
begin
  CheckReturn(SoapCall('Logout', 'LogoutRequest', Envelope('LogoutRequest', nil)));
end;

procedure TEBelgeEdm.ReadUser(const AUser: TUblReader; var AResult: TEBelgeUser);
var
  LAlias: TEBelgeAlias;
  LType: string;
begin
  // The list also carries despatch-advice aliases; only invoice ones make an e-Fatura user.
  LType := ChildValue(AUser, 'DOCUMENTTYPE');
  if (LType <> '') and not SameText(LType, 'INVOICE') then
    Exit;
  AResult.Title := ChildValue(AUser, 'TITLE');
  AResult.UserType := ChildValue(AUser, 'TYPE');
  if AResult.RegisteredAt = 0 then
    AResult.RegisteredAt := ParseDateTime(ChildValue(AUser, 'REGISTER_TIME'));
  LAlias.Alias := ChildValue(AUser, 'ALIAS');
  LAlias.AliasType := ChildValue(AUser, 'UNIT');   // 'PK' | 'GB' (measured on the EDM test service)
  LAlias.CreatedAt := ParseDateTime(ChildValue(AUser, 'ALIAS_CREATION_TIME'));
  AResult.Aliases := AResult.Aliases + [LAlias];
end;

function TEBelgeEdm.SendProblem(ADoc: TUblInvoice; const AOptions: TEBelgeSendOptions; out ACode: string): string;
begin
  ACode := '';
  Result := '';
  if AOptions.Email <> '' then
  begin
    ACode := TEBelgeErr.Unsupported;
    Result := SEdmEmail;
  end
  else if (KindOf(ADoc) = ekEFatura) and (AOptions.ReceiverAlias = '') then
  begin
    ACode := TEBelgeErr.Rejected;   // what EDM answers anyway (11059, measured), without the round trip
    Result := SEdmReceiverAlias;
  end;
end;

function TEBelgeEdm.DoCheckUser(const AVkn, AIdentifier: string; AKind: TEBelgeKind): TEBelgeUser;
var
  LResponse, LUsers: TUblReader;
begin
  LResponse := SoapCall('CheckUser', 'CheckUserRequest', Envelope('CheckUserRequest',
    procedure(AWriter: TUblWriter)
    begin
      AWriter.Open('USER');
      AWriter.Leaf('IDENTIFIER', AIdentifier);
      AWriter.Close;
    end));
  Result := Default(TEBelgeUser);
  Result.Identifier := AIdentifier;
  LUsers := LResponse.Children;
  while LUsers.Next do
    if LocalName(LUsers.Name) = 'USER' then
      ReadUser(LUsers, Result);
  Result.Registered := Length(Result.Aliases) > 0;
end;

function TEBelgeEdm.Number(const AValue: string): string;
begin
  if AValue = NumberPlaceholder then
    Result := ''
  else
    Result := AValue;
end;

class function TEBelgeEdm.MapStatus(const ACode: string): TEBelgeState;
var
  LCode: string;
begin
  // EDM writes STAGE-RESULT, sometimes with spaces around the dash (AkinSoft: 'SEND - SUCCEED').
  LCode := UpperCase(StringReplace(ACode, ' ', '', [rfReplaceAll]));
  if (LCode = 'PACKAGE-PROCESSING') or (LCode = 'SEND-PROCESSING') or (LCode = 'SEND-WAIT_GIB_RESPONSE') or
    (LCode = 'SEND-WAIT_SYSTEM_RESPONSE') then
    Result := esProcessing
  else if LCode = 'SEND-SUCCEED' then
    Result := esDelivered
  else if LCode = 'SEND-WAIT_APPLICATION_RESPONSE' then
    Result := esWaitingAnswer
  else if LCode = 'ACCEPTED-SUCCEED' then
    Result := esAccepted
  else if LCode = 'REJECTED-SUCCEED' then
    Result := esRefused
  else if (LCode = 'PACKAGE-FAIL') or (LCode = 'SEND-FAILED') then
    Result := esFailed
  else if LCode = 'CANCELLED-SUCCEED' then
    Result := esCancelled
  else
    Result := esUnknown;
end;

function TEBelgeEdm.DoSend(const AVkn: string; ADoc: TUblInvoice; const AOptions: TEBelgeSendOptions): TEBelgeSent;
var
  LWrite: TUblWriteOptions;
  LContent, LReceiver, LAlias: string;
  LEArsiv: Boolean;
  LResponse, LInvoice, LHeader: TUblReader;
begin
  // Number rule (Section 11): a filled ID goes as it is; an empty one lets EDM number it from the prefix.
  LWrite := Default(TUblWriteOptions);
  if ADoc.ID = '' then
    LWrite.ID := NumberPlaceholder;
  LContent := Base64Encode(BytesOf(RawByteString(ADoc.ToXml(LWrite))));
  LReceiver := PartyTaxId(ADoc.AccountingCustomerParty);
  LEArsiv := KindOf(ADoc) = ekEArsiv;
  if LEArsiv then
    LAlias := ''   // an e-Arsiv receiver has no GIB mailbox
  else
    LAlias := AOptions.ReceiverAlias;
  LResponse := SoapCall('SendInvoice', 'SendInvoiceRequest', Envelope('SendInvoiceRequest',
    procedure(AWriter: TUblWriter)
    begin
      AWriter.LeafAttrs('SENDER', '', ['vkn', AVkn, 'alias', AOptions.SenderAlias]);
      AWriter.LeafAttrs('RECEIVER', '', ['vkn', LReceiver, 'alias', LAlias]);
      AWriter.Open('INVOICE', ['TRXID', '0']);
      AWriter.Open('HEADER');
      AWriter.Leaf('SENDER', AVkn);
      AWriter.Leaf('RECEIVER', LReceiver);
      AWriter.Leaf('FROM', AOptions.SenderAlias);
      AWriter.Leaf('TO', LAlias);
      // Required by the schema; the two report dates EDM fills are left out (Section 9.2, known deviation).
      AWriter.Bool('INTERNETSALES', False);
      AWriter.Bool('EARCHIVE', LEArsiv);
      if ADoc.ID = '' then
        AWriter.Leaf('INVOICESERIAL_REQUESTED', AOptions.SeriesPrefix);
      AWriter.Close;
      AWriter.Leaf('CONTENT', LContent);
      AWriter.Close;
    end));
  Result := Default(TEBelgeSent);
  Result.Uuid := ADoc.UUID;
  Result.State := esProcessing;
  Result.TxnId := CheckReturn(LResponse);
  if FindChild(LResponse, 'INVOICE', LInvoice) then
  begin
    Result.No := Number(LInvoice.Attr('ID'));
    if FindChild(LInvoice, 'HEADER', LHeader) and (ChildValue(LHeader, 'STATUS') <> '') then
      Result.State := MapStatus(ChildValue(LHeader, 'STATUS'));
  end;
  if (Result.No <> '') and (ADoc.ID = '') then
    ADoc.ID := Result.No;   // ADR-3.1: the only field Send changes
end;

procedure TEBelgeEdm.ReadStatus(const AStatus: TUblReader; var AResult: TEBelgeStatus);
var
  LHeader: TUblReader;
begin
  if AStatus.Attr('UUID') <> '' then
    AResult.Uuid := AStatus.Attr('UUID');
  AResult.No := Number(AStatus.Attr('ID'));
  AResult.Code := ChildValue(AStatus, 'STATUS');
  AResult.Text := ChildValue(AStatus, 'STATUS_DESCRIPTION');
  if (AResult.Code = '') and FindChild(AStatus, 'HEADER', LHeader) then
  begin
    AResult.Code := ChildValue(LHeader, 'STATUS');
    AResult.Text := ChildValue(LHeader, 'STATUS_DESCRIPTION');
  end;
  AResult.ResponseCode := ChildValue(AStatus, 'RESPONSE_CODE');
  AResult.ResponseText := ChildValue(AStatus, 'RESPONSE_DESCRIPTION');
  if AResult.ResponseCode = '' then
  begin
    AResult.ResponseCode := ChildValue(AStatus, 'GIB_STATUS_CODE');
    AResult.ResponseText := ChildValue(AStatus, 'GIB_STATUS_DESCRIPTION');
  end;
  AResult.State := MapStatus(AResult.Code);
  AResult.Final := IsFinal(AResult.State);
end;

function TEBelgeEdm.DoStatus(const AVkn: string; AKind: TEBelgeKind; const AUuid: string): TEBelgeStatus;
var
  LResponse, LStatus: TUblReader;
begin
  LResponse := SoapCall('GetInvoiceStatus', 'GetInvoiceStatusRequest', Envelope('GetInvoiceStatusRequest',
    procedure(AWriter: TUblWriter)
    begin
      AWriter.Open('INVOICE', ['TRXID', '0', 'UUID', AUuid]);
      AWriter.Close;
    end));
  Result := Default(TEBelgeStatus);
  Result.Uuid := AUuid;
  // An unknown ETTN is expected as fault 11017 (NotFound); a reply without a status stays esUnknown
  // rather than NotFound, because NotFound tells the host to send again (ADR-8.3).
  if FindChild(LResponse, 'INVOICE_STATUS', LStatus) then
    ReadStatus(LStatus, Result);
end;

function TEBelgeEdm.DoCancel(const AVkn: string; AKind: TEBelgeKind; const AUuid: string;
  const AOptions: TEBelgeCancelOptions): TEBelgeStatus;
begin
  CheckReturn(SoapCall('CancelInvoice', 'CancelInvoiceRequest', Envelope('CancelInvoiceRequest',
    procedure(AWriter: TUblWriter)
    begin
      AWriter.Open('INVOICE', ['TRXID', '0', 'UUID', AUuid, 'ID', AOptions.InvoiceNo]);
      AWriter.Close;
    end)));
  Result := Default(TEBelgeStatus);
  Result.Uuid := AUuid;
  Result.No := AOptions.InvoiceNo;
  Result.State := esCancelled;
  Result.Final := True;   // no raw status in the reply: RETURN_CODE 0 is the confirmation
end;

class function TEBelgeEdm.ContentType(AFormat: TEBelgeFormat): string;
const
  CTypes: array[TEBelgeFormat] of string = ('PDF', 'HTML', 'XML');
begin
  Result := CTypes[AFormat];
end;

function TEBelgeEdm.DoRender(const AVkn: string; AKind: TEBelgeKind; const AUuid: string;
  AFormat: TEBelgeFormat): TBytes;
var
  LResponse, LInvoice: TUblReader;
begin
  LResponse := SoapCall('GetInvoice', 'GetInvoiceRequest', Envelope('GetInvoiceRequest',
    procedure(AWriter: TUblWriter)
    begin
      AWriter.Open('INVOICE_SEARCH_KEY');
      AWriter.Leaf('UUID', AUuid);
      AWriter.Close;
      AWriter.Leaf('HEADER_ONLY', 'N');
      AWriter.Leaf('INVOICE_CONTENT_TYPE', ContentType(AFormat));
    end));
  Result := nil;
  if FindChild(LResponse, 'INVOICE', LInvoice) then
    Result := Base64Decode(ChildValue(LInvoice, 'CONTENT'));
  if Length(Result) = 0 then
    Fail(TEBelgeErr.NotFound, Format(SEdmNoInvoice, [AUuid]));
end;

function TEBelgeEdm.DoInbox(const AVkn: string; const AQuery: TEBelgeInboxQuery): TArray<TEBelgeIncoming>;
var
  LResponse: TUblReader;
  LEnd: TDate;
begin
  // Measured: EDM reads a missing END_DATE as open-ended and refuses with 11098 (range over 2 months).
  LEnd := AQuery.EndDate;
  if (LEnd = 0) and (AQuery.StartDate <> 0) then
    LEnd := Date;
  LResponse := SoapCall('GetInvoice', 'GetInvoiceRequest', Envelope('GetInvoiceRequest',
    procedure(AWriter: TUblWriter)
    begin
      AWriter.Open('INVOICE_SEARCH_KEY');
      if AQuery.Limit > 0 then
        AWriter.Leaf('LIMIT', IntToStr(AQuery.Limit));
      AWriter.Date('START_DATE', AQuery.StartDate);
      AWriter.Date('END_DATE', LEnd);
      AWriter.Bool('READ_INCLUDED', AQuery.IncludeRead);
      AWriter.Leaf('DIRECTION', 'IN');
      AWriter.Close;
      AWriter.Leaf('HEADER_ONLY', 'N');
      AWriter.Leaf('INVOICE_CONTENT_TYPE', 'XML');
    end));
  Result := nil;
  LResponse := LResponse.Children;
  while LResponse.Next do
    if LocalName(LResponse.Name) = 'INVOICE' then
      Result := Result + [ReadIncoming(LResponse)];
end;

procedure TEBelgeEdm.DoMarkRead(const AVkn: string; const AUuids: TArray<string>; ARead: Boolean);
const
  CMark: array[Boolean] of string = ('UNREAD', 'READ');
begin
  CheckReturn(SoapCall('MarkInvoice', 'MarkInvoiceRequest', Envelope('MarkInvoiceRequest',
    procedure(AWriter: TUblWriter)
    var
      LUuid: string;
    begin
      AWriter.Open('MARK', ['value', CMark[ARead]]);
      for LUuid in AUuids do
      begin
        AWriter.Open('INVOICE', ['TRXID', '0', 'UUID', LUuid]);
        AWriter.Close;
      end;
      AWriter.Close;
    end)));
end;

initialization
  TEBelgeProvider.RegisterProvider('edm', TEBelgeEdm);

end.
