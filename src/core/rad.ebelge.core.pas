unit rad.ebelge.core;

{ e-Belge provider core: the shared types, the provider contract and its base class, the HTTP and
  SOAP helper, and TCustomRadEBelge with its session cache. Hosts add the entry unit rad.ebelge,
  never this one. Spec: docs/specs/e-belge/faz4-provider.md. }

interface

uses
  System.SysUtils, System.Classes, System.SyncObjs, System.Generics.Collections,
  rad.core, rad.ebelge.ubl, rad.ebelge.invoice;

type
  // New values only at the end: a host may store the ordinal.
  TEBelgeKind = (ekEFatura, ekEArsiv);
  TEBelgeOperation = (eoCheckUser, eoSend, eoStatus, eoCancel, eoRender, eoInbox);
  TEBelgeFormat = (efPdf, efHtml, efXml);
  TEBelgeState = (esUnknown, esProcessing, esDelivered, esWaitingAnswer, esAccepted, esRefused,
    esFailed, esCancelled);

  /// <summary>One company's integrator account, returned by OnGetSettings.</summary>
  TEBelgeSettings = record
    Provider: string;      // 'edm' | 'izibiz'
    UserName: string;
    Password: string;
    Test: Boolean;
    Url: string;           // optional base address; required for EDM's live service
    ChannelName: string;   // CHANNEL_NAME: the company's title
    ApiKey: string;        // EDM SECRET_KEY, Izibiz API_KEY; not sent when empty
  end;

  TEBelgeAlias = record
    Alias: string;
    AliasType: string;     // 'GB' | 'PK' when the integrator says so
    CreatedAt: TDateTime;
  end;

  TEBelgeUser = record
    Identifier: string;
    Registered: Boolean;   // False: not an e-Fatura user (not an error)
    Title: string;
    UserType: string;
    RegisteredAt: TDateTime;
    Aliases: TArray<TEBelgeAlias>;
  end;

  TEBelgeSendOptions = record
    SeriesPrefix: string;  // 3 characters A-Z or 0-9 (GIB number pattern); empty: the integrator's default
    ReceiverAlias: string;
    SenderAlias: string;
    Email: string;         // e-Arsiv delivery by e-mail; not sent when empty
  end;

  TEBelgeCancelOptions = record
    InvoiceNo: string;
    CancelDate: TDate;     // 0: today
    TotalAmount: Currency;
    Note: string;
  end;

  TEBelgeStatus = record
    Uuid: string;
    No: string;            // may be assigned later; the host stores it from here
    State: TEBelgeState;
    Final: Boolean;        // does not change by itself on the integrator's side
    Code: string;          // raw integrator code or text
    Text: string;
    ResponseCode: string;  // GIB or receiver answer code, when there is one
    ResponseText: string;
  end;

  TEBelgeSent = record
    Uuid: string;
    No: string;            // may be empty: Status gives it later
    State: TEBelgeState;
    TxnId: string;         // the integrator's transaction id, for a support request
  end;

  /// <summary>Filter of Inbox; Default() asks for every unread incoming e-Fatura.</summary>
  TEBelgeInboxQuery = record
    StartDate, EndDate: TDate;   // issue date range; 0: not sent
    IncludeRead: Boolean;        // False: only invoices not marked read yet
    Limit: Integer;              // 0: the integrator's default
  end;

  /// <summary>An incoming e-Fatura; Xml is the signed UBL as received (TUblInvoice.LoadFromXml reads it).</summary>
  TEBelgeIncoming = record
    Uuid: string;
    No: string;
    SenderVkn: string;
    SenderTitle: string;
    ProfileID: string;
    IssueDate: TDate;
    Xml: TBytes;
  end;

  TEBelgeTrace = record
    Provider: string;
    Operation: string;
    Url: string;
    Request: TBytes;       // password, API key and session id masked
    Response: TBytes;
    HttpStatus: Integer;   // 0: transport error
    ElapsedMs: Int64;
    Error: string;
  end;

  /// <summary>Codes written to TResult.ErrorCode by every e-Belge operation.</summary>
  TEBelgeErr = class abstract
  public const
    NotSent = 'NotSent';          // did not go out; retrying is safe
    Uncertain = 'Uncertain';      // outcome unknown: ask Status with the same ETTN, do not resend
    Duplicate = 'Duplicate';      // the integrator already knows this document
    Rejected = 'Rejected';        // content rejected, locally or by the integrator
    Settings = 'Settings';        // settings or credentials, clock skew included
    Unsupported = 'Unsupported';  // the provider has no such kind or operation
    NotFound = 'NotFound';        // Status and Render: the integrator does not know this ETTN
  end;

  /// <summary>An integrator error as read from a SOAP fault or a return code.</summary>
  TEBelgeFault = record
    ErrorCode: string;
    ShortText: string;
    LongText: string;
    FaultString: string;
    TxnId: string;
    HttpStatus: Integer;
  end;

  /// <summary>Expected failure inside a provider; the base class turns it into a TResult.</summary>
  EEBelgeFault = class(Exception)
  private
    FCode: string;
  public
    constructor Create(const ACode, AMessage: string);
    property Code: string read FCode;
  end;

  TEBelgeHttpRequest = record
    Url: string;
    SoapAction: string;
    ContentType: string;
    Body: TBytes;
    ConnectTimeout, ResponseTimeout: Integer;
  end;

  TEBelgeHttpResponse = record
    Status: Integer;       // 0: transport error, Error filled
    ContentType: string;
    Body: TBytes;
    Error: string;
    ElapsedMs: Int64;
  end;

  /// <summary>One HTTP POST; never raises. TEBelgeHttp is the real one, tests use a fake.</summary>
  IEBelgeHttp = interface
    ['{56CCD617-F162-4B46-B1C1-7BC969F45E86}']
    function Post(const ARequest: TEBelgeHttpRequest): TEBelgeHttpResponse;
  end;

  /// <summary>IEBelgeHttp over RESTRequest4D (TRESTClient on Delphi).</summary>
  TEBelgeHttp = class(TInterfacedObject, IEBelgeHttp)
  public
    function Post(const ARequest: TEBelgeHttpRequest): TEBelgeHttpResponse;
  end;

  IEBelgeProvider = interface
    ['{3A21BE36-2F94-4E2C-820C-DF6C3894652A}']
    function Id: string;
    function Supports(AKind: TEBelgeKind; AOperation: TEBelgeOperation): Boolean;
    function CheckUser(const AVkn, AIdentifier: string; AKind: TEBelgeKind = ekEFatura): TResult<TEBelgeUser>;
    function Send(const AVkn: string; ADoc: TUblInvoice; const AOptions: TEBelgeSendOptions): TResult<TEBelgeSent>;
    function Status(const AVkn: string; AKind: TEBelgeKind; const AUuid: string): TResult<TEBelgeStatus>;
    function Cancel(const AVkn: string; AKind: TEBelgeKind; const AUuid: string;
      const AOptions: TEBelgeCancelOptions): TResult<TEBelgeStatus>;
    function Render(const AVkn: string; AKind: TEBelgeKind; const AUuid: string;
      AFormat: TEBelgeFormat): TResult<TBytes>;
    function Inbox(const AVkn: string; const AQuery: TEBelgeInboxQuery): TResult<TArray<TEBelgeIncoming>>;
    function MarkRead(const AVkn: string; const AUuids: TArray<string>; ARead: Boolean = True): TResult<Boolean>;
    function Close: TResult<Boolean>;
  end;

  TEBelgeContext = record
    Http: IEBelgeHttp;
    ConnectTimeout, ResponseTimeout: Integer;
    ApplicationName: string;
    Trace: TProc<TEBelgeTrace>;   // may be nil
  end;

  TEBelgeProvider = class;
  TEBelgeProviderClass = class of TEBelgeProvider;

  /// <summary>Base of every provider: lock, lazy login, one re-login, SOAP call, fault and trace.</summary>
  TEBelgeProvider = class abstract(TInterfacedObject, IEBelgeProvider)
  private
    // Own section: 'class var' opens a block; fields after it in the same section are class vars too.
    // Measured: every provider shared one FLock and freed it twice.
    class var FRegistry: TDictionary<string, TEBelgeProviderClass>;
  private
    FLock: TCriticalSection;
    FOperation: TEBelgeOperation;
    FInLogin: Boolean;
    FClosing: Boolean;
    FPending: TEBelgeTrace;
    FHasPending: Boolean;
    function Guard<T>(const AFunc: TFunc<T>): TResult<T>;
    function Run<T>(AOperation: TEBelgeOperation; const AFunc: TFunc<T>): TResult<T>;
    function Attempt<T>(const AFunc: TFunc<T>): T;
    procedure EnsureSession;
    function HttpCode(AStatus: Integer): string;
    function Mask(const ABytes: TBytes): TBytes;
    /// <summary>One char per byte and back: lossless whatever the encoding, so bytes can be matched as text.</summary>
    class function ByteText(const ABytes: TBytes): string; static;
    class function TextBytes(const AText: string): TBytes; static;
    /// <summary>A response body as readable text: UTF-8 when it is valid UTF-8, Windows-1254 otherwise.</summary>
    class function BodyText(const ABytes: TBytes): string; static;
    procedure Trace(const AOperation: string; const ARequest: TEBelgeHttpRequest;
      const AResponse: TEBelgeHttpResponse);
    procedure FlushTrace;
    function ParseEnvelope(const AResponse: TEBelgeHttpResponse): TUblReader;
    procedure RaiseFault(const AFault: TUblReader; AHttpStatus: Integer);
    class function LocalCheck(ADoc: TUblInvoice; const AOptions: TEBelgeSendOptions): string; static;
    class function UnsupportedText(AKind: TEBelgeKind; AOperation: TEBelgeOperation): string; static;
    class destructor DestroyRegistry;
  protected const
    SessionLost = 'SessionLost';   // Classify only: the base logs in once more
    SoapNs = 'http://schemas.xmlsoap.org/soap/envelope/';
    SoapContentType = 'text/xml; charset=utf-8';
  protected
    FSettings: TEBelgeSettings;
    FContext: TEBelgeContext;
    FSession: string;
    /// <summary>Endpoint of the next call; raises a Settings fault when there is none.</summary>
    function Url: string; virtual;
    function Operation: TEBelgeOperation;
    /// <summary>Code of a failure whose effect is unknown: Uncertain in Send/Cancel, NotSent otherwise.</summary>
    function TransportCode: string;
    /// <summary>Posts a SOAP envelope; returns the reader on the body's first element or raises.</summary>
    function SoapCall(const AOperation, ASoapAction: string; const AEnvelope: UTF8String): TUblReader; overload;
    /// <summary>Same, to an explicit endpoint (a provider with several services).</summary>
    function SoapCall(const AUrl, AOperation, ASoapAction: string; const AEnvelope: UTF8String): TUblReader; overload;
    procedure Fail(const ACode, AMessage: string);
    function FaultMessage(const AFault: TEBelgeFault): string;
    procedure DoLogin; virtual; abstract;
    procedure DoLogout; virtual; abstract;
    /// <summary>TEBelgeErr code, SessionLost, or '' when the fault says nothing certain.</summary>
    function Classify(const AFault: TEBelgeFault): string; virtual; abstract;
    /// <summary>Provider rule checked before any request (no login); '' when the send may go.</summary>
    function SendProblem(ADoc: TUblInvoice; const AOptions: TEBelgeSendOptions; out ACode: string): string; virtual;
    function DoCheckUser(const AVkn, AIdentifier: string; AKind: TEBelgeKind): TEBelgeUser; virtual;
    function DoSend(const AVkn: string; ADoc: TUblInvoice; const AOptions: TEBelgeSendOptions): TEBelgeSent; virtual;
    function DoStatus(const AVkn: string; AKind: TEBelgeKind; const AUuid: string): TEBelgeStatus; virtual;
    function DoCancel(const AVkn: string; AKind: TEBelgeKind; const AUuid: string;
      const AOptions: TEBelgeCancelOptions): TEBelgeStatus; virtual;
    function DoRender(const AVkn: string; AKind: TEBelgeKind; const AUuid: string;
      AFormat: TEBelgeFormat): TBytes; virtual;
    function DoInbox(const AVkn: string; const AQuery: TEBelgeInboxQuery): TArray<TEBelgeIncoming>; virtual;
    procedure DoMarkRead(const AVkn: string; const AUuids: TArray<string>; ARead: Boolean); virtual;
    /// <summary>One INVOICE element of an inbox reply (both integrators share its shape); the content unzipped.</summary>
    class function ReadIncoming(const AInvoice: TUblReader): TEBelgeIncoming; static;
    class function Zip(const AName: string; const AData: TBytes): TBytes; static;
    /// <summary>The first entry when AData is a ZIP, AData itself otherwise.</summary>
    class function Unzip(const AData: TBytes): TBytes; static;
    class function LocalName(const AName: string): string; static;
    class function FindChild(const AParent: TUblReader; const AName: string; out AChild: TUblReader): Boolean; static;
    class function ChildValue(const AParent: TUblReader; const AName: string): string; static;
    class function FindDeep(const AParent: TUblReader; const AName: string): string; static;
    class function Base64Encode(const ABytes: TBytes): string; static;
    class function Base64Decode(const AText: string): TBytes; static;
    class function ParseDateTime(const AText: string): TDateTime; static;
    class function IsFinal(AState: TEBelgeState): Boolean; static;
    class function PartyTaxId(AParty: TUblParty): string; static;
    class function NewTxnId: string; static;
    class function HostName: string; static;
  public
    constructor Create(const ASettings: TEBelgeSettings; const AContext: TEBelgeContext); virtual;
    destructor Destroy; override;
    class procedure RegisterProvider(const AId: string; AClass: TEBelgeProviderClass); static;
    class function FindProvider(const AId: string): TEBelgeProviderClass; static;
    /// <summary>e-Arsiv when the profile is EARSIVFATURA, e-Fatura otherwise.</summary>
    class function KindOf(ADoc: TUblInvoice): TEBelgeKind; static;
    function Id: string; virtual; abstract;
    function Supports(AKind: TEBelgeKind; AOperation: TEBelgeOperation): Boolean; virtual; abstract;
    function CheckUser(const AVkn, AIdentifier: string; AKind: TEBelgeKind = ekEFatura): TResult<TEBelgeUser>;
    function Send(const AVkn: string; ADoc: TUblInvoice; const AOptions: TEBelgeSendOptions): TResult<TEBelgeSent>;
    function Status(const AVkn: string; AKind: TEBelgeKind; const AUuid: string): TResult<TEBelgeStatus>;
    function Cancel(const AVkn: string; AKind: TEBelgeKind; const AUuid: string;
      const AOptions: TEBelgeCancelOptions): TResult<TEBelgeStatus>;
    function Render(const AVkn: string; AKind: TEBelgeKind; const AUuid: string;
      AFormat: TEBelgeFormat): TResult<TBytes>;
    function Inbox(const AVkn: string; const AQuery: TEBelgeInboxQuery): TResult<TArray<TEBelgeIncoming>>;
    function MarkRead(const AVkn: string; const AUuids: TArray<string>; ARead: Boolean = True): TResult<Boolean>;
    /// <summary>Logs out when a session is open; never raises.</summary>
    function Close: TResult<Boolean>;
  end;

  TEBelgeGetSettingsEvent = procedure(Sender: TObject; const AVkn: string; var ASettings: TEBelgeSettings;
    var AFound: Boolean) of object;
  TEBelgeTraceEvent = procedure(Sender: TObject; const ATrace: TEBelgeTrace) of object;

  /// <summary>Logic of TRadEBelge (entry unit rad.ebelge publishes it): one provider per account, cached.</summary>
  TCustomRadEBelge = class(TComponent)
  private type
    TEntry = record
      Provider: IEBelgeProvider;
      Settings: TEBelgeSettings;
    end;
  private
    FLock: TCriticalSection;
    FCache: TDictionary<string, TEntry>;
    FConnectTimeout: Integer;
    FResponseTimeout: Integer;
    FApplicationName: string;
    FHttp: IEBelgeHttp;
    FOnGetSettings: TEBelgeGetSettingsEvent;
    FOnTrace: TEBelgeTraceEvent;
    function IsApplicationNameStored: Boolean;
    function Context: TEBelgeContext;
    procedure DoTrace(ATrace: TEBelgeTrace);
    function GetSettings(const AVkn: string; out ASettings: TEBelgeSettings): string;
    function CachedProvider(const ASettings: TEBelgeSettings; AClass: TEBelgeProviderClass;
      out AOld: IEBelgeProvider): IEBelgeProvider;
    class function CacheKey(const ASettings: TEBelgeSettings): string; static;
    class function SameSettings(const A, B: TEBelgeSettings): Boolean; static;
  protected
    property ConnectTimeout: Integer read FConnectTimeout write FConnectTimeout default 15000;
    property ResponseTimeout: Integer read FResponseTimeout write FResponseTimeout default 120000;
    property ApplicationName: string read FApplicationName write FApplicationName stored IsApplicationNameStored;
    property OnGetSettings: TEBelgeGetSettingsEvent read FOnGetSettings write FOnGetSettings;
    property OnTrace: TEBelgeTraceEvent read FOnTrace write FOnTrace;
  public const
    DefaultApplicationName = 'rad-library';
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// <summary>New ETTN: 36 characters, upper case, no braces.</summary>
    class function NewUuid: string; static;
    function Provider(const AVkn: string): TResult<IEBelgeProvider>;
    function Supports(const AVkn: string; AKind: TEBelgeKind; AOperation: TEBelgeOperation): Boolean;
    function CheckUser(const AVkn, AIdentifier: string; AKind: TEBelgeKind = ekEFatura): TResult<TEBelgeUser>;
    function Send(const AVkn: string; ADoc: TUblInvoice; const AOptions: TEBelgeSendOptions): TResult<TEBelgeSent>;
    function Status(const AVkn: string; AKind: TEBelgeKind; const AUuid: string): TResult<TEBelgeStatus>;
    function Cancel(const AVkn: string; AKind: TEBelgeKind; const AUuid: string;
      const AOptions: TEBelgeCancelOptions): TResult<TEBelgeStatus>;
    function Render(const AVkn: string; AKind: TEBelgeKind; const AUuid: string;
      AFormat: TEBelgeFormat): TResult<TBytes>;
    /// <summary>Incoming e-Fatura; mark them with MarkRead only after the host has stored them.</summary>
    function Inbox(const AVkn: string; const AQuery: TEBelgeInboxQuery): TResult<TArray<TEBelgeIncoming>>;
    function MarkRead(const AVkn: string; const AUuids: TArray<string>; ARead: Boolean = True): TResult<Boolean>;
    /// <summary>Logs out of every cached session and empties the cache; safe to call twice.</summary>
    procedure CloseSessions;
    /// <summary>Transport for new providers; nil uses TEBelgeHttp. Tests put a fake here.</summary>
    property Http: IEBelgeHttp read FHttp write FHttp;
  end;

