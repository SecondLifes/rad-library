unit rad.ebelge;

{ Entry unit of the e-Belge system: a host adds only this unit (single-entry-facade).
  No setup call: drop a TRadEBelge on a data module and answer OnGetSettings. Linking this unit
  registers the providers. Specs: docs/specs/e-belge/faz1-ubl-model.md, faz4-provider.md. }

interface

uses
  System.SysUtils, rad.core, rad.ebelge.ubl, rad.ebelge.invoice, rad.ebelge.core,
  rad.ebelge.edm,      // registers 'edm'
  rad.ebelge.izibiz;   // registers 'izibiz'

type
  /// <summary>e-Belge component: the operations over the integrator chosen per company in OnGetSettings.</summary>
  TRadEBelge = class(rad.ebelge.core.TCustomRadEBelge)
  published
    property ConnectTimeout;
    property ResponseTimeout;
    property ApplicationName;
    property OnGetSettings;
    property OnTrace;
  end;

  TEBelgeKind = rad.ebelge.core.TEBelgeKind;
  TEBelgeOperation = rad.ebelge.core.TEBelgeOperation;
  TEBelgeFormat = rad.ebelge.core.TEBelgeFormat;
  TEBelgeState = rad.ebelge.core.TEBelgeState;
  TEBelgeSettings = rad.ebelge.core.TEBelgeSettings;
  TEBelgeAlias = rad.ebelge.core.TEBelgeAlias;
  TEBelgeUser = rad.ebelge.core.TEBelgeUser;
  TEBelgeSendOptions = rad.ebelge.core.TEBelgeSendOptions;
  TEBelgeCancelOptions = rad.ebelge.core.TEBelgeCancelOptions;
  TEBelgeStatus = rad.ebelge.core.TEBelgeStatus;
  TEBelgeSent = rad.ebelge.core.TEBelgeSent;
  TEBelgeInboxQuery = rad.ebelge.core.TEBelgeInboxQuery;
  TEBelgeIncoming = rad.ebelge.core.TEBelgeIncoming;
  TEBelgeTrace = rad.ebelge.core.TEBelgeTrace;
  TEBelgeErr = rad.ebelge.core.TEBelgeErr;
  TEBelgeGetSettingsEvent = rad.ebelge.core.TEBelgeGetSettingsEvent;
  TEBelgeTraceEvent = rad.ebelge.core.TEBelgeTraceEvent;
  IEBelgeProvider = rad.ebelge.core.IEBelgeProvider;
  IEBelgeHttp = rad.ebelge.core.IEBelgeHttp;
  TEBelgeHttpRequest = rad.ebelge.core.TEBelgeHttpRequest;
  TEBelgeHttpResponse = rad.ebelge.core.TEBelgeHttpResponse;
  TUblWriteOptions = rad.ebelge.invoice.TUblWriteOptions;
  // Closed result types: the host stores a result without adding rad.core.
  TEBelgeUserResult = TResult<TEBelgeUser>;
  TEBelgeSentResult = TResult<TEBelgeSent>;
  TEBelgeStatusResult = TResult<TEBelgeStatus>;
  TEBelgeBytesResult = TResult<TBytes>;
  TEBelgeInboxResult = TResult<TArray<TEBelgeIncoming>>;
  TEBelgeBoolResult = TResult<Boolean>;
  TEBelgeProviderResult = TResult<IEBelgeProvider>;

