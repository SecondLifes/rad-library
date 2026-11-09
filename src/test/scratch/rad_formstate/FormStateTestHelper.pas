unit FormStateTestHelper;

{ The TRadAppStorage every form-state test runs against: a fresh temporary folder, user 'test'. }

interface

uses
  System.SysUtils,
  mormot.core.base,
  mormot.core.variants,
  rad.formstate.core,
  rad.formstate.store;

const
  TEST_USER = 'test';

type
  TStateTestStorage = class abstract
  public
    /// <summary>A new storage over a new temporary folder; it becomes TRadAppStorage.Default.</summary>
    class function Open(const APrefix: string; out ARoot: string): TRadAppStorage; static;
    /// <summary>Frees the storage (if still there) and deletes the folder.</summary>
    class procedure Close(var AStorage: TRadAppStorage; const ARoot: string); static;
    /// <summary>The record of TEST_USER\AName; nil when there is none.</summary>
    class function LoadDoc(AStorage: TRadAppStorage; const AName: string): IDocDict; static;
    class procedure SaveDoc(AStorage: TRadAppStorage; const AName: string; const ADoc: IDocDict); static;
    /// <summary>The file of TEST_USER\AName.</summary>
    class function FileOf(AStorage: TRadAppStorage; const AName: string): string; static;
  end;

implementation

uses
  System.IOUtils;

class function TStateTestStorage.Open(const APrefix: string; out ARoot: string): TRadAppStorage;
begin
  ARoot := TPath.Combine(TPath.GetTempPath, APrefix + TGuid.NewGuid.ToString);
  Result := TRadAppStorage.Create(nil);
  Result.Folder := ARoot;
  Result.User := TEST_USER;
end;

class procedure TStateTestStorage.Close(var AStorage: TRadAppStorage; const ARoot: string);
begin
  FreeAndNil(AStorage);
  if TDirectory.Exists(ARoot) then
    TDirectory.Delete(ARoot, True);
end;

class function TStateTestStorage.LoadDoc(AStorage: TRadAppStorage; const AName: string): IDocDict;
var
  LData: RawByteString;
  LError: string;
begin
  if not AStorage.Load(TEST_USER + '\' + AName, @LData) or not TRadStateDoc.Parse(LData, Result, LError) then
    Result := nil;
end;

class procedure TStateTestStorage.SaveDoc(AStorage: TRadAppStorage; const AName: string; const ADoc: IDocDict);
var
  LData: RawByteString;
begin
  LData := ADoc.Json;
  if not AStorage.Save(TEST_USER + '\' + AName, @LData) then
    raise Exception.Create('test record not written');
end;

class function TStateTestStorage.FileOf(AStorage: TRadAppStorage; const AName: string): string;
begin
  Result := AStorage.FileNameOf(TEST_USER + '\' + AName);
end;

end.
