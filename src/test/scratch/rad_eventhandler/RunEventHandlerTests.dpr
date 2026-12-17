program RunEventHandlerTests;

{ rad.db TRadEventHandler DUnitX runner (scratch). build_and_run.bat [Win32|Win64] [norun]. }

{$APPTYPE CONSOLE}
{$STRONGLINKTYPES ON}

uses
  System.SysUtils,
  DUnitX.TestFramework,
  DUnitX.Loggers.Console,
  rad.db in '..\..\..\component\rad.db.pas',
  rad.db.eventhandler.Tests in '..\..\unit\rad.db.eventhandler.Tests.pas',
  rad.db.filter.Tests in '..\..\unit\rad.db.filter.Tests.pas';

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
