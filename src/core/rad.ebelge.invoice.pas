unit rad.ebelge.invoice;

{ UBL-TR Invoice root: e-Fatura and e-Arşiv share it (ADR-2). Totals and local validation live
  here because their rules are Invoice rules. Spec: docs/specs/e-belge/faz1-ubl-model.md. }

interface

uses
  System.SysUtils, System.Classes, System.Generics.Collections,
  rad.ebelge.ubl;

type
  TUblInvoiceLine = class(TUblPart)
  private
    FID, FInvoicedQuantityUnitCode: string;
    FNote, FOrderLineReference: TList<string>;
    FInvoicedQuantity, FPrice: Double;
    FLineExtensionAmount: Currency;
    FDelivery: TObjectList<TUblDelivery>;
    FAllowanceCharge: TObjectList<TUblAllowanceCharge>;
    FTaxTotal: TUblTaxTotal;
    FWithholdingTaxTotal: TObjectList<TUblTaxTotal>;
    FItem: TUblItem;
    function GetTaxTotal: TUblTaxTotal;
    function GetItem: TUblItem;
    function ReadGroup(AReader: TUblReader): Boolean;
    procedure ReadPrice(AReader: TUblReader);
    procedure ReadOrderLine(AReader: TUblReader);
    function AllowanceSum(AChargeIndicator: Boolean): Currency;
  public
    constructor Create; override;
    destructor Destroy; override;
    procedure ToUbl(AWriter: TUblWriter; const AName: string); override;
    procedure FromUbl(AReader: TUblReader); override;
    procedure CheckRequired(AIssues: TList<TUblIssue>; const APath: string); override;
    /// <summary>Adds a line allowance and lowers the line amount; call it before AddTax.</summary>
    function AddAllowance(AAmount: Currency; const AReason: string = ''): TUblInvoiceLine;
    /// <summary>Adds a tax on the current line amount, rounded with TUblMath.Round2.</summary>
    function AddTax(const ATaxTypeCode: string; APercent: Double; const ATaxName: string = ''): TUblInvoiceLine;
    property ID: string read FID write FID;
    property Note: TList<string> read FNote;
    property InvoicedQuantity: Double read FInvoicedQuantity write FInvoicedQuantity;
    property InvoicedQuantityUnitCode: string read FInvoicedQuantityUnitCode write FInvoicedQuantityUnitCode;
    property LineExtensionAmount: Currency read FLineExtensionAmount write FLineExtensionAmount;
    /// <summary>cac:OrderLineReference/cbc:LineID, one per referenced order line.</summary>
    property OrderLineReference: TList<string> read FOrderLineReference;
    property Delivery: TObjectList<TUblDelivery> read FDelivery;
    property AllowanceCharge: TObjectList<TUblAllowanceCharge> read FAllowanceCharge;
    property TaxTotal: TUblTaxTotal read GetTaxTotal;
    property WithholdingTaxTotal: TObjectList<TUblTaxTotal> read FWithholdingTaxTotal;
    property Item: TUblItem read GetItem;
    /// <summary>cac:Price/cbc:PriceAmount</summary>
    property Price: Double read FPrice write FPrice;
  end;

  /// <summary>Header totals as CalculateTotals would set them.</summary>
  TUblTotals = record
    LineExtension, AllowanceTotal, ChargeTotal, TaxExclusive, TaxInclusive, Payable: Currency;
    TaxAmount, Withholding: Currency;
  end;

  /// <summary>What a provider changes in the written XML without touching the model.</summary>
  TUblWriteOptions = record
    /// <summary>Written instead of the model's ID when not empty (a number placeholder).</summary>
    ID: string;
    /// <summary>When not empty and the model has no cac:Signature, the signer's placeholder block is written.</summary>
    SignatureVkn: string;
  end;

  TUblInvoice = class(TUblPart)
  public const
    XmlNamespace = 'urn:oasis:names:specification:ubl:schema:xsd:Invoice-2';
    DefaultUBLVersionID = '2.1';
    DefaultCustomizationID = 'TR1.2';
    DefaultCurrency = 'TRY';
  private
    FUBLVersionID, FCustomizationID, FProfileID, FID, FUUID, FIssueTime: string;
    FInvoiceTypeCode, FDocumentCurrencyCode: string;
    FTaxCurrencyCode, FPricingCurrencyCode, FPaymentCurrencyCode, FPaymentAlternativeCurrencyCode: string;
    FCopyIndicator: Boolean;
    FIssueDate: TDate;
    FLineCountNumeric: Integer;
    FNote: TList<string>;
    FInvoicePeriod: TUblPeriod;
    FOrderReference: TUblOrderReference;
    FBillingReference: TObjectList<TUblBillingReference>;
    FDespatchDocumentReference, FOriginatorDocumentReference: TObjectList<TUblDocumentReference>;
    FContractDocumentReference, FAdditionalDocumentReference: TObjectList<TUblDocumentReference>;
    FSignature: TObjectList<TUblSignature>;
    FAccountingSupplierParty, FAccountingCustomerParty, FBuyerCustomerParty, FTaxRepresentativeParty: TUblParty;
    FDelivery: TObjectList<TUblDelivery>;
    FPaymentMeans: TObjectList<TUblPaymentMeans>;
    FPaymentTerms: TUblPaymentTerms;
    FAllowanceCharge: TObjectList<TUblAllowanceCharge>;
    FTaxExchangeRate, FPricingExchangeRate, FPaymentAlternativeExchangeRate: TUblExchangeRate;
    FTaxTotal, FWithholdingTaxTotal: TObjectList<TUblTaxTotal>;
    FLegalMonetaryTotal: TUblMonetaryTotal;
    FInvoiceLine: TObjectList<TUblInvoiceLine>;
    FWriteOptions: TUblWriteOptions;   // set only while ToXml(AOptions) runs
    procedure CreateParts;
    procedure FreeParts;
    function GetInvoicePeriod: TUblPeriod;
    function GetOrderReference: TUblOrderReference;
    function GetAccountingSupplierParty: TUblParty;
    function GetAccountingCustomerParty: TUblParty;
    function GetBuyerCustomerParty: TUblParty;
    function GetTaxRepresentativeParty: TUblParty;
    function GetPaymentTerms: TUblPaymentTerms;
    function GetTaxExchangeRate: TUblExchangeRate;
    function GetPricingExchangeRate: TUblExchangeRate;
    function GetPaymentAlternativeExchangeRate: TUblExchangeRate;
    function GetLegalMonetaryTotal: TUblMonetaryTotal;
    procedure WriteHeader(AWriter: TUblWriter);
    procedure WriteReferences(AWriter: TUblWriter);
    class procedure WriteSignaturePlaceholder(AWriter: TUblWriter; const AVkn: string); static;
    procedure WriteParties(AWriter: TUblWriter);
    procedure WriteTotals(AWriter: TUblWriter);
    class procedure WriteWrappedParty(AWriter: TUblWriter; const AName: string; AParty: TUblParty); static;
    function ReadHeader(AReader: TUblReader): Boolean;
    function ReadReferences(AReader: TUblReader): Boolean;
    function ReadParties(AReader: TUblReader): Boolean;
    function ReadTotals(AReader: TUblReader): Boolean;
    class procedure ReadWrappedParty(AReader: TUblReader; AParty: TUblParty); static;
    function HasLineTaxes: Boolean;
    function HasLineWithholding: Boolean;
    function UnsupportedTotalsReason: string;
    procedure SumLines(var ATotals: TUblTotals);
    procedure SumTaxes(out ATaxSum, AKdvTaxable: Currency; out AHasKdv: Boolean);
    function SumWithholding: Currency;
    procedure RebuildTaxTotal(ATarget: TObjectList<TUblTaxTotal>; AWithholding: Boolean);
    class procedure Accumulate(ATotal: TUblTaxTotal; ASub: TUblTaxSubtotal); static;
    procedure CheckHeaderRequired(AIssues: TList<TUblIssue>);
    procedure CheckPartsRequired(AIssues: TList<TUblIssue>);
    procedure ValidateHeader(AIssues: TList<TUblIssue>);
    procedure ValidateScenario(AIssues: TList<TUblIssue>);
    procedure ValidateCodes(AIssues: TList<TUblIssue>);
    procedure ValidateUnits(AIssues: TList<TUblIssue>);
    procedure ValidateDeliveryUnits(AIssues: TList<TUblIssue>; ADeliveries: TObjectList<TUblDelivery>;
      const APath: string);
    class procedure ValidateUnitCode(AIssues: TList<TUblIssue>; const ACode, APath: string); static;
    procedure ValidateTaxCodes(AIssues: TList<TUblIssue>; ATotals: TObjectList<TUblTaxTotal>;
      const AList, APath: string);
    procedure ValidateParty(AIssues: TList<TUblIssue>; AParty: TUblParty; const APath: string);
    procedure ValidateDecimals(AIssues: TList<TUblIssue>);
    procedure ValidateLines(AIssues: TList<TUblIssue>);
    procedure ValidateLine(AIssues: TList<TUblIssue>; ALine: TUblInvoiceLine; const APath: string);
    procedure ValidateTotals(AIssues: TList<TUblIssue>);
    class procedure CompareTotal(AIssues: TList<TUblIssue>; const APath: string; AActual, AExpected: Currency); static;
  public
    constructor Create; override;
    destructor Destroy; override;
    /// <summary>Removes every value and restores the defaults.</summary>
    procedure Clear;
    /// <summary>Writes the content of the already opened Invoice root; ToXml opens it.</summary>
    procedure ToUbl(AWriter: TUblWriter; const AName: string); override;
    procedure FromUbl(AReader: TUblReader); override;
    procedure CheckRequired(AIssues: TList<TUblIssue>; const APath: string); override;
    function ToXml: UTF8String; overload;
    /// <summary>Same XML with a provider's options applied; the model does not change.</summary>
    function ToXml(const AOptions: TUblWriteOptions): UTF8String; overload;
    /// <summary>Replaces the model with AXml; returns the warnings (unknown elements, bad values).</summary>
    function LoadFromXml(const AXml: UTF8String): TArray<string>; overload;
    /// <summary>Same as the UTF8String form, for bytes read from a file or a response.</summary>
    function LoadFromXml(const AXml: TBytes): TArray<string>; overload;
    /// <summary>Fills the header totals from explicit line values; never multiplies or rounds.</summary>
    procedure CalculateTotals;
    /// <summary>Totals CalculateTotals would set; returns a reason when it does not support this invoice.</summary>
    function ComputeTotals(out ATotals: TUblTotals): string;
    function Validate: TArray<TUblIssue>;
    /// <summary>Adds a line; amount = TUblMath.Round2(quantity * price).</summary>
    function AddLine(const AName: string; AQuantity: Double; const AUnitCode: string;
      APrice: Double): TUblInvoiceLine;
    property UBLVersionID: string read FUBLVersionID write FUBLVersionID;
    property CustomizationID: string read FCustomizationID write FCustomizationID;
    property ProfileID: string read FProfileID write FProfileID;
    /// <summary>Invoice number; may stay empty, the integrator assigns it (ADR-3.4).</summary>
    property ID: string read FID write FID;
    property CopyIndicator: Boolean read FCopyIndicator write FCopyIndicator;
    property UUID: string read FUUID write FUUID;
    property IssueDate: TDate read FIssueDate write FIssueDate;
    property IssueTime: string read FIssueTime write FIssueTime;
    property InvoiceTypeCode: string read FInvoiceTypeCode write FInvoiceTypeCode;
    property Note: TList<string> read FNote;
    property DocumentCurrencyCode: string read FDocumentCurrencyCode write FDocumentCurrencyCode;
    /// <summary>Optional currency codes; empty is not written.</summary>
    property TaxCurrencyCode: string read FTaxCurrencyCode write FTaxCurrencyCode;
    property PricingCurrencyCode: string read FPricingCurrencyCode write FPricingCurrencyCode;
    property PaymentCurrencyCode: string read FPaymentCurrencyCode write FPaymentCurrencyCode;
    property PaymentAlternativeCurrencyCode: string read FPaymentAlternativeCurrencyCode
      write FPaymentAlternativeCurrencyCode;
    property LineCountNumeric: Integer read FLineCountNumeric write FLineCountNumeric;
    property InvoicePeriod: TUblPeriod read GetInvoicePeriod;
    property OrderReference: TUblOrderReference read GetOrderReference;
    /// <summary>cac:BillingReference: InvoiceDocumentReference and, optionally, AdditionalDocumentReference.</summary>
    property BillingReference: TObjectList<TUblBillingReference> read FBillingReference;
    property DespatchDocumentReference: TObjectList<TUblDocumentReference> read FDespatchDocumentReference;
    property OriginatorDocumentReference: TObjectList<TUblDocumentReference> read FOriginatorDocumentReference;
    property ContractDocumentReference: TObjectList<TUblDocumentReference> read FContractDocumentReference;
    property AdditionalDocumentReference: TObjectList<TUblDocumentReference> read FAdditionalDocumentReference;
    property Signature: TObjectList<TUblSignature> read FSignature;
    /// <summary>cac:AccountingSupplierParty/cac:Party</summary>
    property AccountingSupplierParty: TUblParty read GetAccountingSupplierParty;
    /// <summary>cac:AccountingCustomerParty/cac:Party</summary>
    property AccountingCustomerParty: TUblParty read GetAccountingCustomerParty;
    /// <summary>cac:BuyerCustomerParty/cac:Party</summary>
    property BuyerCustomerParty: TUblParty read GetBuyerCustomerParty;
    property TaxRepresentativeParty: TUblParty read GetTaxRepresentativeParty;
    property Delivery: TObjectList<TUblDelivery> read FDelivery;
    property PaymentMeans: TObjectList<TUblPaymentMeans> read FPaymentMeans;
    property PaymentTerms: TUblPaymentTerms read GetPaymentTerms;
    property AllowanceCharge: TObjectList<TUblAllowanceCharge> read FAllowanceCharge;
    /// <summary>Rate of the tax currency (cac:TaxExchangeRate); foreign-currency invoices carry it.</summary>
    property TaxExchangeRate: TUblExchangeRate read GetTaxExchangeRate;
    property PricingExchangeRate: TUblExchangeRate read GetPricingExchangeRate;
    property PaymentAlternativeExchangeRate: TUblExchangeRate read GetPaymentAlternativeExchangeRate;
    property TaxTotal: TObjectList<TUblTaxTotal> read FTaxTotal;
    property WithholdingTaxTotal: TObjectList<TUblTaxTotal> read FWithholdingTaxTotal;
    property LegalMonetaryTotal: TUblMonetaryTotal read GetLegalMonetaryTotal;
    property InvoiceLine: TObjectList<TUblInvoiceLine> read FInvoiceLine;
  end;

