unit rad.db.filter.Tests;

{ TRadDbFilter.ToSql: aralık koşullarının sınırları. }

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  TRadDbFilterTests = class
  public
    [Test] procedure Between_Integer_IsInclusive;
    [Test] procedure Between_DateField_UpperBoundIsNotShifted;
    [Test] procedure Between_DateTimeWholeDay_CoversTheWholeLastDay;
    [Test] procedure Between_DateTimeWithTime_KeepsTheGivenTime;
    [Test] procedure NotBetween_DateTimeWholeDay_IsTheComplement;
    [Test] procedure Between_NullUpper_IsGreaterEqual;
    [Test] procedure NotBetween_NullUpper_IsLess;
    [Test] procedure Integer_NonNumericText_Raises;
    [Test] procedure Bcd_IsANumberLiteral;
    [Test] procedure Boolean_IsTrueFalse;
    [Test] procedure UnsupportedType_Raises;
  end;

implementation

uses
  System.SysUtils, System.Variants, System.DateUtils, Data.DB, rad.db;

procedure TRadDbFilterTests.Between_Integer_IsInclusive;
begin
  Assert.AreEqual('n BETWEEN 1 AND 10', TRadDbFilter.ToSql(ftInteger, foBetween, 'n', 1, 10));
end;

procedure TRadDbFilterTests.Between_DateField_UpperBoundIsNotShifted;
begin
  // A date column has no time: "up to 31 January" must not reach 1 February.
  Assert.AreEqual('tarih BETWEEN ''2026-01-01'' AND ''2026-01-31''',
    TRadDbFilter.ToSql(ftDate, foBetween, 'tarih', EncodeDate(2026, 1, 1), EncodeDate(2026, 1, 31)));
end;

procedure TRadDbFilterTests.Between_DateTimeWholeDay_CoversTheWholeLastDay;
begin
  Assert.AreEqual('(zaman >= ''2026-01-01 00:00:00'' AND zaman < ''2026-02-01 00:00:00'')',
    TRadDbFilter.ToSql(ftDateTime, foBetween, 'zaman', EncodeDate(2026, 1, 1), EncodeDate(2026, 1, 31)));
end;

procedure TRadDbFilterTests.Between_DateTimeWithTime_KeepsTheGivenTime;
begin
  Assert.AreEqual('zaman BETWEEN ''2026-01-01 00:00:00'' AND ''2026-01-31 12:30:00''',
    TRadDbFilter.ToSql(ftDateTime, foBetween, 'zaman', EncodeDate(2026, 1, 1),
    EncodeDateTime(2026, 1, 31, 12, 30, 0, 0)));
end;

procedure TRadDbFilterTests.NotBetween_DateTimeWholeDay_IsTheComplement;
begin
  Assert.AreEqual('NOT (zaman >= ''2026-01-01 00:00:00'' AND zaman < ''2026-02-01 00:00:00'')',
    TRadDbFilter.ToSql(ftDateTime, foNotBetween, 'zaman', EncodeDate(2026, 1, 1), EncodeDate(2026, 1, 31)));
end;

procedure TRadDbFilterTests.Between_NullUpper_IsGreaterEqual;
begin
  Assert.AreEqual('n >=5', TRadDbFilter.ToSql(ftInteger, foBetween, 'n', 5, Null));
end;

procedure TRadDbFilterTests.NotBetween_NullUpper_IsLess;
begin
  // Outside [5, open end) is "below 5"; it used to become ">= 5", the opposite.
  Assert.AreEqual('n <5', TRadDbFilter.ToSql(ftInteger, foNotBetween, 'n', 5, Null));
end;

procedure TRadDbFilterTests.Integer_NonNumericText_Raises;
begin
  // The integer branch copied the text as it was: "1 or 1=1" reached the SQL.
  Assert.WillRaiseAny(procedure begin TRadDbFilter.ToSql(ftInteger, foEqual, 'n', '1 or 1=1', Null); end);
end;

procedure TRadDbFilterTests.Bcd_IsANumberLiteral;
begin
  // A money column produced "tutar =" (an empty value), an SQL syntax error at run time.
  Assert.AreEqual('tutar =12.5', TRadDbFilter.ToSql(ftFMTBcd, foEqual, 'tutar', 12.5, Null));
end;

procedure TRadDbFilterTests.Boolean_IsTrueFalse;
begin
  Assert.AreEqual('aktif =true', TRadDbFilter.ToSql(ftBoolean, foEqual, 'aktif', True, Null));
end;

procedure TRadDbFilterTests.UnsupportedType_Raises;
begin
  Assert.WillRaiseAny(procedure begin TRadDbFilter.ToSql(ftBlob, foEqual, 'b', 'x', Null); end);
end;

initialization
  TDUnitX.RegisterTestFixture(TRadDbFilterTests);

end.
