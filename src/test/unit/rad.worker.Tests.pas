unit rad.worker.Tests;

{ TRadWorkers: WaitJob contract and engine replacement (SRC-05, SRC-06 of the Codex src report). }

interface

uses
  System.SysUtils, System.Classes, System.SyncObjs, System.Diagnostics,
  DUnitX.TestFramework,
  rad.worker;

type
  [TestFixture]
  TRadWorkersTests = class
  private
    FWorkers: TRadWorkers;
    function WaitStatus(AId: TRadWorkerJobId; AStatus: TRadWorkerJobStatus; ATimeoutMs: Integer): Boolean;
    procedure CheckWaiterWoken(const AStop: TProc<TRadWorkerJobId>; const AWhat: string);
  public
    [Setup] procedure Setup;
    [TearDown] procedure TearDown;
    [Test] procedure WaitJob_JobAlreadyDone_ReturnsTrue;
    [Test] procedure WaitJob_MainThreadJob_ReturnsTrue;
    [Test] procedure WaitJob_TwoWaiters_BothWoken;
    [Test] procedure WaitJob_CancelledOrUnknown_ReturnsFalseAtOnce;
    [Test] procedure WaitJob_CancelWhileWaiting_WakesWithFalse;
    [Test] procedure WaitJob_ClearWhileWaiting_WakesWithFalse;
    [Test] procedure SetMaxWorkers_WhilePosting_EveryJobRuns;
  end;

implementation

procedure TRadWorkersTests.Setup;
begin
  FWorkers := TRadWorkers.Create(1, 4);
end;

procedure TRadWorkersTests.TearDown;
begin
  FreeAndNil(FWorkers);
end;

function TRadWorkersTests.WaitStatus(AId: TRadWorkerJobId; AStatus: TRadWorkerJobStatus;
  ATimeoutMs: Integer): Boolean;
var
  LWatch: TStopwatch;
begin
  LWatch := TStopwatch.StartNew;
  repeat
    if FWorkers.GetJobStatus(AId) = AStatus then
      Exit(True);
    CheckSynchronize(5);
  until LWatch.ElapsedMilliseconds > ATimeoutMs;
  Result := FWorkers.GetJobStatus(AId) = AStatus;
end;

procedure TRadWorkersTests.WaitJob_JobAlreadyDone_ReturnsTrue;
var
  LId: TRadWorkerJobId;
begin
  LId := FWorkers.Post(procedure begin end);
  Assert.IsTrue(WaitStatus(LId, jsDone, 2000), 'job did not finish');
  Assert.IsTrue(FWorkers.WaitJob(LId, 50, False), 'a finished job must not make WaitJob time out');
end;

procedure TRadWorkersTests.WaitJob_MainThreadJob_ReturnsTrue;
var
  LId: TRadWorkerJobId;
begin
  LId := FWorkers.PostMainThread(procedure begin end);
  Assert.IsTrue(FWorkers.WaitJob(LId, 2000, True), 'a main-thread job must wake WaitJob');
  Assert.AreEqual(Ord(jsDone), Ord(FWorkers.GetJobStatus(LId)));
end;

procedure TRadWorkersTests.WaitJob_TwoWaiters_BothWoken;
var
  LId: TRadWorkerJobId;
  LGate: TEvent;
  LOk1, LOk2: Boolean;
  T1, T2: TThread;
begin
  LGate := TEvent.Create(nil, True, False, '');
  try
    LId := FWorkers.Post(procedure begin LGate.WaitFor(5000); end);
    LOk1 := False;
    LOk2 := False;
    T1 := TThread.CreateAnonymousThread(procedure begin LOk1 := FWorkers.WaitJob(LId, 5000, False); end);
    T2 := TThread.CreateAnonymousThread(procedure begin LOk2 := FWorkers.WaitJob(LId, 5000, False); end);
    T1.FreeOnTerminate := False;
    T2.FreeOnTerminate := False;
    try
      T1.Start;
      T2.Start;
      Sleep(200);   // both registered while the job is held at the gate
      LGate.SetEvent;
      T1.WaitFor;
      T2.WaitFor;
    finally
      T1.Free;
      T2.Free;
    end;
    Assert.IsTrue(LOk1 and LOk2, Format('both waiters must be woken (%s, %s)',
      [BoolToStr(LOk1, True), BoolToStr(LOk2, True)]));
  finally
    LGate.Free;
  end;