resourcestring
  SInvAllowanceAfterTax = 'AddAllowance, kaleme vergi eklendikten sonra çağrılamaz: matrah eskir';
  SInvOzelMatrah = 'CalculateTotals OZELMATRAH faturalarını hesaplamaz; toplamları host vermelidir';
  SInvExemptTax = 'CalculateTotals, muafiyet kodu taşıyıp vergi tutarı sıfır olmayan alt toplamı hesaplamaz; ' +
    'toplamları host vermelidir';
  SInvUndistributed = 'Belge düzeyi iskonto/artırım kalemlere dağıtılmamış: KDV matrahı toplamı ' +
    'vergi hariç tutardan farklı';
  SInvUBLVersion = 'UBLVersionID 2.1 olmalı';
  SInvCustomization = 'CustomizationID TR1.2 ya da TR1.2.1 olmalı';
  SInvCopy = 'CopyIndicator false olmalı';
  SInvUUID = 'UUID biçimi geçersiz';
  SInvID = 'Fatura numarası 3 harf/rakam + yıl + 9 hane olmalı';
  SInvLineCount = 'LineCountNumeric kalem sayısına eşit değil';
  SInvIade = 'IADE tipi bu senaryoyla kullanılamaz';
  SInvEnerji = 'ENERJI senaryosu yalnız SARJ/SARJANLIK tipiyle, bu tipler yalnız ENERJI senaryosuyla kullanılır';
  SInvTeknoloji = 'TEKNOLOJIDESTEK tipi yalnız EARSIVFATURA senaryosuyla kullanılır';
  SInvRate = 'Döviz cinsi faturada PricingExchangeRate.CalculationRate zorunlu, en çok 6 ondalık';
  SInvUnknownCode = 'Bilinen listede olmayan kod: %s';
  SInvScheme = 'Kimlik için schemeID zorunlu';
  SInvVkn = 'VKN 10 haneli olmalı';
  SInvTckn = 'TCKN 11 haneli olmalı';
  SInvNoUnit = 'Miktarın birim kodu (unitCode) zorunlu';
  SInvVknTckn = 'VKN_TCKN 10 ya da 11 haneli olmalı';
  SInvDecimals = 'En çok 2 ondalık, negatif olmayan tutar olmalı';
  SInvLineAmount = 'Kalem tutarı miktar x fiyat - iskonto + artırım ile tutmuyor (beklenen %s)';
  SInvLineTax = 'Vergi tutarı matrah x oran ile tutmuyor (beklenen %s)';
  SInvTotal = 'CalculateTotals başka değer verirdi: %s';

implementation

uses
  System.Math;

const
  CTolerance: Currency = 0.01;
  CPercentScale = 10000;

function JoinPath(const APath: string; AIndex: Integer): string;
begin
  Result := Format('%s[%d]', [APath, AIndex]);
end;

function IsDigits(const AValue: string; ALength: Integer): Boolean;
var
  LChar: Char;
begin
  Result := Length(AValue) = ALength;
  for LChar in AValue do
    Result := Result and CharInSet(LChar, ['0'..'9']);
end;

function IsUuid(const AValue: string): Boolean;
var
  LIndex: Integer;
begin
  Result := Length(AValue) = 36;
  for LIndex := 1 to Length(AValue) do
    if LIndex in [9, 14, 19, 24] then
      Result := Result and (AValue[LIndex] = '-')
    else
      Result := Result and CharInSet(AValue[LIndex], ['0'..'9', 'a'..'f', 'A'..'F']);
