unit rad.ebelge.xsd;

{ Optional XSD check of a UBL-TR invoice with MSXML6 (ADR-6.3). Kept apart from rad.ebelge so that
  COM stays here: the entry unit does not use it. The host initializes COM on the calling thread.
  Spec: docs/specs/e-belge/faz3-ubl-yazma.md. }

interface

uses
  System.SysUtils, rad.ebelge.ubl;

type
  TUblSchema = class abstract
  public const
    /// <summary>Element written into an empty ext:ExtensionContent before checking; lax, so skipped.</summary>
    PlaceholderNamespace = 'urn:rad-library:ebelge:signature-placeholder';
  public
    /// <summary>Checks AXml against UBL-Invoice-2.1.xsd. ASchemaFolder holds maindoc\ and common\
    /// (the xsdrt folder of the GİB package). Returns the errors; empty means valid.</summary>
    class function Validate(const ASchemaFolder: string; const AXml: UTF8String): TArray<string>; static;
  end;

resourcestring
  SXsdNoSchema = 'UBL-TR şeması bulunamadı: %s';
  SXsdSchemaLoad = 'UBL-TR şeması yüklenemedi (%s): %s';
  SXsdParse = 'XML ayrıştırılamadı (satır %d, sütun %d): %s';

implementation

uses
  System.RegularExpressions, System.Win.ComObj, Winapi.msxml;

const
  CInvoiceNamespace = 'urn:oasis:names:specification:ubl:schema:xsd:Invoice-2';
  CDsigNamespace = 'http://www.w3.org/2000/09/xmldsig#';
  CExtNamespace = 'urn:oasis:names:specification:ubl:schema:xsd:CommonExtensionComponents-2';
  CInvoiceXsd = 'maindoc\UBL-Invoice-2.1.xsd';
  CDsigXsd = 'common\UBL-xmldsig-core-schema-2.1.xsd';
  CNodeElement = 1;

type
  /// <summary>One check: the schema cache, the document and the error list.</summary>
  TUblSchemaCheck = class
  private
    FFolder: string;
    function NewDocument: IXMLDOMDocument3;
    function LoadSchemas: IXMLDOMSchemaCollection2;
    procedure FillPlaceholders(const ADocument: IXMLDOMDocument3);
    class function ErrorText(const AError: IXMLDOMParseError2): string; static;
    class function Errors(const AResult: IXMLDOMParseError): TArray<string>; static;
  public
    constructor Create(const AFolder: string);
    function Run(const AXml: UTF8String): TArray<string>;
  end;

constructor TUblSchemaCheck.Create(const AFolder: string);
begin
  inherited Create;
  FFolder := IncludeTrailingPathDelimiter(AFolder);
end;

function TUblSchemaCheck.NewDocument: IXMLDOMDocument3;
begin
  Result := CoDOMDocument60.Create;
  Result.async := False;
  Result.validateOnParse := False;
  Result.resolveExternals := False;
end;

function TUblSchemaCheck.LoadSchemas: IXMLDOMSchemaCollection2;
var
  LDsig: IXMLDOMDocument3;
begin
  if not FileExists(FFolder + CInvoiceXsd) then
    raise EUblError.CreateResFmt(@SXsdNoSchema, [FFolder + CInvoiceXsd]);
  // The xmldsig schema carries an internal DTD, which MSXML refuses inside an import. Adding it
  // first from a DTD-enabled document makes the cache skip that import (measured, Faz 3).
  LDsig := NewDocument;
  LDsig.setProperty('ProhibitDTD', False);
  if not LDsig.load(FFolder + CDsigXsd) then
    raise EUblError.CreateResFmt(@SXsdSchemaLoad, [CDsigXsd, LDsig.parseError.reason]);
  Result := CoXMLSchemaCache60.Create;
  try
    Result.add(CDsigNamespace, LDsig);
    Result.add(CInvoiceNamespace, FFolder + CInvoiceXsd);
  except
    on E: EOleException do
      raise EUblError.CreateResFmt(@SXsdSchemaLoad, [CInvoiceXsd, E.Message]);
  end;
end;

procedure TUblSchemaCheck.FillPlaceholders(const ADocument: IXMLDOMDocument3);
var
  LNodes: IXMLDOMNodeList;
  I: Integer;
begin
  // The integrator signs inside ext:ExtensionContent (ADR-3); the XSD wants one element there.
  ADocument.setProperty('SelectionNamespaces', 'xmlns:ext="' + CExtNamespace + '"');
  LNodes := ADocument.selectNodes('//ext:ExtensionContent[not(*)]');
  for I := 0 to LNodes.length - 1 do
    LNodes.item[I].appendChild(ADocument.createNode(CNodeElement, 'rad:SignaturePlaceholder',
      TUblSchema.PlaceholderNamespace));
end;

class function TUblSchemaCheck.ErrorText(const AError: IXMLDOMParseError2): string;
begin
  // MSXML writes each step as *[local-name()="X" and namespace-uri()="..."]; keep only X.
  Result := Trim(AError.reason);
  if AError.errorXPath <> '' then
    Result := Result + ' [' + TRegEx.Replace(AError.errorXPath,
      '\*\[local-name\(\)="([^"]+)" and namespace-uri\(\)="[^"]*"\]', '$1') + ']';
end;

class function TUblSchemaCheck.Errors(const AResult: IXMLDOMParseError): TArray<string>;
var
  LAll: IXMLDOMParseErrorCollection;
  I: Integer;
begin
  if AResult.errorCode = 0 then
    Exit(nil);
  LAll := (AResult as IXMLDOMParseError2).allErrors;
  if (LAll = nil) or (LAll.length = 0) then
    Exit(TArray<string>.Create(ErrorText(AResult as IXMLDOMParseError2)));
  SetLength(Result, LAll.length);
  for I := 0 to LAll.length - 1 do
    Result[I] := ErrorText(LAll.item[I]);
end;

function TUblSchemaCheck.Run(const AXml: UTF8String): TArray<string>;
var
  LDocument: IXMLDOMDocument3;
  LError: IXMLDOMParseError;
begin
  LDocument := NewDocument;
  LDocument.setProperty('MultipleErrorMessages', True);
  if not LDocument.loadXML(UTF8ToString(AXml)) then
  begin
    LError := LDocument.parseError;
    Exit(TArray<string>.Create(Format(SXsdParse, [LError.line, LError.linepos, Trim(LError.reason)])));
  end;
  FillPlaceholders(LDocument);
  LDocument.schemas := LoadSchemas;
  Result := Errors(LDocument.validate);
end;

{ TUblSchema }

class function TUblSchema.Validate(const ASchemaFolder: string; const AXml: UTF8String): TArray<string>;
var
  LCheck: TUblSchemaCheck;
begin
  LCheck := TUblSchemaCheck.Create(ASchemaFolder);
  try
    Result := LCheck.Run(AXml);
  finally
    LCheck.Free;
  end;
end;

end.