implementation

uses
  System.DateUtils, System.Diagnostics, System.StrUtils, System.Zip, Winapi.Windows,
  mormot.core.buffers,   // after System.SysUtils; mormot.core.base would hide SysUtils.Trim with its RawUtf8 one
  RESTRequest4D;

resourcestring
  SEBelgeTransport = 'Bağlantı hatası: %s';
  SEBelgeHttp = 'HTTP %d: %s';
  SEBelgeNoBody = 'SOAP yanıtında gövde yok';
  SEBelgeUnsupported = 'Bu entegratör %s için %s işlemini desteklemiyor';
  SEBelgeNoSession = 'Giriş yanıtında oturum kimliği yok';
  SEBelgeLogin = 'Giriş başarısız: %s';
  SEBelgeSeries = 'Seri öneki üç karakter olmalı, büyük harf ya da rakam: "%s"';
  SEBelgeNoSettings = '%s için e-Belge ayarı bulunamadı';
  SEBelgeNoHandler = 'OnGetSettings atanmamış';
  SEBelgeNoProvider = 'Kayıtlı olmayan e-Belge entegratörü: "%s"';
  SEBelgeNoUrl = 'Entegratör adresi ayarda yok';

const
  CKindNames: array[TEBelgeKind] of string = ('e-Fatura', 'e-Arşiv');
  COperationNames: array[TEBelgeOperation] of string = ('CheckUser', 'Send', 'Status', 'Cancel', 'Render', 'Inbox');
  CCloseTimeoutMs = 10000;
  CSnippetLength = 200;