end;

function IsInvoiceNumber(const AValue: string): Boolean;
var
  LIndex: Integer;
begin
  // ^[A-Z0-9]{3}20[0-9]{2}[0-9]{9}$ (Common:155)
  Result := (Length(AValue) = 16) and (Copy(AValue, 4, 2) = '20');
  for LIndex := 1 to Length(AValue) do
    if LIndex <= 3 then
      Result := Result and CharInSet(AValue[LIndex], ['A'..'Z', '0'..'9'])
    else
      Result := Result and CharInSet(AValue[LIndex], ['0'..'9']);
end;

{ TUblInvoiceLine }

constructor TUblInvoiceLine.Create;
begin
  inherited;
  FNote := TList<string>.Create;
  FOrderLineReference := TList<string>.Create;
  FDelivery := TObjectList<TUblDelivery>.Create;
  FAllowanceCharge := TObjectList<TUblAllowanceCharge>.Create;
  FWithholdingTaxTotal := TObjectList<TUblTaxTotal>.Create;
end;

destructor TUblInvoiceLine.Destroy;
begin
  FItem.Free;
  FWithholdingTaxTotal.Free;
  FTaxTotal.Free;
  FAllowanceCharge.Free;
  FDelivery.Free;
  FOrderLineReference.Free;
  FNote.Free;
  inherited;
end;

function TUblInvoiceLine.GetTaxTotal: TUblTaxTotal;
begin
  Result := Lazy<TUblTaxTotal>(FTaxTotal);
end;

function TUblInvoiceLine.GetItem: TUblItem;
begin
  Result := Lazy<TUblItem>(FItem);
end;

procedure TUblInvoiceLine.ToUbl(AWriter: TUblWriter; const AName: string);
var
  LLineID: string;
begin
  AWriter.Open(AName);
  AWriter.LeafReq('cbc:ID', FID);
  WriteTexts(AWriter, 'cbc:Note', FNote);
  AWriter.Number('cbc:InvoicedQuantity', FInvoicedQuantity, FInvoicedQuantityUnitCode);
  AWriter.Amount('cbc:LineExtensionAmount', FLineExtensionAmount);
  for LLineID in FOrderLineReference do
  begin
    AWriter.Open('cac:OrderLineReference');
    AWriter.LeafReq('cbc:LineID', LLineID);
    AWriter.Close;
  end;
  WriteList<TUblDelivery>(AWriter, 'cac:Delivery', FDelivery);
  WriteList<TUblAllowanceCharge>(AWriter, 'cac:AllowanceCharge', FAllowanceCharge);
  if FTaxTotal <> nil then
    FTaxTotal.ToUbl(AWriter, 'cac:TaxTotal');
  WriteList<TUblTaxTotal>(AWriter, 'cac:WithholdingTaxTotal', FWithholdingTaxTotal);
  if FItem <> nil then
    FItem.ToUbl(AWriter, 'cac:Item');
  AWriter.Open('cac:Price');
  AWriter.AmountNumber('cbc:PriceAmount', FPrice);
  AWriter.Close;
  AWriter.Close;
end;

procedure TUblInvoiceLine.ReadOrderLine(AReader: TUblReader);
begin
  while AReader.Next do
    if AReader.Name = 'cbc:LineID' then FOrderLineReference.Add(AReader.Text)
    else AReader.Unknown;   // SalesOrderLineID, UUID, OrderReference: not seen in real invoices yet
end;

function TUblInvoiceLine.ReadGroup(AReader: TUblReader): Boolean;
var
  LName: string;
begin
  Result := True;
  LName := AReader.Name;
  if LName = 'cbc:ID' then FID := AReader.Text
  else if LName = 'cbc:Note' then FNote.Add(AReader.Text)
  else if LName = 'cbc:InvoicedQuantity' then
  begin
    FInvoicedQuantity := AReader.AsDouble;
    FInvoicedQuantityUnitCode := AReader.Attr('unitCode');
  end
  else if LName = 'cbc:LineExtensionAmount' then FLineExtensionAmount := AReader.AsCurrency
  else if LName = 'cac:OrderLineReference' then ReadOrderLine(AReader.Children)
  else if LName = 'cac:Delivery' then ReadItem<TUblDelivery>(FDelivery, AReader)
  else if LName = 'cac:AllowanceCharge' then ReadItem<TUblAllowanceCharge>(FAllowanceCharge, AReader)
  else if LName = 'cac:TaxTotal' then TaxTotal.FromUbl(AReader.Children)
  else if LName = 'cac:WithholdingTaxTotal' then ReadItem<TUblTaxTotal>(FWithholdingTaxTotal, AReader)
  else if LName = 'cac:Item' then Item.FromUbl(AReader.Children)
  else if LName = 'cac:Price' then ReadPrice(AReader.Children)
  else Result := False;
end;

procedure TUblInvoiceLine.ReadPrice(AReader: TUblReader);
begin
  while AReader.Next do
    if AReader.Name = 'cbc:PriceAmount' then FPrice := AReader.AsDouble
    else AReader.Unknown;
end;

procedure TUblInvoiceLine.FromUbl(AReader: TUblReader);
begin
  while AReader.Next do
    if not ReadGroup(AReader) then
      AReader.Unknown;
end;

procedure TUblInvoiceLine.CheckRequired(AIssues: TList<TUblIssue>; const APath: string);
begin
  Require(AIssues, FID, APath + '.ID');
  RequirePart(AIssues, FItem, APath + '.Item');
  CheckOptional(AIssues, FTaxTotal, APath + '.TaxTotal');
  CheckList<TUblTaxTotal>(AIssues, FWithholdingTaxTotal, APath + '.WithholdingTaxTotal');
  CheckList<TUblDelivery>(AIssues, FDelivery, APath + '.Delivery');
end;

function TUblInvoiceLine.AllowanceSum(AChargeIndicator: Boolean): Currency;
var
  LItem: TUblAllowanceCharge;
begin
  Result := 0;
  for LItem in FAllowanceCharge do
    if LItem.ChargeIndicator = AChargeIndicator then
      Result := Result + LItem.Amount;
end;

function TUblInvoiceLine.AddAllowance(AAmount: Currency; const AReason: string): TUblInvoiceLine;
var
  LItem: TUblAllowanceCharge;
begin
  if (FTaxTotal <> nil) and (FTaxTotal.TaxSubtotal.Count > 0) then
    raise EUblError.CreateRes(@SInvAllowanceAfterTax);
  LItem := TUblAllowanceCharge.Create;
  try
    LItem.ChargeIndicator := False;
    LItem.Amount := AAmount;
    LItem.AllowanceChargeReason := AReason;
    FAllowanceCharge.Add(LItem);
  except
    LItem.Free;
    raise;
  end;
  FLineExtensionAmount := FLineExtensionAmount - AAmount;
  Result := Self;
end;

function TUblInvoiceLine.AddTax(const ATaxTypeCode: string; APercent: Double;
  const ATaxName: string): TUblInvoiceLine;
var
  LSub: TUblTaxSubtotal;
begin
  LSub := TUblTaxSubtotal.Create;
  try
    LSub.TaxableAmount := FLineExtensionAmount;
    LSub.Percent := APercent;
    LSub.TaxAmount := TUblMath.Round2(FLineExtensionAmount * APercent / 100);
    LSub.TaxTypeCode := ATaxTypeCode;
    LSub.TaxSchemeName := ATaxName;
    TaxTotal.TaxSubtotal.Add(LSub);
  except
    LSub.Free;
    raise;
  end;
  TaxTotal.TaxAmount := TaxTotal.TaxAmount + LSub.TaxAmount;
  Result := Self;
end;

{ TUblInvoice }

constructor TUblInvoice.Create;
begin
  inherited;
  CreateParts;
end;

destructor TUblInvoice.Destroy;
begin
  FreeParts;
  inherited;
end;

procedure TUblInvoice.CreateParts;
begin
  FUBLVersionID := DefaultUBLVersionID;
  FCustomizationID := DefaultCustomizationID;
  FDocumentCurrencyCode := DefaultCurrency;
  FNote := TList<string>.Create;
  FBillingReference := TObjectList<TUblBillingReference>.Create;
  FDespatchDocumentReference := TObjectList<TUblDocumentReference>.Create;
  FOriginatorDocumentReference := TObjectList<TUblDocumentReference>.Create;
  FContractDocumentReference := TObjectList<TUblDocumentReference>.Create;
  FAdditionalDocumentReference := TObjectList<TUblDocumentReference>.Create;
  FSignature := TObjectList<TUblSignature>.Create;
  FDelivery := TObjectList<TUblDelivery>.Create;
  FPaymentMeans := TObjectList<TUblPaymentMeans>.Create;
  FAllowanceCharge := TObjectList<TUblAllowanceCharge>.Create;
  FTaxTotal := TObjectList<TUblTaxTotal>.Create;
  FWithholdingTaxTotal := TObjectList<TUblTaxTotal>.Create;
  FInvoiceLine := TObjectList<TUblInvoiceLine>.Create;
end;

