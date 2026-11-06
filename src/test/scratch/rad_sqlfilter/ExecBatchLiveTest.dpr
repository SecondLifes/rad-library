program ExecBatchLiveTest;

(* TRadConnection.ExecBatch against SQL Server (localhost, Windows auth, rad_filter_test): every
   statement runs in one transaction, parameters bind per statement, a failing statement rolls the
   whole batch back. build_and_run.bat Win32 ExecBatchLiveTest *)

{$APPTYPE CONSOLE}

uses
  System.SysUtils,
  Uni, UniProvider, SQLServerUniProvider,
  rad.db;

var
  GFailed: Integer = 0;

procedure Check(ACondition: Boolean; const AName: string);
begin
  if ACondition then
    Writeln('OK   ', AName)
  else
  begin
    Writeln('FAIL ', AName);
    Inc(GFailed);
  end;
end;

function Count(ACn: TRadConnection): Integer;
begin
  Result := ACn.QueryInt('select count(*) from #eb', 0);
end;

procedure Run(ACn: TRadConnection);
var
  LRaised: Boolean;
begin
  ACn.Exec('create table #eb (n int not null)');
  ACn.ExecBatch(['insert into #eb values (1)', 'insert into #eb values (2)']);
  Check(Count(ACn) = 2, 'two statements run');
  ACn.ExecBatch(['insert into #eb values (:a)', 'insert into #eb values (:b)'],
    [TArray<Variant>.Create(7), TArray<Variant>.Create(8)]);
  Check(ACn.QueryInt('select sum(n) from #eb', 0) = 18, 'parameters bind per statement');
  LRaised := False;
  try
    ACn.ExecBatch(['insert into #eb values (3)', 'insert into #eb values (null)']);
  except
    on E: Exception do
      LRaised := True;
  end;
  Check(LRaised, 'a failing statement raises');
  Check(Count(ACn) = 4, 'and rolls the whole batch back');
  // TRadConnection.InTransaction(AProc) hides the inherited property (E2250): ask the ancestor.
  Check(not TUniConnection(ACn).InTransaction, 'no transaction left open');
end;

var
  LCn: TRadConnection;
begin
  LCn := TRadConnection.Create(nil);
  try
    LCn.ProviderName := 'SQL Server';
    LCn.Server := GetEnvironmentVariable('RAD_MS_SERVER');
    if LCn.Server = '' then
      LCn.Server := 'localhost';
    LCn.Database := 'rad_filter_test';
    LCn.SpecificOptions.Values['Authentication'] := 'auWindows';
    LCn.SpecificOptions.Values['Provider'] := 'prDirect';
    LCn.LoginPrompt := False;
    LCn.Connect;
    Run(LCn);
  finally
    LCn.Free;
  end;
  if GFailed > 0 then
  begin
    Writeln(GFailed, ' failed');
    ExitCode := 1;
  end
  else
    Writeln('all passed');
end.