function XmlEscape(const AValue: string): string;
begin
  Result := StringReplace(AValue, '&', '&amp;', [rfReplaceAll]);
  Result := StringReplace(Result, '<', '&lt;', [rfReplaceAll]);
  Result := StringReplace(Result, '>', '&gt;', [rfReplaceAll]);
  Result := StringReplace(Result, '"', '&quot;', [rfReplaceAll]);
end;

{ EEBelgeFault }

constructor EEBelgeFault.Create(const ACode, AMessage: string);
begin
  inherited Create(AMessage);
  FCode := ACode;
end;

{ TEBelgeHttp }

function TEBelgeHttp.Post(const ARequest: TEBelgeHttpRequest): TEBelgeHttpResponse;
var
  LWatch: TStopwatch;
  LBody: TBytesStream;
  LResponse: IResponse;
begin
  Result := Default(TEBelgeHttpResponse);
  LWatch := TStopwatch.StartNew;
  try
    LBody := TBytesStream.Create(ARequest.Body);
    try
      // AddHeader drops an empty value silently; SOAP 1.1 quotes the action, so "" is never empty.
      LResponse := TRequest.New.BaseURL(ARequest.Url)
        .ConnectTimeout(ARequest.ConnectTimeout).ReadTimeout(ARequest.ResponseTimeout)
        .Accept('text/xml').ContentType(ARequest.ContentType)
        .AddHeader('SOAPAction', '"' + ARequest.SoapAction + '"', [poDoNotEncode])
        .AddBody(LBody, False).Post;
    finally
      LBody.Free;
    end;
    Result.Status := LResponse.StatusCode;
    Result.ContentType := LResponse.ContentType;
    Result.Body := Copy(LResponse.RawBytes);
  except
    // Transport boundary (Section 9.1): network errors and timeouts become Status 0, never an exception.
    on E: Exception do
    begin
      Result.Status := 0;
      Result.Error := E.ClassName + ': ' + E.Message;
    end;
  end;
  Result.ElapsedMs := LWatch.ElapsedMilliseconds;
