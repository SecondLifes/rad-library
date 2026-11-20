unit rad.script.jobs;

(* KP görevleri: `olay` script'leri rad.eventbus kanalına abone olur, `zaman` script'leri rad.worker
   planıyla çalışır. Her tetiklemede yeni motor (thread başına scripter), süre sınırı OnExecHook ile.
   Aynı script'in önceki çalışması sürüyorsa yeni tetikleme atlanır (yeniden giriş yok).
   Ömür: her Start paketleri ve olayları referans sayılı bir "nesil"e verir; abonelik ve plan
   closure'ları ile çalışan her script o nesli tutar. Stop/Refresh nesli emekliye ayırır ama
   serbest bırakmaz: çalışan script kendi paketiyle biter (Unsubscribe ve Cancel çalışanı beklemez). *)

interface

uses
  System.SysUtils, System.Classes, System.Generics.Collections, System.SyncObjs,
  mormot.core.variants, mormot.core.unicode,
  rad.script, rad.script.engine, rad.eventbus, rad.worker, rad.date;

type
  /// Script'e `Olay` adıyla açılan tetikleme bilgisi.
  TRadScriptEvent = class
  private
    FChannel: string;
    FJson: string;
    FTime: TDateTime;
    FPackageCode: string;
    FScriptCode: string;
  public
    /// IDE deneme olayı için; KP'de Run doldurur.
    procedure Fill(const AChannel, AJson, APackageCode, AScriptCode: string);
    property Channel: string read FChannel;
    property Json: string read FJson;
    property Time: TDateTime read FTime;
    property PackageCode: string read FPackageCode;
    property ScriptCode: string read FScriptCode;
  end;

  TRadScriptJobEvent = reference to procedure(AScript: TRadScript);
  TRadScriptJobErrorEvent = reference to procedure(AScript: TRadScript; E: Exception);
  TRadScriptPrepareEvent = reference to procedure(AEngine: TRadScriptEngine);

  TRadScriptJobs = class
  private
    FStore: IRadScriptStore;
    FBus: TChannelBus;
    FWorkers: TRadWorkers;
    FDeadlineMs: Cardinal;
    FSubs: TList<IChannelSubscription>;
    FJobs: TList<TRadWorkerJobId>;
    FRunSet: IInterface;               // çalışan script kimlikleri; nesiller arasında ortak
    FGeneration: IInterface;           // etkin nesil (implementation'daki IScriptGeneration)
    FRetired: TList<IInterface>;       // Stop'la emekliye ayrılmış, işi sürebilecek nesiller
    FOnError: TRadScriptJobErrorEvent;
    FOnSkipped: TRadScriptJobEvent;
    FOnRun: TRadScriptJobEvent;
    FOnPrepare: TRadScriptPrepareEvent;
    function DefaultWaitMs: Cardinal;
  public
    constructor Create(const AStore: IRadScriptStore; ABus: TChannelBus; AWorkers: TRadWorkers; ADeadlineMs: Cardinal);
    /// Stop + çalışan script'lerin bitmesini bekler (süre sınırı + 5 sn; sınır yoksa 30 sn).
    destructor Destroy; override;
    /// Aktif paketlerin `olay`/`zaman` script'lerini bağlar. Olaylar (OnError...) bu anda kopyalanır.
    procedure Start;
    /// Stop + Start: paket değişince çağrılır. Çalışan script'i beklemez.
    procedure Refresh;
    /// Abonelik ve planları kaldırır; çalışan script'i beklemez (kendi paketiyle biter).
    procedure Stop;
    /// Emekli nesillerde çalışan script kalmayana kadar bekler; süre dolarsa False.
    /// Bir script'in içinden çağrılırsa o script'i beklemez, False döner.
    function WaitIdle(ATimeoutMs: Cardinal): Boolean;
    function ScriptCount: Integer;
    /// Çalışma hatası/zaman aşımı; nil → yutulur (KP durmaz).
    property OnError: TRadScriptJobErrorEvent read FOnError write FOnError;
    /// Önceki çalışma bitmeden gelen tetikleme.
    property OnSkipped: TRadScriptJobEvent read FOnSkipped write FOnSkipped;
    property OnRun: TRadScriptJobEvent read FOnRun write FOnRun;
    /// Her çalıştırma öncesi motora nesne açmak için (facade, 4. aşama).
    property OnPrepare: TRadScriptPrepareEvent read FOnPrepare write FOnPrepare;
  end;