procedure TUblInvoice.FreeParts;
begin
  FreeAndNil(FInvoiceLine);
  FreeAndNil(FLegalMonetaryTotal);
  FreeAndNil(FWithholdingTaxTotal);
  FreeAndNil(FTaxTotal);
  FreeAndNil(FPaymentAlternativeExchangeRate);
  FreeAndNil(FPricingExchangeRate);
  FreeAndNil(FTaxExchangeRate);
  FreeAndNil(FAllowanceCharge);
  FreeAndNil(FPaymentTerms);
  FreeAndNil(FPaymentMeans);
  FreeAndNil(FDelivery);
  FreeAndNil(FTaxRepresentativeParty);
  FreeAndNil(FBuyerCustomerParty);
  FreeAndNil(FAccountingCustomerParty);
  FreeAndNil(FAccountingSupplierParty);
  FreeAndNil(FSignature);
  FreeAndNil(FAdditionalDocumentReference);
  FreeAndNil(FContractDocumentReference);
  FreeAndNil(FOriginatorDocumentReference);
  FreeAndNil(FDespatchDocumentReference);
  FreeAndNil(FBillingReference);
  FreeAndNil(FOrderReference);
  FreeAndNil(FInvoicePeriod);
  FreeAndNil(FNote);
end;

procedure TUblInvoice.Clear;
begin
  FreeParts;
  FProfileID := '';
  FID := '';
  FUUID := '';
  FIssueTime := '';
  FInvoiceTypeCode := '';
  FTaxCurrencyCode := '';
  FPricingCurrencyCode := '';
  FPaymentCurrencyCode := '';
  FPaymentAlternativeCurrencyCode := '';
  FCopyIndicator := False;
  FIssueDate := 0;
  FLineCountNumeric := 0;
  CreateParts;
end;

function TUblInvoice.GetInvoicePeriod: TUblPeriod;
begin
  Result := Lazy<TUblPeriod>(FInvoicePeriod);
end;

function TUblInvoice.GetOrderReference: TUblOrderReference;
begin
  Result := Lazy<TUblOrderReference>(FOrderReference);
end;

function TUblInvoice.GetAccountingSupplierParty: TUblParty;
begin
  Result := Lazy<TUblParty>(FAccountingSupplierParty);
end;

function TUblInvoice.GetAccountingCustomerParty: TUblParty;
begin
  Result := Lazy<TUblParty>(FAccountingCustomerParty);
end;

function TUblInvoice.GetBuyerCustomerParty: TUblParty;
begin
  Result := Lazy<TUblParty>(FBuyerCustomerParty);
end;

function TUblInvoice.GetTaxRepresentativeParty: TUblParty;
begin
  Result := Lazy<TUblParty>(FTaxRepresentativeParty);
end;

function TUblInvoice.GetPaymentTerms: TUblPaymentTerms;
begin
  Result := Lazy<TUblPaymentTerms>(FPaymentTerms);
end;

function TUblInvoice.GetTaxExchangeRate: TUblExchangeRate;
begin
  Result := Lazy<TUblExchangeRate>(FTaxExchangeRate);
end;

function TUblInvoice.GetPricingExchangeRate: TUblExchangeRate;
begin
  Result := Lazy<TUblExchangeRate>(FPricingExchangeRate);
end;

function TUblInvoice.GetPaymentAlternativeExchangeRate: TUblExchangeRate;
begin
  Result := Lazy<TUblExchangeRate>(FPaymentAlternativeExchangeRate);
end;

function TUblInvoice.GetLegalMonetaryTotal: TUblMonetaryTotal;
begin
  Result := Lazy<TUblMonetaryTotal>(FLegalMonetaryTotal);
end;

{ TUblInvoice - writing }

procedure TUblInvoice.ToUbl(AWriter: TUblWriter; const AName: string);
begin
  WriteHeader(AWriter);
  WriteReferences(AWriter);
  WriteParties(AWriter);
  WriteTotals(AWriter);
end;

procedure TUblInvoice.WriteHeader(AWriter: TUblWriter);
begin
  // Empty placeholder; the integrator puts its signature here.
  AWriter.Open('ext:UBLExtensions');
  AWriter.Open('ext:UBLExtension');
  AWriter.LeafReq('ext:ExtensionContent', '');
  AWriter.Close;
  AWriter.Close;
  AWriter.LeafReq('cbc:UBLVersionID', FUBLVersionID);
  AWriter.LeafReq('cbc:CustomizationID', FCustomizationID);
  AWriter.LeafReq('cbc:ProfileID', FProfileID);
  if FWriteOptions.ID <> '' then
    AWriter.LeafReq('cbc:ID', FWriteOptions.ID)
  else
    AWriter.LeafReq('cbc:ID', FID);
  AWriter.Bool('cbc:CopyIndicator', FCopyIndicator);
  AWriter.LeafReq('cbc:UUID', FUUID);
  AWriter.DateReq('cbc:IssueDate', FIssueDate);
  AWriter.Leaf('cbc:IssueTime', FIssueTime);
  AWriter.LeafReq('cbc:InvoiceTypeCode', FInvoiceTypeCode);
  WriteTexts(AWriter, 'cbc:Note', FNote);
  AWriter.LeafReq('cbc:DocumentCurrencyCode', FDocumentCurrencyCode);
  AWriter.Leaf('cbc:TaxCurrencyCode', FTaxCurrencyCode);
  AWriter.Leaf('cbc:PricingCurrencyCode', FPricingCurrencyCode);
  AWriter.Leaf('cbc:PaymentCurrencyCode', FPaymentCurrencyCode);
  AWriter.Leaf('cbc:PaymentAlternativeCurrencyCode', FPaymentAlternativeCurrencyCode);
  AWriter.Int('cbc:LineCountNumeric', FLineCountNumeric);
end;

procedure TUblInvoice.WriteReferences(AWriter: TUblWriter);
begin
  if FInvoicePeriod <> nil then
    FInvoicePeriod.ToUbl(AWriter, 'cac:InvoicePeriod');
  if FOrderReference <> nil then
    FOrderReference.ToUbl(AWriter, 'cac:OrderReference');
  WriteList<TUblBillingReference>(AWriter, 'cac:BillingReference', FBillingReference);
  WriteList<TUblDocumentReference>(AWriter, 'cac:DespatchDocumentReference', FDespatchDocumentReference);
  WriteList<TUblDocumentReference>(AWriter, 'cac:OriginatorDocumentReference', FOriginatorDocumentReference);
  WriteList<TUblDocumentReference>(AWriter, 'cac:ContractDocumentReference', FContractDocumentReference);
  WriteList<TUblDocumentReference>(AWriter, 'cac:AdditionalDocumentReference', FAdditionalDocumentReference);
  WriteList<TUblSignature>(AWriter, 'cac:Signature', FSignature);
  if (FSignature.Count = 0) and (FWriteOptions.SignatureVkn <> '') then
    WriteSignaturePlaceholder(AWriter, FWriteOptions.SignatureVkn);
end;

class procedure TUblInvoice.WriteSignaturePlaceholder(AWriter: TUblWriter; const AVkn: string);
begin
  // Names the signer (the integrator's mali muhur), not the supplier; the address holds only
  // the XSD's required containers (faz4-provider.md Section 11).
  AWriter.Open('cac:Signature');
  AWriter.LeafReq('cbc:ID', AVkn, 'schemeID', TUblScheme.VknTckn);
  AWriter.Open('cac:SignatoryParty');
  AWriter.Open('cac:PartyIdentification');
  AWriter.LeafReq('cbc:ID', AVkn, 'schemeID', TUblScheme.Vkn);
  AWriter.Close;
  AWriter.Open('cac:PostalAddress');
  AWriter.LeafReq('cbc:CitySubdivisionName', '');
  AWriter.LeafReq('cbc:CityName', '');
  AWriter.Open('cac:Country');
  AWriter.LeafReq('cbc:Name', '');
  AWriter.Close;
  AWriter.Close;
  AWriter.Close;
  AWriter.Open('cac:DigitalSignatureAttachment');
  AWriter.Open('cac:ExternalReference');
  AWriter.LeafReq('cbc:URI', '#Signature');
  AWriter.Close;
  AWriter.Close;
  AWriter.Close;
end;

class procedure TUblInvoice.WriteWrappedParty(AWriter: TUblWriter; const AName: string; AParty: TUblParty);
begin
  if AParty = nil then
    Exit;
  AWriter.OpenOpt(AName);
  AParty.ToUbl(AWriter, 'cac:Party');
  AWriter.Close;
end;

procedure TUblInvoice.WriteParties(AWriter: TUblWriter);
begin
  WriteWrappedParty(AWriter, 'cac:AccountingSupplierParty', FAccountingSupplierParty);
  WriteWrappedParty(AWriter, 'cac:AccountingCustomerParty', FAccountingCustomerParty);
  WriteWrappedParty(AWriter, 'cac:BuyerCustomerParty', FBuyerCustomerParty);
  if FTaxRepresentativeParty <> nil then
    FTaxRepresentativeParty.ToUbl(AWriter, 'cac:TaxRepresentativeParty');
end;