end;

{ TEBelgeProvider - registry }

class procedure TEBelgeProvider.RegisterProvider(const AId: string; AClass: TEBelgeProviderClass);
begin
  if FRegistry = nil then
    FRegistry := TDictionary<string, TEBelgeProviderClass>.Create;
  FRegistry.AddOrSetValue(LowerCase(AId), AClass);
end;

class function TEBelgeProvider.FindProvider(const AId: string): TEBelgeProviderClass;
begin
  if (FRegistry = nil) or not FRegistry.TryGetValue(LowerCase(AId), Result) then
    Result := nil;
end;

class destructor TEBelgeProvider.DestroyRegistry;
begin
  FreeAndNil(FRegistry);
end;

{ TEBelgeProvider - lifetime and flow }

constructor TEBelgeProvider.Create(const ASettings: TEBelgeSettings; const AContext: TEBelgeContext);
begin
  inherited Create;
  FSettings := ASettings;
  FContext := AContext;
  if FContext.Http = nil then
    FContext.Http := TEBelgeHttp.Create;
  FLock := TCriticalSection.Create;
end;

destructor TEBelgeProvider.Destroy;
begin
  FLock.Free;
  inherited;
end;

class function TEBelgeProvider.KindOf(ADoc: TUblInvoice): TEBelgeKind;
begin
  if SameText(ADoc.ProfileID, TUblProfile.EArsivFatura) then
    Result := ekEArsiv
  else
    Result := ekEFatura;
end;

function TEBelgeProvider.Operation: TEBelgeOperation;
begin
  Result := FOperation;
end;

function TEBelgeProvider.TransportCode: string;
begin
  // ADR-8.2: a failed state-changing call may have been applied; a read or a login never changes state.
  if not FInLogin and not FClosing and (FOperation in [eoSend, eoCancel]) then
    Result := TEBelgeErr.Uncertain
  else
    Result := TEBelgeErr.NotSent;
end;

function TEBelgeProvider.HttpCode(AStatus: Integer): string;
begin
  case AStatus of
    401, 403, 404: Result := TEBelgeErr.Settings;   // wrong address or credentials: nothing processed
  else
    Result := TransportCode;
  end;
end;

function TEBelgeProvider.Guard<T>(const AFunc: TFunc<T>): TResult<T>;
var
  LCode: string;
begin
  FLock.Enter;
  try
    try
      Result := TResult<T>.Success(AFunc());
    except
      on E: EEBelgeFault do
      begin
        LCode := E.Code;
        if LCode = SessionLost then
          LCode := TEBelgeErr.NotSent;   // second session loss: the request was refused, not applied
        Result := TResult<T>.Failure(E.Message, LCode);
      end;
      on E: EArgumentException do
        raise;   // programmer error: the only exception that leaves a provider (ADR-8.1)
      on E: Exception do   // API boundary: anything else becomes a result, never a crash in the host
        Result := TResult<T>.Failure(E.ClassName + ': ' + E.Message, TransportCode);
    end;
  finally
    FLock.Leave;
  end;
end;

function TEBelgeProvider.Run<T>(AOperation: TEBelgeOperation; const AFunc: TFunc<T>): TResult<T>;
begin
  Result := Guard<T>(
    function: T
    begin
      FOperation := AOperation;
      Result := Attempt<T>(AFunc);
    end);
end;

function TEBelgeProvider.Attempt<T>(const AFunc: TFunc<T>): T;
var
  LRetry: Boolean;
begin
  Result := Default(T);
  EnsureSession;
  LRetry := False;
  try
    Result := AFunc();
  except
    on E: EEBelgeFault do
      if E.Code = SessionLost then
        LRetry := True
      else
        raise;
  end;
  if LRetry then
  begin
    // ADR-8.2: a lost session means the request was refused, so one retry is safe even for Send.
    FSession := '';
    EnsureSession;
    Result := AFunc();
  end;
end;

procedure TEBelgeProvider.EnsureSession;
begin
  if FSession <> '' then
    Exit;
  FInLogin := True;
  try
    try
      DoLogin;
    except
      on E: EEBelgeFault do
        if E.Code = TEBelgeErr.NotSent then
          raise
        else
          raise EEBelgeFault.Create(TEBelgeErr.Settings, Format(SEBelgeLogin, [E.Message]));
    end;
  finally
    FInLogin := False;
    FlushTrace;
  end;
  if FSession = '' then
    Fail(TEBelgeErr.Settings, SEBelgeNoSession);
end;

function TEBelgeProvider.Close: TResult<Boolean>;
begin
  Result := Guard<Boolean>(
    function: Boolean
    begin
      Result := True;
      if FSession = '' then
        Exit;
      FClosing := True;
      try
        DoLogout;
      finally
        FSession := '';
        FClosing := False;
      end;
    end);
end;

{ TEBelgeProvider - public operations }

class function TEBelgeProvider.UnsupportedText(AKind: TEBelgeKind; AOperation: TEBelgeOperation): string;
begin
  Result := Format(SEBelgeUnsupported, [CKindNames[AKind], COperationNames[AOperation]]);
end;

function TEBelgeProvider.CheckUser(const AVkn, AIdentifier: string; AKind: TEBelgeKind): TResult<TEBelgeUser>;
begin
  if not Supports(AKind, eoCheckUser) then
    Exit(TResult<TEBelgeUser>.Failure(UnsupportedText(AKind, eoCheckUser), TEBelgeErr.Unsupported));
  Result := Run<TEBelgeUser>(eoCheckUser,
    function: TEBelgeUser
    begin
      Result := DoCheckUser(AVkn, AIdentifier, AKind);
    end);
end;

class function TEBelgeProvider.LocalCheck(ADoc: TUblInvoice; const AOptions: TEBelgeSendOptions): string;
var
  LIssue: TUblIssue;
  LChar: Char;