implementation

const
  ROUTINE_RUN = 'Calistir';
  WAIT_MARGIN_MS = 5000;
  WAIT_NO_DEADLINE_MS = 30000;

type
  IScriptRunSet = interface
    ['{6A0E4C2B-7D1F-4E93-9B5A-2C8F31D07E64}']
    function TryBegin(AId: Integer): Boolean;
    procedure EndRun(AId: Integer);
  end;

  TScriptRunSet = class(TInterfacedObject, IScriptRunSet)
  private
    FLock: TCriticalSection;
    FIds: TDictionary<Integer, Boolean>;
  public
    constructor Create;
    destructor Destroy; override;
    function TryBegin(AId: Integer): Boolean;
    procedure EndRun(AId: Integer);
  end;

  IScriptGeneration = interface
    ['{B3D95F17-0C6A-4F28-8E41-7A2D6C9E13F0}']
    procedure Run(APkg: TRadScriptPackage; AScript: TRadScript; const AChannel, AJson: string);
    procedure Retire;
    function WaitIdle(ATimeoutMs: Cardinal): Boolean;
    function Packages: TRadScriptPackages;
  end;

  /// Bir Start'ın paketleri ve olay kopyaları. Kendini tutan son closure ya da çalışma bitince ölür.
  TScriptGeneration = class(TInterfacedObject, IScriptGeneration)
  private
    FPackages: TRadScriptPackages;
    FRunSet: IScriptRunSet;
    FDeadlineMs: Cardinal;
    FOnError: TRadScriptJobErrorEvent;
    FOnSkipped: TRadScriptJobEvent;
    FOnRun: TRadScriptJobEvent;
    FOnPrepare: TRadScriptPrepareEvent;
    FStateLock: TCriticalSection;
    FActive: Integer;
    FRetired: Boolean;
    FIdle: TEvent;
    function Enter: Boolean;
    procedure Leave;
    procedure Execute(APkg: TRadScriptPackage; AScript: TRadScript; const AChannel, AJson: string);
  public
    constructor Create(APackages: TRadScriptPackages; const ARunSet: IScriptRunSet; ADeadlineMs: Cardinal;
      const AOnError: TRadScriptJobErrorEvent; const AOnSkipped, AOnRun: TRadScriptJobEvent;
      const AOnPrepare: TRadScriptPrepareEvent);
    destructor Destroy; override;
    procedure Run(APkg: TRadScriptPackage; AScript: TRadScript; const AChannel, AJson: string);
    procedure Retire;
    function WaitIdle(ATimeoutMs: Cardinal): Boolean;
    function Packages: TRadScriptPackages;
  end;

threadvar
  // Bu thread'de çalışan nesil: kendi script'inden WaitIdle çağrılırsa kendini beklemesin.
  GCurrentGeneration: Pointer;

{ TScriptRunSet }

constructor TScriptRunSet.Create;
begin
  inherited Create;
  FLock := TCriticalSection.Create;
  FIds := TDictionary<Integer, Boolean>.Create;
end;

destructor TScriptRunSet.Destroy;
begin
  FIds.Free;
  FLock.Free;
  inherited;
end;

function TScriptRunSet.TryBegin(AId: Integer): Boolean;
begin
  FLock.Enter;
  try
    Result := not FIds.ContainsKey(AId);
    if Result then FIds.Add(AId, True);
  finally
    FLock.Leave;
  end;
end;

procedure TScriptRunSet.EndRun(AId: Integer);
begin
  FLock.Enter;
  try
    FIds.Remove(AId);
  finally
    FLock.Leave;
  end;
end;

{ TScriptGeneration }

constructor TScriptGeneration.Create(APackages: TRadScriptPackages; const ARunSet: IScriptRunSet;
  ADeadlineMs: Cardinal; const AOnError: TRadScriptJobErrorEvent; const AOnSkipped, AOnRun: TRadScriptJobEvent;
  const AOnPrepare: TRadScriptPrepareEvent);
begin
  inherited Create;
  FPackages := APackages;
  FRunSet := ARunSet;
  FDeadlineMs := ADeadlineMs;
  FOnError := AOnError;
  FOnSkipped := AOnSkipped;
  FOnRun := AOnRun;
  FOnPrepare := AOnPrepare;
  FStateLock := TCriticalSection.Create;
  FIdle := TEvent.Create(nil, True, True, '');
