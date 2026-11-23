unit rad.ebelge;

{ Entry unit of the e-Belge system: a host adds only this unit (single-entry-facade).
  No setup call. Phase 1 exports the UBL model; TRadEBelge joins in phase 4.
  Spec: docs/specs/e-belge/faz1-ubl-model.md. }

interface

uses
  rad.ebelge.ubl, rad.ebelge.invoice;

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

implementation

end.