begin
  Result := '';
  for LIssue in ADoc.Validate do
    if LIssue.Severity = usError then
      Result := Result + LIssue.Path + ': ' + LIssue.Message + sLineBreak;
  if Result <> '' then
    Exit(Trim(Result));
  if AOptions.SeriesPrefix = '' then
    Exit;
  if Length(AOptions.SeriesPrefix) <> 3 then
    Exit(Format(SEBelgeSeries, [AOptions.SeriesPrefix]));
  for LChar in AOptions.SeriesPrefix do
    if not CharInSet(LChar, ['A'..'Z', '0'..'9']) then   // GIB: ^[A-Z0-9]{3}20[0-9]{2}[0-9]{9}$; AK2 is real
      Exit(Format(SEBelgeSeries, [AOptions.SeriesPrefix]));
end;

function TEBelgeProvider.Send(const AVkn: string; ADoc: TUblInvoice;
  const AOptions: TEBelgeSendOptions): TResult<TEBelgeSent>;
var
  LKind: TEBelgeKind;
  LReason, LCode: string;
begin
  if ADoc = nil then
    raise EArgumentNilException.Create('ADoc');
  LKind := KindOf(ADoc);
  if not Supports(LKind, eoSend) then
    Exit(TResult<TEBelgeSent>.Failure(UnsupportedText(LKind, eoSend), TEBelgeErr.Unsupported));
  LReason := LocalCheck(ADoc, AOptions);
  if LReason <> '' then
    Exit(TResult<TEBelgeSent>.Failure(LReason, TEBelgeErr.Rejected));
  LReason := SendProblem(ADoc, AOptions, LCode);
  if LReason <> '' then
    Exit(TResult<TEBelgeSent>.Failure(LReason, LCode));
  Result := Run<TEBelgeSent>(eoSend,
    function: TEBelgeSent
    begin
      Result := DoSend(AVkn, ADoc, AOptions);
    end);
end;

function TEBelgeProvider.Status(const AVkn: string; AKind: TEBelgeKind; const AUuid: string): TResult<TEBelgeStatus>;
begin
  if not Supports(AKind, eoStatus) then
    Exit(TResult<TEBelgeStatus>.Failure(UnsupportedText(AKind, eoStatus), TEBelgeErr.Unsupported));
  Result := Run<TEBelgeStatus>(eoStatus,
    function: TEBelgeStatus
    begin
      Result := DoStatus(AVkn, AKind, AUuid);
    end);
end;

function TEBelgeProvider.Cancel(const AVkn: string; AKind: TEBelgeKind; const AUuid: string;
  const AOptions: TEBelgeCancelOptions): TResult<TEBelgeStatus>;
begin
  if not Supports(AKind, eoCancel) then
    Exit(TResult<TEBelgeStatus>.Failure(UnsupportedText(AKind, eoCancel), TEBelgeErr.Unsupported));
  Result := Run<TEBelgeStatus>(eoCancel,
    function: TEBelgeStatus
    begin
      Result := DoCancel(AVkn, AKind, AUuid, AOptions);
    end);
end;

function TEBelgeProvider.Render(const AVkn: string; AKind: TEBelgeKind; const AUuid: string;
  AFormat: TEBelgeFormat): TResult<TBytes>;
begin
  if not Supports(AKind, eoRender) then
    Exit(TResult<TBytes>.Failure(UnsupportedText(AKind, eoRender), TEBelgeErr.Unsupported));
  Result := Run<TBytes>(eoRender,
    function: TBytes
    begin
      Result := DoRender(AVkn, AKind, AUuid, AFormat);
    end);
end;

function TEBelgeProvider.Inbox(const AVkn: string;
  const AQuery: TEBelgeInboxQuery): TResult<TArray<TEBelgeIncoming>>;
begin
  if not Supports(ekEFatura, eoInbox) then
    Exit(TResult<TArray<TEBelgeIncoming>>.Failure(UnsupportedText(ekEFatura, eoInbox), TEBelgeErr.Unsupported));
  Result := Run<TArray<TEBelgeIncoming>>(eoInbox,
    function: TArray<TEBelgeIncoming>
    begin
      Result := DoInbox(AVkn, AQuery);
    end);
end;

function TEBelgeProvider.MarkRead(const AVkn: string; const AUuids: TArray<string>; ARead: Boolean): TResult<Boolean>;
begin
  if not Supports(ekEFatura, eoInbox) then
    Exit(TResult<Boolean>.Failure(UnsupportedText(ekEFatura, eoInbox), TEBelgeErr.Unsupported));
  if Length(AUuids) = 0 then
    Exit(TResult<Boolean>.Success(True));
  // Marking is idempotent, so a lost reply is NotSent (eoInbox is a read for TransportCode): mark again.
  Result := Run<Boolean>(eoInbox,
    function: Boolean
    begin
      DoMarkRead(AVkn, AUuids, ARead);
      Result := True;
    end);
end;

function TEBelgeProvider.SendProblem(ADoc: TUblInvoice; const AOptions: TEBelgeSendOptions;
  out ACode: string): string;
begin
  ACode := '';
  Result := '';
end;

function TEBelgeProvider.DoCheckUser(const AVkn, AIdentifier: string; AKind: TEBelgeKind): TEBelgeUser;
begin
  raise EEBelgeFault.Create(TEBelgeErr.Unsupported, UnsupportedText(AKind, eoCheckUser));
end;

function TEBelgeProvider.DoSend(const AVkn: string; ADoc: TUblInvoice; const AOptions: TEBelgeSendOptions): TEBelgeSent;
begin
  raise EEBelgeFault.Create(TEBelgeErr.Unsupported, UnsupportedText(KindOf(ADoc), eoSend));
end;

function TEBelgeProvider.DoStatus(const AVkn: string; AKind: TEBelgeKind; const AUuid: string): TEBelgeStatus;
begin
  raise EEBelgeFault.Create(TEBelgeErr.Unsupported, UnsupportedText(AKind, eoStatus));
end;

function TEBelgeProvider.DoCancel(const AVkn: string; AKind: TEBelgeKind; const AUuid: string;
  const AOptions: TEBelgeCancelOptions): TEBelgeStatus;
begin
  raise EEBelgeFault.Create(TEBelgeErr.Unsupported, UnsupportedText(AKind, eoCancel));
end;

function TEBelgeProvider.DoRender(const AVkn: string; AKind: TEBelgeKind; const AUuid: string;
  AFormat: TEBelgeFormat): TBytes;
begin
  raise EEBelgeFault.Create(TEBelgeErr.Unsupported, UnsupportedText(AKind, eoRender));
end;

function TEBelgeProvider.DoInbox(const AVkn: string; const AQuery: TEBelgeInboxQuery): TArray<TEBelgeIncoming>;
begin
  raise EEBelgeFault.Create(TEBelgeErr.Unsupported, UnsupportedText(ekEFatura, eoInbox));
end;

procedure TEBelgeProvider.DoMarkRead(const AVkn: string; const AUuids: TArray<string>; ARead: Boolean);
begin
  raise EEBelgeFault.Create(TEBelgeErr.Unsupported, UnsupportedText(ekEFatura, eoInbox));
end;

class function TEBelgeProvider.ReadIncoming(const AInvoice: TUblReader): TEBelgeIncoming;
var
  LHeader: TUblReader;