procedure TUblInvoice.WriteTotals(AWriter: TUblWriter);
begin
  WriteList<TUblDelivery>(AWriter, 'cac:Delivery', FDelivery);
  WriteList<TUblPaymentMeans>(AWriter, 'cac:PaymentMeans', FPaymentMeans);
  if FPaymentTerms <> nil then
    FPaymentTerms.ToUbl(AWriter, 'cac:PaymentTerms');
  WriteList<TUblAllowanceCharge>(AWriter, 'cac:AllowanceCharge', FAllowanceCharge);
  if FTaxExchangeRate <> nil then
    FTaxExchangeRate.ToUbl(AWriter, 'cac:TaxExchangeRate');
  if FPricingExchangeRate <> nil then
    FPricingExchangeRate.ToUbl(AWriter, 'cac:PricingExchangeRate');
  if FPaymentAlternativeExchangeRate <> nil then
    FPaymentAlternativeExchangeRate.ToUbl(AWriter, 'cac:PaymentAlternativeExchangeRate');
  WriteList<TUblTaxTotal>(AWriter, 'cac:TaxTotal', FTaxTotal);
  WriteList<TUblTaxTotal>(AWriter, 'cac:WithholdingTaxTotal', FWithholdingTaxTotal);
  LegalMonetaryTotal.ToUbl(AWriter, 'cac:LegalMonetaryTotal');
  WriteList<TUblInvoiceLine>(AWriter, 'cac:InvoiceLine', FInvoiceLine);
end;

function TUblInvoice.ToXml: UTF8String;
var
  LWriter: TUblWriter;
begin
  LWriter := TUblWriter.Create(FDocumentCurrencyCode);
  try
    LWriter.BeginDocument('Invoice', XmlNamespace);
    ToUbl(LWriter, 'Invoice');
    Result := LWriter.EndDocument;
  finally
    LWriter.Free;
  end;
end;

function TUblInvoice.ToXml(const AOptions: TUblWriteOptions): UTF8String;
begin
  FWriteOptions := AOptions;
  try
    Result := ToXml;
  finally
    FWriteOptions := Default(TUblWriteOptions);
  end;
end;

{ TUblInvoice - reading }

function TUblInvoice.ReadHeader(AReader: TUblReader): Boolean;
var
  LName: string;
begin
  Result := True;
  LName := AReader.Name;
  if LName = 'ext:UBLExtensions' then Exit;   // signature area: kept by the host as original bytes
  if LName = 'cbc:UBLVersionID' then FUBLVersionID := AReader.Text
  else if LName = 'cbc:CustomizationID' then FCustomizationID := AReader.Text
  else if LName = 'cbc:ProfileID' then FProfileID := AReader.Text
  else if LName = 'cbc:ID' then FID := AReader.Text
  else if LName = 'cbc:CopyIndicator' then FCopyIndicator := AReader.AsBoolean
  else if LName = 'cbc:UUID' then FUUID := AReader.Text
  else if LName = 'cbc:IssueDate' then FIssueDate := AReader.AsDate
  else if LName = 'cbc:IssueTime' then FIssueTime := AReader.Text
  else if LName = 'cbc:InvoiceTypeCode' then FInvoiceTypeCode := AReader.Text
  else if LName = 'cbc:Note' then FNote.Add(AReader.Text)
  else if LName = 'cbc:DocumentCurrencyCode' then FDocumentCurrencyCode := AReader.Text
  else if LName = 'cbc:TaxCurrencyCode' then FTaxCurrencyCode := AReader.Text
  else if LName = 'cbc:PricingCurrencyCode' then FPricingCurrencyCode := AReader.Text
  else if LName = 'cbc:PaymentCurrencyCode' then FPaymentCurrencyCode := AReader.Text
  else if LName = 'cbc:PaymentAlternativeCurrencyCode' then FPaymentAlternativeCurrencyCode := AReader.Text
  else if LName = 'cbc:LineCountNumeric' then FLineCountNumeric := AReader.AsInteger
  else Result := False;
end;

function TUblInvoice.ReadReferences(AReader: TUblReader): Boolean;
var
  LName: string;
begin
  Result := True;
  LName := AReader.Name;
  if LName = 'cac:InvoicePeriod' then InvoicePeriod.FromUbl(AReader.Children)
  else if LName = 'cac:OrderReference' then OrderReference.FromUbl(AReader.Children)
  else if LName = 'cac:BillingReference' then ReadItem<TUblBillingReference>(FBillingReference, AReader)
  else if LName = 'cac:DespatchDocumentReference' then
    ReadItem<TUblDocumentReference>(FDespatchDocumentReference, AReader)
  else if LName = 'cac:OriginatorDocumentReference' then
    ReadItem<TUblDocumentReference>(FOriginatorDocumentReference, AReader)
  else if LName = 'cac:ContractDocumentReference' then
    ReadItem<TUblDocumentReference>(FContractDocumentReference, AReader)
  else if LName = 'cac:AdditionalDocumentReference' then
    ReadItem<TUblDocumentReference>(FAdditionalDocumentReference, AReader)
  else if LName = 'cac:Signature' then ReadItem<TUblSignature>(FSignature, AReader)
  else Result := False;
end;

class procedure TUblInvoice.ReadWrappedParty(AReader: TUblReader; AParty: TUblParty);
begin
  while AReader.Next do
    if AReader.Name = 'cac:Party' then AParty.FromUbl(AReader.Children)
    else AReader.Unknown;
end;

function TUblInvoice.ReadParties(AReader: TUblReader): Boolean;
var
  LName: string;
begin
  Result := True;
  LName := AReader.Name;
  if LName = 'cac:AccountingSupplierParty' then ReadWrappedParty(AReader.Children, AccountingSupplierParty)
  else if LName = 'cac:AccountingCustomerParty' then ReadWrappedParty(AReader.Children, AccountingCustomerParty)
  else if LName = 'cac:BuyerCustomerParty' then ReadWrappedParty(AReader.Children, BuyerCustomerParty)
  else if LName = 'cac:TaxRepresentativeParty' then TaxRepresentativeParty.FromUbl(AReader.Children)
  else Result := False;
end;

function TUblInvoice.ReadTotals(AReader: TUblReader): Boolean;
var
  LName: string;
begin
  Result := True;
  LName := AReader.Name;
  if LName = 'cac:Delivery' then ReadItem<TUblDelivery>(FDelivery, AReader)
  else if LName = 'cac:PaymentMeans' then ReadItem<TUblPaymentMeans>(FPaymentMeans, AReader)
  else if LName = 'cac:PaymentTerms' then PaymentTerms.FromUbl(AReader.Children)
  else if LName = 'cac:AllowanceCharge' then ReadItem<TUblAllowanceCharge>(FAllowanceCharge, AReader)
  else if LName = 'cac:TaxExchangeRate' then TaxExchangeRate.FromUbl(AReader.Children)
  else if LName = 'cac:PricingExchangeRate' then PricingExchangeRate.FromUbl(AReader.Children)
  else if LName = 'cac:PaymentAlternativeExchangeRate' then
    PaymentAlternativeExchangeRate.FromUbl(AReader.Children)
  else if LName = 'cac:TaxTotal' then ReadItem<TUblTaxTotal>(FTaxTotal, AReader)
  else if LName = 'cac:WithholdingTaxTotal' then ReadItem<TUblTaxTotal>(FWithholdingTaxTotal, AReader)
  else if LName = 'cac:LegalMonetaryTotal' then LegalMonetaryTotal.FromUbl(AReader.Children)
  else if LName = 'cac:InvoiceLine' then ReadItem<TUblInvoiceLine>(FInvoiceLine, AReader)
  else Result := False;
end;

procedure TUblInvoice.FromUbl(AReader: TUblReader);
begin
  while AReader.Next do
    if not (ReadHeader(AReader) or ReadReferences(AReader) or ReadParties(AReader) or ReadTotals(AReader)) then
      AReader.Unknown;
end;

function TUblInvoice.LoadFromXml(const AXml: UTF8String): TArray<string>;
begin
  // BytesOf copies; a hard cast between UTF8String and TBytes reads the wrong length on Win64.
  Result := LoadFromXml(BytesOf(RawByteString(AXml)));
end;

function TUblInvoice.LoadFromXml(const AXml: TBytes): TArray<string>;
var
  LLog: TStringList;
  LReader: TUblReader;
begin
  LLog := TStringList.Create;
  try
    // Parse first: a bad document raises and leaves the model untouched.
    LReader := TUblReader.Open(AXml, 'Invoice', XmlNamespace, LLog);
    Clear;
    FromUbl(LReader);
    Result := LLog.ToStringArray;
  finally
    LLog.Free;
  end;
end;

{ TUblInvoice - totals }

function TUblInvoice.HasLineTaxes: Boolean;
var
  LLine: TUblInvoiceLine;
begin
  Result := False;
  for LLine in FInvoiceLine do
    if (LLine.FTaxTotal <> nil) and (LLine.FTaxTotal.TaxSubtotal.Count > 0) then
      Exit(True);
end;

function TUblInvoice.HasLineWithholding: Boolean;
var
  LLine: TUblInvoiceLine;
