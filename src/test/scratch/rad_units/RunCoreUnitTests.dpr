program RunCoreUnitTests;

{ Core DUnitX tests that were registered only in the legacy src/test/RunTests.dpr, which no longer
  compiles (its paths point to an old machine). Built with -$Q+ -$R+ by build_and_run.bat. The
  report tests need FastReport and a database, so they stay out of this offline runner. }

{$APPTYPE CONSOLE}
{$STRONGLINKTYPES ON}

uses
  System.SysUtils,
  DUnitX.TestFramework,
  DUnitX.Loggers.Console,
  Entegre.Banka.Tests,
  help.date.Tests,
  help.str.Tests,
  rad.cmd.Tests,
  rad.date.Tests,
  rad.eventbus.Tests,
  rad.permission.Tests,
  rad.thread.Tests,
  rad.utils.Tests,
  rad.worker.Tests;

var
  LRunner: ITestRunner;
  LResults: IRunResults;
begin
  ReportMemoryLeaksOnShutdown := True;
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
end.
