unit rad.formstate.store.Tests;

{ DUnitX tests of rad.formstate.store (TRadAppStorage) and of the document and provider helpers of
  rad.formstate.core it relies on. File tests run in a fresh temporary folder that TearDown removes. }

interface

uses
  System.SysUtils,
  System.Classes,
  DUnitX.TestFramework,
  mormot.core.base,
  mormot.core.variants,
  rad.formstate.core,
  rad.formstate.store;

type
  [TestFixture]
  TRadAppStorageTests = class
  private
    FRoot: string;
    FStorage: TRadAppStorage;
    FEvents: TStringList;
    FEventData: RawByteString;
    procedure EventLoad(Sender: TRadAppStorage; const AKey: string; AData: PRawByteString; var AFound: Boolean);
    procedure EventSave(Sender: TRadAppStorage; const AKey: string; AData: PRawByteString);
    procedure EventDelete(Sender: TRadAppStorage; const AKey: string);
    function NewDoc(AWidth: Integer): IDocDict;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure File_SaveThenLoad_ReturnsSameBytes;
    [Test]
    procedure File_LoadMissing_ReturnsFalse;
    [Test]
    procedure File_SaveTwice_OverwritesAndLeavesNoTempFile;
    [Test]
    procedure File_KeySegments_AreFolders;
    [Test]
    procedure File_HostileKey_StaysUnderFolder;
    [Test]
    procedure File_SafeSegment_HandlesWindowsNames;
    [Test]
    procedure File_DifferentKeys_DifferentFiles;
    [Test]
    procedure File_EmptyFolder_IsLocalAppData;
    [Test]
    procedure File_Delete_RemovesFile;
    [Test]
    procedure Events_ReplaceTheFile;
    [Test]
    procedure Events_NotFound_LoadIsFalse;
    [Test]
    procedure Default_FirstCreated_ClearedOnFree;
    [Test]
    procedure Allows_FollowsGridAndLayoutSwitches;
    [Test]
    procedure Doc_Parse_AcceptsOnlySupportedObjects;
    [Test]
    procedure Doc_ContentHash_IgnoresSavedAt;
    [Test]
    procedure Providers_SameNameReplaces_RemoveDrops;
  end;

implementation

uses
  System.IOUtils,
  mormot.core.text,
  mormot.core.unicode;

const
  KEY = 'emrah\TLoginForm';

type
  TFakeProvider = class(TInterfacedObject, IRadStateProvider)
  private
    FName: RawUtf8;
    FVersion: Integer;
  public
    constructor Create(const AName: RawUtf8; AVersion: Integer);
    function Name: RawUtf8;
    function Version: Integer;
    function Wants(AOwner: TComponent): Boolean;
    procedure Save(AOwner: TComponent; const ADoc: IDocDict);
    procedure Load(AOwner: TComponent; const ADoc: IDocDict);
  end;

constructor TFakeProvider.Create(const AName: RawUtf8; AVersion: Integer);
begin
  inherited Create;
  FName := AName;
  FVersion := AVersion;
end;

function TFakeProvider.Name: RawUtf8;
begin
  Result := FName;
end;

function TFakeProvider.Version: Integer;
begin
  Result := FVersion;
end;

function TFakeProvider.Wants(AOwner: TComponent): Boolean;
begin
  Result := False;
end;

procedure TFakeProvider.Save(AOwner: TComponent; const ADoc: IDocDict);
begin
end;

procedure TFakeProvider.Load(AOwner: TComponent; const ADoc: IDocDict);
begin
end;

{ TRadAppStorageTests }

procedure TRadAppStorageTests.Setup;
begin
  FRoot := TPath.Combine(TPath.GetTempPath, 'radfs_' + TGuid.NewGuid.ToString);
  FStorage := TRadAppStorage.Create(nil);
  FStorage.Folder := FRoot;
  FEvents := TStringList.Create;
end;

procedure TRadAppStorageTests.TearDown;
begin
  FreeAndNil(FStorage);
  FreeAndNil(FEvents);
  if TDirectory.Exists(FRoot) then
    TDirectory.Delete(FRoot, True);
end;