begin
  Result := False;
  for LLine in FInvoiceLine do
    if LLine.FWithholdingTaxTotal.Count > 0 then
      Exit(True);
end;

function TUblInvoice.UnsupportedTotalsReason: string;

  function HasExemptTax(ATotal: TUblTaxTotal): Boolean;
  var
    LSub: TUblTaxSubtotal;
  begin
    Result := False;
    if ATotal <> nil then
      for LSub in ATotal.TaxSubtotal do
        if (LSub.TaxExemptionReasonCode <> '') and (LSub.TaxAmount <> 0) then
          Exit(True);
  end;

var
  LLine: TUblInvoiceLine;
  LTotal: TUblTaxTotal;
begin
  Result := '';
  if FInvoiceTypeCode = TUblInvoiceType.OzelMatrah then
    Exit(SInvOzelMatrah);
  for LLine in FInvoiceLine do
    if HasExemptTax(LLine.FTaxTotal) then
      Exit(SInvExemptTax);
  for LTotal in FTaxTotal do
    if HasExemptTax(LTotal) then
      Exit(SInvExemptTax);
end;

procedure TUblInvoice.SumLines(var ATotals: TUblTotals);
var
  LLine: TUblInvoiceLine;
  LItem: TUblAllowanceCharge;
  LAllowance, LCharge: Currency;
begin
  for LLine in FInvoiceLine do
  begin
    LAllowance := LLine.AllowanceSum(False);
    LCharge := LLine.AllowanceSum(True);
    ATotals.LineExtension := ATotals.LineExtension + LLine.LineExtensionAmount + LAllowance - LCharge;
    ATotals.AllowanceTotal := ATotals.AllowanceTotal + LAllowance;
    ATotals.ChargeTotal := ATotals.ChargeTotal + LCharge;
  end;
  for LItem in FAllowanceCharge do
    if LItem.ChargeIndicator then
      ATotals.ChargeTotal := ATotals.ChargeTotal + LItem.Amount
    else
      ATotals.AllowanceTotal := ATotals.AllowanceTotal + LItem.Amount;
end;

procedure TUblInvoice.SumTaxes(out ATaxSum, AKdvTaxable: Currency; out AHasKdv: Boolean);

  procedure Add(ATotal: TUblTaxTotal);
  var
    LSub: TUblTaxSubtotal;
  begin
    if ATotal = nil then
      Exit;
    for LSub in ATotal.TaxSubtotal do
    begin
      ATaxSum := ATaxSum + LSub.TaxAmount;
      if (LSub.TaxTypeCode = TUblTaxType.Kdv) and LSub.TaxableAmount.Assigned then
      begin
        AKdvTaxable := AKdvTaxable + LSub.TaxableAmount.Value;
        AHasKdv := True;
      end;
    end;
  end;

var
  LLine: TUblInvoiceLine;
  LTotal: TUblTaxTotal;
begin
  ATaxSum := 0;
  AKdvTaxable := 0;
  AHasKdv := False;
  if HasLineTaxes then
    for LLine in FInvoiceLine do
      Add(LLine.FTaxTotal)
  else
    for LTotal in FTaxTotal do
      Add(LTotal);
end;

function TUblInvoice.SumWithholding: Currency;
var
  LLine: TUblInvoiceLine;
  LTotal: TUblTaxTotal;
begin
  Result := 0;
  if HasLineWithholding then
  begin
    for LLine in FInvoiceLine do
      for LTotal in LLine.FWithholdingTaxTotal do
        Result := Result + LTotal.TaxAmount;
  end
  else
    for LTotal in FWithholdingTaxTotal do
      Result := Result + LTotal.TaxAmount;
end;

function TUblInvoice.ComputeTotals(out ATotals: TUblTotals): string;
var
  LTaxSum, LKdvTaxable: Currency;
  LHasKdv: Boolean;
begin
  ATotals := Default(TUblTotals);
  Result := UnsupportedTotalsReason;
  if Result <> '' then
    Exit;
  SumLines(ATotals);
  ATotals.TaxExclusive := ATotals.LineExtension - ATotals.AllowanceTotal + ATotals.ChargeTotal;
  SumTaxes(LTaxSum, LKdvTaxable, LHasKdv);
  if (FAllowanceCharge.Count > 0) and LHasKdv and (LKdvTaxable <> ATotals.TaxExclusive) then
    Exit(SInvUndistributed);
  ATotals.Withholding := SumWithholding;
  ATotals.TaxInclusive := ATotals.TaxExclusive + LTaxSum;
  ATotals.Payable := ATotals.TaxInclusive - ATotals.Withholding;
  ATotals.TaxAmount := LTaxSum - ATotals.Withholding;
end;

class procedure TUblInvoice.Accumulate(ATotal: TUblTaxTotal; ASub: TUblTaxSubtotal);

  function PercentKey(const AValue: TUblOptNumber): Int64;
  begin
    if AValue.Assigned then
      Result := Round(AValue.Value * CPercentScale)
    else
      Result := -1;
  end;

var
  LTarget, LSub: TUblTaxSubtotal;
begin
  LTarget := nil;
  for LSub in ATotal.TaxSubtotal do
    if (LSub.TaxTypeCode = ASub.TaxTypeCode) and (PercentKey(LSub.Percent) = PercentKey(ASub.Percent)) and
      (LSub.TaxExemptionReasonCode = ASub.TaxExemptionReasonCode) then
      LTarget := LSub;
  if LTarget = nil then
  begin
    LTarget := TUblTaxSubtotal.Create;
    try
      ATotal.TaxSubtotal.Add(LTarget);
    except
      LTarget.Free;
      raise;
    end;
    LTarget.TaxTypeCode := ASub.TaxTypeCode;
    LTarget.TaxSchemeName := ASub.TaxSchemeName;
    LTarget.Percent := ASub.Percent;
    LTarget.CalculationSequenceNumeric := ASub.CalculationSequenceNumeric;
    LTarget.TaxExemptionReasonCode := ASub.TaxExemptionReasonCode;
    LTarget.TaxExemptionReason := ASub.TaxExemptionReason;
  end;
  if ASub.TaxableAmount.Assigned then
    LTarget.TaxableAmount := LTarget.TaxableAmount.Value + ASub.TaxableAmount.Value;
  LTarget.TaxAmount := LTarget.TaxAmount + ASub.TaxAmount;
  ATotal.TaxAmount := ATotal.TaxAmount + ASub.TaxAmount;
end;

procedure TUblInvoice.RebuildTaxTotal(ATarget: TObjectList<TUblTaxTotal>; AWithholding: Boolean);
var
  LTotal, LLineTotal: TUblTaxTotal;
  LLine: TUblInvoiceLine;
  LSub: TUblTaxSubtotal;
begin
  LTotal := TUblTaxTotal.Create;
  try
    for LLine in FInvoiceLine do
      if AWithholding then
      begin
        for LLineTotal in LLine.FWithholdingTaxTotal do
          for LSub in LLineTotal.TaxSubtotal do
            Accumulate(LTotal, LSub);
      end
      else if LLine.FTaxTotal <> nil then
        for LSub in LLine.FTaxTotal.TaxSubtotal do
          Accumulate(LTotal, LSub);
    ATarget.Clear;
    ATarget.Add(LTotal);
  except
    LTotal.Free;
    raise;
  end;
end;

procedure TUblInvoice.CalculateTotals;
var
  LTotals: TUblTotals;
  LReason: string;
begin
  LReason := ComputeTotals(LTotals);
  if LReason <> '' then
    raise EUblError.Create(LReason);
  FLineCountNumeric := FInvoiceLine.Count;
  if HasLineWithholding then
    RebuildTaxTotal(FWithholdingTaxTotal, True);
  if HasLineTaxes then
  begin
    RebuildTaxTotal(FTaxTotal, False);
    FTaxTotal[0].TaxAmount := LTotals.TaxAmount;
  end;
  LegalMonetaryTotal.LineExtensionAmount := LTotals.LineExtension;
  LegalMonetaryTotal.AllowanceTotalAmount := LTotals.AllowanceTotal;
  if LTotals.ChargeTotal <> 0 then
    LegalMonetaryTotal.ChargeTotalAmount := LTotals.ChargeTotal
  else
    LegalMonetaryTotal.ChargeTotalAmount := TUblOptAmount.Empty;
  LegalMonetaryTotal.TaxExclusiveAmount := LTotals.TaxExclusive;
  LegalMonetaryTotal.TaxInclusiveAmount := LTotals.TaxInclusive;
  LegalMonetaryTotal.PayableAmount := LTotals.Payable + LegalMonetaryTotal.PayableRoundingAmount.Value;
end;

function TUblInvoice.AddLine(const AName: string; AQuantity: Double; const AUnitCode: string;
  APrice: Double): TUblInvoiceLine;
begin
  Result := TUblInvoiceLine.Create;
  try
    FInvoiceLine.Add(Result);
  except
    Result.Free;
    raise;
  end;
  Result.ID := IntToStr(FInvoiceLine.Count);
  Result.InvoicedQuantity := AQuantity;
  Result.InvoicedQuantityUnitCode := AUnitCode;
  Result.Price := APrice;
  Result.LineExtensionAmount := TUblMath.Round2(AQuantity * APrice);
  Result.Item.Name := AName;
  FLineCountNumeric := FInvoiceLine.Count;
