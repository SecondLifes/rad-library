unit Entegre.Banka.Tests;

{ TBankTransaction.Fix: field normalisation must not corrupt identifiers. }

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  TBankTransactionFixTests = class
  public
    [Test] procedure Fix_FormattedIban_IsCompactedNotTruncated;
    [Test] procedure Fix_LongestIban_IsKeptWhole;
    [Test] procedure Fix_UuidTransactionId_IsKeptWhole;
    [Test] procedure Fix_Description_IsStillLimited;
    [Test] procedure Fix_TlAlias_BecomesTry;
  end;

implementation

uses
  System.SysUtils, Entegre.Banka;

procedure TBankTransactionFixTests.Fix_FormattedIban_IsCompactedNotTruncated;
var
  T: TBankTransaction;
begin
  T := Default(TBankTransaction);
  T.IBAN := 'tr33 0006 1005 1978 6457 8413 26';          // 32 characters with the display spaces
  T.CounterIBAN := ' TR33 0006 1005 1978 6457 8413 26 ';
  T.BankIBAN := 'TR33 0006 1005 1978 6457 8413 26';
  T.Fix;
  Assert.AreEqual('TR330006100519786457841326', T.IBAN);
  Assert.AreEqual('TR330006100519786457841326', T.CounterIBAN);
  Assert.AreEqual('TR330006100519786457841326', T.BankIBAN);
end;

procedure TBankTransactionFixTests.Fix_LongestIban_IsKeptWhole;
var
  T: TBankTransaction;
begin
  // ISO 13616 allows 34 characters (Saint Lucia); the old limit of 30 cut the last four.
  T := Default(TBankTransaction);
  T.CounterIBAN := 'LC55HEMM000100010012001200023015';
  T.IBAN := 'LC55 HEMM 0001 0001 0012 0012 0002 3015';
  T.Fix;
  Assert.AreEqual('LC55HEMM000100010012001200023015', T.CounterIBAN);
  Assert.AreEqual('LC55HEMM000100010012001200023015', T.IBAN);
end;

procedure TBankTransactionFixTests.Fix_UuidTransactionId_IsKeptWhole;
var
  T: TBankTransaction;
begin
  T := Default(TBankTransaction);
  T.TransactionID := ' 0193a5c2-7d4e-7b21-9c3f-5e8a1d2b4c6f ';
  T.Fix;
  Assert.AreEqual('0193a5c2-7d4e-7b21-9c3f-5e8a1d2b4c6f', T.TransactionID);
end;

procedure TBankTransactionFixTests.Fix_Description_IsStillLimited;
var
  T: TBankTransaction;
begin
  T := Default(TBankTransaction);
  T.Description := StringOfChar('a', 300);
  T.Fix;
  Assert.AreEqual(250, Length(T.Description));
end;

procedure TBankTransactionFixTests.Fix_TlAlias_BecomesTry;
var
  T: TBankTransaction;
begin
  T := Default(TBankTransaction);
  T.CurrencyCode := ' tl ';
  T.Fix;
  Assert.AreEqual('TRY', T.CurrencyCode);
end;

initialization
  TDUnitX.RegisterTestFixture(TBankTransactionFixTests);

end.