begin
  Result := Default(TEBelgeIncoming);
  Result.Uuid := AInvoice.Attr('UUID');
  Result.No := AInvoice.Attr('ID');
  if FindChild(AInvoice, 'HEADER', LHeader) then
  begin
    Result.SenderVkn := ChildValue(LHeader, 'SENDER');
    Result.SenderTitle := ChildValue(LHeader, 'SUPPLIER');
    Result.ProfileID := ChildValue(LHeader, 'PROFILEID');
    Result.IssueDate := DateOf(ParseDateTime(Copy(ChildValue(LHeader, 'ISSUE_DATE'), 1, 10)));
  end;
  Result.Xml := Unzip(Base64Decode(ChildValue(AInvoice, 'CONTENT')));
end;

class function TEBelgeProvider.Zip(const AName: string; const AData: TBytes): TBytes;
var
  LStream: TBytesStream;
  LZip: TZipFile;
begin
  LStream := TBytesStream.Create;
  try
    LZip := TZipFile.Create;
    try
      LZip.Open(LStream, zmWrite);
      LZip.Add(AData, AName);
      LZip.Close;
    finally
      LZip.Free;
    end;
    Result := Copy(LStream.Bytes, 0, LStream.Size);
  finally
    LStream.Free;
  end;
end;

class function TEBelgeProvider.Unzip(const AData: TBytes): TBytes;
var
  LStream: TBytesStream;
  LZip: TZipFile;
begin
  // The services answer zipped or plain depending on the operation and COMPRESSED; the magic decides.
  if (Length(AData) < 4) or (AData[0] <> Ord('P')) or (AData[1] <> Ord('K')) or (AData[2] <> 3) or
    (AData[3] <> 4) then
    Exit(AData);
  LStream := TBytesStream.Create(AData);
  try
    LZip := TZipFile.Create;
    try
      LZip.Open(LStream, zmRead);
      if LZip.FileCount = 0 then
        Exit(nil);
      LZip.Read(0, Result);
    finally
      LZip.Free;
    end;
  finally
    LStream.Free;
  end;
end;

{ TEBelgeProvider - SOAP }

function TEBelgeProvider.Url: string;
begin
  Result := FSettings.Url;
  if Result = '' then
    Fail(TEBelgeErr.Settings, SEBelgeNoUrl);
end;

procedure TEBelgeProvider.Fail(const ACode, AMessage: string);
begin
  raise EEBelgeFault.Create(ACode, AMessage);
end;

function TEBelgeProvider.SoapCall(const AOperation, ASoapAction: string; const AEnvelope: UTF8String): TUblReader;
begin
  Result := SoapCall(Url, AOperation, ASoapAction, AEnvelope);
end;

function TEBelgeProvider.SoapCall(const AUrl, AOperation, ASoapAction: string;
  const AEnvelope: UTF8String): TUblReader;
var
  LRequest: TEBelgeHttpRequest;
  LResponse: TEBelgeHttpResponse;
begin
  LRequest.Url := AUrl;
  LRequest.SoapAction := ASoapAction;
  LRequest.ContentType := SoapContentType;
  LRequest.Body := BytesOf(RawByteString(AEnvelope));   // copy: a hard cast reads the wrong length on Win64
  LRequest.ConnectTimeout := FContext.ConnectTimeout;
  LRequest.ResponseTimeout := FContext.ResponseTimeout;
  if FClosing and ((LRequest.ResponseTimeout <= 0) or (LRequest.ResponseTimeout > CCloseTimeoutMs)) then
    LRequest.ResponseTimeout := CCloseTimeoutMs;   // closing must not hold up the host's shutdown
  LResponse := FContext.Http.Post(LRequest);
  Trace(AOperation, LRequest, LResponse);
  if LResponse.Status = 0 then
    Fail(TransportCode, Format(SEBelgeTransport, [LResponse.Error]));
  Result := ParseEnvelope(LResponse);
end;

function TEBelgeProvider.ParseEnvelope(const AResponse: TEBelgeHttpResponse): TUblReader;
var
  LRoot: TUblReader;
begin
  try
    LRoot := TUblReader.Open(AResponse.Body, 'Envelope', SoapNs, nil);
  except
    on E: EUblError do
      raise EEBelgeFault.Create(HttpCode(AResponse.Status), Format(SEBelgeHttp, [AResponse.Status,
        Copy(BodyText(AResponse.Body), 1, CSnippetLength)]));
  end;
  while LRoot.Next and (LocalName(LRoot.Name) <> 'Body') do
    ;
  if LocalName(LRoot.Name) <> 'Body' then
    Fail(TransportCode, SEBelgeNoBody);
  Result := LRoot.Children;
  if not Result.Next then
    Fail(TransportCode, SEBelgeNoBody);
  if LocalName(Result.Name) = 'Fault' then
    RaiseFault(Result, AResponse.Status);
end;

procedure TEBelgeProvider.RaiseFault(const AFault: TUblReader; AHttpStatus: Integer);
var
  LFault: TEBelgeFault;
  LCode: string;
begin
  LFault.ErrorCode := FindDeep(AFault, 'ERROR_CODE');
  LFault.ShortText := FindDeep(AFault, 'ERROR_SHORT_DES');
  LFault.LongText := FindDeep(AFault, 'ERROR_LONG_DES');
  LFault.FaultString := ChildValue(AFault, 'faultstring');
  LFault.TxnId := FindDeep(AFault, 'INTL_TXN_ID');
  if LFault.TxnId = '' then
    LFault.TxnId := FindDeep(AFault, 'TXN_ID');
  LFault.HttpStatus := AHttpStatus;
  LCode := Classify(LFault);
  if LCode = '' then
    LCode := TransportCode;
  Fail(LCode, FaultMessage(LFault));
end;

function TEBelgeProvider.FaultMessage(const AFault: TEBelgeFault): string;
begin
  Result := AFault.ShortText;
  if (AFault.LongText <> '') and (AFault.LongText <> AFault.ShortText) then
    Result := Trim(Result + ' ' + AFault.LongText);
  if Result = '' then
    Result := AFault.FaultString;
  if AFault.ErrorCode <> '' then
    Result := AFault.ErrorCode + ': ' + Result;   // ADR-8.1: the raw code leads the message
end;

{ TEBelgeProvider - trace }

function TEBelgeProvider.Mask(const ABytes: TBytes): TBytes;
var
  LText, LValue: string;
begin
  // ADR-5.4: secrets are replaced by value, whatever element carries them. The match runs on the bytes:
  // a strict UTF-8 decode raised EEncodingError on a Windows-1254 error page and lost the HTTP status.
  LText := ByteText(ABytes);
  for LValue in [FSettings.Password, FSettings.ApiKey, FSession] do
    if LValue <> '' then
    begin
      LText := StringReplace(LText, ByteText(TEncoding.UTF8.GetBytes(XmlEscape(LValue))), '***', [rfReplaceAll]);
      LText := StringReplace(LText, ByteText(TEncoding.UTF8.GetBytes(LValue)), '***', [rfReplaceAll]);
    end;
  Result := TextBytes(LText);
end;

