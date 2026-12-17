unit rad.ebelge.invoice.Tests;

{ e-Belge phases 2 and 3. Reading: every GİB invoice sample is read and compared, field by field, with an
  independent flat dump made by ebelge_expected.py (Python ElementTree, not OmniXML). Writing: every sample
  is written again, checked against the GİB XSD and read back to the same dump. The samples, the XSD set
  and the dump live in src\test\data\ebelge, outside git; prepare_samples.ps1 fills the folder.
  Spec: docs/specs/e-belge/faz1-ubl-model.md section 6, faz3-ubl-yazma.md, karar-belgesi.md section 7. }

interface

uses
  DUnitX.TestFramework,
  System.SysUtils, System.Classes, System.Generics.Collections,
  rad.ebelge;

type
  /// <summary>Flattens a TUblInvoice into the key names ebelge_expected.py uses; defaults are left out.</summary>
  TUblModelDump = class
  private
    FValues: TDictionary<string, string>;
    procedure Put(const AKey, AValue: string);
    procedure Str(const AKey, AValue: string);
    procedure Amount(const AKey: string; AValue: Currency);
    procedure Number(const AKey: string; AValue: Double);
    procedure OptAmount(const AKey: string; const AValue: TUblOptAmount);
    procedure OptNumber(const AKey: string; const AValue: TUblOptNumber);
    procedure Date(const AKey: string; AValue: TDate);
    procedure Bool(const AKey: string; AValue: Boolean);
    function List(const AKey: string; ACount: Integer): Boolean;
    procedure Texts(const AKey: string; AList: TList<string>);
    procedure Ids(const AKey: string; AList: TList<TUblId>);
    procedure Address(const K: string; A: TUblAddress);
    procedure Contact(const K: string; C: TUblContact);
    procedure FinancialAccount(const K: string; F: TUblFinancialAccount);
    procedure Attachment(const K: string; A: TUblAttachment);
    procedure DocumentReference(const K: string; R: TUblDocumentReference);
    procedure DocumentReferences(const K: string; L: TObjectList<TUblDocumentReference>);
    procedure BillingReferences(const K: string; L: TObjectList<TUblBillingReference>);
    procedure Period(const K: string; P: TUblPeriod);
    procedure ExchangeRate(const K: string; R: TUblExchangeRate);
    procedure AllowanceCharges(const K: string; L: TObjectList<TUblAllowanceCharge>);
    procedure TaxSubtotal(const K: string; S: TUblTaxSubtotal);
    procedure TaxTotal(const K: string; T: TUblTaxTotal);
    procedure TaxTotals(const K: string; L: TObjectList<TUblTaxTotal>);
    procedure MonetaryTotal(const K: string; M: TUblMonetaryTotal);
    procedure PaymentMeans(const K: string; L: TObjectList<TUblPaymentMeans>);
    procedure PaymentTerms(const K: string; P: TUblPaymentTerms);
    procedure Signatures(const K: string; L: TObjectList<TUblSignature>);
    procedure Person(const K: string; P: TUblPerson);
    procedure LegalEntities(const K: string; L: TObjectList<TUblPartyLegalEntity>);
    procedure Party(const K: string; P: TUblParty);
    procedure Shipment(const K: string; S: TUblShipment);
    procedure Deliveries(const K: string; L: TObjectList<TUblDelivery>);
    procedure Item(const K: string; I: TUblItem);
    procedure OrderReference(const K: string; R: TUblOrderReference);
    procedure Line(const K: string; L: TUblInvoiceLine);
    procedure Header(AInvoice: TUblInvoice);
  public
    constructor Create(AInvoice: TUblInvoice);
    destructor Destroy; override;
    property Values: TDictionary<string, string> read FValues;
  end;

  [TestFixture]
  TUblReadSampleTests = class
  private
    class function SampleFolder: string; static;
    class function LoadExpected(const AFile: string): TDictionary<string, string>; static;
    class function Compare(AExpected, AActual: TDictionary<string, string>): string; static;
    class function LoadSample(AInvoice: TUblInvoice; const AFile: string): TArray<string>; static;
  public
    [Test] procedure SampleFolder_HoldsExactlyTheListedSamples;
    [Test]
    [NamedTestCase('1_TEMEL_FATURA', '1_TEMEL_FATURA.xml')]
    [NamedTestCase('2_TICARI_FATURA', '2_TICARI_FATURA.xml')]
    [NamedTestCase('3_TICARI_FATURA', '3_TICARI_FATURA.xml')]
    [NamedTestCase('6_TEMEL_FATURA_KDV_SIFIR', '6_TEMEL_FATURA_KDV_SIFIR.xml')]
    [NamedTestCase('7_TEMEL_FATURA_IADE', '7_TEMEL_FATURA_IADE.xml')]
    [NamedTestCase('7_TICARI_FATURA', '7_TICARI_FATURA.xml')]
    [NamedTestCase('HASTANE', 'HASTANE.xml')]
    [NamedTestCase('HKS-Ornek1', 'HKS-Ornek1.xml')]
    [NamedTestCase('HKS-Ornek2', 'HKS-Ornek2.xml')]
    [NamedTestCase('IDIS_Fatura', 'IDIS_Fatura.xml')]
    [NamedTestCase('IHRACAT', 'IHRACAT.xml')]
    [NamedTestCase('ISTISNA-1', 'ISTISNA-1.xml')]
    [NamedTestCase('ISTISNA-2', 'ISTISNA-2.xml')]
    [NamedTestCase('IadeFaturasiOrnegi', 'IadeFaturasiOrnegi.xml')]
    [NamedTestCase('OTV', 'OTV.xml')]
    [NamedTestCase('OZELMATRAH', 'OZELMATRAH.xml')]
    [NamedTestCase('SARJ', 'SARJ.xml')]
    [NamedTestCase('SARJANLIK', 'SARJANLIK.xml')]
    [NamedTestCase('TEKNOLOJI_DESTEK', 'TEKNOLOJI_DESTEK.xml')]
    [NamedTestCase('TEVKIFAT', 'TEVKIFAT.xml')]
    [NamedTestCase('TemelFaturaOrnegi', 'TemelFaturaOrnegi.xml')]
    [NamedTestCase('TicariFaturaOrnegi', 'TicariFaturaOrnegi.xml')]
    [NamedTestCase('YOLCUBERABER', 'YOLCUBERABER.xml')]
    [NamedTestCase('YTB_Iade_EArsiv', 'YTB_Iade_EArsıv.xml')]
    [NamedTestCase('YTB_Iade_Efatura', 'YTB_Iade_Efatura.xml')]
    [NamedTestCase('YTB_Iade_Istisna_EArsiv', 'YTB_Iade_Istısna_EArsıv.xml')]
    [NamedTestCase('YTB_Iade_Istisna_Efatura', 'YTB_Iade_Istısna_Efatura.xml')]
    [NamedTestCase('YTB_Istisna_EArsiv', 'YTB_Istisna_EArsıv.xml')]
    [NamedTestCase('YTB_Istisna_Efatura', 'YTB_Istisna_Efatura.xml')]
    [NamedTestCase('YTB_Satis_EArsiv', 'YTB_Satıs_EArşiv.xml')]
    [NamedTestCase('YTB_Satis_Efatura', 'YTB_Satıs_Efatura.xml')]
    [NamedTestCase('YTB_TevkifatIade_EArsiv', 'YTB_TevkıfatIade_EArşiv.xml')]
    [NamedTestCase('YTB_TevkifatIade_Efatura', 'YTB_TevkıfatIade_Efatura.xml')]
    [NamedTestCase('YTB_Tevkifat_EArsiv', 'YTB_Tevkıfat_EArşiv.xml')]
    [NamedTestCase('YTB_Tevkifat_Efatura', 'YTB_Tevkıfat_Efatura.xml')]
    procedure LoadFromXml_Sample_NoWarningsAndMatchesOracle(const AFile: string);
    [Test] procedure LoadFromXml_Tevkifat_ReadsWithholding;
    [Test] procedure LoadFromXml_Ihracat_ReadsBuyerAndCustomsCode;
    [Test] procedure LoadFromXml_Otv_ReadsPerUnitAmountAndTwoTaxes;
  end;

  [TestFixture]
  TUblReaderTests = class
  public
    [Test] procedure LoadFromXml_Whitespace_IsKeptAsWritten;
    [Test] procedure LoadFromXml_OtherCurrencyID_Warns;
    [Test] procedure LoadFromXml_SameOrMissingCurrencyID_NoWarning;
    [Test] procedure LoadFromXml_BadNumber_WarnsAndKeepsReading;
    [Test] procedure LoadFromXml_UnknownElement_Warns;
    [Test] procedure LoadFromXml_NotWellFormed_RaisesAndKeepsModel;
    [Test] procedure LoadFromXml_OtherRoot_Raises;
    [Test] procedure LoadFromXml_DefaultDOMVendor_Untouched;
    [Test] procedure LoadFromXml_Bytes_SameAsUtf8String;
    [Test] procedure LoadFromXml_EmptyBytes_Raises;
    [Test] procedure LoadFromXml_NotUtf8_RaisesUblError;
    [Test] procedure Clear_CurrencyCodes_AreReset;
  end;

  /// <summary>Phase 3: writing. Every written invoice passes the GİB XSD (rad.ebelge.xsd) and reads back as
  /// the oracle; the written files also go to data\ebelge\written for ebelge_compare.py.</summary>
  [TestFixture]
  TUblWriteTests = class
  private
    FComResult: HResult;
    class procedure SaveWritten(const AName: string; const AXml: UTF8String); static;
    class procedure SaveModel(const AName: string; ADump: TUblModelDump); static;
    class function RoundTrip(const AFile: string): string; static;
    class function Reread(const AFile: string; const AXml: UTF8String): string; static;
    class procedure AddSignature(AInvoice: TUblInvoice); static;
    class function HandBuiltXml: UTF8String; static;
  public
    // Shared with rad.ebelge.edm.Tests (Faz 5): one valid hand-built invoice and the XSD folder.
    class function DataFolder(const AName: string): string; static;
    class function SchemaFolder: string; static;
    class procedure BuildInvoice(AInvoice: TUblInvoice); static;
    [SetupFixture] procedure SetupFixture;
    [TearDownFixture] procedure TearDownFixture;
    [Test] procedure ToXml_EverySample_PassesXsdAndRereadsAsTheOracle;
    [Test] procedure ToXml_HandBuilt_PassesValidateXsdAndRereadsSame;
    [Test] procedure ToXml_HandBuilt_WritesTheOutOfSampleFields;
    [Test] procedure ToXml_TaxExchangeRate_PassesXsdAndRereadsSame;
    [Test] procedure ToXml_BillingReferenceWithAdditional_PassesXsdAndRereadsSame;
    [Test] procedure SchemaValidate_MissingAndBadElements_ReportsEach;
    [Test] procedure SchemaValidate_NotWellFormed_ReportsParseError;
    [Test] procedure SchemaValidate_NoSchemaFolder_Raises;
    [Test] procedure SchemaValidate_SignedExtension_KeptAsIs;
    [Test] procedure Validate_UnknownUnitCode_Warns;
    [Test] procedure Validate_EmptyLineUnitCode_Errors;
    [Test] procedure Validate_UnknownWeightUnitCode_Warns;
    [Test] procedure Validate_SampleWithoutUnitCode_ErrorsLikeSchematron;
  end;