end;

procedure TRadWorkersTests.WaitJob_CancelledOrUnknown_ReturnsFalseAtOnce;
var
  LId: TRadWorkerJobId;
  LWatch: TStopwatch;
begin
  LId := FWorkers.Delay(procedure begin end, 60000);
  FWorkers.Cancel(LId);
  LWatch := TStopwatch.StartNew;
  Assert.IsFalse(FWorkers.WaitJob(LId, 2000, False), 'a cancelled job never finishes');
  Assert.IsFalse(FWorkers.WaitJob(987654321, 2000, False), 'an unknown id never finishes');
  Assert.IsTrue(LWatch.ElapsedMilliseconds < 1000, 'nothing to wait for: return at once');
end;

// Cancel and Clear dropped the waiter without waking it: WaitJob(INFINITE) hung for good.
// The wait here is bounded so a regression fails the test instead of hanging the run.
procedure TRadWorkersTests.CheckWaiterWoken(const AStop: TProc<TRadWorkerJobId>; const AWhat: string);
const
  CWaitMs = 8000;
var
  LId: TRadWorkerJobId;
  LOk: Boolean;
  LElapsed: Int64;
  T: TThread;
begin
  LId := FWorkers.Delay(procedure begin end, 60000);
  LOk := True;
  LElapsed := -1;
  T := TThread.CreateAnonymousThread(
    procedure
    var
      LWatch: TStopwatch;
    begin
      LWatch := TStopwatch.StartNew;
      LOk := FWorkers.WaitJob(LId, CWaitMs, False);
      LElapsed := LWatch.ElapsedMilliseconds;
    end);
  T.FreeOnTerminate := False;
  try
    T.Start;
    Sleep(200);   // the waiter is registered
    AStop(LId);
    T.WaitFor;
  finally
    T.Free;
  end;
  Assert.IsFalse(LOk, AWhat + ': the job never runs, WaitJob must report False');
  Assert.IsTrue(LElapsed < CWaitMs div 2, Format('%s must wake the waiter, it waited %d ms', [AWhat, LElapsed]));
end;

procedure TRadWorkersTests.WaitJob_CancelWhileWaiting_WakesWithFalse;
var
  LWorkers: TRadWorkers;
begin
  LWorkers := FWorkers;
  CheckWaiterWoken(
    procedure(AId: TRadWorkerJobId)
    begin
      LWorkers.Cancel(AId);
    end, 'Cancel');
end;

procedure TRadWorkersTests.WaitJob_ClearWhileWaiting_WakesWithFalse;
var
  LWorkers: TRadWorkers;
begin
  LWorkers := FWorkers;
  CheckWaiterWoken(
    procedure(AId: TRadWorkerJobId)
    begin
      LWorkers.Clear;
    end, 'Clear');
end;

procedure TRadWorkersTests.SetMaxWorkers_WhilePosting_EveryJobRuns;
const
  CJobs = 300;
var
  LIds: array[0..CJobs - 1] of TRadWorkerJobId;
  LStop: Boolean;
  LResizer: TThread;
  I, LDone: Integer;
begin
  LStop := False;
  LResizer := TThread.CreateAnonymousThread(
    procedure
    var
      N: Integer;
    begin
      N := 0;
      while not LStop do
      begin
        FWorkers.MaxWorkers := 2 + (N mod 3);
        Inc(N);
        Sleep(1);
      end;
    end);
  LResizer.FreeOnTerminate := False;
  try
    LResizer.Start;
    for I := 0 to CJobs - 1 do
      LIds[I] := FWorkers.Post(procedure begin Sleep(1); end);
  finally
    LStop := True;
    LResizer.WaitFor;
    LResizer.Free;
  end;
  LDone := 0;
  for I := 0 to CJobs - 1 do
    if WaitStatus(LIds[I], jsDone, 5000) then
      Inc(LDone);
  Assert.AreEqual(CJobs, LDone, 'a job accepted during an engine swap was lost');
end;

initialization
  TDUnitX.RegisterTestFixture(TRadWorkersTests);

end.