end;

{ TUblInvoice - validation }

procedure TUblInvoice.CheckHeaderRequired(AIssues: TList<TUblIssue>);
begin
  Require(AIssues, FUBLVersionID, 'UBLVersionID');
  Require(AIssues, FCustomizationID, 'CustomizationID');
  Require(AIssues, FProfileID, 'ProfileID');
  Require(AIssues, FUUID, 'UUID');
  Require(AIssues, FInvoiceTypeCode, 'InvoiceTypeCode');
  Require(AIssues, FDocumentCurrencyCode, 'DocumentCurrencyCode');
  if FIssueDate = 0 then
    AIssues.Add(TUblIssue.Error('IssueDate', SUblRequired));
  if FTaxTotal.Count = 0 then
    AIssues.Add(TUblIssue.Error('TaxTotal', SUblRequired));
  if FInvoiceLine.Count = 0 then
    AIssues.Add(TUblIssue.Error('InvoiceLine', SUblRequired));
end;

procedure TUblInvoice.CheckPartsRequired(AIssues: TList<TUblIssue>);
begin
  RequirePart(AIssues, FAccountingSupplierParty, 'AccountingSupplierParty');
  RequirePart(AIssues, FAccountingCustomerParty, 'AccountingCustomerParty');
  CheckOptional(AIssues, FBuyerCustomerParty, 'BuyerCustomerParty');
  CheckOptional(AIssues, FTaxRepresentativeParty, 'TaxRepresentativeParty');
  CheckOptional(AIssues, FOrderReference, 'OrderReference');
  CheckOptional(AIssues, FTaxExchangeRate, 'TaxExchangeRate');
  CheckOptional(AIssues, FPricingExchangeRate, 'PricingExchangeRate');
  CheckOptional(AIssues, FPaymentAlternativeExchangeRate, 'PaymentAlternativeExchangeRate');
  CheckList<TUblBillingReference>(AIssues, FBillingReference, 'BillingReference');
  CheckList<TUblDocumentReference>(AIssues, FDespatchDocumentReference, 'DespatchDocumentReference');
  CheckList<TUblDocumentReference>(AIssues, FOriginatorDocumentReference, 'OriginatorDocumentReference');
  CheckList<TUblDocumentReference>(AIssues, FContractDocumentReference, 'ContractDocumentReference');
  CheckList<TUblDocumentReference>(AIssues, FAdditionalDocumentReference, 'AdditionalDocumentReference');
  CheckList<TUblSignature>(AIssues, FSignature, 'Signature');
  CheckList<TUblDelivery>(AIssues, FDelivery, 'Delivery');
  CheckList<TUblPaymentMeans>(AIssues, FPaymentMeans, 'PaymentMeans');
  CheckList<TUblTaxTotal>(AIssues, FTaxTotal, 'TaxTotal');
  CheckList<TUblTaxTotal>(AIssues, FWithholdingTaxTotal, 'WithholdingTaxTotal');
  CheckList<TUblInvoiceLine>(AIssues, FInvoiceLine, 'InvoiceLine');
end;

procedure TUblInvoice.CheckRequired(AIssues: TList<TUblIssue>; const APath: string);
begin
  // ID (integrator assigns it) and Signature (the provider adds it, ADR-3.1) are not required here.
  CheckHeaderRequired(AIssues);
  CheckPartsRequired(AIssues);
end;

procedure TUblInvoice.ValidateHeader(AIssues: TList<TUblIssue>);
begin
  if FUBLVersionID <> DefaultUBLVersionID then
    AIssues.Add(TUblIssue.Error('UBLVersionID', SInvUBLVersion));
  if (FCustomizationID <> 'TR1.2') and (FCustomizationID <> 'TR1.2.1') then
    AIssues.Add(TUblIssue.Error('CustomizationID', SInvCustomization));
  if FCopyIndicator then
    AIssues.Add(TUblIssue.Error('CopyIndicator', SInvCopy));
  if (FUUID <> '') and not IsUuid(FUUID) then
    AIssues.Add(TUblIssue.Error('UUID', SInvUUID));
  if (FID <> '') and not IsInvoiceNumber(FID) then
    AIssues.Add(TUblIssue.Error('ID', SInvID));
  if FLineCountNumeric <> FInvoiceLine.Count then
    AIssues.Add(TUblIssue.Error('LineCountNumeric', SInvLineCount));
  if (FDocumentCurrencyCode <> DefaultCurrency) and ((FPricingExchangeRate = nil) or
    (FPricingExchangeRate.CalculationRate <= 0) or
    (Abs(FPricingExchangeRate.CalculationRate * 1E6 - Round(FPricingExchangeRate.CalculationRate * 1E6)) > 1E-3))
  then
    AIssues.Add(TUblIssue.Error('PricingExchangeRate.CalculationRate', SInvRate));
end;

procedure TUblInvoice.ValidateScenario(AIssues: TList<TUblIssue>);
const
  CIadeProfiles = ',TEMELFATURA,EARSIVFATURA,ILAC_TIBBICIHAZ,YATIRIMTESVIK,IDIS,KAMU,';
var
  LIsSarj: Boolean;
begin
  if (FInvoiceTypeCode = TUblInvoiceType.Iade) and not TUblCodes.Contains(CIadeProfiles, FProfileID) then
    AIssues.Add(TUblIssue.Error('InvoiceTypeCode', SInvIade));
  LIsSarj := (FInvoiceTypeCode = TUblInvoiceType.Sarj) or (FInvoiceTypeCode = TUblInvoiceType.SarjAnlik);
  // The schematron applies the ENERJI pairing to e-Fatura only (Common:177).
  if (FProfileID <> TUblProfile.EArsivFatura) and ((FProfileID = TUblProfile.Enerji) <> LIsSarj) then
    AIssues.Add(TUblIssue.Error('ProfileID', SInvEnerji));
  if (FInvoiceTypeCode = TUblInvoiceType.TeknolojiDestek) and (FProfileID <> TUblProfile.EArsivFatura) then
    AIssues.Add(TUblIssue.Error('InvoiceTypeCode', SInvTeknoloji));
end;

procedure TUblInvoice.ValidateTaxCodes(AIssues: TList<TUblIssue>; ATotals: TObjectList<TUblTaxTotal>;
  const AList, APath: string);
var
  LIndex: Integer;
  LSub: TUblTaxSubtotal;
begin
  for LIndex := 0 to ATotals.Count - 1 do
    for LSub in ATotals[LIndex].TaxSubtotal do
      if (LSub.TaxTypeCode <> '') and not TUblCodes.Contains(AList, LSub.TaxTypeCode) then
        AIssues.Add(TUblIssue.Warning(JoinPath(APath, LIndex), Format(SInvUnknownCode, [LSub.TaxTypeCode])));
end;

procedure TUblInvoice.ValidateCodes(AIssues: TList<TUblIssue>);
var
  LIndex: Integer;
  LLine: TUblInvoiceLine;
begin
  if (FProfileID <> '') and not TUblCodes.Contains(TUblCodes.ProfileIDs, FProfileID) then
    AIssues.Add(TUblIssue.Warning('ProfileID', Format(SInvUnknownCode, [FProfileID])));
  if (FInvoiceTypeCode <> '') and not TUblCodes.Contains(TUblCodes.InvoiceTypes, FInvoiceTypeCode) then
    AIssues.Add(TUblIssue.Warning('InvoiceTypeCode', Format(SInvUnknownCode, [FInvoiceTypeCode])));
  if (FDocumentCurrencyCode <> '') and not TUblCodes.Contains(TUblCodes.Currencies, FDocumentCurrencyCode) then
    AIssues.Add(TUblIssue.Warning('DocumentCurrencyCode', Format(SInvUnknownCode, [FDocumentCurrencyCode])));
  ValidateTaxCodes(AIssues, FTaxTotal, TUblCodes.TaxTypes, 'TaxTotal');
  ValidateTaxCodes(AIssues, FWithholdingTaxTotal, TUblCodes.WithholdingTaxTypes, 'WithholdingTaxTotal');
  for LIndex := 0 to FInvoiceLine.Count - 1 do
  begin
    LLine := FInvoiceLine[LIndex];
    ValidateTaxCodes(AIssues, LLine.FWithholdingTaxTotal, TUblCodes.WithholdingTaxTypes,
      JoinPath('InvoiceLine', LIndex) + '.WithholdingTaxTotal');
  end;
end;

class procedure TUblInvoice.ValidateUnitCode(AIssues: TList<TUblIssue>; const ACode, APath: string);
begin
  // Schematron GeneralUnitCodeCheck (Common:209); the list changes, so a warning.
  if (ACode <> '') and not TUblCodes.Contains(TUblCodes.UnitCodes, ACode) then
    AIssues.Add(TUblIssue.Warning(APath, Format(SInvUnknownCode, [ACode])));
end;

procedure TUblInvoice.ValidateDeliveryUnits(AIssues: TList<TUblIssue>; ADeliveries: TObjectList<TUblDelivery>;
  const APath: string);