implementation

uses
  System.IOUtils, System.Math, System.Hash, Xml.xmldom, Winapi.ActiveX, rad.ebelge.xsd;

const
  CSampleCount = 35;
  CHead = '<?xml version="1.0" encoding="UTF-8"?>' +
    '<Invoice xmlns="urn:oasis:names:specification:ubl:schema:xsd:Invoice-2" ' +
    'xmlns:cac="urn:oasis:names:specification:ubl:schema:xsd:CommonAggregateComponents-2" ' +
    'xmlns:cbc="urn:oasis:names:specification:ubl:schema:xsd:CommonBasicComponents-2">' +
    '<cbc:DocumentCurrencyCode>TRY</cbc:DocumentCurrencyCode>';
  CTail = '</Invoice>';

function Key(const AKey: string; AIndex: Integer): string;
begin
  Result := Format('%s[%d]', [AKey, AIndex]);
end;

/// <summary>Reverses ebelge_expected.py's escape: \\ \t \n \r.</summary>
function Unescape(const AValue: string): string;
var
  I: Integer;
  LBuilder: TStringBuilder;
begin
  LBuilder := TStringBuilder.Create;
  try
    I := 1;
    while I <= Length(AValue) do
    begin
      if (AValue[I] = '\') and (I < Length(AValue)) then
      begin
        Inc(I);
        case AValue[I] of
          't': LBuilder.Append(#9);
          'n': LBuilder.Append(#10);
          'r': LBuilder.Append(#13);
        else
          LBuilder.Append(AValue[I]);
        end;
      end
      else
        LBuilder.Append(AValue[I]);
      Inc(I);
    end;
    Result := LBuilder.ToString;
  finally
    LBuilder.Free;
  end;
end;

function Load(AInvoice: TUblInvoice; const ABody: string): TArray<string>;
begin
  Result := AInvoice.LoadFromXml(UTF8String(CHead + ABody + CTail));
end;

{ TUblModelDump }

constructor TUblModelDump.Create(AInvoice: TUblInvoice);
begin
  inherited Create;
  FValues := TDictionary<string, string>.Create;
  Header(AInvoice);
end;

destructor TUblModelDump.Destroy;
begin
  FValues.Free;
  inherited;
end;

procedure TUblModelDump.Put(const AKey, AValue: string);
begin
  FValues.AddOrSetValue(AKey, AValue);
end;

procedure TUblModelDump.Str(const AKey, AValue: string);
begin
  if AValue <> '' then
    Put(AKey, AValue);
end;

procedure TUblModelDump.Amount(const AKey: string; AValue: Currency);
begin
  if AValue <> 0 then
    Put(AKey, CurrToStr(AValue, TFormatSettings.Invariant));
end;

procedure TUblModelDump.Number(const AKey: string; AValue: Double);
begin
  if AValue <> 0 then
    Put(AKey, FloatToStr(AValue, TFormatSettings.Invariant));
end;

procedure TUblModelDump.OptAmount(const AKey: string; const AValue: TUblOptAmount);
begin
  if AValue.Assigned then
    Put(AKey, CurrToStr(AValue.Value, TFormatSettings.Invariant));
end;

procedure TUblModelDump.OptNumber(const AKey: string; const AValue: TUblOptNumber);
begin
  if AValue.Assigned then
    Put(AKey, FloatToStr(AValue.Value, TFormatSettings.Invariant));
end;

procedure TUblModelDump.Date(const AKey: string; AValue: TDate);
begin
  if AValue <> 0 then
    Put(AKey, TUblMath.DateText(AValue));
end;

procedure TUblModelDump.Bool(const AKey: string; AValue: Boolean);
begin
  if AValue then
    Put(AKey, 'true');
end;

function TUblModelDump.List(const AKey: string; ACount: Integer): Boolean;
begin
  Result := ACount > 0;
  if Result then
    Put(AKey + '.Count', IntToStr(ACount));
end;

procedure TUblModelDump.Texts(const AKey: string; AList: TList<string>);
var
  I: Integer;
begin
  List(AKey, AList.Count);
  for I := 0 to AList.Count - 1 do
    Put(Key(AKey, I), AList[I]);
end;

procedure TUblModelDump.Ids(const AKey: string; AList: TList<TUblId>);
var
  I: Integer;
begin
  List(AKey, AList.Count);
  for I := 0 to AList.Count - 1 do
  begin
    Str(Key(AKey, I) + '.Value', AList[I].Value);
    Str(Key(AKey, I) + '.SchemeID', AList[I].SchemeID);
  end;
end;

procedure TUblModelDump.Address(const K: string; A: TUblAddress);
begin
  if not A.HasData then
    Exit;
  Str(K + '.ID', A.ID);
  Str(K + '.Room', A.Room);
  Str(K + '.StreetName', A.StreetName);
  Str(K + '.BlockName', A.BlockName);
  Str(K + '.BuildingName', A.BuildingName);
  Str(K + '.BuildingNumber', A.BuildingNumber);
  Str(K + '.CitySubdivisionName', A.CitySubdivisionName);
  Str(K + '.CityName', A.CityName);
  Str(K + '.PostalZone', A.PostalZone);
  Str(K + '.Region', A.Region);
  Str(K + '.District', A.District);
  Str(K + '.Country', A.Country);
  Str(K + '.CountryCode', A.CountryCode);
end;

procedure TUblModelDump.Contact(const K: string; C: TUblContact);
begin
  Str(K + '.Telephone', C.Telephone);
  Str(K + '.Telefax', C.Telefax);
  Str(K + '.ElectronicMail', C.ElectronicMail);
  Str(K + '.Note', C.Note);
end;

procedure TUblModelDump.FinancialAccount(const K: string; F: TUblFinancialAccount);
begin
  Str(K + '.ID', F.ID);
  Str(K + '.CurrencyCode', F.CurrencyCode);
  Str(K + '.PaymentNote', F.PaymentNote);
  Str(K + '.FinancialInstitutionBranch', F.FinancialInstitutionBranch);
  Str(K + '.FinancialInstitution', F.FinancialInstitution);
end;

procedure TUblModelDump.Attachment(const K: string; A: TUblAttachment);
var
  LHash: THashMD5;
begin
  if A.EmbeddedDocumentBinaryObject <> '' then
  begin
    Put(K + '.EmbeddedDocumentBinaryObject.Length', IntToStr(Length(A.EmbeddedDocumentBinaryObject)));
    LHash := THashMD5.Create;
    LHash.Update(TEncoding.UTF8.GetBytes(A.EmbeddedDocumentBinaryObject));
    Put(K + '.EmbeddedDocumentBinaryObject.MD5', LHash.HashAsString);
  end;
  Str(K + '.MimeCode', A.MimeCode);
  Str(K + '.EncodingCode', A.EncodingCode);
  Str(K + '.CharacterSetCode', A.CharacterSetCode);
  Str(K + '.Filename', A.Filename);
end;

procedure TUblModelDump.DocumentReference(const K: string; R: TUblDocumentReference);
begin
  Str(K + '.ID', R.ID);
  Str(K + '.IDSchemeID', R.IDSchemeID);
  Date(K + '.IssueDate', R.IssueDate);
  Str(K + '.DocumentTypeCode', R.DocumentTypeCode);
  Str(K + '.DocumentType', R.DocumentType);
  Texts(K + '.DocumentDescription', R.DocumentDescription);
  if R.Attachment.HasData then
    Attachment(K + '.Attachment', R.Attachment);
  if R.IssuerParty.HasData then
    Party(K + '.IssuerParty', R.IssuerParty);
end;

procedure TUblModelDump.DocumentReferences(const K: string; L: TObjectList<TUblDocumentReference>);
var
  I: Integer;
begin
  List(K, L.Count);
  for I := 0 to L.Count - 1 do
    DocumentReference(Key(K, I), L[I]);
end;

procedure TUblModelDump.BillingReferences(const K: string; L: TObjectList<TUblBillingReference>);
var
  I: Integer;
begin
  List(K, L.Count);
  for I := 0 to L.Count - 1 do
  begin
    if L[I].InvoiceDocumentReference.HasData then
      DocumentReference(Key(K, I) + '.InvoiceDocumentReference', L[I].InvoiceDocumentReference);
    if L[I].AdditionalDocumentReference.HasData then
      DocumentReference(Key(K, I) + '.AdditionalDocumentReference', L[I].AdditionalDocumentReference);
  end;
end;

procedure TUblModelDump.Period(const K: string; P: TUblPeriod);
begin
  Date(K + '.StartDate', P.StartDate);
  Str(K + '.StartTime', P.StartTime);
  Date(K + '.EndDate', P.EndDate);
  Str(K + '.EndTime', P.EndTime);
end;

procedure TUblModelDump.ExchangeRate(const K: string; R: TUblExchangeRate);
begin
  Str(K + '.SourceCurrencyCode', R.SourceCurrencyCode);
  Str(K + '.TargetCurrencyCode', R.TargetCurrencyCode);
  Number(K + '.CalculationRate', R.CalculationRate);
end;

procedure TUblModelDump.AllowanceCharges(const K: string; L: TObjectList<TUblAllowanceCharge>);
var
  I: Integer;
begin
  List(K, L.Count);
  for I := 0 to L.Count - 1 do
  begin
    Bool(Key(K, I) + '.ChargeIndicator', L[I].ChargeIndicator);
    Str(Key(K, I) + '.AllowanceChargeReason', L[I].AllowanceChargeReason);
    OptNumber(Key(K, I) + '.MultiplierFactorNumeric', L[I].MultiplierFactorNumeric);
    OptNumber(Key(K, I) + '.SequenceNumeric', L[I].SequenceNumeric);
    Amount(Key(K, I) + '.Amount', L[I].Amount);
    OptAmount(Key(K, I) + '.BaseAmount', L[I].BaseAmount);
  end;
end;

procedure TUblModelDump.TaxSubtotal(const K: string; S: TUblTaxSubtotal);
begin
  OptAmount(K + '.TaxableAmount', S.TaxableAmount);
  Amount(K + '.TaxAmount', S.TaxAmount);
  OptNumber(K + '.CalculationSequenceNumeric', S.CalculationSequenceNumeric);
  OptNumber(K + '.Percent', S.Percent);
  OptAmount(K + '.PerUnitAmount', S.PerUnitAmount);
  Str(K + '.TaxExemptionReasonCode', S.TaxExemptionReasonCode);
  Str(K + '.TaxExemptionReason', S.TaxExemptionReason);
  Str(K + '.TaxSchemeName', S.TaxSchemeName);
  Str(K + '.TaxTypeCode', S.TaxTypeCode);
end;

procedure TUblModelDump.TaxTotal(const K: string; T: TUblTaxTotal);
var
  I: Integer;
begin
  Amount(K + '.TaxAmount', T.TaxAmount);
  List(K + '.TaxSubtotal', T.TaxSubtotal.Count);
  for I := 0 to T.TaxSubtotal.Count - 1 do
    TaxSubtotal(Key(K + '.TaxSubtotal', I), T.TaxSubtotal[I]);
end;

procedure TUblModelDump.TaxTotals(const K: string; L: TObjectList<TUblTaxTotal>);
var
  I: Integer;
begin
  List(K, L.Count);
  for I := 0 to L.Count - 1 do
    TaxTotal(Key(K, I), L[I]);
end;

procedure TUblModelDump.MonetaryTotal(const K: string; M: TUblMonetaryTotal);
begin
  Amount(K + '.LineExtensionAmount', M.LineExtensionAmount);
  Amount(K + '.TaxExclusiveAmount', M.TaxExclusiveAmount);
  Amount(K + '.TaxInclusiveAmount', M.TaxInclusiveAmount);
  Amount(K + '.PayableAmount', M.PayableAmount);
  OptAmount(K + '.AllowanceTotalAmount', M.AllowanceTotalAmount);
  OptAmount(K + '.ChargeTotalAmount', M.ChargeTotalAmount);
  OptAmount(K + '.PayableRoundingAmount', M.PayableRoundingAmount);
end;

procedure TUblModelDump.PaymentMeans(const K: string; L: TObjectList<TUblPaymentMeans>);
var
  I: Integer;
begin
  List(K, L.Count);
  for I := 0 to L.Count - 1 do
  begin
    Str(Key(K, I) + '.PaymentMeansCode', L[I].PaymentMeansCode);
    Date(Key(K, I) + '.PaymentDueDate', L[I].PaymentDueDate);
    if L[I].PayeeFinancialAccount.HasData then
      FinancialAccount(Key(K, I) + '.PayeeFinancialAccount', L[I].PayeeFinancialAccount);
  end;
end;

procedure TUblModelDump.PaymentTerms(const K: string; P: TUblPaymentTerms);
begin
  Str(K + '.Note', P.Note);
  Date(K + '.PaymentDueDate', P.PaymentDueDate);
end;

procedure TUblModelDump.Signatures(const K: string; L: TObjectList<TUblSignature>);
var
  I: Integer;
begin
  List(K, L.Count);
  for I := 0 to L.Count - 1 do
  begin
    Str(Key(K, I) + '.ID', L[I].ID);
    Str(Key(K, I) + '.IDSchemeID', L[I].IDSchemeID);
    if L[I].SignatoryParty.HasData then
      Party(Key(K, I) + '.SignatoryParty', L[I].SignatoryParty);
    Str(Key(K, I) + '.ExternalReferenceURI', L[I].ExternalReferenceURI);
  end;
end;

procedure TUblModelDump.Person(const K: string; P: TUblPerson);
begin
  Str(K + '.FirstName', P.FirstName);
  Str(K + '.FamilyName', P.FamilyName);
  Str(K + '.Title', P.Title);
  Str(K + '.MiddleName', P.MiddleName);
  Str(K + '.NationalityID', P.NationalityID);
  if P.FinancialAccount.HasData then
    FinancialAccount(K + '.FinancialAccount', P.FinancialAccount);
  if P.IdentityDocumentReference.HasData then
    DocumentReference(K + '.IdentityDocumentReference', P.IdentityDocumentReference);
end;

procedure TUblModelDump.LegalEntities(const K: string; L: TObjectList<TUblPartyLegalEntity>);
var
  I, J: Integer;
  LScheme: TUblCorporateRegistrationScheme;
begin
  List(K, L.Count);
  for I := 0 to L.Count - 1 do
  begin
    Str(Key(K, I) + '.RegistrationName', L[I].RegistrationName);
    Str(Key(K, I) + '.CompanyID', L[I].CompanyID);
    LScheme := L[I].CorporateRegistrationScheme;
    if LScheme.HasData then
    begin
      Str(Key(K, I) + '.CorporateRegistrationScheme.ID', LScheme.ID);
      Str(Key(K, I) + '.CorporateRegistrationScheme.Name', LScheme.Name);
      List(Key(K, I) + '.CorporateRegistrationScheme.JurisdictionRegionAddress', LScheme.JurisdictionRegionAddress.Count);
      for J := 0 to LScheme.JurisdictionRegionAddress.Count - 1 do
        Address(Key(Key(K, I) + '.CorporateRegistrationScheme.JurisdictionRegionAddress', J),
          LScheme.JurisdictionRegionAddress[J]);
    end;
    if L[I].HeadOfficeParty.HasData then
      Party(Key(K, I) + '.HeadOfficeParty', L[I].HeadOfficeParty);
  end;
end;

procedure TUblModelDump.Party(const K: string; P: TUblParty);
begin
  if not P.HasData then
    Exit;
  Str(K + '.WebsiteURI', P.WebsiteURI);
  Ids(K + '.PartyIdentification', P.PartyIdentification);
  Str(K + '.PartyName', P.PartyName);
  Address(K + '.PostalAddress', P.PostalAddress);
  Str(K + '.PartyTaxScheme', P.PartyTaxScheme);
  LegalEntities(K + '.PartyLegalEntity', P.PartyLegalEntity);
  if P.Contact.HasData then
    Contact(K + '.Contact', P.Contact);
  if P.Person.HasData then
    Person(K + '.Person', P.Person);
  Party(K + '.AgentParty', P.AgentParty);
end;

procedure TUblModelDump.Shipment(const K: string; S: TUblShipment);
var
  I, J: Integer;
  LUnit: TUblTransportHandlingUnit;
begin
  Str(K + '.ID', S.ID);
  OptNumber(K + '.GrossWeightMeasure', S.GrossWeightMeasure);
  Str(K + '.GrossWeightMeasureUnitCode', S.GrossWeightMeasureUnitCode);
  OptNumber(K + '.NetWeightMeasure', S.NetWeightMeasure);
  Str(K + '.NetWeightMeasureUnitCode', S.NetWeightMeasureUnitCode);
  OptNumber(K + '.TotalTransportHandlingUnitQuantity', S.TotalTransportHandlingUnitQuantity);
  OptAmount(K + '.InsuranceValueAmount', S.InsuranceValueAmount);
  OptAmount(K + '.DeclaredForCarriageValueAmount', S.DeclaredForCarriageValueAmount);
  Texts(K + '.GoodsItem', S.GoodsItem);
  Texts(K + '.ShipmentStage', S.ShipmentStage);
  List(K + '.TransportHandlingUnit', S.TransportHandlingUnit.Count);
  for I := 0 to S.TransportHandlingUnit.Count - 1 do
  begin
    LUnit := S.TransportHandlingUnit[I];
    List(Key(K + '.TransportHandlingUnit', I) + '.ActualPackage', LUnit.ActualPackage.Count);
    for J := 0 to LUnit.ActualPackage.Count - 1 do
    begin
      Str(Key(Key(K + '.TransportHandlingUnit', I) + '.ActualPackage', J) + '.ID', LUnit.ActualPackage[J].ID);
      OptNumber(Key(Key(K + '.TransportHandlingUnit', I) + '.ActualPackage', J) + '.Quantity',
        LUnit.ActualPackage[J].Quantity);
      Str(Key(Key(K + '.TransportHandlingUnit', I) + '.ActualPackage', J) + '.PackagingTypeCode',
        LUnit.ActualPackage[J].PackagingTypeCode);
    end;
  end;
end;

procedure TUblModelDump.Deliveries(const K: string; L: TObjectList<TUblDelivery>);
var
  I: Integer;
begin
  List(K, L.Count);
  for I := 0 to L.Count - 1 do
  begin
    Address(Key(K, I) + '.DeliveryAddress', L[I].DeliveryAddress);
    Party(Key(K, I) + '.CarrierParty', L[I].CarrierParty);
    Ids(Key(K, I) + '.DeliveryTerms', L[I].DeliveryTerms);
    if L[I].Shipment.HasData then
      Shipment(Key(K, I) + '.Shipment', L[I].Shipment);
  end;
end;

procedure TUblModelDump.Item(const K: string; I: TUblItem);
var
  J: Integer;
begin
  Str(K + '.Description', I.Description);
  Str(K + '.Name', I.Name);
  Str(K + '.BrandName', I.BrandName);
  Str(K + '.ModelName', I.ModelName);
  Str(K + '.BuyersItemIdentification', I.BuyersItemIdentification);
  Str(K + '.SellersItemIdentification', I.SellersItemIdentification);
  Ids(K + '.AdditionalItemIdentification', I.AdditionalItemIdentification);
  Texts(K + '.CommodityClassification', I.CommodityClassification);
  List(K + '.ItemInstance', I.ItemInstance.Count);
  for J := 0 to I.ItemInstance.Count - 1 do
  begin
    Str(Key(K + '.ItemInstance', J) + '.ProductTraceID', I.ItemInstance[J].ProductTraceID);
    Str(Key(K + '.ItemInstance', J) + '.SerialID', I.ItemInstance[J].SerialID);
  end;
end;

procedure TUblModelDump.OrderReference(const K: string; R: TUblOrderReference);
begin
  Str(K + '.ID', R.ID);
  Str(K + '.SalesOrderID', R.SalesOrderID);
  Date(K + '.IssueDate', R.IssueDate);
  Str(K + '.OrderTypeCode', R.OrderTypeCode);
end;

procedure TUblModelDump.Line(const K: string; L: TUblInvoiceLine);
begin
  Str(K + '.ID', L.ID);
  Texts(K + '.Note', L.Note);
  Number(K + '.InvoicedQuantity', L.InvoicedQuantity);
  Str(K + '.InvoicedQuantityUnitCode', L.InvoicedQuantityUnitCode);
  Amount(K + '.LineExtensionAmount', L.LineExtensionAmount);
  Texts(K + '.OrderLineReference', L.OrderLineReference);
  Deliveries(K + '.Delivery', L.Delivery);
  AllowanceCharges(K + '.AllowanceCharge', L.AllowanceCharge);
  if L.TaxTotal.HasData then
    TaxTotal(K + '.TaxTotal', L.TaxTotal);
  TaxTotals(K + '.WithholdingTaxTotal', L.WithholdingTaxTotal);
  if L.Item.HasData then
    Item(K + '.Item', L.Item);
  Number(K + '.Price', L.Price);
end;

procedure TUblModelDump.Header(AInvoice: TUblInvoice);
var
  I: Integer;
begin
  Str('UBLVersionID', AInvoice.UBLVersionID);
  Str('CustomizationID', AInvoice.CustomizationID);
  Str('ProfileID', AInvoice.ProfileID);
  Str('ID', AInvoice.ID);
  Bool('CopyIndicator', AInvoice.CopyIndicator);
  Str('UUID', AInvoice.UUID);
  Date('IssueDate', AInvoice.IssueDate);
  Str('IssueTime', AInvoice.IssueTime);
  Str('InvoiceTypeCode', AInvoice.InvoiceTypeCode);
  Texts('Note', AInvoice.Note);
  Str('DocumentCurrencyCode', AInvoice.DocumentCurrencyCode);
  Str('TaxCurrencyCode', AInvoice.TaxCurrencyCode);
  Str('PricingCurrencyCode', AInvoice.PricingCurrencyCode);
  Str('PaymentCurrencyCode', AInvoice.PaymentCurrencyCode);
  Str('PaymentAlternativeCurrencyCode', AInvoice.PaymentAlternativeCurrencyCode);
  Number('LineCountNumeric', AInvoice.LineCountNumeric);
  if AInvoice.InvoicePeriod.HasData then
    Period('InvoicePeriod', AInvoice.InvoicePeriod);
  if AInvoice.OrderReference.HasData then
    OrderReference('OrderReference', AInvoice.OrderReference);
  BillingReferences('BillingReference', AInvoice.BillingReference);
  DocumentReferences('DespatchDocumentReference', AInvoice.DespatchDocumentReference);
  DocumentReferences('OriginatorDocumentReference', AInvoice.OriginatorDocumentReference);
  DocumentReferences('ContractDocumentReference', AInvoice.ContractDocumentReference);
  DocumentReferences('AdditionalDocumentReference', AInvoice.AdditionalDocumentReference);
  Signatures('Signature', AInvoice.Signature);
  Party('AccountingSupplierParty', AInvoice.AccountingSupplierParty);
  Party('AccountingCustomerParty', AInvoice.AccountingCustomerParty);
  Party('BuyerCustomerParty', AInvoice.BuyerCustomerParty);
  Party('TaxRepresentativeParty', AInvoice.TaxRepresentativeParty);
  Deliveries('Delivery', AInvoice.Delivery);
  PaymentMeans('PaymentMeans', AInvoice.PaymentMeans);
  if AInvoice.PaymentTerms.HasData then
    PaymentTerms('PaymentTerms', AInvoice.PaymentTerms);
  AllowanceCharges('AllowanceCharge', AInvoice.AllowanceCharge);
  if AInvoice.TaxExchangeRate.HasData then
    ExchangeRate('TaxExchangeRate', AInvoice.TaxExchangeRate);
  if AInvoice.PricingExchangeRate.HasData then
    ExchangeRate('PricingExchangeRate', AInvoice.PricingExchangeRate);
  if AInvoice.PaymentAlternativeExchangeRate.HasData then
    ExchangeRate('PaymentAlternativeExchangeRate', AInvoice.PaymentAlternativeExchangeRate);
  TaxTotals('TaxTotal', AInvoice.TaxTotal);
  TaxTotals('WithholdingTaxTotal', AInvoice.WithholdingTaxTotal);
  if AInvoice.LegalMonetaryTotal.HasData then
    MonetaryTotal('LegalMonetaryTotal', AInvoice.LegalMonetaryTotal);
  List('InvoiceLine', AInvoice.InvoiceLine.Count);
  for I := 0 to AInvoice.InvoiceLine.Count - 1 do
    Line(Key('InvoiceLine', I), AInvoice.InvoiceLine[I]);
end;

{ TUblReadSampleTests }

class function TUblReadSampleTests.SampleFolder: string;
begin
  // The runner sits in src\test\scratch\rad_ebelge\bin(64).
  Result := TPath.GetFullPath(TPath.Combine(ExtractFilePath(ParamStr(0)), '..\..\..\data\ebelge\gib'));
  if not TFile.Exists(TPath.Combine(Result, 'expected.tsv')) then
    Assert.Fail('GİB örnekleri yok: src\test\scratch\rad_ebelge\prepare_samples.ps1 -Package <paket> ' +
      'çalıştırın (' + Result + ')');
end;

class function TUblReadSampleTests.LoadExpected(const AFile: string): TDictionary<string, string>;
var
  LLine: string;
  LParts: TArray<string>;
  LValue: string;
begin
  Result := TDictionary<string, string>.Create;
  for LLine in TFile.ReadAllLines(TPath.Combine(SampleFolder, 'expected.tsv'), TEncoding.UTF8) do
  begin
    LParts := LLine.Split([#9]);
    if (Length(LParts) <> 4) or (LParts[0] <> AFile) then
      Continue;
    LValue := Unescape(LParts[3]);
    Result.Add(LParts[1], LParts[2] + ':' + LValue);
  end;
end;

class function TUblReadSampleTests.Compare(AExpected, AActual: TDictionary<string, string>): string;
var
  LPair: TPair<string, string>;
  LKind, LWant, LGot: string;
  LWantNum, LGotNum: Double;
  LDiffs: TStringList;
begin
  LDiffs := TStringList.Create;
  try
    for LPair in AExpected do
    begin
      LKind := Copy(LPair.Value, 1, 1);
      LWant := Copy(LPair.Value, 3, MaxInt);
      if not AActual.TryGetValue(LPair.Key, LGot) then
        LDiffs.Add(Format('%s: model boş, beklenen [%s]', [LPair.Key, LWant]))
      else if (LKind = 'N') and TryStrToFloat(LWant, LWantNum, TFormatSettings.Invariant) and
        TryStrToFloat(LGot, LGotNum, TFormatSettings.Invariant) then
      begin
        if not SameValue(LWantNum, LGotNum, 1E-9 * Max(1, Abs(LWantNum))) then
          LDiffs.Add(Format('%s: [%s] <> beklenen [%s]', [LPair.Key, LGot, LWant]));
      end
      else if LGot <> LWant then
        LDiffs.Add(Format('%s: [%s] <> beklenen [%s]', [LPair.Key, LGot, LWant]));
    end;
    for LPair in AActual do
      if not AExpected.ContainsKey(LPair.Key) then
        LDiffs.Add(Format('%s: modelde fazla [%s]', [LPair.Key, LPair.Value]));
    LDiffs.Sort;
    Result := LDiffs.Text;
  finally
    LDiffs.Free;
  end;
end;

class function TUblReadSampleTests.LoadSample(AInvoice: TUblInvoice; const AFile: string): TArray<string>;
var
  LBytes: TBytes;
  LXml: UTF8String;
begin
  // Copy, never cast: UTF8String(TBytes) reads the array's length field as a string's, which happens
  // to work on Win32 and yields an empty string on Win64 (measured in this test).
  LBytes := TFile.ReadAllBytes(TPath.Combine(SampleFolder, AFile));
  SetLength(LXml, Length(LBytes));
  if Length(LBytes) > 0 then
    Move(LBytes[0], LXml[1], Length(LBytes));
  Result := AInvoice.LoadFromXml(LXml);
end;

procedure TUblReadSampleTests.SampleFolder_HoldsExactlyTheListedSamples;
var
  LFiles: TArray<string>;
begin
  // The TestCase list above is the test set; a copied folder that differs would test something else.
  LFiles := TDirectory.GetFiles(SampleFolder, '*.xml');
  Assert.AreEqual(CSampleCount, Length(LFiles), 'örnek klasöründeki fatura sayısı');
end;

procedure TUblReadSampleTests.LoadFromXml_Sample_NoWarningsAndMatchesOracle(const AFile: string);
var
  LInvoice: TUblInvoice;
  LWarnings: TArray<string>;
  LExpected: TDictionary<string, string>;
  LDump: TUblModelDump;
  LDiff: string;
begin
  LInvoice := TUblInvoice.Create;
  try
    LWarnings := LoadSample(LInvoice, AFile);
    Assert.AreEqual(0, Length(LWarnings), string.Join(sLineBreak, LWarnings));
    LExpected := LoadExpected(AFile);
    try
      Assert.IsTrue(LExpected.Count > 0, 'expected.tsv içinde bu dosya yok');
      LDump := TUblModelDump.Create(LInvoice);
      try
        LDiff := Compare(LExpected, LDump.Values);
        Assert.AreEqual('', LDiff, AFile + ' alan farkları');
      finally
        LDump.Free;
      end;
    finally
      LExpected.Free;
    end;
  finally
    LInvoice.Free;
  end;
end;

procedure TUblReadSampleTests.LoadFromXml_Tevkifat_ReadsWithholding;
var
  LInvoice: TUblInvoice;
begin
  LInvoice := TUblInvoice.Create;
  try
    LoadSample(LInvoice, 'TEVKIFAT.xml');
    Assert.AreEqual('TEVKIFAT', LInvoice.InvoiceTypeCode);
    Assert.AreEqual(1, LInvoice.WithholdingTaxTotal.Count);
    Assert.AreEqual('606', LInvoice.WithholdingTaxTotal[0].TaxSubtotal[0].TaxTypeCode);
    Assert.AreEqual(Double(90), LInvoice.WithholdingTaxTotal[0].TaxSubtotal[0].Percent.Value, 1E-9);
    Assert.AreEqual(Currency(3240), LInvoice.WithholdingTaxTotal[0].TaxAmount);
    Assert.AreEqual(Currency(360), LInvoice.TaxTotal[0].TaxAmount);
    Assert.AreEqual(Currency(20360), LInvoice.LegalMonetaryTotal.PayableAmount);
  finally
    LInvoice.Free;
  end;
end;

procedure TUblReadSampleTests.LoadFromXml_Ihracat_ReadsBuyerAndCustomsCode;
var
  LInvoice: TUblInvoice;
  LDelivery: TUblDelivery;
begin
  LInvoice := TUblInvoice.Create;
  try
    LoadSample(LInvoice, 'IHRACAT.xml');
    Assert.AreEqual('Farthing Purchasing Consortium', LInvoice.BuyerCustomerParty.PartyName);
    LDelivery := LInvoice.InvoiceLine[0].Delivery[0];
    Assert.AreEqual('CIF', LDelivery.DeliveryTerms[0].Value);
    Assert.AreEqual('INCOTERMS', LDelivery.DeliveryTerms[0].SchemeID);
    Assert.AreEqual('020622000000', LDelivery.Shipment.GoodsItem[0]);
  finally
    LInvoice.Free;
  end;
end;

procedure TUblReadSampleTests.LoadFromXml_Otv_ReadsPerUnitAmountAndTwoTaxes;
var
  LInvoice: TUblInvoice;
  LTotal: TUblTaxTotal;
begin
  LInvoice := TUblInvoice.Create;
  try
    LoadSample(LInvoice, 'OTV.xml');
    LTotal := LInvoice.TaxTotal[0];
    Assert.AreEqual('0071', LTotal.TaxSubtotal[0].TaxTypeCode);
    Assert.IsTrue(LTotal.TaxSubtotal[0].PerUnitAmount.Assigned);
    Assert.AreEqual(Currency(1.9985), LTotal.TaxSubtotal[0].PerUnitAmount.Value);
    Assert.AreEqual('0015', LTotal.TaxSubtotal[1].TaxTypeCode);
  finally
    LInvoice.Free;
  end;
end;

{ TUblReaderTests }

procedure TUblReaderTests.LoadFromXml_Whitespace_IsKeptAsWritten;
var
  LInvoice: TUblInvoice;
  LWarnings: TArray<string>;
begin
  LInvoice := TUblInvoice.Create;
  try
    LWarnings := Load(LInvoice, '<cbc:Note>  iki  boşluk  </cbc:Note><cbc:Note>   </cbc:Note>' +
      '<cbc:Note>a'#13#10'  b</cbc:Note><cbc:Note>x &amp; <![CDATA[ <y> ]]> z</cbc:Note>');
    Assert.AreEqual(0, Length(LWarnings));
    Assert.AreEqual(4, LInvoice.Note.Count);
    Assert.AreEqual('  iki  boşluk  ', LInvoice.Note[0]);
    Assert.AreEqual('   ', LInvoice.Note[1]);
    // XML 1.0 section 2.11: a parser reports CR LF as LF.
    Assert.AreEqual('a'#10'  b', LInvoice.Note[2]);
    Assert.AreEqual('x &  <y>  z', LInvoice.Note[3]);
  finally
    LInvoice.Free;
  end;
end;

procedure TUblReaderTests.LoadFromXml_OtherCurrencyID_Warns;
var
  LInvoice: TUblInvoice;
  LWarnings: TArray<string>;
begin
  LInvoice := TUblInvoice.Create;
  try
    LWarnings := Load(LInvoice, '<cac:LegalMonetaryTotal>' +
      '<cbc:PayableAmount currencyID="USD">12.50</cbc:PayableAmount></cac:LegalMonetaryTotal>' +
      '<cac:InvoiceLine><cbc:ID>1</cbc:ID><cac:Price><cbc:PriceAmount currencyID="EUR">3</cbc:PriceAmount>' +
      '</cac:Price></cac:InvoiceLine>');
    Assert.AreEqual(2, Length(LWarnings), string.Join(sLineBreak, LWarnings));
    Assert.Contains(LWarnings[0], 'Invoice/cac:LegalMonetaryTotal/cbc:PayableAmount: currencyID USD');
    Assert.Contains(LWarnings[1], 'cbc:PriceAmount: currencyID EUR, belge para birimi TRY');
    // The value is still read, in the document currency.
    Assert.AreEqual(Currency(12.5), LInvoice.LegalMonetaryTotal.PayableAmount);
  finally
    LInvoice.Free;
  end;
end;

procedure TUblReaderTests.LoadFromXml_SameOrMissingCurrencyID_NoWarning;
var
  LInvoice: TUblInvoice;
  LWarnings: TArray<string>;
begin
  LInvoice := TUblInvoice.Create;
  try
    LWarnings := Load(LInvoice, '<cac:LegalMonetaryTotal>' +
      '<cbc:LineExtensionAmount currencyID="TRY">10</cbc:LineExtensionAmount>' +
      '<cbc:PayableAmount>10</cbc:PayableAmount></cac:LegalMonetaryTotal>');
    Assert.AreEqual(0, Length(LWarnings), string.Join(sLineBreak, LWarnings));
    Assert.AreEqual(Currency(10), LInvoice.LegalMonetaryTotal.PayableAmount);
  finally
    LInvoice.Free;
  end;
end;

procedure TUblReaderTests.LoadFromXml_BadNumber_WarnsAndKeepsReading;
var
  LInvoice: TUblInvoice;
  LWarnings: TArray<string>;
begin
  LInvoice := TUblInvoice.Create;
  try
    LWarnings := Load(LInvoice, '<cbc:IssueDate>23.11.2026</cbc:IssueDate><cac:LegalMonetaryTotal>' +
      '<cbc:PayableAmount>12,5x</cbc:PayableAmount><cbc:LineExtensionAmount> 1,234.50 ' +
      '</cbc:LineExtensionAmount></cac:LegalMonetaryTotal><cbc:ProfileID>TEMELFATURA</cbc:ProfileID>');
    Assert.AreEqual(2, Length(LWarnings), string.Join(sLineBreak, LWarnings));
    Assert.AreEqual(Double(0), Double(LInvoice.IssueDate));
    Assert.AreEqual(Currency(0), LInvoice.LegalMonetaryTotal.PayableAmount);
    // decimalCheck allows blanks and a comma thousands separator.
    Assert.AreEqual(Currency(1234.5), LInvoice.LegalMonetaryTotal.LineExtensionAmount);
    Assert.AreEqual('TEMELFATURA', LInvoice.ProfileID);
  finally
    LInvoice.Free;
  end;
end;

procedure TUblReaderTests.LoadFromXml_UnknownElement_Warns;
var
  LInvoice: TUblInvoice;
  LWarnings: TArray<string>;
begin
  LInvoice := TUblInvoice.Create;
  try
    LWarnings := Load(LInvoice, '<cbc:PayableRoundingAmount>1</cbc:PayableRoundingAmount>' +
      '<cac:AccountingSupplierParty><cac:Party><cbc:EndpointID>x</cbc:EndpointID></cac:Party>' +
      '</cac:AccountingSupplierParty><x:Foo xmlns:x="urn:x"/>');
    Assert.AreEqual(3, Length(LWarnings), string.Join(sLineBreak, LWarnings));
    Assert.Contains(LWarnings[0], 'Invoice/cbc:PayableRoundingAmount');
    Assert.Contains(LWarnings[1], 'Invoice/cac:AccountingSupplierParty/cac:Party/cbc:EndpointID');
    Assert.Contains(LWarnings[2], 'Invoice/{urn:x}Foo');
  finally
    LInvoice.Free;
  end;
end;

procedure TUblReaderTests.LoadFromXml_NotWellFormed_RaisesAndKeepsModel;
var
  LInvoice: TUblInvoice;
begin
  LInvoice := TUblInvoice.Create;
  try
    LInvoice.ProfileID := TUblProfile.TicariFatura;
    Assert.WillRaise(
      procedure
      begin
        LInvoice.LoadFromXml(UTF8String(CHead + '<cbc:Note a="<">x</cbc:Note>' + CTail));
      end, EUblError);
    Assert.AreEqual(TUblProfile.TicariFatura, LInvoice.ProfileID);
  finally
    LInvoice.Free;
  end;
end;

procedure TUblReaderTests.LoadFromXml_OtherRoot_Raises;
var
  LInvoice: TUblInvoice;
begin
  LInvoice := TUblInvoice.Create;
  try
    Assert.WillRaise(
      procedure
      begin
        LInvoice.LoadFromXml('<ApplicationResponse xmlns="urn:oasis:names:specification:ubl:schema:xsd:' +
          'ApplicationResponse-2"/>');
      end, EUblError);
  finally
    LInvoice.Free;
  end;
end;

procedure TUblReaderTests.LoadFromXml_DefaultDOMVendor_Untouched;
var
  LInvoice: TUblInvoice;
  LBefore: string;
begin
  // ADR-6.1: the reader asks for OmniXML by name and leaves the host's default alone.
  LBefore := DefaultDOMVendor;
  LInvoice := TUblInvoice.Create;
  try
    Load(LInvoice, '<cbc:ProfileID>TEMELFATURA</cbc:ProfileID>');
  finally
    LInvoice.Free;
  end;
  Assert.AreEqual(LBefore, DefaultDOMVendor);
end;

function DumpText(AInvoice: TUblInvoice): string;
var
  LDump: TUblModelDump;
  LKeys: TStringList;
  LPair: TPair<string, string>;
begin
  LDump := TUblModelDump.Create(AInvoice);
  try
    LKeys := TStringList.Create;
    try
      for LPair in LDump.Values do
        LKeys.Add(LPair.Key + '=' + LPair.Value);
      LKeys.Sort;
      Result := LKeys.Text;
    finally
      LKeys.Free;
    end;
  finally
    LDump.Free;
  end;
end;

procedure TUblReaderTests.LoadFromXml_Bytes_SameAsUtf8String;
const
  CBom: array[0..2] of Byte = ($EF, $BB, $BF);
var
  LFromString, LFromBytes: TUblInvoice;
  LBytes, LWithBom: TBytes;
begin
  LBytes := TFile.ReadAllBytes(TPath.Combine(TUblReadSampleTests.SampleFolder, 'IHRACAT.xml'));
  LWithBom := TBytes.Create(CBom[0], CBom[1], CBom[2]) + LBytes;
  LFromString := TUblInvoice.Create;
  LFromBytes := nil;
  try
    TUblReadSampleTests.LoadSample(LFromString, 'IHRACAT.xml');
    LFromBytes := TUblInvoice.Create;
    Assert.AreEqual(0, Length(LFromBytes.LoadFromXml(LBytes)));
    Assert.AreEqual(DumpText(LFromString), DumpText(LFromBytes), 'TBytes');
    // A file saved with a UTF-8 BOM reads the same.
    Assert.AreEqual(0, Length(LFromBytes.LoadFromXml(LWithBom)));
    Assert.AreEqual(DumpText(LFromString), DumpText(LFromBytes), 'BOM');
  finally
    LFromBytes.Free;
    LFromString.Free;
  end;
end;

procedure TUblReaderTests.LoadFromXml_EmptyBytes_Raises;
var
  LInvoice: TUblInvoice;
begin
  LInvoice := TUblInvoice.Create;
  try
    Assert.WillRaise(
      procedure
      begin
        LInvoice.LoadFromXml(TBytes(nil));
      end, EUblError);
  finally
    LInvoice.Free;
  end;
end;

procedure TUblReaderTests.LoadFromXml_NotUtf8_RaisesUblError;
var
  LInvoice: TUblInvoice;
  LXml: TBytes;
begin
  // $FD is Windows-1254 'ı', not UTF-8. OmniXML's error crosses a safecall and arrived as EOleException.
  LXml := TEncoding.ASCII.GetBytes('<Invoice>') + [$FD] + TEncoding.ASCII.GetBytes('</Invoice>');
  LInvoice := TUblInvoice.Create;
  try
    Assert.WillRaise(
      procedure
      begin
        LInvoice.LoadFromXml(LXml);
      end, EUblError);
  finally
    LInvoice.Free;
  end;
end;

procedure TUblReaderTests.Clear_CurrencyCodes_AreReset;
var
  LInvoice: TUblInvoice;
begin
  // LoadFromXml calls Clear: a code left over from the previous document would be written into the next.
  LInvoice := TUblInvoice.Create;
  try
    LInvoice.DocumentCurrencyCode := 'USD';
    LInvoice.TaxCurrencyCode := 'USD';
    LInvoice.PricingCurrencyCode := 'EUR';
    LInvoice.PaymentCurrencyCode := 'USD';
    LInvoice.PaymentAlternativeCurrencyCode := 'EUR';
    LInvoice.Clear;
    Assert.AreEqual('TRY', LInvoice.DocumentCurrencyCode);
    Assert.AreEqual('', LInvoice.TaxCurrencyCode);
    Assert.AreEqual('', LInvoice.PricingCurrencyCode);
    Assert.AreEqual('', LInvoice.PaymentCurrencyCode);
    Assert.AreEqual('', LInvoice.PaymentAlternativeCurrencyCode);
  finally
    LInvoice.Free;
  end;
end;

{ TUblWriteTests }

procedure TUblWriteTests.SetupFixture;
var
  LFile: string;
begin
  // MSXML is COM; the host initializes it on the calling thread (rad.ebelge.xsd).
  FComResult := CoInitializeEx(nil, COINIT_APARTMENTTHREADED);
  for LFile in TDirectory.GetFiles(DataFolder('written')) do
    TFile.Delete(LFile);
end;

procedure TUblWriteTests.TearDownFixture;
begin
  if Succeeded(FComResult) then
    CoUninitialize;
end;

class function TUblWriteTests.DataFolder(const AName: string): string;
begin
  Result := TPath.GetFullPath(TPath.Combine(ExtractFilePath(ParamStr(0)), '..\..\..\data\ebelge\' + AName));
  TDirectory.CreateDirectory(Result);
end;

class function TUblWriteTests.SchemaFolder: string;
begin
  Result := DataFolder('xsd');
  if not TFile.Exists(TPath.Combine(Result, 'maindoc\UBL-Invoice-2.1.xsd')) then
    Assert.Fail('UBL-TR şeması yok: prepare_samples.ps1 -Package <paket> çalıştırın (' + Result + ')');
end;

class procedure TUblWriteTests.SaveWritten(const AName: string; const AXml: UTF8String);
begin
  TFile.WriteAllBytes(TPath.Combine(DataFolder('written'), AName), BytesOf(RawByteString(AXml)));
end;

class procedure TUblWriteTests.SaveModel(const AName: string; ADump: TUblModelDump);
var
  LLines: TStringList;
  LPair: TPair<string, string>;
begin
  // Same escape as ebelge_expected.py, so ebelge_compare.py can hold the model against the written XML.
  LLines := TStringList.Create;
  try
    for LPair in ADump.Values do
      LLines.Add(LPair.Key + #9 + LPair.Value.Replace('\', '\\').Replace(#9, '\t').Replace(#10, '\n')
        .Replace(#13, '\r'));
    LLines.Sort;
    LLines.LineBreak := #10;
    TFile.WriteAllText(TPath.Combine(DataFolder('written'), AName), LLines.Text, TEncoding.UTF8);
  finally
    LLines.Free;
  end;
end;

class function TUblWriteTests.Reread(const AFile: string; const AXml: UTF8String): string;
var
  LInvoice: TUblInvoice;
  LWarnings: TArray<string>;
  LExpected: TDictionary<string, string>;
  LDump: TUblModelDump;
begin
  Result := '';
  LInvoice := TUblInvoice.Create;
  try
    LWarnings := LInvoice.LoadFromXml(AXml);
    if Length(LWarnings) > 0 then
      Result := Result + 'uyarı: ' + string.Join('; ', LWarnings) + sLineBreak;
    LExpected := TUblReadSampleTests.LoadExpected(AFile);
    try
      LDump := TUblModelDump.Create(LInvoice);
      try
        Result := Result + TUblReadSampleTests.Compare(LExpected, LDump.Values);
      finally
        LDump.Free;
      end;
    finally
      LExpected.Free;
    end;
    if LInvoice.ToXml <> AXml then
      Result := Result + 'ikinci yazım ilkinden farklı' + sLineBreak;
  finally
    LInvoice.Free;
  end;
end;

class function TUblWriteTests.RoundTrip(const AFile: string): string;
var
  LInvoice: TUblInvoice;
  LXml: UTF8String;
  LErrors: TArray<string>;
begin
  LInvoice := TUblInvoice.Create;
  try
    TUblReadSampleTests.LoadSample(LInvoice, AFile);
    LXml := LInvoice.ToXml;
  finally
    LInvoice.Free;
  end;
  SaveWritten(AFile, LXml);
  Result := '';
  LErrors := TUblSchema.Validate(SchemaFolder, LXml);
  if Length(LErrors) > 0 then
    Result := 'XSD: ' + string.Join(sLineBreak + '  ', LErrors) + sLineBreak;
  Result := Result + Reread(AFile, LXml);
end;

procedure TUblWriteTests.ToXml_EverySample_PassesXsdAndRereadsAsTheOracle;
var
  LFile, LProblems: string;
  LReport: TStringList;
begin
  LReport := TStringList.Create;
  try
    for LFile in TDirectory.GetFiles(TUblReadSampleTests.SampleFolder, '*.xml') do
    begin
      LProblems := RoundTrip(ExtractFileName(LFile));
      if LProblems <> '' then
        LReport.Add('== ' + ExtractFileName(LFile) + sLineBreak + LProblems);
    end;
    Assert.AreEqual('', LReport.Text, Format('%d örnekten %d tanesinde fark', [CSampleCount, LReport.Count]));
  finally
    LReport.Free;
  end;
end;

class procedure TUblWriteTests.AddSignature(AInvoice: TUblInvoice);
var
  LSignature: TUblSignature;
begin
  // What a provider adds before sending (ADR-3.1): the XSD needs one cac:Signature.
  LSignature := TUblSignature.Create;
  try
    AInvoice.Signature.Add(LSignature);
  except
    LSignature.Free;
    raise;
  end;
  LSignature.ID := '1234567890';
  LSignature.IDSchemeID := TUblScheme.VknTckn;
  LSignature.SignatoryParty.Vkn('1234567890').Address('Moda Cd. 1', 'Kadıköy', 'İstanbul', 'Türkiye');
  LSignature.ExternalReferenceURI := '#Signature';
end;

class procedure TUblWriteTests.BuildInvoice(AInvoice: TUblInvoice);
var
  LLine: TUblInvoiceLine;
  LMeans: TUblPaymentMeans;
begin
  AInvoice.ProfileID := TUblProfile.TicariFatura;
  AInvoice.InvoiceTypeCode := TUblInvoiceType.Satis;
  // The number as the provider writes it back after the integrator assigns it (ADR-3.4); left empty,
  // the schematron's number pattern fails (measured).
  AInvoice.ID := 'RAD2026000000001';
  AInvoice.UUID := 'f47ac10b-58cc-4372-a567-0e02b2c3d479';
  AInvoice.IssueDate := EncodeDate(2026, 11, 23);
  AInvoice.IssueTime := '14:30:00';
  AInvoice.Note.Add('Not: "tırnak" & <açı> ğüşıöç ĞÜŞİÖÇ');
  AInvoice.OrderReference.ID := 'SIP-2026-001';
  AInvoice.OrderReference.IssueDate := EncodeDate(2026, 11, 20);
  AddSignature(AInvoice);
  AInvoice.AccountingSupplierParty.Vkn('1234567890').Name('Satıcı & Ortakları A.Ş.').TaxOffice('Kadıköy')
    .Address('Moda Cd. 1', 'Kadıköy', 'İstanbul', 'Türkiye', '34710').Phone('+90 216 000 00 00')
    .Email('satis@example.com');
  AInvoice.AccountingCustomerParty.Tckn('11111111111').PersonName('Ali', 'Veli')
    .Address('Bağdat Cd. 2', 'Maltepe', 'İstanbul', 'Türkiye');
  LLine := AInvoice.AddLine('Kalem & <1>', 2, 'C62', 100.125);
  LLine.Item.Description := 'Açıklama: 2 adet, "özel" <seri>';
  LLine.Item.BrandName := 'Marka';
  LLine.Item.BuyersItemIdentification := 'ALICI-001';
  LLine.Item.SellersItemIdentification := 'STK-0001';
  LLine.Note.Add('Kalem notu');
  LLine.AddAllowance(10, 'İskonto').AddTax(TUblTaxType.Kdv, 20, 'KDV');
  AInvoice.AddLine('Kalem 2', 3.5, 'KGM', 33.335).AddTax(TUblTaxType.Kdv, 10, 'KDV');
  // Three elements real incoming invoices carry (Izibiz test inbox, 2026-11-24); the reader used to drop them.
  AInvoice.AccountingSupplierParty.Contact.Note := 'İletişim notu';
  LLine.AllowanceCharge[0].SequenceNumeric := 1;
  LLine.OrderLineReference.Add('1');
  AInvoice.TaxCurrencyCode := 'TRY';
  AInvoice.AccountingSupplierParty.PostalAddress.CountryCode := 'TR';
  AInvoice.LegalMonetaryTotal.PayableRoundingAmount := 0.01;   // CalculateTotals adds it to PayableAmount
  LMeans := TUblPaymentMeans.Create;
  AInvoice.PaymentMeans.Add(LMeans);
  LMeans.PaymentMeansCode := '42';
  LMeans.PaymentDueDate := EncodeDate(2026, 12, 23);
  AInvoice.CalculateTotals;
end;

class function TUblWriteTests.HandBuiltXml: UTF8String;
var
  LInvoice: TUblInvoice;
begin
  LInvoice := TUblInvoice.Create;
  try
    BuildInvoice(LInvoice);
    Result := LInvoice.ToXml;
  finally
    LInvoice.Free;
  end;
end;

procedure TUblWriteTests.ToXml_HandBuilt_PassesValidateXsdAndRereadsSame;
var
  LBuilt, LRead: TUblInvoice;
  LXml: UTF8String;
  LDump: TUblModelDump;
begin
  LBuilt := TUblInvoice.Create;
  LRead := nil;
  try
    BuildInvoice(LBuilt);
    Assert.AreEqual(0, Length(LBuilt.Validate), 'Validate bulgusu');
    LXml := LBuilt.ToXml;
    SaveWritten('HandBuilt.xml', LXml);
    LDump := TUblModelDump.Create(LBuilt);
    try
      SaveModel('HandBuilt.model.tsv', LDump);
    finally
      LDump.Free;
    end;
    Assert.AreEqual('', string.Join(sLineBreak, TUblSchema.Validate(SchemaFolder, LXml)), 'XSD');
    LRead := TUblInvoice.Create;
    Assert.AreEqual('', string.Join(sLineBreak, LRead.LoadFromXml(LXml)), 'okuma uyarısı');
    Assert.AreEqual(DumpText(LBuilt), DumpText(LRead), 'yeniden okunan model');
    Assert.IsTrue(LRead.ToXml = LXml, 'ikinci yazım ilkinden farklı');
  finally
    LRead.Free;
    LBuilt.Free;
  end;
end;

procedure TUblWriteTests.ToXml_HandBuilt_WritesTheOutOfSampleFields;
var
  LXml: string;
begin
  // Faz 1, rule 8: these five appear in no GİB sample; the round trip above only proves symmetry.
  LXml := UTF8ToString(HandBuiltXml);
  Assert.Contains(LXml, '<cac:OrderReference><cbc:ID>SIP-2026-001</cbc:ID>' +
    '<cbc:IssueDate>2026-11-20</cbc:IssueDate></cac:OrderReference>');
  Assert.Contains(LXml, '<cac:Item><cbc:Description>Açıklama: 2 adet, &quot;özel&quot; &lt;seri&gt;' +
    '</cbc:Description><cbc:Name>Kalem &amp; &lt;1&gt;</cbc:Name><cbc:BrandName>Marka</cbc:BrandName>' +
    '<cac:BuyersItemIdentification><cbc:ID>ALICI-001</cbc:ID></cac:BuyersItemIdentification>' +
    '<cac:SellersItemIdentification><cbc:ID>STK-0001</cbc:ID></cac:SellersItemIdentification>');
  // Read from real incoming invoices (Izibiz test inbox); written where UBL-TR puts them.
  Assert.Contains(LXml, '<cbc:ElectronicMail>satis@example.com</cbc:ElectronicMail><cbc:Note>İletişim notu</cbc:Note>' +
    '</cac:Contact>');
  Assert.Contains(LXml, '<cac:PaymentMeans><cbc:PaymentMeansCode>42</cbc:PaymentMeansCode>' +
    '<cbc:PaymentDueDate>2026-12-23</cbc:PaymentDueDate></cac:PaymentMeans>');
  Assert.Contains(LXml, '<cbc:SequenceNumeric>1</cbc:SequenceNumeric><cbc:Amount');
  Assert.Contains(LXml, '</cbc:LineExtensionAmount><cac:OrderLineReference><cbc:LineID>1</cbc:LineID>' +
    '</cac:OrderLineReference>');
  Assert.Contains(LXml, '<cbc:DocumentCurrencyCode>TRY</cbc:DocumentCurrencyCode><cbc:TaxCurrencyCode>TRY' +
    '</cbc:TaxCurrencyCode>');
  Assert.Contains(LXml, '<cac:Country><cbc:IdentificationCode>TR</cbc:IdentificationCode><cbc:Name>Türkiye</cbc:Name>');
  Assert.Contains(LXml, '<cbc:PayableRoundingAmount currencyID="TRY">0.01</cbc:PayableRoundingAmount>');
end;

procedure TUblWriteTests.ToXml_BillingReferenceWithAdditional_PassesXsdAndRereadsSame;
var
  LBuilt, LRead: TUblInvoice;
  LXml: UTF8String;
  LReference: TUblBillingReference;
begin
  // A return referring to an e-Arsiv invoice: both references in one cac:BillingReference (Izibiz test inbox).
  LBuilt := TUblInvoice.Create;
  LRead := nil;
  try
    BuildInvoice(LBuilt);
    LReference := TUblBillingReference.Create;
    LBuilt.BillingReference.Add(LReference);
    LReference.InvoiceDocumentReference.ID := 'ABC2026000000001';
    LReference.InvoiceDocumentReference.IssueDate := EncodeDate(2026, 10, 26);
    LReference.InvoiceDocumentReference.DocumentTypeCode := 'IADE';
    LReference.AdditionalDocumentReference.ID := '55805bc7-2548-4008-a13a-743a2036fe26';
    LReference.AdditionalDocumentReference.IssueDate := EncodeDate(2026, 10, 26);
    LReference.AdditionalDocumentReference.DocumentType := 'EARSIV';
    LXml := LBuilt.ToXml;
    Assert.Contains(UTF8ToString(LXml), '<cac:BillingReference><cac:InvoiceDocumentReference><cbc:ID>ABC2026000000001' +
      '</cbc:ID>');
    Assert.Contains(UTF8ToString(LXml), '</cac:InvoiceDocumentReference><cac:AdditionalDocumentReference><cbc:ID>' +
      '55805bc7-2548-4008-a13a-743a2036fe26</cbc:ID>');
    Assert.AreEqual('', string.Join(sLineBreak, TUblSchema.Validate(SchemaFolder, LXml)), 'XSD');
    LRead := TUblInvoice.Create;
    Assert.AreEqual('', string.Join(sLineBreak, LRead.LoadFromXml(LXml)), 'okuma uyarısı');
    Assert.AreEqual(DumpText(LBuilt), DumpText(LRead), 'yeniden okunan model');
    Assert.AreEqual('EARSIV', LRead.BillingReference[0].AdditionalDocumentReference.DocumentType);
  finally
    LRead.Free;
    LBuilt.Free;
  end;
end;

procedure TUblWriteTests.ToXml_TaxExchangeRate_PassesXsdAndRereadsSame;
var
  LBuilt, LRead: TUblInvoice;
  LXml: UTF8String;
begin
  // A foreign-currency invoice carries the tax rate too (seen in the Izibiz test inbox); no GIB sample has it.
  LBuilt := TUblInvoice.Create;
  LRead := nil;
  try
    BuildInvoice(LBuilt);
    LBuilt.TaxExchangeRate.SourceCurrencyCode := 'GBP';
    LBuilt.TaxExchangeRate.TargetCurrencyCode := 'TRY';
    LBuilt.TaxExchangeRate.CalculationRate := 64.8122;
    LXml := LBuilt.ToXml;
    Assert.Contains(UTF8ToString(LXml), '<cac:TaxExchangeRate><cbc:SourceCurrencyCode>GBP</cbc:SourceCurrencyCode>' +
      '<cbc:TargetCurrencyCode>TRY</cbc:TargetCurrencyCode><cbc:CalculationRate>64.8122</cbc:CalculationRate>' +
      '</cac:TaxExchangeRate>');
    Assert.AreEqual('', string.Join(sLineBreak, TUblSchema.Validate(SchemaFolder, LXml)), 'XSD');
    LRead := TUblInvoice.Create;
    Assert.AreEqual('', string.Join(sLineBreak, LRead.LoadFromXml(LXml)), 'okuma uyarısı');
    Assert.AreEqual(DumpText(LBuilt), DumpText(LRead), 'yeniden okunan model');
  finally
    LRead.Free;
    LBuilt.Free;
  end;
end;

procedure TUblWriteTests.SchemaValidate_MissingAndBadElements_ReportsEach;
var
  LXml: string;
  LErrors: TArray<string>;
begin
  LXml := UTF8ToString(HandBuiltXml);
  LXml := LXml.Replace('<cbc:UUID>f47ac10b-58cc-4372-a567-0e02b2c3d479</cbc:UUID>', '');
  LXml := LXml.Replace('<cbc:IssueTime>14:30:00</cbc:IssueTime>', '<cbc:IssueTime>öğlen</cbc:IssueTime>');
  LErrors := TUblSchema.Validate(SchemaFolder, UTF8String(LXml));
  Assert.AreEqual(2, Length(LErrors), string.Join(sLineBreak, LErrors));
  Assert.Contains(LErrors[0], '[/Invoice/IssueDate[1]]');
  Assert.Contains(LErrors[1], '[/Invoice/IssueTime[1]]');
end;

procedure TUblWriteTests.SchemaValidate_NotWellFormed_ReportsParseError;
var
  LErrors: TArray<string>;
begin
  LErrors := TUblSchema.Validate(SchemaFolder, '<Invoice><cbc:ID>');
  Assert.AreEqual(1, Length(LErrors));
  Assert.Contains(LErrors[0], 'XML ayrıştırılamadı');
end;

procedure TUblWriteTests.SchemaValidate_NoSchemaFolder_Raises;
begin
  Assert.WillRaise(
    procedure
    begin
      TUblSchema.Validate(TPath.Combine(SchemaFolder, 'yok'), HandBuiltXml);
    end, EUblError);
end;

procedure TUblWriteTests.SchemaValidate_SignedExtension_KeptAsIs;
var
  LXml: string;
  LErrors: TArray<string>;
begin
  // Only an empty ExtensionContent gets the placeholder; a broken signature is still reported.
  LXml := UTF8ToString(HandBuiltXml).Replace('<ext:ExtensionContent/>',
    '<ext:ExtensionContent><ds:Signature xmlns:ds="http://www.w3.org/2000/09/xmldsig#"/>' +
    '</ext:ExtensionContent>');
  LErrors := TUblSchema.Validate(SchemaFolder, UTF8String(LXml));
  Assert.AreEqual(1, Length(LErrors), string.Join(sLineBreak, LErrors));
  Assert.Contains(LErrors[0], '/ExtensionContent[1]/Signature[1]]');
end;

function IssuesAt(const AIssues: TArray<TUblIssue>; const APath: string): TArray<TUblIssue>;
var
  LIssue: TUblIssue;
begin
  Result := nil;
  for LIssue in AIssues do
    if LIssue.Path = APath then
      Result := Result + [LIssue];
end;

procedure TUblWriteTests.Validate_UnknownUnitCode_Warns;
var
  LInvoice: TUblInvoice;
  LIssues: TArray<TUblIssue>;
begin
  // The schematron rejects a unit outside UnitCodeList (Common:209); the list changes, so a warning.
  LInvoice := TUblInvoice.Create;
  try
    BuildInvoice(LInvoice);
    LInvoice.InvoiceLine[1].InvoicedQuantityUnitCode := 'KILO';
    LIssues := LInvoice.Validate;
    Assert.AreEqual(1, Length(LIssues), 'bulgu sayısı');
    Assert.AreEqual('InvoiceLine[1].InvoicedQuantityUnitCode', LIssues[0].Path);
    Assert.IsTrue(LIssues[0].Severity = usWarning, 'uyarı olmalı');
    Assert.Contains(LIssues[0].Message, 'KILO');
  finally
    LInvoice.Free;
  end;
end;

procedure TUblWriteTests.Validate_EmptyLineUnitCode_Errors;
var
  LInvoice: TUblInvoice;
  LIssues: TArray<TUblIssue>;
begin
  // InvoicedQuantityCheck (Common:411) needs one unitCode; the writer drops an empty attribute.
  LInvoice := TUblInvoice.Create;
  try
    BuildInvoice(LInvoice);
    LInvoice.InvoiceLine[0].InvoicedQuantityUnitCode := '';
    LIssues := IssuesAt(LInvoice.Validate, 'InvoiceLine[0].InvoicedQuantityUnitCode');
    Assert.AreEqual(1, Length(LIssues), 'bulgu sayısı');
    Assert.IsTrue(LIssues[0].Severity = usError, 'hata olmalı');
  finally
    LInvoice.Free;
  end;
end;

procedure TUblWriteTests.Validate_UnknownWeightUnitCode_Warns;
var
  LInvoice: TUblInvoice;
  LDelivery: TUblDelivery;
  LIssues: TArray<TUblIssue>;
begin
  LInvoice := TUblInvoice.Create;
  try
    BuildInvoice(LInvoice);
    LDelivery := TUblDelivery.Create;
    try
      LInvoice.InvoiceLine[0].Delivery.Add(LDelivery);
    except
      LDelivery.Free;
      raise;
    end;
    LDelivery.Shipment.ID := '1';
    LDelivery.Shipment.GrossWeightMeasure := 12.5;
    LDelivery.Shipment.GrossWeightMeasureUnitCode := 'KGM';
    LDelivery.Shipment.NetWeightMeasure := 12;
    LDelivery.Shipment.NetWeightMeasureUnitCode := 'KILO';
    LIssues := LInvoice.Validate;
    Assert.AreEqual(1, Length(LIssues), 'bulgu sayısı');
    Assert.AreEqual('InvoiceLine[0].Delivery[0].Shipment.NetWeightMeasureUnitCode', LIssues[0].Path);
    Assert.IsTrue(LIssues[0].Severity = usWarning, 'uyarı olmalı');
  finally
    LInvoice.Free;
  end;
end;

procedure TUblWriteTests.Validate_SampleWithoutUnitCode_ErrorsLikeSchematron;
var
  LInvoice: TUblInvoice;
  LIssue: TUblIssue;
  LCount: Integer;
begin
  // The schematron reports 4 InvoicedQuantity elements without unitCode in HASTANE.xml (measured).
  LInvoice := TUblInvoice.Create;
  try
    TUblReadSampleTests.LoadSample(LInvoice, 'HASTANE.xml');
    LCount := 0;
    for LIssue in LInvoice.Validate do
      if LIssue.Path.EndsWith('.InvoicedQuantityUnitCode') and (LIssue.Severity = usError) then
        Inc(LCount);
    Assert.AreEqual(4, LCount);
  finally
    LInvoice.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TUblReadSampleTests);
  TDUnitX.RegisterTestFixture(TUblReaderTests);
  TDUnitX.RegisterTestFixture(TUblWriteTests);

end.
