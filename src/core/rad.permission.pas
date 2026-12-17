unit rad.permission;

interface

uses
  mormot.core.base,
  mormot.core.data,
  rad.core;

type
  /// <summary>Permission errors: a strict Get on an unloaded set or an unlisted name with ADefault = True,
  /// and TRadPermission's storage checks.</summary>
  ERadPermission = class(ERadCore);

  IPermission = interface
    ['{A1B2C3D4-E5F6-7890-ABCD-EF1234567890}']
    function  IsExists(const AName: string): Boolean;
    /// <summary>True for a granted name. Otherwise, with TRadPermissions.SilentError = False (default): raises
    /// ERadPermission when nothing was loaded or when ADefault is True, else False. With SilentError: ADefault.</summary>
    function  Get     (const AName: string; const ADefault: Boolean = False): Boolean;
    /// <summary>True after FromJson or Add; False when new or after Clear.</summary>
    function  IsLoaded: Boolean;
    procedure Add     (const AName: string; const AValue: Boolean);
    function  AddOrGet(const AName: string; const ADefault: Boolean = False): Boolean;
    function  ToJson: RawUtf8;
    procedure FromJson(const AJson: RawUtf8);
    procedure Clear;
  end;

type
  /// <summary>Permission set factory.</summary>
  TRadPermissions = class abstract
  private
    class var FSilentError: Boolean;
  public
    class function New(const AJson: RawUtf8 = '[]'): IPermission; static;
    /// <summary>Process-wide. False (default): Get raises instead of guessing. True: Get returns ADefault
    /// whenever the name is not granted, loaded or not.</summary>
    class property SilentError: Boolean read FSilentError write FSilentError;
  end;

function NewPermission(const AJson: RawUtf8 = '[]'): IPermission; deprecated 'Use TRadPermissions.New';


implementation

uses
  mormot.core.unicode,
  mormot.core.variants,
  mormot.core.json,
  mormot.core.text;

type
  TRadPermissionImpl = class(TInterfacedObject, IPermission)
  private
    FArr : TRawUtf8DynArray;
    FHash: TDynArrayHashed;
    FLoaded: Boolean;
    function  K(const AName: string): RawUtf8; inline;
    procedure HashAdd(const AKey: RawUtf8);
  public
    constructor Create(const AJson: RawUtf8);
    function  IsExists(const AName: string): Boolean;
    function  Get     (const AName: string; const ADefault: Boolean = False): Boolean;
    function  IsLoaded: Boolean;
    procedure Add     (const AName: string; const AValue: Boolean);
    function  AddOrGet(const AName: string; const ADefault: Boolean = False): Boolean;
    function  ToJson: RawUtf8;
    procedure FromJson(const AJson: RawUtf8);
    procedure Clear;
  end;

resourcestring
  SRadPermNotLoaded = 'Yetkiler yüklenmedi: "%s" sorulamaz (Data.FromJson ya da Add ile yükleyin).';
  SRadPermNotListed = 'Yetki listede yok: "%s". Varsayılan True olan bir yetki listede olmalı.';

{ TRadPermissionImpl }

constructor TRadPermissionImpl.Create(const AJson: RawUtf8);
begin
  inherited Create;
  FHash.InitSpecific(TypeInfo(TRawUtf8DynArray), FArr, djRawUtf8, nil, {caseInsensitive=}True);
  if AJson <> '[]' then
    FromJson(AJson);
end;

function TRadPermissionImpl.K(const AName: string): RawUtf8;
begin
  Result := StringToUtf8(AName);
end;

procedure TRadPermissionImpl.HashAdd(const AKey: RawUtf8);
var
  idx: Integer;
  added: Boolean;
begin
  idx := FHash.FindHashedForAdding(AKey, added);
  if added then
    FArr[idx] := AKey;
end;

// FindHashed takes an untyped const: the key must already be RawUtf8, the compiler will not convert.
function TRadPermissionImpl.IsExists(const AName: string): Boolean;
var
  LKey: RawUtf8;
begin
  LKey := K(AName);
  Result := FHash.FindHashed(LKey) >= 0;
end;

// The set holds granted names only, so it cannot say "denied". A silent default True therefore granted
// every unlisted name; strict mode reports it instead.
function TRadPermissionImpl.Get(const AName: string; const ADefault: Boolean): Boolean;
begin
  if TRadPermissions.SilentError then
    Exit(IsExists(AName) or ADefault);
  if not FLoaded then
    raise ERadPermission.CreateResFmt(@SRadPermNotLoaded, [AName]);
  Result := IsExists(AName);
  if not Result and ADefault then
    raise ERadPermission.CreateResFmt(@SRadPermNotListed, [AName]);
end;

function TRadPermissionImpl.IsLoaded: Boolean;
begin
  Result := FLoaded;
end;

procedure TRadPermissionImpl.Add(const AName: string; const AValue: Boolean);
var
  LKey: RawUtf8;
begin
  LKey := K(AName);
  if AValue then
    HashAdd(LKey)
  else
    FHash.FindHashedAndDelete(LKey);
  FLoaded := True;
end;

function TRadPermissionImpl.AddOrGet(const AName: string; const ADefault: Boolean): Boolean;
var
  key: RawUtf8;
begin
  key := K(AName);
  if FHash.FindHashed(key) >= 0 then
    Result := True
  else
  begin
    Result := ADefault;
    if ADefault then
      HashAdd(key);
  end;
end;

function TRadPermissionImpl.ToJson: RawUtf8;
var
  W: TJsonWriter;
  i: Integer;
begin
  W := TJsonWriter.CreateOwnedStream(512);
  try
    W.Add('[');
    for i := 0 to High(FArr) do
    begin
      if i > 0 then W.AddComma;
      W.AddJsonString(FArr[i]);
    end;
    W.Add(']');
    W.SetText(Result);
  finally
    W.Free;
  end;
end;

procedure TRadPermissionImpl.FromJson(const AJson: RawUtf8);
var
  dv: TDocVariantData;
  i : Integer;
  k : RawUtf8;
begin
  Clear;
  FLoaded := True;
  dv.InitJson(AJson, JSON_FAST);
  if dv.Kind = dvArray then
    for i := 0 to dv.Count - 1 do
    begin
      VariantToUtf8(dv.Values[i], k);
      HashAdd(k);
    end;
end;

procedure TRadPermissionImpl.Clear;
begin
  SetLength(FArr, 0);
  FHash.ReHash;
  FLoaded := False;
end;

{ Factory }

class function TRadPermissions.New(const AJson: RawUtf8): IPermission;
begin
  Result := TRadPermissionImpl.Create(AJson);
end;

{ Deprecated names }

function NewPermission(const AJson: RawUtf8 = '[]'): IPermission;
begin
  Result := TRadPermissions.New(AJson);
end;

end.