procedure TRadAppStorageTests.EventLoad(Sender: TRadAppStorage; const AKey: string; AData: PRawByteString;
  var AFound: Boolean);
begin
  FEvents.Add('load ' + AKey);
  AData^ := FEventData;
  AFound := FEventData <> '';
end;

procedure TRadAppStorageTests.EventSave(Sender: TRadAppStorage; const AKey: string; AData: PRawByteString);
begin
  FEvents.Add('save ' + AKey);
  FEventData := AData^;
end;

procedure TRadAppStorageTests.EventDelete(Sender: TRadAppStorage; const AKey: string);
begin
  FEvents.Add('delete ' + AKey);
  FEventData := '';
end;

function TRadAppStorageTests.NewDoc(AWidth: Integer): IDocDict;
begin
  Result := TRadStateDoc.New(TRadStateKey.Make('emrah', 'TLoginForm'), 'TLoginForm', 1, RAD_STATE_DEFAULT_PPI);
  Result.D[RAD_STATE_SECTION_PROPS] := DocDict(FormatUtf8('{"Edit1":{"Width":%}}', [AWidth]), mFastFloat);
  Result.U['note'] := 'Çığ';
end;

procedure TRadAppStorageTests.File_SaveThenLoad_ReturnsSameBytes;
var
  LData, LBack: RawByteString;
begin
  LData := RawByteString('a') + AnsiChar(0) + AnsiChar(255) + RawByteString('{x}');
  Assert.IsTrue(FStorage.Save(KEY, @LData));
  Assert.IsTrue(FStorage.Load(KEY, @LBack));
  Assert.IsTrue(LBack = LData);
end;

procedure TRadAppStorageTests.File_LoadMissing_ReturnsFalse;
var
  LBack: RawByteString;
begin
  LBack := 'old';
  Assert.IsFalse(FStorage.Load(KEY, @LBack));
  Assert.IsTrue(LBack = '', 'the buffer is cleared');
end;

procedure TRadAppStorageTests.File_SaveTwice_OverwritesAndLeavesNoTempFile;
var
  LData, LBack: RawByteString;
begin
  LData := 'first';
  FStorage.Save(KEY, @LData);
  LData := 'second';
  FStorage.Save(KEY, @LData);
  Assert.IsTrue(FStorage.Load(KEY, @LBack));
  Assert.IsTrue(LBack = 'second');
  Assert.AreEqual(0, Integer(Length(TDirectory.GetFiles(FRoot, '*.tmp', TSearchOption.soAllDirectories))));
end;

procedure TRadAppStorageTests.File_KeySegments_AreFolders;
var
  LData: RawByteString;
begin
  LData := 'x';
  FStorage.Save('desktop\base', @LData);
  Assert.IsTrue(FileExists(TPath.Combine(FRoot, 'desktop\base.state')));
  Assert.AreEqual(TPath.Combine(FRoot, 'emrah\TLoginForm.state'), string(FStorage.FileNameOf(KEY)));
end;

procedure TRadAppStorageTests.File_HostileKey_StaysUnderFolder;
const
  HOSTILE: array[0..4] of string = ('..\..\x', 'a/b:c\CON', 'x\..\..\y', '..\..\Windows\win', '');
var
  I: Integer;
  LFile: string;
  LData: RawByteString;
begin
  LData := 'x';
  for I := Low(HOSTILE) to High(HOSTILE) do
  begin
    Assert.IsTrue(FStorage.Save(HOSTILE[I], @LData), HOSTILE[I]);
    LFile := FStorage.FileNameOf(HOSTILE[I]);
    Assert.IsTrue(LFile.StartsWith(IncludeTrailingPathDelimiter(FRoot), True), LFile);
    Assert.IsTrue(FileExists(LFile), LFile);
  end;
end;