class function TEBelgeProvider.ByteText(const ABytes: TBytes): string;
var
  LIndex: Integer;
begin
  SetLength(Result, Length(ABytes));
  for LIndex := 0 to High(ABytes) do
    Result[LIndex + 1] := Char(ABytes[LIndex]);
end;

class function TEBelgeProvider.TextBytes(const AText: string): TBytes;
var
  LIndex: Integer;
begin
  SetLength(Result, Length(AText));
  for LIndex := 1 to Length(AText) do
    Result[LIndex - 1] := Byte(Ord(AText[LIndex]));
end;

class function TEBelgeProvider.BodyText(const ABytes: TBytes): string;
const
  CTurkishAnsi = 1254;   // the code page a Turkish IIS error page arrives in
var
  LAnsi: TEncoding;
begin
  Result := '';
  if Length(ABytes) = 0 then
    Exit;
  if TEncoding.UTF8.GetCharCount(ABytes) > 0 then   // 0: not valid UTF-8 (GetString would raise)
    Exit(TEncoding.UTF8.GetString(ABytes));
  LAnsi := TEncoding.GetEncoding(CTurkishAnsi);
  try
    Result := LAnsi.GetString(ABytes);
  finally
    LAnsi.Free;
  end;
end;

procedure TEBelgeProvider.Trace(const AOperation: string; const ARequest: TEBelgeHttpRequest;
  const AResponse: TEBelgeHttpResponse);
begin
  if not Assigned(FContext.Trace) then
    Exit;
  FPending.Provider := Id;
  FPending.Operation := AOperation;
  FPending.Url := ARequest.Url;
  FPending.Request := ARequest.Body;
  FPending.Response := AResponse.Body;
  FPending.HttpStatus := AResponse.Status;
  FPending.ElapsedMs := AResponse.ElapsedMs;
  FPending.Error := AResponse.Error;
  FHasPending := True;
  if not FInLogin then   // the login response carries the session id, known only after DoLogin
    FlushTrace;
end;

procedure TEBelgeProvider.FlushTrace;
var
  LTrace: TEBelgeTrace;
begin
  if not FHasPending then
    Exit;
  FHasPending := False;
  LTrace := FPending;
  LTrace.Request := Mask(LTrace.Request);
  LTrace.Response := Mask(LTrace.Response);
  FPending := Default(TEBelgeTrace);
  FContext.Trace(LTrace);
end;

{ TEBelgeProvider - helpers }

class function TEBelgeProvider.LocalName(const AName: string): string;
var
  LPos: Integer;
begin
  LPos := LastDelimiter('}:', AName);
  Result := Copy(AName, LPos + 1, MaxInt);
end;

class function TEBelgeProvider.FindChild(const AParent: TUblReader; const AName: string;
  out AChild: TUblReader): Boolean;
var
  LChildren: TUblReader;
begin
  LChildren := AParent.Children;
  while LChildren.Next do
    if LocalName(LChildren.Name) = AName then
    begin
      AChild := LChildren;
      Exit(True);
    end;
  Result := False;
end;

class function TEBelgeProvider.ChildValue(const AParent: TUblReader; const AName: string): string;
var
  LChild: TUblReader;
begin
  if FindChild(AParent, AName, LChild) then
    Result := Trim(LChild.Text)
  else
    Result := '';
end;

class function TEBelgeProvider.FindDeep(const AParent: TUblReader; const AName: string): string;
var
  LChildren: TUblReader;
begin
  Result := '';
  LChildren := AParent.Children;
  while LChildren.Next do
  begin
    if LocalName(LChildren.Name) = AName then
      Exit(Trim(LChildren.Text));
    Result := FindDeep(LChildren, AName);
    if Result <> '' then
      Exit;
  end;
end;

class function TEBelgeProvider.Base64Encode(const ABytes: TBytes): string;
begin
  // mORMot: one line. TNetEncoding.Base64 inserts a line break every 76 characters (Section 9.2).
  if Length(ABytes) = 0 then
    Exit('');
  Result := string(BinToBase64(PAnsiChar(@ABytes[0]), Length(ABytes)));
end;

class function TEBelgeProvider.Base64Decode(const AText: string): TBytes;
var
  LClean: RawByteString;