type
  EUblError = rad.ebelge.ubl.EUblError;
  TUblSeverity = rad.ebelge.ubl.TUblSeverity;
  TUblIssue = rad.ebelge.ubl.TUblIssue;
  TUblOptAmount = rad.ebelge.ubl.TUblOptAmount;
  TUblOptNumber = rad.ebelge.ubl.TUblOptNumber;
  TUblId = rad.ebelge.ubl.TUblId;
  TUblMath = rad.ebelge.ubl.TUblMath;
  TUblCodes = rad.ebelge.ubl.TUblCodes;
  TUblProfile = rad.ebelge.ubl.TUblProfile;
  TUblInvoiceType = rad.ebelge.ubl.TUblInvoiceType;
  TUblTaxType = rad.ebelge.ubl.TUblTaxType;
  TUblScheme = rad.ebelge.ubl.TUblScheme;
  TUblWriter = rad.ebelge.ubl.TUblWriter;
  TUblReader = rad.ebelge.ubl.TUblReader;
  TUblPart = rad.ebelge.ubl.TUblPart;
  TUblAddress = rad.ebelge.ubl.TUblAddress;
  TUblContact = rad.ebelge.ubl.TUblContact;
  TUblFinancialAccount = rad.ebelge.ubl.TUblFinancialAccount;
  TUblAttachment = rad.ebelge.ubl.TUblAttachment;
  TUblDocumentReference = rad.ebelge.ubl.TUblDocumentReference;
  TUblBillingReference = rad.ebelge.ubl.TUblBillingReference;
  TUblPeriod = rad.ebelge.ubl.TUblPeriod;
  TUblExchangeRate = rad.ebelge.ubl.TUblExchangeRate;
  TUblAllowanceCharge = rad.ebelge.ubl.TUblAllowanceCharge;
  TUblTaxSubtotal = rad.ebelge.ubl.TUblTaxSubtotal;
  TUblTaxTotal = rad.ebelge.ubl.TUblTaxTotal;
  TUblMonetaryTotal = rad.ebelge.ubl.TUblMonetaryTotal;
  TUblPaymentMeans = rad.ebelge.ubl.TUblPaymentMeans;
  TUblPaymentTerms = rad.ebelge.ubl.TUblPaymentTerms;
  TUblSignature = rad.ebelge.ubl.TUblSignature;
  TUblPerson = rad.ebelge.ubl.TUblPerson;
  TUblCorporateRegistrationScheme = rad.ebelge.ubl.TUblCorporateRegistrationScheme;
  TUblPartyLegalEntity = rad.ebelge.ubl.TUblPartyLegalEntity;
  TUblParty = rad.ebelge.ubl.TUblParty;
  TUblPackage = rad.ebelge.ubl.TUblPackage;
  TUblTransportHandlingUnit = rad.ebelge.ubl.TUblTransportHandlingUnit;
  TUblShipment = rad.ebelge.ubl.TUblShipment;
  TUblDelivery = rad.ebelge.ubl.TUblDelivery;
  TUblItemInstance = rad.ebelge.ubl.TUblItemInstance;
  TUblItem = rad.ebelge.ubl.TUblItem;
  TUblOrderReference = rad.ebelge.ubl.TUblOrderReference;
  TUblInvoiceLine = rad.ebelge.invoice.TUblInvoiceLine;
  TUblTotals = rad.ebelge.invoice.TUblTotals;
  TUblInvoice = rad.ebelge.invoice.TUblInvoice;

const
  // Enum values do not travel with a type alias.
  usError = rad.ebelge.ubl.TUblSeverity.usError;
  usWarning = rad.ebelge.ubl.TUblSeverity.usWarning;
  ekEFatura = rad.ebelge.core.ekEFatura;
  ekEArsiv = rad.ebelge.core.ekEArsiv;
  eoCheckUser = rad.ebelge.core.eoCheckUser;
  eoSend = rad.ebelge.core.eoSend;
  eoStatus = rad.ebelge.core.eoStatus;
  eoCancel = rad.ebelge.core.eoCancel;
  eoRender = rad.ebelge.core.eoRender;
  eoInbox = rad.ebelge.core.eoInbox;
  efPdf = rad.ebelge.core.efPdf;
  efHtml = rad.ebelge.core.efHtml;
  efXml = rad.ebelge.core.efXml;
  esUnknown = rad.ebelge.core.esUnknown;
  esProcessing = rad.ebelge.core.esProcessing;
  esDelivered = rad.ebelge.core.esDelivered;
  esWaitingAnswer = rad.ebelge.core.esWaitingAnswer;
  esAccepted = rad.ebelge.core.esAccepted;
  esRefused = rad.ebelge.core.esRefused;
  esFailed = rad.ebelge.core.esFailed;
  esCancelled = rad.ebelge.core.esCancelled;

implementation

end.