procedure TRadAppStorageTests.File_SafeSegment_HandlesWindowsNames;
begin
  Assert.AreEqual('%2E%2E', TRadAppStorage.SafeSegment('..'));
  Assert.AreEqual('%', TRadAppStorage.SafeSegment(''));
  Assert.AreEqual('%CON', TRadAppStorage.SafeSegment('CON'));
  Assert.AreEqual('%con.txt', TRadAppStorage.SafeSegment('con.txt'));
  Assert.AreEqual('%LPT9', TRadAppStorage.SafeSegment('LPT9'));
  Assert.AreEqual('a%3Ab%2Fc', TRadAppStorage.SafeSegment('a:b/c'));
  Assert.AreEqual('x%2E%20%2E', TRadAppStorage.SafeSegment('x. .'));
  Assert.AreEqual('50%25', TRadAppStorage.SafeSegment('50%'));
  Assert.AreEqual('Çığ', TRadAppStorage.SafeSegment('Çığ'));
  Assert.AreEqual('CONSOLE', TRadAppStorage.SafeSegment('CONSOLE'));
  Assert.AreEqual('a_b', TRadAppStorage.SafeSegment('a_b'));
end;

procedure TRadAppStorageTests.File_DifferentKeys_DifferentFiles;
const
  // Her çift eskiden aynı dosyaya düşüyordu: geçersiz karakter -> '_', sondaki nokta kırpılır, ayrılmış ada '_' eklenir.
  PAIRS: array[0..3, 0..1] of string = (('Ops:EU\TForm', 'Ops_EU\TForm'), ('ali.\TForm', 'ali\TForm'),
    ('CON\TForm', '_CON\TForm'), ('a?b\TForm', 'a*b\TForm'));
var
  I: Integer;
begin
  for I := Low(PAIRS) to High(PAIRS) do
    Assert.AreNotEqual(string(FStorage.FileNameOf(PAIRS[I, 0])), string(FStorage.FileNameOf(PAIRS[I, 1])),
      PAIRS[I, 0] + ' / ' + PAIRS[I, 1]);
end;

procedure TRadAppStorageTests.File_EmptyFolder_IsLocalAppData;
begin
  FStorage.Folder := '';
  Assert.AreEqual(TPath.Combine(TPath.Combine(GetEnvironmentVariable('LOCALAPPDATA'),
    ChangeFileExt(ExtractFileName(ParamStr(0)), '')), 'state'), string(TRadAppStorage.DefaultFolder));
  Assert.AreEqual(TPath.Combine(TRadAppStorage.DefaultFolder, 'emrah\TLoginForm.state'),
    string(FStorage.FileNameOf(KEY)));
  FStorage.Folder := 'ayar';
  Assert.AreEqual(ExtractFilePath(ParamStr(0)) + 'ayar\emrah\TLoginForm.state', string(FStorage.FileNameOf(KEY)),
    'a relative folder starts at the exe folder');
end;

procedure TRadAppStorageTests.File_Delete_RemovesFile;
var
  LData: RawByteString;
begin
  LData := 'x';
  FStorage.Save(KEY, @LData);
  FStorage.Delete(KEY);
  Assert.IsFalse(FileExists(FStorage.FileNameOf(KEY)));
  FStorage.Delete(KEY); // deleting a missing record is not an error
end;

procedure TRadAppStorageTests.Events_ReplaceTheFile;
var
  LData, LBack: RawByteString;
begin
  FStorage.OnLoad := EventLoad;
  FStorage.OnSave := EventSave;
  FStorage.OnDelete := EventDelete;
  LData := 'v';
  Assert.IsTrue(FStorage.Save(KEY, @LData));
  Assert.IsTrue(FStorage.Load(KEY, @LBack));
  Assert.IsTrue(LBack = 'v');
  FStorage.Delete(KEY);
  Assert.AreEqual('save ' + KEY + sLineBreak + 'load ' + KEY + sLineBreak + 'delete ' + KEY + sLineBreak,
    FEvents.Text);
  Assert.IsFalse(TDirectory.Exists(FRoot), 'no file was written');
end;

procedure TRadAppStorageTests.Events_NotFound_LoadIsFalse;
var
  LBack: RawByteString;
begin
  FStorage.OnLoad := EventLoad;
  FEventData := '';
  Assert.IsFalse(FStorage.Load(KEY, @LBack));
end;

procedure TRadAppStorageTests.Default_FirstCreated_ClearedOnFree;
var
  LSecond: TRadAppStorage;
