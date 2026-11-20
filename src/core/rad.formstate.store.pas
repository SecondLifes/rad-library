unit rad.formstate.store;

{ TRadAppStorage: where every TRadPropertiesStore of the application reads and writes its record
  (docs/specs/rad.formstate.md). Files by default; the OnLoad/OnSave/OnDelete events hand the bytes
  to the host instead (a database, a web service). RTL + mORMot; no VCL. }

interface

uses
  System.SysUtils,
  System.Classes,
  mormot.core.base,
  rad.core,
  rad.formstate.core;

const
  RAD_STATE_FOLDER = 'state';
  /// <summary>Separates the segments of a key; each segment is a folder level of the file.</summary>
  RAD_APP_STORAGE_SEPARATOR = '\';

type
  ERadFormState = class(ERadCore);

  TRadAppStorage = class;

  /// <summary>Put the record of AKey into AData^ and set AFound; leave AFound False when there is none.</summary>
  TRadAppStorageLoadEvent = procedure(Sender: TRadAppStorage; const AKey: string; AData: PRawByteString;
    var AFound: Boolean) of object;
  TRadAppStorageSaveEvent = procedure(Sender: TRadAppStorage; const AKey: string; AData: PRawByteString) of object;
  TRadAppStorageDeleteEvent = procedure(Sender: TRadAppStorage; const AKey: string) of object;

  /// <summary>Reads and writes records by key. Drop one on the main data module: every TRadPropertiesStore
  /// with an empty AppStorage uses the first one created (Default).</summary>
  /// <remarks>An assigned event replaces the file for that operation. Without events the record of
  /// 'emrah\TfrmCari' is Folder\emrah\TfrmCari.state.</remarks>
  TRadAppStorage = class(TComponent)
  strict private
    class var FDefault: TRadAppStorage;
  private
    FFolder: string;
    FUser: string;
    FSaveGrids: Boolean;
    FSaveLayouts: Boolean;
    FOnLoad: TRadAppStorageLoadEvent;
    FOnSave: TRadAppStorageSaveEvent;
    FOnDelete: TRadAppStorageDeleteEvent;
    function Root: TFileName;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// <summary>True and AData^ filled when a record exists.</summary>
    function Load(const AKey: string; AData: PRawByteString): Boolean; virtual;
    /// <summary>False when the file cannot be written (logged); an event's own failure raises.</summary>
    function Save(const AKey: string; AData: PRawByteString): Boolean; virtual;
    procedure Delete(const AKey: string); virtual;
    /// <summary>False for a provider whose switch is off (SaveGrids, SaveLayouts).</summary>
    function Allows(const AProviderName: RawUtf8): Boolean;
    /// <summary>The file of AKey; raises ERadFormState if it would fall outside the folder.</summary>
    function FileNameOf(const AKey: string): TFileName;
    /// <summary>%LOCALAPPDATA%\exe name\state (the exe folder when the variable is not set).</summary>
    class function DefaultFolder: TFileName; static;
    /// <summary>One path segment safe as a Windows file name, one-to-one: '%' and every character Windows
    /// refuses (invalid ones, controls, trailing dots and spaces) become %XX; a reserved device name gets a
    /// leading '%'; an empty segment is '%'. Two different segments never give the same name.</summary>
    class function SafeSegment(const ASegment: string): string; static;
    /// <summary>The first TRadAppStorage created at runtime; nil when there is none.</summary>
    class property Default: TRadAppStorage read FDefault;
  published
    /// <summary>Empty: DefaultFolder. A relative folder is taken from the exe folder.</summary>
    property Folder: string read FFolder write FFolder;
    /// <summary>The signed-in user: TRadPropertiesStore puts it in front of its key. Set after login.</summary>
    property User: string read FUser write FUser;
    property SaveGrids: Boolean read FSaveGrids write FSaveGrids default True;
    property SaveLayouts: Boolean read FSaveLayouts write FSaveLayouts default True;
    property OnLoad: TRadAppStorageLoadEvent read FOnLoad write FOnLoad;
    property OnSave: TRadAppStorageSaveEvent read FOnSave write FOnSave;
    property OnDelete: TRadAppStorageDeleteEvent read FOnDelete write FOnDelete;
  end;

