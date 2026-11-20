program RunReportTests;

{ rad.reports DUnitX tests, registered before only in the legacy src/test/RunTests.dpr, which no longer
  compiles. The database tests skip themselves when RAPOR_TEST_PGPWD is empty (build_and_run.bat fills
  it from the local test-db.env).
  Application.OnException is set: an exception raised while the message loop runs (timers, queued calls)
  would otherwise open a dialog and stop an unattended run. It is printed, and the run fails. }

{$APPTYPE CONSOLE}
{$STRONGLINKTYPES ON}

uses
  System.SysUtils,
  Vcl.Forms,
  DUnitX.TestFramework,
  DUnitX.Loggers.Console,
  rad.reports.Tests,
  rad.reports.db.Tests;

type
  TUnhandled = class
  public
    Count: Integer;
    procedure Handle(Sender: TObject; E: Exception);
  end;

procedure TUnhandled.Handle(Sender: TObject; E: Exception);
begin
  Inc(Count);
  System.Writeln('UNHANDLED (message loop): ', E.ClassName, ': ', E.Message,
    Format(' at $%p, module base $%p', [ExceptAddr, Pointer(HInstance)]));
end;

var
  LRunner: ITestRunner;
  LResults: IRunResults;
  LUnhandled: TUnhandled;
begin
  ReportMemoryLeaksOnShutdown := True;
  Application.Initialize;
  LUnhandled := TUnhandled.Create;
  try
    Application.OnException := LUnhandled.Handle;
    try
      LRunner := TDUnitX.CreateRunner;
      LRunner.UseRTTI := True;
      LRunner.AddLogger(TDUnitXConsoleLogger.Create(True));
      LResults := LRunner.Execute;
      if not LResults.AllPassed then
        System.ExitCode := 1;
    except
      on E: Exception do
      begin
        System.Writeln(E.ClassName, ': ', E.Message);
        System.ExitCode := 2;
      end;
    end;
    if LUnhandled.Count > 0 then
    begin
      System.Writeln(Format('%d unhandled exception(s) in the message loop', [LUnhandled.Count]));
      System.ExitCode := 1;
    end;
  finally
    Application.OnException := nil;
    LUnhandled.Free;
  end;
end.