begin
  LClean := RawByteString(StringReplace(StringReplace(StringReplace(AText, #13, '', [rfReplaceAll]),
    #10, '', [rfReplaceAll]), ' ', '', [rfReplaceAll]));
  if (LClean = '') or not Base64ToBinSafe(PAnsiChar(LClean), Length(LClean), Result) then
    Result := nil;
end;

class function TEBelgeProvider.ParseDateTime(const AText: string): TDateTime;
var
  LText: string;
begin
  LText := StringReplace(Trim(AText), ' ', 'T', []);
  if (LText = '') or not TryISO8601ToDate(LText, Result, False) then
    Result := 0;
end;

class function TEBelgeProvider.IsFinal(AState: TEBelgeState): Boolean;
begin
  Result := AState in [esDelivered, esAccepted, esRefused, esFailed, esCancelled];
end;

class function TEBelgeProvider.PartyTaxId(AParty: TUblParty): string;
var
  LId: TUblId;
begin
  for LId in AParty.PartyIdentification do
    if SameText(LId.SchemeID, TUblScheme.Vkn) or SameText(LId.SchemeID, TUblScheme.Tckn) then
      Exit(LId.Value);
  Result := '';
end;

class function TEBelgeProvider.NewTxnId: string;
begin
  Result := Copy(TGUID.NewGuid.ToString, 2, 36);
end;

class function TEBelgeProvider.HostName: string;
begin
  Result := GetEnvironmentVariable('COMPUTERNAME');
end;

{ TCustomRadEBelge }

constructor TCustomRadEBelge.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FConnectTimeout := 15000;
  FResponseTimeout := 120000;
  FApplicationName := DefaultApplicationName;
  FLock := TCriticalSection.Create;
  FCache := TDictionary<string, TEntry>.Create;
end;

destructor TCustomRadEBelge.Destroy;
begin
  if FCache <> nil then
    CloseSessions;
  FCache.Free;
  FLock.Free;
  inherited;
end;

function TCustomRadEBelge.IsApplicationNameStored: Boolean;
begin
  Result := FApplicationName <> DefaultApplicationName;
end;

class function TCustomRadEBelge.NewUuid: string;
begin
  Result := Copy(TGUID.NewGuid.ToString, 2, 36);
end;

procedure TCustomRadEBelge.DoTrace(ATrace: TEBelgeTrace);
begin
  if Assigned(FOnTrace) then
    FOnTrace(Self, ATrace);
end;

function TCustomRadEBelge.Context: TEBelgeContext;
begin
  Result.Http := FHttp;   // nil: the provider creates TEBelgeHttp
  Result.ConnectTimeout := FConnectTimeout;
  Result.ResponseTimeout := FResponseTimeout;
  Result.ApplicationName := FApplicationName;
  Result.Trace := DoTrace;
end;

function TCustomRadEBelge.GetSettings(const AVkn: string; out ASettings: TEBelgeSettings): string;
var
  LFound: Boolean;
begin
  ASettings := Default(TEBelgeSettings);
  if not Assigned(FOnGetSettings) then
    Exit(SEBelgeNoHandler);
  LFound := False;
  FOnGetSettings(Self, AVkn, ASettings, LFound);   // outside the lock: host code may be slow
  if LFound then
    Result := ''
  else
    Result := Format(SEBelgeNoSettings, [AVkn]);
end;

class function TCustomRadEBelge.CacheKey(const ASettings: TEBelgeSettings): string;
begin
  Result := LowerCase(ASettings.Provider) + #1 + ASettings.UserName + #1 + BoolToStr(ASettings.Test, True) +
    #1 + ASettings.Url;
end;

class function TCustomRadEBelge.SameSettings(const A, B: TEBelgeSettings): Boolean;
begin
  Result := (A.Password = B.Password) and (A.ChannelName = B.ChannelName) and (A.ApiKey = B.ApiKey) and
    (CacheKey(A) = CacheKey(B));
end;

function TCustomRadEBelge.CachedProvider(const ASettings: TEBelgeSettings; AClass: TEBelgeProviderClass;
  out AOld: IEBelgeProvider): IEBelgeProvider;
var
  LKey: string;
  LEntry: TEntry;
begin
  AOld := nil;
  LKey := CacheKey(ASettings);
  FLock.Enter;
  try
    if FCache.TryGetValue(LKey, LEntry) then
    begin
      if SameSettings(LEntry.Settings, ASettings) then
        Exit(LEntry.Provider);
      AOld := LEntry.Provider;   // settings changed: a new provider logs in with the new ones
    end;
    LEntry.Settings := ASettings;
    LEntry.Provider := AClass.Create(ASettings, Context);
    FCache.AddOrSetValue(LKey, LEntry);
    Result := LEntry.Provider;
  finally
    FLock.Leave;
  end;
end;

function TCustomRadEBelge.Provider(const AVkn: string): TResult<IEBelgeProvider>;
var
  LSettings: TEBelgeSettings;
  LError: string;
  LClass: TEBelgeProviderClass;
  LOld: IEBelgeProvider;
begin
  LError := GetSettings(AVkn, LSettings);
  if LError <> '' then
    Exit(TResult<IEBelgeProvider>.Failure(LError, TEBelgeErr.Settings));
  LClass := TEBelgeProvider.FindProvider(LSettings.Provider);
  if LClass = nil then
    Exit(TResult<IEBelgeProvider>.Failure(Format(SEBelgeNoProvider, [LSettings.Provider]), TEBelgeErr.Settings));
  Result := TResult<IEBelgeProvider>.Success(CachedProvider(LSettings, LClass, LOld));
  if LOld <> nil then
    LOld.Close;   // outside the lock: a logout is a network call
end;

function TCustomRadEBelge.Supports(const AVkn: string; AKind: TEBelgeKind; AOperation: TEBelgeOperation): Boolean;
var
  LProvider: TResult<IEBelgeProvider>;
begin
  LProvider := Provider(AVkn);
  Result := LProvider.IsSuccess and LProvider.Value.Supports(AKind, AOperation);
end;

function TCustomRadEBelge.CheckUser(const AVkn, AIdentifier: string; AKind: TEBelgeKind): TResult<TEBelgeUser>;
var
  LProvider: TResult<IEBelgeProvider>;
begin
  LProvider := Provider(AVkn);
  if LProvider.IsSuccess then
    Result := LProvider.Value.CheckUser(AVkn, AIdentifier, AKind)
  else
    Result := TResult<TEBelgeUser>.Failure(LProvider.ErrorMsg, LProvider.ErrorCode);
end;

function TCustomRadEBelge.Send(const AVkn: string; ADoc: TUblInvoice;
  const AOptions: TEBelgeSendOptions): TResult<TEBelgeSent>;
var
  LProvider: TResult<IEBelgeProvider>;
begin
  if ADoc = nil then
    raise EArgumentNilException.Create('ADoc');
  LProvider := Provider(AVkn);
  if LProvider.IsSuccess then
    Result := LProvider.Value.Send(AVkn, ADoc, AOptions)
  else
    Result := TResult<TEBelgeSent>.Failure(LProvider.ErrorMsg, LProvider.ErrorCode);
end;

function TCustomRadEBelge.Status(const AVkn: string; AKind: TEBelgeKind; const AUuid: string): TResult<TEBelgeStatus>;
var
  LProvider: TResult<IEBelgeProvider>;
begin
  LProvider := Provider(AVkn);
  if LProvider.IsSuccess then
    Result := LProvider.Value.Status(AVkn, AKind, AUuid)
  else
    Result := TResult<TEBelgeStatus>.Failure(LProvider.ErrorMsg, LProvider.ErrorCode);
end;

function TCustomRadEBelge.Cancel(const AVkn: string; AKind: TEBelgeKind; const AUuid: string;
  const AOptions: TEBelgeCancelOptions): TResult<TEBelgeStatus>;
var
  LProvider: TResult<IEBelgeProvider>;
begin
  LProvider := Provider(AVkn);
  if LProvider.IsSuccess then
    Result := LProvider.Value.Cancel(AVkn, AKind, AUuid, AOptions)
  else
    Result := TResult<TEBelgeStatus>.Failure(LProvider.ErrorMsg, LProvider.ErrorCode);
end;

function TCustomRadEBelge.Render(const AVkn: string; AKind: TEBelgeKind; const AUuid: string;
  AFormat: TEBelgeFormat): TResult<TBytes>;
var
  LProvider: TResult<IEBelgeProvider>;
begin
  LProvider := Provider(AVkn);
  if LProvider.IsSuccess then
    Result := LProvider.Value.Render(AVkn, AKind, AUuid, AFormat)
  else
    Result := TResult<TBytes>.Failure(LProvider.ErrorMsg, LProvider.ErrorCode);
end;

function TCustomRadEBelge.Inbox(const AVkn: string;
  const AQuery: TEBelgeInboxQuery): TResult<TArray<TEBelgeIncoming>>;
var
  LProvider: TResult<IEBelgeProvider>;
begin
  LProvider := Provider(AVkn);
  if LProvider.IsSuccess then
    Result := LProvider.Value.Inbox(AVkn, AQuery)
  else
    Result := TResult<TArray<TEBelgeIncoming>>.Failure(LProvider.ErrorMsg, LProvider.ErrorCode);
end;

function TCustomRadEBelge.MarkRead(const AVkn: string; const AUuids: TArray<string>;
  ARead: Boolean): TResult<Boolean>;
var
  LProvider: TResult<IEBelgeProvider>;
begin
  LProvider := Provider(AVkn);
  if LProvider.IsSuccess then
    Result := LProvider.Value.MarkRead(AVkn, AUuids, ARead)
  else
    Result := TResult<Boolean>.Failure(LProvider.ErrorMsg, LProvider.ErrorCode);
end;

procedure TCustomRadEBelge.CloseSessions;
var
  LEntries: TArray<TEntry>;
  LEntry: TEntry;
begin
  FLock.Enter;
  try
    LEntries := FCache.Values.ToArray;
    FCache.Clear;
  finally
    FLock.Leave;
  end;
  for LEntry in LEntries do
    LEntry.Provider.Close;   // never raises; a failed logout reaches OnTrace
end;

end.
