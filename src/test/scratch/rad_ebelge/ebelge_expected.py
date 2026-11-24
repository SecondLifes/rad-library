"""Independent oracle for the e-Belge phase 2 reading test.

Reads every GİB sample with Python's ElementTree (not OmniXML) and flattens it into the model's
field names, following docs/specs/e-belge/faz1-ubl-model.md section 6 (UBL paths), not the Delphi
reader. The Delphi test (rad.ebelge.invoice.Tests) builds the same flat dump from TUblInvoice and
compares the two.

Rules shared with the Delphi dump: a value equal to its type's default ('' text, 0 for a required
number, false, empty list) is not emitted; an optional number is emitted when present, even 0;
a singular part is visited only when its element exists; base64 attachments are emitted as length
and MD5 of their UTF-8 text.

Output: expected.tsv next to the samples, lines "file<TAB>key<TAB>S|N<TAB>value", value escaped
with \\ \\t \\n \\r. The samples and this output stay out of git (GİB grants no redistribution).

Usage: python -I ebelge_expected.py <samples folder>
"""
import glob
import hashlib
import os
import sys
import xml.etree.ElementTree as ET

CAC = '{urn:oasis:names:specification:ubl:schema:xsd:CommonAggregateComponents-2}'
CBC = '{urn:oasis:names:specification:ubl:schema:xsd:CommonBasicComponents-2}'
INVOICE = '{urn:oasis:names:specification:ubl:schema:xsd:Invoice-2}Invoice'


def tag(step):
    prefix, local = step.split(':')
    return (CAC if prefix == 'cac' else CBC) + local


def find(elem, path):
    """First element at a slash path of cac:/cbc: steps, or None."""
    for step in path.split('/'):
        if elem is None:
            return None
        elem = elem.find(tag(step))
    return elem


def find_all(elem, step):
    return [] if elem is None else elem.findall(tag(step))


def text(elem):
    return '' if elem is None else ''.join(elem.itertext())


def clean_number(value):
    return value.strip().replace(',', '')