end;

destructor TScriptGeneration.Destroy;
begin
  FIdle.Free;
  FStateLock.Free;
  FPackages.Free;
  inherited;
end;

function TScriptGeneration.Packages: TRadScriptPackages;
begin
  Result := FPackages;
end;

// Sayaç ve olay aynı kilitte: bitişin SetEvent'i yeni başlayanın ResetEvent'ini ezmesin.
function TScriptGeneration.Enter: Boolean;
begin
  FStateLock.Enter;
  try
    Result := not FRetired;
    if Result then
    begin
      Inc(FActive);
      FIdle.ResetEvent;
    end;
  finally
    FStateLock.Leave;
  end;
end;

procedure TScriptGeneration.Leave;
begin
  FStateLock.Enter;
  try
    Dec(FActive);
    if FActive = 0 then FIdle.SetEvent;
  finally
    FStateLock.Leave;
  end;
end;

procedure TScriptGeneration.Retire;
begin
  FStateLock.Enter;
  try
    FRetired := True;
  finally
    FStateLock.Leave;
  end;
end;

function TScriptGeneration.WaitIdle(ATimeoutMs: Cardinal): Boolean;
begin
  if GCurrentGeneration = Pointer(Self) then
    Exit(False);
  Result := FIdle.WaitFor(ATimeoutMs) = wrSignaled;
end;

procedure TScriptGeneration.Run(APkg: TRadScriptPackage; AScript: TRadScript; const AChannel, AJson: string);
var
  LOuter: Pointer;
begin
  if not Enter then
    Exit;   // Stop'tan sonra gelen tetikleme
  LOuter := GCurrentGeneration;
  GCurrentGeneration := Pointer(Self);
  try
    if not FRunSet.TryBegin(AScript.Id) then
    begin
      if Assigned(FOnSkipped) then FOnSkipped(AScript);
      Exit;
    end;
    try
      Execute(APkg, AScript, AChannel, AJson);
    finally
      FRunSet.EndRun(AScript.Id);
    end;
  finally
    GCurrentGeneration := LOuter;
    Leave;
  end;
end;

procedure TScriptGeneration.Execute(APkg: TRadScriptPackage; AScript: TRadScript; const AChannel, AJson: string);
var
  LEngine: TRadScriptEngine;
  LEvent: TRadScriptEvent;
  L: TRadScript;
  LRes: TRadScriptResource;
begin
  LEvent := TRadScriptEvent.Create;
  try
    LEngine := TRadScriptEngine.Create;
    try
      LEvent.Fill(AChannel, AJson, APkg.Code, AScript.Code);
      for L in APkg.Scripts do
        if L.Active and (L.Kind in [skLibrary, skWindow]) then
        begin
          LEngine.AddScript(L);
          if L.Kind = skWindow then
          begin
            LRes := APkg.ResourceByName(L.DfmFileName);
            if LRes <> nil then LEngine.SetFormResource(L.Code, TEncoding.UTF8.GetString(LRes.Content));
          end;
        end;
      LEngine.AddScript(AScript);
      LEngine.PackageIds := [APkg.Id];
      LEngine.Expose('Olay', LEvent);
      if Assigned(FOnPrepare) then FOnPrepare(LEngine);
      try
        LEngine.Compile;
        LEngine.SetDeadline(FDeadlineMs);
        if Assigned(FOnRun) then FOnRun(AScript);
        LEngine.Call(AScript.Code, ROUTINE_RUN, [LEvent]);
      except
        on E: Exception do
          if Assigned(FOnError) then FOnError(AScript, E);
      end;
    finally
      LEngine.Free;
    end;
  finally
    LEvent.Free;
  end;
end;

{ TRadScriptEvent }

procedure TRadScriptEvent.Fill(const AChannel, AJson, APackageCode, AScriptCode: string);
begin
  FChannel := AChannel;
  FJson := AJson;
  FTime := Now;
  FPackageCode := APackageCode;
  FScriptCode := AScriptCode;
end;

{ TRadScriptJobs }

constructor TRadScriptJobs.Create(const AStore: IRadScriptStore; ABus: TChannelBus; AWorkers: TRadWorkers;
  ADeadlineMs: Cardinal);