begin
  Assert.AreSame(FStorage, TRadAppStorage.Default, 'Setup created the first one');
  LSecond := TRadAppStorage.Create(nil);
  try
    Assert.AreSame(FStorage, TRadAppStorage.Default, 'a second one does not take over');
  finally
    LSecond.Free;
  end;
  FreeAndNil(FStorage);
  Assert.IsNull(TRadAppStorage.Default);
end;

procedure TRadAppStorageTests.Allows_FollowsGridAndLayoutSwitches;
begin
  Assert.IsTrue(FStorage.Allows(RAD_STATE_PROVIDER_GRID));
  Assert.IsTrue(FStorage.Allows(RAD_STATE_PROVIDER_LAYOUT));
  FStorage.SaveGrids := False;
  Assert.IsFalse(FStorage.Allows(RAD_STATE_PROVIDER_GRID));
  Assert.IsTrue(FStorage.Allows(RAD_STATE_PROVIDER_LAYOUT));
  FStorage.SaveLayouts := False;
  Assert.IsFalse(FStorage.Allows(RAD_STATE_PROVIDER_LAYOUT));
  Assert.IsTrue(FStorage.Allows('other'), 'a provider without a switch always runs');
end;

procedure TRadAppStorageTests.Doc_Parse_AcceptsOnlySupportedObjects;
var
  LDoc: IDocDict;
  LError: string;
begin
  Assert.IsTrue(TRadStateDoc.Parse(NewDoc(120).Json, LDoc, LError), LError);
  Assert.AreEqual(Int64(120), LDoc.O[RAD_STATE_SECTION_PROPS].O['Edit1'].I['Width']);
  Assert.IsFalse(TRadStateDoc.Parse('{"schema":1,', LDoc, LError), 'broken JSON');
  Assert.IsNull(LDoc);
  Assert.IsFalse(TRadStateDoc.Parse('RADS'#1#7'AES-GCM...', LDoc, LError), 'an encrypted record of an older version');
  Assert.IsTrue(LError <> '');
  Assert.IsFalse(TRadStateDoc.Parse('{"schema":99}', LDoc, LError), 'a newer schema');
  Assert.IsFalse(TRadStateDoc.Parse('[1,2]', LDoc, LError), 'not an object');
end;

procedure TRadAppStorageTests.Doc_ContentHash_IgnoresSavedAt;
var
  LA, LB: IDocDict;
begin
  LA := NewDoc(100);
  LB := NewDoc(100);
  LB.U[RAD_STATE_FIELD_SAVED_AT] := '2000-01-01T00:00:00Z';
  Assert.AreEqual(TRadStateDoc.ContentHash(LA), TRadStateDoc.ContentHash(LB));
  Assert.IsFalse(LA.Exists(RAD_STATE_FIELD_SAVED_AT), 'removed from the document');
  Assert.AreNotEqual(TRadStateDoc.ContentHash(NewDoc(100)), TRadStateDoc.ContentHash(NewDoc(101)));
  TRadStateDoc.Stamp(LA);
  Assert.IsTrue(LA.U[RAD_STATE_FIELD_SAVED_AT] <> '');
end;

procedure TRadAppStorageTests.Providers_SameNameReplaces_RemoveDrops;

  function CountOf(const AName: RawUtf8; out AVersion: Integer): Integer;
  var
    LProvider: IRadStateProvider;
  begin
    Result := 0;
    AVersion := 0;
    for LProvider in TRadStateProviders.All do
      if LProvider.Name = AName then
      begin
        Inc(Result);
        AVersion := LProvider.Version;
      end;
  end;

var
  LVersion: Integer;
begin
  TRadStateProviders.Add(TFakeProvider.Create('test.fake', 1));
  TRadStateProviders.Add(TFakeProvider.Create('test.fake', 2));
  try
    Assert.AreEqual(1, CountOf('test.fake', LVersion));
    Assert.AreEqual(2, LVersion, 'the later one replaced the first');
  finally
    TRadStateProviders.Remove('test.fake');
  end;
  Assert.AreEqual(0, CountOf('test.fake', LVersion));
end;

initialization
  TDUnitX.RegisterTestFixture(TRadAppStorageTests);

end.
