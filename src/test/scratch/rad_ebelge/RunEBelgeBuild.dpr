program RunEBelgeBuild;

{ Phase 1 build proof: every public call path is linked and runs once. Not a test:
  reading is checked in phase 2, writing in phase 3. }

{$APPTYPE CONSOLE}

uses
  System.SysUtils, System.Classes,
  rad.ebelge;

procedure PrintIssues(const AIssues: TArray<TUblIssue>);
const
  CSeverity: array[TUblSeverity] of string = ('HATA', 'UYARI');
var
  LIssue: TUblIssue;
begin
  Writeln('Validate: ', Length(AIssues), ' bulgu');
  for LIssue in AIssues do
    Writeln('  ', CSeverity[LIssue.Severity], ' ', LIssue.Path, ': ', LIssue.Message);
end;

procedure BuildSample(AInvoice: TUblInvoice);
begin
  AInvoice.ProfileID := TUblProfile.TemelFatura;
  AInvoice.InvoiceTypeCode := TUblInvoiceType.Satis;
  AInvoice.UUID := 'f47ac10b-58cc-4372-a567-0e02b2c3d479';
  AInvoice.IssueDate := EncodeDate(2026, 11, 23);
  AInvoice.AccountingSupplierParty.Vkn('1234567890').Name('Satıcı A.Ş.').TaxOffice('Kadıköy')
    .Address('Moda Cd. 1', 'Kadıköy', 'İstanbul', 'Türkiye');
  AInvoice.AccountingCustomerParty.Tckn('11111111111').PersonName('Ali', 'Veli')
    .Address('Bağdat Cd. 2', 'Maltepe', 'İstanbul', 'Türkiye');
  AInvoice.AddLine('Kalem & <1>', 2, 'C62', 100).AddAllowance(10, 'İskonto').AddTax(TUblTaxType.Kdv, 20, 'KDV');
  AInvoice.AddLine('Kalem 2', 3, 'C62', 33.335).AddTax(TUblTaxType.Kdv, 10, 'KDV');
  // Touched for reading only: must not appear in the XML.
  if AInvoice.BuyerCustomerParty.Person.FirstName = '' then
    AInvoice.CalculateTotals;
end;

procedure Run(const AOutFile: string);
var
  LInvoice, LCopy: TUblInvoice;
  LXml: UTF8String;
  LStream: TFileStream;
  LWarnings: TArray<string>;
begin
  LInvoice := TUblInvoice.Create;
  try
    BuildSample(LInvoice);
    PrintIssues(LInvoice.Validate);
    LXml := LInvoice.ToXml;
    Writeln('ToXml: ', Length(LXml), ' bayt; BuyerCustomerParty yazildi mi: ',
      Pos(UTF8String('BuyerCustomerParty'), LXml) > 0);
    Writeln('Round2(1.005) = ', CurrToStr(TUblMath.Round2(1.005)), ', Round2(2.345) = ',
      CurrToStr(TUblMath.Round2(2.345)), ', Round2(-2.345) = ', CurrToStr(TUblMath.Round2(-2.345)));
    LStream := TFileStream.Create(AOutFile, fmCreate);
    try
      LStream.WriteBuffer(LXml[1], Length(LXml));
    finally
      LStream.Free;
    end;
  finally
    LInvoice.Free;
  end;
  LCopy := TUblInvoice.Create;
  try
    LWarnings := LCopy.LoadFromXml(LXml);
    Writeln('LoadFromXml: ', Length(LWarnings), ' uyari, ', LCopy.InvoiceLine.Count, ' kalem, odenecek ',
      CurrToStr(LCopy.LegalMonetaryTotal.PayableAmount));
  finally
    LCopy.Free;
  end;
end;

begin
  try
    if ParamCount < 1 then
      Run('out.xml')
    else
      Run(ParamStr(1));
  except
    on E: Exception do
    begin
      Writeln('HATA ', E.ClassName, ': ', E.Message);
      ExitCode := 1;
    end;
  end;
end.
