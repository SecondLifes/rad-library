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

initialization
  TDUnitX.RegisterTestFixture(TRadDbFilterTests);

end.