class Dump:
    def __init__(self):
        self.rows = []

    def put(self, key, kind, value):
        self.rows.append((key, kind, value))

    # --- leaves -------------------------------------------------------------------------------
    def s(self, key, elem, path):
        value = text(find(elem, path))
        if value != '':
            self.put(key, 'S', value)

    def attr(self, key, elem, path, name):
        node = find(elem, path)
        value = '' if node is None else node.get(name, '')
        if value != '':
            self.put(key, 'S', value)

    def number(self, key, elem, path, optional):
        node = find(elem, path)
        if node is None:
            return
        value = clean_number(text(node))
        if value == '':
            return
        try:
            number = float(value)
        except ValueError:
            self.put(key, 'S', 'BAD:' + text(node))
            return
        if optional or number != 0:
            self.put(key, 'N', value)

    def req(self, key, elem, path):
        self.number(key, elem, path, False)

    def opt(self, key, elem, path):
        self.number(key, elem, path, True)

    def date(self, key, elem, path):
        value = text(find(elem, path)).strip()
        if value != '':
            self.put(key, 'S', value[:10])

    def boolean(self, key, elem, path):
        if text(find(elem, path)).strip().lower() in ('true', '1'):
            self.put(key, 'S', 'true')

    def texts(self, key, elems):
        if elems:
            self.put(key + '.Count', 'N', str(len(elems)))
        for i, node in enumerate(elems):
            self.put('%s[%d]' % (key, i), 'S', text(node))

    def ids(self, key, elems):
        """cbc:ID elements with their schemeID (TUblId list)."""
        if elems:
            self.put(key + '.Count', 'N', str(len(elems)))
        for i, node in enumerate(elems):
            if text(node) != '':
                self.put('%s[%d].Value' % (key, i), 'S', text(node))
            if node.get('schemeID', '') != '':
                self.put('%s[%d].SchemeID' % (key, i), 'S', node.get('schemeID'))

    def parts(self, key, elems, writer):
        if elems:
            self.put(key + '.Count', 'N', str(len(elems)))
        for i, node in enumerate(elems):
            writer('%s[%d]' % (key, i), node)

    def part(self, key, elem, writer):
        if elem is not None:
            writer(key, elem)

    def billing_reference(self, k, e):
        self.part(k + '.InvoiceDocumentReference', find(e, 'cac:InvoiceDocumentReference'), self.document_reference)
        self.part(k + '.AdditionalDocumentReference', find(e, 'cac:AdditionalDocumentReference'),
                  self.document_reference)

    # --- section 6.1 --------------------------------------------------------------------------
    def address(self, k, e):
        for name in ('ID', 'Room', 'StreetName', 'BlockName', 'BuildingName', 'BuildingNumber',
                     'CitySubdivisionName', 'CityName', 'PostalZone', 'Region', 'District'):
            self.s(k + '.' + name, e, 'cbc:' + name)
        self.s(k + '.Country', e, 'cac:Country/cbc:Name')
        self.s(k + '.CountryCode', e, 'cac:Country/cbc:IdentificationCode')

    def contact(self, k, e):
        for name in ('Telephone', 'Telefax', 'ElectronicMail', 'Note'):
            self.s(k + '.' + name, e, 'cbc:' + name)

    def financial_account(self, k, e):
        for name in ('ID', 'CurrencyCode', 'PaymentNote'):
            self.s(k + '.' + name, e, 'cbc:' + name)
        self.s(k + '.FinancialInstitutionBranch', e, 'cac:FinancialInstitutionBranch/cbc:Name')
        self.s(k + '.FinancialInstitution', e,
               'cac:FinancialInstitutionBranch/cac:FinancialInstitution/cbc:Name')

    def attachment(self, k, e):
        node = find(e, 'cbc:EmbeddedDocumentBinaryObject')
        value = text(node)
        if value != '':
            self.put(k + '.EmbeddedDocumentBinaryObject.Length', 'N', str(len(value)))
            self.put(k + '.EmbeddedDocumentBinaryObject.MD5', 'S',
                     hashlib.md5(value.encode('utf-8')).hexdigest())
        for prop, name in (('MimeCode', 'mimeCode'), ('EncodingCode', 'encodingCode'),
                           ('CharacterSetCode', 'characterSetCode'), ('Filename', 'filename')):
            self.attr(k + '.' + prop, e, 'cbc:EmbeddedDocumentBinaryObject', name)

    def document_reference(self, k, e):
        self.s(k + '.ID', e, 'cbc:ID')
        self.attr(k + '.IDSchemeID', e, 'cbc:ID', 'schemeID')
        self.date(k + '.IssueDate', e, 'cbc:IssueDate')
        self.s(k + '.DocumentTypeCode', e, 'cbc:DocumentTypeCode')
        self.s(k + '.DocumentType', e, 'cbc:DocumentType')
        self.texts(k + '.DocumentDescription', find_all(e, 'cbc:DocumentDescription'))
        self.part(k + '.Attachment', find(e, 'cac:Attachment'), self.attachment)
        self.part(k + '.IssuerParty', find(e, 'cac:IssuerParty'), self.party)

    def period(self, k, e):
        self.date(k + '.StartDate', e, 'cbc:StartDate')
        self.s(k + '.StartTime', e, 'cbc:StartTime')
        self.date(k + '.EndDate', e, 'cbc:EndDate')
        self.s(k + '.EndTime', e, 'cbc:EndTime')

    def exchange_rate(self, k, e):
        self.s(k + '.SourceCurrencyCode', e, 'cbc:SourceCurrencyCode')
        self.s(k + '.TargetCurrencyCode', e, 'cbc:TargetCurrencyCode')
        self.req(k + '.CalculationRate', e, 'cbc:CalculationRate')

    def allowance_charge(self, k, e):
        self.boolean(k + '.ChargeIndicator', e, 'cbc:ChargeIndicator')
        self.s(k + '.AllowanceChargeReason', e, 'cbc:AllowanceChargeReason')
        self.opt(k + '.MultiplierFactorNumeric', e, 'cbc:MultiplierFactorNumeric')
        self.opt(k + '.SequenceNumeric', e, 'cbc:SequenceNumeric')
        self.req(k + '.Amount', e, 'cbc:Amount')
        self.opt(k + '.BaseAmount', e, 'cbc:BaseAmount')

    def tax_subtotal(self, k, e):
        self.opt(k + '.TaxableAmount', e, 'cbc:TaxableAmount')
        self.req(k + '.TaxAmount', e, 'cbc:TaxAmount')
        self.opt(k + '.CalculationSequenceNumeric', e, 'cbc:CalculationSequenceNumeric')
        self.opt(k + '.Percent', e, 'cbc:Percent')
        self.opt(k + '.PerUnitAmount', e, 'cbc:PerUnitAmount')
        self.s(k + '.TaxExemptionReasonCode', e, 'cac:TaxCategory/cbc:TaxExemptionReasonCode')
        self.s(k + '.TaxExemptionReason', e, 'cac:TaxCategory/cbc:TaxExemptionReason')
        self.s(k + '.TaxSchemeName', e, 'cac:TaxCategory/cac:TaxScheme/cbc:Name')
        self.s(k + '.TaxTypeCode', e, 'cac:TaxCategory/cac:TaxScheme/cbc:TaxTypeCode')

    def tax_total(self, k, e):
        self.req(k + '.TaxAmount', e, 'cbc:TaxAmount')
        self.parts(k + '.TaxSubtotal', find_all(e, 'cac:TaxSubtotal'), self.tax_subtotal)

    def monetary_total(self, k, e):
        for name in ('LineExtensionAmount', 'TaxExclusiveAmount', 'TaxInclusiveAmount', 'PayableAmount'):
            self.req(k + '.' + name, e, 'cbc:' + name)
        for name in ('AllowanceTotalAmount', 'ChargeTotalAmount', 'PayableRoundingAmount'):
            self.opt(k + '.' + name, e, 'cbc:' + name)

    def payment_means(self, k, e):
        self.s(k + '.PaymentMeansCode', e, 'cbc:PaymentMeansCode')
        self.date(k + '.PaymentDueDate', e, 'cbc:PaymentDueDate')
        self.part(k + '.PayeeFinancialAccount', find(e, 'cac:PayeeFinancialAccount'),
                  self.financial_account)

    def payment_terms(self, k, e):
        self.s(k + '.Note', e, 'cbc:Note')
        self.date(k + '.PaymentDueDate', e, 'cbc:PaymentDueDate')

    def signature(self, k, e):
        self.s(k + '.ID', e, 'cbc:ID')
        self.attr(k + '.IDSchemeID', e, 'cbc:ID', 'schemeID')
        self.part(k + '.SignatoryParty', find(e, 'cac:SignatoryParty'), self.party)
        self.s(k + '.ExternalReferenceURI', e, 'cac:DigitalSignatureAttachment/cac:ExternalReference/cbc:URI')

    # --- section 6.2 --------------------------------------------------------------------------
    def person(self, k, e):
        for name in ('FirstName', 'FamilyName', 'Title', 'MiddleName', 'NationalityID'):
            self.s(k + '.' + name, e, 'cbc:' + name)
        self.part(k + '.FinancialAccount', find(e, 'cac:FinancialAccount'), self.financial_account)
        self.part(k + '.IdentityDocumentReference', find(e, 'cac:IdentityDocumentReference'),
                  self.document_reference)

    def corporate_registration(self, k, e):
        self.s(k + '.ID', e, 'cbc:ID')
        self.s(k + '.Name', e, 'cbc:Name')
        self.parts(k + '.JurisdictionRegionAddress', find_all(e, 'cac:JurisdictionRegionAddress'), self.address)

    def legal_entity(self, k, e):
        self.s(k + '.RegistrationName', e, 'cbc:RegistrationName')
        self.s(k + '.CompanyID', e, 'cbc:CompanyID')
        self.part(k + '.CorporateRegistrationScheme', find(e, 'cac:CorporateRegistrationScheme'),
                  self.corporate_registration)
        self.part(k + '.HeadOfficeParty', find(e, 'cac:HeadOfficeParty'), self.party)

    def party(self, k, e):
        self.s(k + '.WebsiteURI', e, 'cbc:WebsiteURI')
        self.ids(k + '.PartyIdentification',
                 [find(p, 'cbc:ID') for p in find_all(e, 'cac:PartyIdentification') if find(p, 'cbc:ID') is not None])
        self.s(k + '.PartyName', e, 'cac:PartyName/cbc:Name')
        self.part(k + '.PostalAddress', find(e, 'cac:PostalAddress'), self.address)
        self.s(k + '.PartyTaxScheme', e, 'cac:PartyTaxScheme/cac:TaxScheme/cbc:Name')
        self.parts(k + '.PartyLegalEntity', find_all(e, 'cac:PartyLegalEntity'), self.legal_entity)
        self.part(k + '.Contact', find(e, 'cac:Contact'), self.contact)
        self.part(k + '.Person', find(e, 'cac:Person'), self.person)
        self.part(k + '.AgentParty', find(e, 'cac:AgentParty'), self.party)

    # --- section 6.3 --------------------------------------------------------------------------
    def package(self, k, e):
        self.s(k + '.ID', e, 'cbc:ID')
        self.opt(k + '.Quantity', e, 'cbc:Quantity')
        self.s(k + '.PackagingTypeCode', e, 'cbc:PackagingTypeCode')

    def handling_unit(self, k, e):
        self.parts(k + '.ActualPackage', find_all(e, 'cac:ActualPackage'), self.package)

    def shipment(self, k, e):
        self.s(k + '.ID', e, 'cbc:ID')
        self.opt(k + '.GrossWeightMeasure', e, 'cbc:GrossWeightMeasure')
        self.attr(k + '.GrossWeightMeasureUnitCode', e, 'cbc:GrossWeightMeasure', 'unitCode')
        self.opt(k + '.NetWeightMeasure', e, 'cbc:NetWeightMeasure')
        self.attr(k + '.NetWeightMeasureUnitCode', e, 'cbc:NetWeightMeasure', 'unitCode')
        self.opt(k + '.TotalTransportHandlingUnitQuantity', e, 'cbc:TotalTransportHandlingUnitQuantity')
        self.opt(k + '.InsuranceValueAmount', e, 'cbc:InsuranceValueAmount')
        self.opt(k + '.DeclaredForCarriageValueAmount', e, 'cbc:DeclaredForCarriageValueAmount')
        self.texts(k + '.GoodsItem', [find(g, 'cbc:RequiredCustomsID') for g in find_all(e, 'cac:GoodsItem')])
        self.texts(k + '.ShipmentStage', [find(g, 'cbc:TransportModeCode') for g in find_all(e, 'cac:ShipmentStage')])
        self.parts(k + '.TransportHandlingUnit', find_all(e, 'cac:TransportHandlingUnit'), self.handling_unit)

    def delivery(self, k, e):
        self.part(k + '.DeliveryAddress', find(e, 'cac:DeliveryAddress'), self.address)
        self.part(k + '.CarrierParty', find(e, 'cac:CarrierParty'), self.party)
        self.ids(k + '.DeliveryTerms',
                 [find(t, 'cbc:ID') for t in find_all(e, 'cac:DeliveryTerms') if find(t, 'cbc:ID') is not None])
        self.part(k + '.Shipment', find(e, 'cac:Shipment'), self.shipment)

    def item_instance(self, k, e):
        self.s(k + '.ProductTraceID', e, 'cbc:ProductTraceID')
        self.s(k + '.SerialID', e, 'cbc:SerialID')

    def item(self, k, e):
        for name in ('Description', 'Name', 'BrandName', 'ModelName'):
            self.s(k + '.' + name, e, 'cbc:' + name)
        self.s(k + '.BuyersItemIdentification', e, 'cac:BuyersItemIdentification/cbc:ID')
        self.s(k + '.SellersItemIdentification', e, 'cac:SellersItemIdentification/cbc:ID')
        self.ids(k + '.AdditionalItemIdentification',
                 [find(a, 'cbc:ID') for a in find_all(e, 'cac:AdditionalItemIdentification')
                  if find(a, 'cbc:ID') is not None])
        self.texts(k + '.CommodityClassification',
                   [find(c, 'cbc:ItemClassificationCode') for c in find_all(e, 'cac:CommodityClassification')])
        self.parts(k + '.ItemInstance', find_all(e, 'cac:ItemInstance'), self.item_instance)

    def order_reference(self, k, e):
        self.s(k + '.ID', e, 'cbc:ID')
        self.s(k + '.SalesOrderID', e, 'cbc:SalesOrderID')
        self.date(k + '.IssueDate', e, 'cbc:IssueDate')
        self.s(k + '.OrderTypeCode', e, 'cbc:OrderTypeCode')

    # --- section 6.4 --------------------------------------------------------------------------
    def line(self, k, e):
        self.s(k + '.ID', e, 'cbc:ID')
        self.texts(k + '.Note', find_all(e, 'cbc:Note'))
        self.req(k + '.InvoicedQuantity', e, 'cbc:InvoicedQuantity')
        self.attr(k + '.InvoicedQuantityUnitCode', e, 'cbc:InvoicedQuantity', 'unitCode')
        self.req(k + '.LineExtensionAmount', e, 'cbc:LineExtensionAmount')
        self.texts(k + '.OrderLineReference', [x for x in (find(r, 'cbc:LineID') for r in find_all(e, 'cac:OrderLineReference')) if x is not None])
        self.parts(k + '.Delivery', find_all(e, 'cac:Delivery'), self.delivery)
        self.parts(k + '.AllowanceCharge', find_all(e, 'cac:AllowanceCharge'), self.allowance_charge)
        self.part(k + '.TaxTotal', find(e, 'cac:TaxTotal'), self.tax_total)
        self.parts(k + '.WithholdingTaxTotal', find_all(e, 'cac:WithholdingTaxTotal'), self.tax_total)
        self.part(k + '.Item', find(e, 'cac:Item'), self.item)
        self.req(k + '.Price', e, 'cac:Price/cbc:PriceAmount')

    def wrapped_party(self, k, e, wrapper):
        self.part(k, find(e, wrapper + '/cac:Party'), self.party)

    def invoice(self, e):
        for name in ('UBLVersionID', 'CustomizationID', 'ProfileID', 'ID'):
            self.s(name, e, 'cbc:' + name)
        self.boolean('CopyIndicator', e, 'cbc:CopyIndicator')
        self.s('UUID', e, 'cbc:UUID')
        self.date('IssueDate', e, 'cbc:IssueDate')
        self.s('IssueTime', e, 'cbc:IssueTime')
        self.s('InvoiceTypeCode', e, 'cbc:InvoiceTypeCode')
        self.texts('Note', find_all(e, 'cbc:Note'))
        self.s('DocumentCurrencyCode', e, 'cbc:DocumentCurrencyCode')
        for name in ('TaxCurrencyCode', 'PricingCurrencyCode', 'PaymentCurrencyCode', 'PaymentAlternativeCurrencyCode'):
            self.s(name, e, 'cbc:' + name)
        self.req('LineCountNumeric', e, 'cbc:LineCountNumeric')
        self.part('InvoicePeriod', find(e, 'cac:InvoicePeriod'), self.period)
        self.part('OrderReference', find(e, 'cac:OrderReference'), self.order_reference)
        self.parts('BillingReference', find_all(e, 'cac:BillingReference'), self.billing_reference)
        for name in ('DespatchDocumentReference', 'OriginatorDocumentReference',
                     'ContractDocumentReference', 'AdditionalDocumentReference'):
            self.parts(name, find_all(e, 'cac:' + name), self.document_reference)
        self.parts('Signature', find_all(e, 'cac:Signature'), self.signature)
        self.wrapped_party('AccountingSupplierParty', e, 'cac:AccountingSupplierParty')
        self.wrapped_party('AccountingCustomerParty', e, 'cac:AccountingCustomerParty')
        self.wrapped_party('BuyerCustomerParty', e, 'cac:BuyerCustomerParty')
        self.part('TaxRepresentativeParty', find(e, 'cac:TaxRepresentativeParty'), self.party)
        self.parts('Delivery', find_all(e, 'cac:Delivery'), self.delivery)
        self.parts('PaymentMeans', find_all(e, 'cac:PaymentMeans'), self.payment_means)
        self.part('PaymentTerms', find(e, 'cac:PaymentTerms'), self.payment_terms)
        self.parts('AllowanceCharge', find_all(e, 'cac:AllowanceCharge'), self.allowance_charge)
        self.part('TaxExchangeRate', find(e, 'cac:TaxExchangeRate'), self.exchange_rate)
        self.part('PricingExchangeRate', find(e, 'cac:PricingExchangeRate'), self.exchange_rate)
        self.part('PaymentAlternativeExchangeRate', find(e, 'cac:PaymentAlternativeExchangeRate'),
                  self.exchange_rate)
        self.parts('TaxTotal', find_all(e, 'cac:TaxTotal'), self.tax_total)
        self.parts('WithholdingTaxTotal', find_all(e, 'cac:WithholdingTaxTotal'), self.tax_total)
        self.part('LegalMonetaryTotal', find(e, 'cac:LegalMonetaryTotal'), self.monetary_total)
        self.parts('InvoiceLine', find_all(e, 'cac:InvoiceLine'), self.line)


def escape(value):
    return value.replace('\\', '\\\\').replace('\t', '\\t').replace('\n', '\\n').replace('\r', '\\r')


def main():
    folder = sys.argv[1]
    lines = []
    for path in sorted(glob.glob(os.path.join(folder, '*.xml'))):
        root = ET.parse(path).getroot()
        if root.tag != INVOICE:
            sys.exit('not an Invoice: ' + path)
        dump = Dump()
        dump.invoice(root)
        name = os.path.basename(path)
        lines.extend('%s\t%s\t%s\t%s' % (name, key, kind, escape(value)) for key, kind, value in dump.rows)
    with open(os.path.join(folder, 'expected.tsv'), 'w', encoding='utf-8', newline='\n') as out:
        out.write('\n'.join(lines) + '\n')
    print('%d rows' % len(lines))


if __name__ == '__main__':
    main()