implementation

uses
  Winapi.Windows,
  System.IOUtils,
  mormot.core.os,
  mormot.core.rtti, // lets TSynLog.Add inline (H2443)
  mormot.core.unicode,
  mormot.core.log;

const
  STATE_EXT = '.state';
  TEMP_EXT = '.tmp';
  INVALID_FILE_CHARS = ['<', '>', ':', '"', '/', '\', '|', '?', '*'];
  RESERVED_NAMES: array[0..21] of string = ('CON', 'PRN', 'AUX', 'NUL',
    'COM1', 'COM2', 'COM3', 'COM4', 'COM5', 'COM6', 'COM7', 'COM8', 'COM9',
    'LPT1', 'LPT2', 'LPT3', 'LPT4', 'LPT5', 'LPT6', 'LPT7', 'LPT8', 'LPT9');

{ file names }

// Percent-encoding, not replacement: replacing with '_' and trimming made 'Ops:EU' and 'Ops_EU' (or 'ali.' and
// 'ali') share one state file. '%' itself is encoded, so an encoded name never matches a plain one.
function EncodeSegment(const AText: string): string;
var
  I, LKeep: Integer;
begin
  LKeep := Length(AText);   // trailing dots and spaces: Windows drops them from file names
  while (LKeep > 0) and CharInSet(AText[LKeep], ['.', ' ']) do
    Dec(LKeep);
  Result := '';
  for I := 1 to Length(AText) do
    if (AText[I] < ' ') or (AText[I] = '%') or CharInSet(AText[I], INVALID_FILE_CHARS) or (I > LKeep) then
      Result := Result + '%' + IntToHex(Ord(AText[I]), 2)
    else
      Result := Result + AText[I];
end;

function IsReservedName(const AText: string): Boolean;
var
  LBase: string;
  I: Integer;
begin
  // Qualified: mormot.core.base shadows Pos and UpperCase with RawUtf8 overloads (W1057).
  LBase := System.SysUtils.UpperCase(Copy(AText, 1, System.Pos('.', AText + '.') - 1));
  for I := Low(RESERVED_NAMES) to High(RESERVED_NAMES) do
    if LBase = RESERVED_NAMES[I] then
      Exit(True);
  Result := False;
end;

procedure LogWarning(const AText: string);
begin
  TSynLog.Add.Log(sllWarning, 'rad.formstate %', [AText]);
end;

{ TRadAppStorage }

constructor TRadAppStorage.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FSaveGrids := True;
  FSaveLayouts := True;
  if (FDefault = nil) and not (csDesigning in ComponentState) then
    FDefault := Self;
end;

destructor TRadAppStorage.Destroy;
begin
  // Cleared last: inherited tells the stores, and a store saving on that notice finds this one
  // through Default (its key carries User).
  inherited;
  if FDefault = Self then
    FDefault := nil;
end;

class function TRadAppStorage.DefaultFolder: TFileName;
var
  LAppData: TFileName;
begin
  LAppData := GetEnvironmentVariable('LOCALAPPDATA');
  if LAppData = '' then
    Result := ExtractFilePath(ParamStr(0))
  else
    Result := TPath.Combine(LAppData, ChangeFileExt(ExtractFileName(ParamStr(0)), ''));
  Result := ExcludeTrailingPathDelimiter(TPath.Combine(Result, RAD_STATE_FOLDER));
end;

class function TRadAppStorage.SafeSegment(const ASegment: string): string;
begin
  Result := EncodeSegment(ASegment);
  // '%' alone and '%' + letter are never produced by EncodeSegment (it writes '%' + two hex digits, and a
  // reserved name starts with a non-hex letter pair), so neither can collide with an encoded segment.
  if Result = '' then
    Result := '%'
  else if IsReservedName(Result) then
    Result := '%' + Result;
end;

function TRadAppStorage.Root: TFileName;
begin
  if FFolder = '' then
    Result := DefaultFolder
  else if TPath.IsRelativePath(FFolder) then
    Result := TPath.Combine(ExtractFilePath(ParamStr(0)), FFolder)
  else
    Result := FFolder;
  Result := ExcludeTrailingPathDelimiter(ExpandFileName(Result));
end;

function TRadAppStorage.FileNameOf(const AKey: string): TFileName;
var
  LRoot: TFileName;
  LSegment: string;
begin
  LRoot := Root;
  Result := LRoot;
  for LSegment in AKey.Split([RAD_APP_STORAGE_SEPARATOR]) do
    if LSegment <> '' then
      Result := TPath.Combine(Result, SafeSegment(LSegment));
  if Result = LRoot then
    Result := TPath.Combine(LRoot, SafeSegment('')); // an empty key still names a file inside the folder
  Result := ExpandFileName(Result + STATE_EXT);
  if not SameText(Copy(Result, 1, Length(LRoot) + 1), IncludeTrailingPathDelimiter(LRoot)) then
    raise ERadFormState.CreateFmt('State file outside the storage folder: %s', [Result]);
end;

function TRadAppStorage.Load(const AKey: string; AData: PRawByteString): Boolean;
var
  LFile: TFileName;
begin
  AData^ := '';
  Result := False;
  if Assigned(FOnLoad) then
    FOnLoad(Self, AKey, AData, Result)
  else
  begin
    LFile := FileNameOf(AKey);
    if FileExists(LFile) then
      AData^ := StringFromFile(LFile);
    Result := AData^ <> '';
  end;
  Result := Result and (AData^ <> '');
end;

function TRadAppStorage.Save(const AKey: string; AData: PRawByteString): Boolean;
var
  LFile, LTemp: TFileName;
begin
  if Assigned(FOnSave) then
  begin
    FOnSave(Self, AKey, AData);
    Exit(True);
  end;
  LFile := FileNameOf(AKey);
  // Own temp name per writer: a shared one let a failing writer delete another writer's half-written file.
  LTemp := LFile + '.' + TGUID.NewGuid.ToString.Substring(1, 8) + TEMP_EXT;
  // Readers see the old file or the new one, never a half-written one. A folder that cannot be
  // written (the exe under Program Files) is logged, not raised: closing a form must not fail.
  Result := ForceDirectories(ExtractFilePath(LFile)) and FileFromString(AData^, LTemp) and
    MoveFileEx(PChar(LTemp), PChar(LFile), MOVEFILE_REPLACE_EXISTING or MOVEFILE_WRITE_THROUGH);
  if not Result then
  begin
    LogWarning(Format('cannot write %s: %s', [LFile, SysErrorMessage(GetLastError)]));
    System.SysUtils.DeleteFile(LTemp);
  end;
end;

procedure TRadAppStorage.Delete(const AKey: string);
var
  LFile: TFileName;
begin
  if Assigned(FOnDelete) then
  begin
    FOnDelete(Self, AKey);
    Exit;
  end;
  LFile := FileNameOf(AKey);
  if FileExists(LFile) and not System.SysUtils.DeleteFile(LFile) then
    raise ERadFormState.CreateFmt('Cannot delete %s', [LFile]);
end;

function TRadAppStorage.Allows(const AProviderName: RawUtf8): Boolean;
begin
  if AProviderName = RAD_STATE_PROVIDER_GRID then
    Result := FSaveGrids
  else if AProviderName = RAD_STATE_PROVIDER_LAYOUT then
    Result := FSaveLayouts
  else
    Result := True;
end;

end.