var
  LIndex: Integer;
  LPath: string;
begin
  for LIndex := 0 to ADeliveries.Count - 1 do
  begin
    LPath := JoinPath(APath, LIndex) + '.Shipment.';
    ValidateUnitCode(AIssues, ADeliveries[LIndex].Shipment.GrossWeightMeasureUnitCode,
      LPath + 'GrossWeightMeasureUnitCode');
    ValidateUnitCode(AIssues, ADeliveries[LIndex].Shipment.NetWeightMeasureUnitCode,
      LPath + 'NetWeightMeasureUnitCode');
  end;
end;

procedure TUblInvoice.ValidateUnits(AIssues: TList<TUblIssue>);
var
  LIndex: Integer;
  LLine: TUblInvoiceLine;
  LPath: string;
begin
  ValidateDeliveryUnits(AIssues, FDelivery, 'Delivery');
  for LIndex := 0 to FInvoiceLine.Count - 1 do
  begin
    LLine := FInvoiceLine[LIndex];
    LPath := JoinPath('InvoiceLine', LIndex);
    // InvoicedQuantityCheck (Common:411) wants one unitCode, and an empty one is not written.
    if LLine.InvoicedQuantityUnitCode = '' then
      AIssues.Add(TUblIssue.Error(LPath + '.InvoicedQuantityUnitCode', SInvNoUnit))
    else
      ValidateUnitCode(AIssues, LLine.InvoicedQuantityUnitCode, LPath + '.InvoicedQuantityUnitCode');
    ValidateDeliveryUnits(AIssues, LLine.FDelivery, LPath + '.Delivery');
  end;
end;

procedure TUblInvoice.ValidateParty(AIssues: TList<TUblIssue>; AParty: TUblParty; const APath: string);
var
  LIndex: Integer;
  LId: TUblId;
  LPath: string;
begin
  if AParty = nil then
    Exit;
  for LIndex := 0 to AParty.PartyIdentification.Count - 1 do
  begin
    LId := AParty.PartyIdentification[LIndex];
    LPath := JoinPath(APath + '.PartyIdentification', LIndex);
    if LId.SchemeID = '' then
      AIssues.Add(TUblIssue.Error(LPath, SInvScheme))
    else if not TUblCodes.Contains(TUblCodes.PartySchemes, LId.SchemeID) then
      AIssues.Add(TUblIssue.Warning(LPath, Format(SInvUnknownCode, [LId.SchemeID])))
    else if (LId.SchemeID = TUblScheme.Vkn) and not IsDigits(LId.Value, 10) then
      AIssues.Add(TUblIssue.Error(LPath, SInvVkn))
    else if (LId.SchemeID = TUblScheme.Tckn) and not IsDigits(LId.Value, 11) then
      AIssues.Add(TUblIssue.Error(LPath, SInvTckn));
  end;
end;

procedure TUblInvoice.ValidateDecimals(AIssues: TList<TUblIssue>);

  procedure Check(AValue: Currency; const APath: string);
  begin
    if (AValue < 0) or TUblMath.HasMoreDecimals(AValue, 2) then
      AIssues.Add(TUblIssue.Error(APath, SInvDecimals));
  end;

var
  LIndex: Integer;
  LSignature: TUblSignature;
begin
  if FLegalMonetaryTotal <> nil then
  begin
    Check(FLegalMonetaryTotal.LineExtensionAmount, 'LegalMonetaryTotal.LineExtensionAmount');
    Check(FLegalMonetaryTotal.TaxExclusiveAmount, 'LegalMonetaryTotal.TaxExclusiveAmount');
    Check(FLegalMonetaryTotal.TaxInclusiveAmount, 'LegalMonetaryTotal.TaxInclusiveAmount');
    Check(FLegalMonetaryTotal.AllowanceTotalAmount.Value, 'LegalMonetaryTotal.AllowanceTotalAmount');
    Check(FLegalMonetaryTotal.PayableAmount, 'LegalMonetaryTotal.PayableAmount');
  end;
  for LIndex := 0 to FTaxTotal.Count - 1 do
    Check(FTaxTotal[LIndex].TaxAmount, JoinPath('TaxTotal', LIndex) + '.TaxAmount');
  for LSignature in FSignature do
    if (LSignature.IDSchemeID = TUblScheme.VknTckn) and not (IsDigits(LSignature.ID, 10) or
      IsDigits(LSignature.ID, 11)) then
      AIssues.Add(TUblIssue.Error('Signature.ID', SInvVknTckn));
end;

procedure TUblInvoice.ValidateLine(AIssues: TList<TUblIssue>; ALine: TUblInvoiceLine; const APath: string);
var
  LExpected: Currency;
  LSub: TUblTaxSubtotal;
begin
  LExpected := TUblMath.Round2(ALine.InvoicedQuantity * ALine.Price) - ALine.AllowanceSum(False) +
    ALine.AllowanceSum(True);
  if Abs(ALine.LineExtensionAmount - LExpected) > CTolerance then
    AIssues.Add(TUblIssue.Warning(APath + '.LineExtensionAmount',
      Format(SInvLineAmount, [TUblMath.CurrencyText(LExpected)])));
  if ALine.FTaxTotal = nil then
    Exit;
  for LSub in ALine.FTaxTotal.TaxSubtotal do
    if LSub.Percent.Assigned and LSub.TaxableAmount.Assigned and (LSub.TaxExemptionReasonCode = '') then
    begin
      LExpected := TUblMath.Round2(LSub.TaxableAmount.Value * LSub.Percent.Value / 100);
      if Abs(LSub.TaxAmount - LExpected) > CTolerance then
        AIssues.Add(TUblIssue.Warning(APath + '.TaxTotal',
          Format(SInvLineTax, [TUblMath.CurrencyText(LExpected)])));
    end;
end;

procedure TUblInvoice.ValidateLines(AIssues: TList<TUblIssue>);
var
  LIndex: Integer;
begin
  for LIndex := 0 to FInvoiceLine.Count - 1 do
    ValidateLine(AIssues, FInvoiceLine[LIndex], JoinPath('InvoiceLine', LIndex));
end;

class procedure TUblInvoice.CompareTotal(AIssues: TList<TUblIssue>; const APath: string;
  AActual, AExpected: Currency);
begin
  if AActual <> AExpected then
    AIssues.Add(TUblIssue.Warning(APath, Format(SInvTotal, [TUblMath.CurrencyText(AExpected)])));
end;

procedure TUblInvoice.ValidateTotals(AIssues: TList<TUblIssue>);
var
  LTotals: TUblTotals;
  LTaxAmount: Currency;
  LTotal: TUblTaxTotal;
begin
  if (FLegalMonetaryTotal = nil) or (ComputeTotals(LTotals) <> '') then
    Exit;
  CompareTotal(AIssues, 'LegalMonetaryTotal.LineExtensionAmount', FLegalMonetaryTotal.LineExtensionAmount,
    LTotals.LineExtension);
  CompareTotal(AIssues, 'LegalMonetaryTotal.AllowanceTotalAmount', FLegalMonetaryTotal.AllowanceTotalAmount.Value,
    LTotals.AllowanceTotal);
  CompareTotal(AIssues, 'LegalMonetaryTotal.ChargeTotalAmount', FLegalMonetaryTotal.ChargeTotalAmount.Value,
    LTotals.ChargeTotal);
  CompareTotal(AIssues, 'LegalMonetaryTotal.TaxExclusiveAmount', FLegalMonetaryTotal.TaxExclusiveAmount,
    LTotals.TaxExclusive);
  CompareTotal(AIssues, 'LegalMonetaryTotal.TaxInclusiveAmount', FLegalMonetaryTotal.TaxInclusiveAmount,
    LTotals.TaxInclusive);
  CompareTotal(AIssues, 'LegalMonetaryTotal.PayableAmount', FLegalMonetaryTotal.PayableAmount,
    LTotals.Payable + FLegalMonetaryTotal.PayableRoundingAmount.Value);
  LTaxAmount := 0;
  for LTotal in FTaxTotal do
    LTaxAmount := LTaxAmount + LTotal.TaxAmount;
  CompareTotal(AIssues, 'TaxTotal.TaxAmount', LTaxAmount, LTotals.TaxAmount);
end;

function TUblInvoice.Validate: TArray<TUblIssue>;
var
  LIssues: TList<TUblIssue>;
begin
  LIssues := TList<TUblIssue>.Create;
  try
    CheckRequired(LIssues, '');
    ValidateHeader(LIssues);
    ValidateScenario(LIssues);
    ValidateCodes(LIssues);
    ValidateUnits(LIssues);
    ValidateParty(LIssues, FAccountingSupplierParty, 'AccountingSupplierParty');
    ValidateParty(LIssues, FAccountingCustomerParty, 'AccountingCustomerParty');
    ValidateParty(LIssues, FBuyerCustomerParty, 'BuyerCustomerParty');
    ValidateDecimals(LIssues);
    ValidateLines(LIssues);
    ValidateTotals(LIssues);
    Result := LIssues.ToArray;
  finally
    LIssues.Free;
  end;
end;

end.