begin
  inherited Create;
  FStore := AStore;
  FBus := ABus;
  FWorkers := AWorkers;
  FDeadlineMs := ADeadlineMs;
  FSubs := TList<IChannelSubscription>.Create;
  FJobs := TList<TRadWorkerJobId>.Create;
  FRetired := TList<IInterface>.Create;
  FRunSet := TScriptRunSet.Create as IScriptRunSet;
end;

destructor TRadScriptJobs.Destroy;
begin
  Stop;
  WaitIdle(DefaultWaitMs);   // süre dolarsa nesil kendi kendini tutar, burada serbest kalmaz
  FRetired.Free;
  FJobs.Free;
  FSubs.Free;
  inherited;
end;

function TRadScriptJobs.DefaultWaitMs: Cardinal;
begin
  if FDeadlineMs > 0 then
    Result := FDeadlineMs + WAIT_MARGIN_MS
  else
    Result := WAIT_NO_DEADLINE_MS;
end;

function TRadScriptJobs.WaitIdle(ATimeoutMs: Cardinal): Boolean;
var
  I: Integer;
  LStart: UInt64;
  LLeft: Int64;
begin
  Result := True;
  LStart := TThread.GetTickCount64;
  for I := FRetired.Count - 1 downto 0 do
  begin
    LLeft := Int64(ATimeoutMs) - Int64(TThread.GetTickCount64 - LStart);
    if LLeft < 0 then LLeft := 0;
    if (FRetired[I] as IScriptGeneration).WaitIdle(Cardinal(LLeft)) then
      FRetired.Delete(I)
    else
      Result := False;
  end;
end;

// Döngü içinde closure: değişken değil değer yakalansın diye fabrika (threading-patterns kuralı).
// Closure nesli (arayüz) tutar: paket ve script, closure ya da çalışma sürdükçe yaşar.
function MakeJsonHandler(const AGen: IScriptGeneration; APkg: TRadScriptPackage;
  AScript: TRadScript): TChannelHandlerJson;
begin
  Result := procedure(const AJson: IDocDict)
    var
      LJson: string;
    begin
      if AJson <> nil then LJson := Utf8ToString(AJson.Json) else LJson := '';
      AGen.Run(APkg, AScript, AScript.Target, LJson);
    end;
end;

function MakePlanProc(const AGen: IScriptGeneration; APkg: TRadScriptPackage; AScript: TRadScript): TRadWorkerProc;
begin
  Result := procedure
    begin
      AGen.Run(APkg, AScript, '', '');
    end;
end;

procedure TRadScriptJobs.Start;
var
  LGen: IScriptGeneration;
  P: TRadScriptPackage;
  S: TRadScript;
begin
  Stop;
  LGen := TScriptGeneration.Create(FStore.LoadPackages(False), FRunSet as IScriptRunSet, FDeadlineMs,
    FOnError, FOnSkipped, FOnRun, FOnPrepare);
  FGeneration := LGen;
  for P in LGen.Packages do
    for S in P.Scripts do
    begin
      if not S.Active then Continue;
      case S.Kind of
        skEvent:
          FSubs.Add(FBus.Subscribe(S.Target, dmAsync, MakeJsonHandler(LGen, P, S)));
        skSchedule:
          FJobs.Add(FWorkers.Plan(MakePlanProc(LGen, P, S), TDtSchedule.Create(S.Target)));
      end;
    end;
end;

procedure TRadScriptJobs.Refresh;
begin
  Start;
end;

procedure TRadScriptJobs.Stop;
var
  LSub: IChannelSubscription;
  LId: TRadWorkerJobId;
begin
  for LSub in FSubs do
    LSub.Unsubscribe;
  FSubs.Clear;
  for LId in FJobs do
    FWorkers.Cancel(LId);
  FJobs.Clear;
  if FGeneration <> nil then
  begin
    (FGeneration as IScriptGeneration).Retire;
    FRetired.Add(FGeneration);
    FGeneration := nil;
  end;
  WaitIdle(0);   // bitmiş nesilleri bırak
end;

function TRadScriptJobs.ScriptCount: Integer;
begin
  Result := FSubs.Count + FJobs.Count;
end;

initialization
  TRadScriptEngine.RegisterClass(TRadScriptEvent);

end.
