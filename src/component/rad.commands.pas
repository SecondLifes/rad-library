unit rad.commands;

(* TRADCommands: the ERP command catalogue as a component (docs/specs/rad.commands.md). Action lists
   and menus are listed in Sources in the Object Inspector; the desktop and the search box point at
   it, so permission (OnAllow) and usage counts live in one place. The action/menu source lives here
   too (it was rad.desktop.sources). The core catalogue, rad.desktop.commands, stays its own unit:
   the search core uses it as well. *)

interface

uses
  System.SysUtils,
  System.Classes,
  System.Generics.Collections,
  System.Actions,
  Vcl.ActnList,
  Vcl.Menus,
  Vcl.Controls,
  rad.desktop.commands,
  rad.search.core;

const
  RAD_COMMANDS_ACTION_PREFIX = 'act';
  RAD_COMMANDS_MENU_PREFIX = 'menu';
  /// <summary>Provider key of the commands in the search engine and in usage keys.</summary>
  RAD_COMMANDS_SEARCH_KEY = 'cmd';

resourcestring
  SRadCommandsCaption = 'Komutlar';

type
  /// <summary>Commands of action lists and menus under one prefix. A command is found by component
  /// Name inside the registered lists and menus, never through FindComponent on a form, so a renamed
  /// or removed command becomes a broken tile instead of silently vanishing.</summary>
  TRadCommandSource = class(TInterfacedObject, IRadDeskCommandSource)
  private
    FPrefix: string;
    FLists: TList<TCustomActionList>;
    FMenus: TList<TMenu>;
    function FindAction(const AName: string): TContainedAction;
    function FindMenuItem(const AName: string): TMenuItem;
    function ActionInfo(AAction: TContainedAction): TRadDeskCommandInfo;
    function MenuInfo(AItem: TMenuItem; const APath: string): TRadDeskCommandInfo;
    procedure Walk(AParent: TMenuItem; const APath: string; AList: TList<TRadDeskCommandInfo>);
    class function FindItem(AParent: TMenuItem; const AName: string): TMenuItem; static;
    class function PathOf(AItem: TMenuItem): string; static;
  public
    constructor Create(const APrefix: string);
    destructor Destroy; override;
    /// <summary>The list must outlive the source (TRADCommands rebuilds it when one is freed).</summary>
    procedure AddList(AList: TCustomActionList);
    procedure AddMenu(AMenu: TMenu);
    /// <summary>Shared by the search index and the menu tree: not a separator and visible. The item's
    /// action is updated first, so an OnUpdate that hides it is honoured.</summary>
    class function IsShown(AItem: TMenuItem): Boolean; static;
    /// <summary>A leaf that does something when clicked: no children, an OnClick or an action.</summary>
    class function IsCommand(AItem: TMenuItem): Boolean; static;
    function Prefix: string;
    procedure Enumerate(AList: TList<TRadDeskCommandInfo>);
    function Find(const AName: string; out AInfo: TRadDeskCommandInfo): Boolean;
    function Execute(const AName: string): Boolean;
  end;

  TRADCommands = class;

  /// <summary>One action list and/or menu in TRADCommands.Sources.</summary>
  TRADCommandSourceItem = class(TCollectionItem)
  private
    FActionList: TCustomActionList;
    FMenu: TMenu;
    FPrefix: string;
    procedure SetActionList(AValue: TCustomActionList);
    procedure SetMenu(AValue: TMenu);
    procedure SetPrefix(const AValue: string);
    procedure Watch(AComponent: TComponent);
  protected
    function GetDisplayName: string; override;
  public
    procedure Assign(ASource: TPersistent); override;
    /// <summary>Prefix of the action list's commands: Prefix, or 'act' when it is empty.</summary>
    function ActionPrefix: string;
    /// <summary>Prefix of the menu's commands: Prefix, or 'menu' when it is empty.</summary>
    function MenuPrefix: string;
  published
    property ActionList: TCustomActionList read FActionList write SetActionList;
    property Menu: TMenu read FMenu write SetMenu;
    /// <summary>Empty: 'act' for the actions, 'menu' for the menu. Items with the same prefix share
    /// it. Saved shortcuts carry the prefix, so changing it later breaks them.</summary>
    property Prefix: string read FPrefix write SetPrefix;
  end;

  TRADCommandSources = class(TOwnedCollection)
  private
    function GetItem(AIndex: Integer): TRADCommandSourceItem;
  protected
    procedure Update(AItem: TCollectionItem); override;
  public
    constructor Create(AOwner: TRADCommands);
    function Add: TRADCommandSourceItem;
    property Items[AIndex: Integer]: TRADCommandSourceItem read GetItem; default;
  end;

  /// <summary>A command dragged out of a control: a menu item (the menu tree) or a command id (a tile of a
  /// menu page). TRADDesktopView and the menu tree turn it into a shortcut. The VCL frees it when the drag ends.</summary>
  TRADCommandDragObject = class(TDragControlObjectEx)
  private
    FItem: TMenuItem;
    FIds: TArray<string>;
  public
    constructor Create(AControl: TControl; AItem: TMenuItem); reintroduce;
    constructor CreateId(AControl: TControl; const AId: string);
    /// <summary>Several commands in one drag (the selected tiles of a menu page).</summary>
    constructor CreateIds(AControl: TControl; const AIds: TArray<string>);
    /// <summary>The command id: the first given one, else ACommands.IdOf(Item); '' when neither resolves.</summary>
    function IdIn(ACommands: TRADCommands): string;
    /// <summary>Every command id dragged; empty when none resolves.</summary>
    function IdsIn(ACommands: TRADCommands): TArray<string>;
    /// <summary>nil when created with CreateId or CreateIds.</summary>
    property Item: TMenuItem read FItem;
  end;

  TRADCommandAllowEvent = procedure(Sender: TObject; const AId: string; var AAllowed: Boolean) of object;
  TRADCommandEvent = procedure(Sender: TObject; const AId: string) of object;

  /// <summary>The command catalogue of an application: sources, permission, search and usage counts.
  /// TRADDesktopView.Commands and TRadSearchBox.Commands point at it.</summary>
  TRADCommands = class(TComponent)
  private
    FSources: TRADCommandSources;
    FCatalog: TRadDeskCommands;
    FEngine: TRadSearchEngine;
    FBuilt: TList<string>;
    FListeners: TList<TNotifyEvent>;
    FSearchCaption: string;
    FCountUsage: Boolean;
    FOnAllow: TRADCommandAllowEvent;
    FOnExecuted: TRADCommandEvent;
    FOnUsageChange: TNotifyEvent;
    procedure SetSources(AValue: TRADCommandSources);
    procedure SetCountUsage(AValue: Boolean);
    function GetUsage: TRadSearchUsage;
    function IsSearchCaptionStored: Boolean;
    function Allowed(const AId: string): Boolean;
    function Run(const AId: string): Boolean;
    procedure UsageChanged(Sender: TObject);
    procedure SourcesChanged;
    procedure BuildSources;
    procedure CollectSources(ASources: TList<IRadDeskCommandSource>);
    procedure NotifyListeners;
  protected
    procedure Loaded; override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// <summary>Adds a source written in code (ICmds commands, a module's own list). A source with the
    /// same prefix is replaced; a Sources prefix wins again on the next rebuild of Sources.</summary>
    procedure AddSource(const ASource: IRadDeskCommandSource);
    procedure RemoveSource(const APrefix: string);
    /// <summary>Visible, allowed commands sorted by category then caption.</summary>
    function All: TRadDeskCommandInfos;
    function Resolve(const AId: string; out AInfo: TRadDeskCommandInfo): TRadDeskResolve;
    /// <summary>Asks OnAllow again, runs, raises OnExecuted and counts the use (CountUsage).</summary>
    function Execute(const AId: string): Boolean;
    /// <summary>Commands and every other provider of Engine, grouped, ranked by match and usage.</summary>
    function Search(const AText: string): TRadSearchHits;
    /// <summary>Most used entries that still resolve.</summary>
    function Frequent(AMax: Integer): TRadSearchHits;
    /// <summary>Call after menus, permissions or the company change: drops the search index and
    /// repaints the desktop.</summary>
    procedure Invalidate;
    /// <summary>AEvent runs after Sources, permissions or Invalidate change what the commands are.</summary>
    procedure AddChangeListener(const AEvent: TNotifyEvent);
    procedure RemoveChangeListener(const AEvent: TNotifyEvent);
    /// <summary>Command id of a menu item of one of the Sources menus ('menu:mnuCari'); '' when the item
    /// has no Name, is not a command (a group or separator) or belongs to no source menu.</summary>
    function IdOf(AItem: TMenuItem): string;
    /// <summary>Key of a command in Usage ('cmd|act:actFatura').</summary>
    class function UsageKey(const AId: string): string; static;
    property Catalog: TRadDeskCommands read FCatalog;
    /// <summary>Search engine; add other providers (cari, stok...) here. Do not Clear it.</summary>
    property Engine: TRadSearchEngine read FEngine;
    /// <summary>Use counts; the application loads them with Assign and saves them in OnUsageChange.</summary>
    property Usage: TRadSearchUsage read GetUsage;
  published
    property Sources: TRADCommandSources read FSources write SetSources;
    /// <summary>Group caption of the commands in the search results.</summary>
    property SearchCaption: string read FSearchCaption write FSearchCaption stored IsSearchCaptionStored;
    /// <summary>False when the application counts every execution itself (Application.OnActionExecute).</summary>
    property CountUsage: Boolean read FCountUsage write SetCountUsage default True;
    property OnAllow: TRADCommandAllowEvent read FOnAllow write FOnAllow;
    property OnExecuted: TRADCommandEvent read FOnExecuted write FOnExecuted;
    property OnUsageChange: TNotifyEvent read FOnUsageChange write FOnUsageChange;
  end;

implementation

const
  // ' › '; rad.search.core turns it into its own arrow.
  CPathSeparator = ' ' + #$203A + ' ';

type
  /// <summary>The commands in the search engine: runs through TRADCommands so OnExecuted fires.</summary>
  TCommandsProvider = class(TInterfacedObject, IRadSearchProvider)
  private
    FOwner: TRADCommands;
    FInner: IRadSearchProvider;
  public
    constructor Create(AOwner: TRADCommands);
    function Key: string;
    function Caption: string;
    procedure Search(const AQuery: string; AMax: Integer; AHits: TList<TRadSearchHit>);
    function Find(const AId: string; out AHit: TRadSearchHit): Boolean;
    function Execute(const AId: string): Boolean;
    procedure Invalidate;
  end;

{ TRadCommandSource }

constructor TRadCommandSource.Create(const APrefix: string);
begin
  inherited Create;
  FPrefix := APrefix;
  FLists := TList<TCustomActionList>.Create;
  FMenus := TList<TMenu>.Create;
end;

destructor TRadCommandSource.Destroy;
begin
  FMenus.Free;
  FLists.Free;
  inherited Destroy;
end;

procedure TRadCommandSource.AddList(AList: TCustomActionList);
begin
  if Assigned(AList) and (FLists.IndexOf(AList) < 0) then
    FLists.Add(AList);
end;

procedure TRadCommandSource.AddMenu(AMenu: TMenu);
begin
  if Assigned(AMenu) and (FMenus.IndexOf(AMenu) < 0) then
    FMenus.Add(AMenu);
end;

function TRadCommandSource.Prefix: string;
begin
  Result := FPrefix;
end;

function TRadCommandSource.FindAction(const AName: string): TContainedAction;
var
  LList: TCustomActionList;
  I: Integer;
begin
  for LList in FLists do
    for I := 0 to LList.ActionCount - 1 do
      if SameText(LList.Actions[I].Name, AName) then
        Exit(LList.Actions[I]);
  Result := nil;
end;

function TRadCommandSource.FindMenuItem(const AName: string): TMenuItem;
var
  LMenu: TMenu;
begin
  for LMenu in FMenus do
  begin
    Result := FindItem(LMenu.Items, AName);
    if Assigned(Result) then
      Exit;
  end;
  Result := nil;
end;

class function TRadCommandSource.FindItem(AParent: TMenuItem; const AName: string): TMenuItem;
var
  I: Integer;
begin
  for I := 0 to AParent.Count - 1 do
  begin
    if SameText(AParent.Items[I].Name, AName) then
      Exit(AParent.Items[I]);
    Result := FindItem(AParent.Items[I], AName);
    if Assigned(Result) then
      Exit;
  end;
  Result := nil;
end;

function TRadCommandSource.ActionInfo(AAction: TContainedAction): TRadDeskCommandInfo;
var
  LAction: TCustomAction;
begin
  Result := TRadDeskCommandInfo.Make(TRadDeskCommands.MakeId(FPrefix, AAction.Name), AAction.Name,
    AAction.Category);
  if not (AAction is TCustomAction) then
    Exit;
  LAction := TCustomAction(AAction);
  LAction.Update;
  Result.Caption := StripHotkey(LAction.Caption);
  Result.Hint := GetShortHint(LAction.Hint);
  Result.ImageIndex := LAction.ImageIndex;
  Result.Enabled := LAction.Enabled;
  Result.Visible := LAction.Visible;
end;

function TRadCommandSource.MenuInfo(AItem: TMenuItem; const APath: string): TRadDeskCommandInfo;
begin
  if Assigned(AItem.Action) then
    AItem.Action.Update;
  Result := TRadDeskCommandInfo.Make(TRadDeskCommands.MakeId(FPrefix, AItem.Name), StripHotkey(AItem.Caption),
    APath, AItem.ImageIndex);
  Result.Hint := GetShortHint(AItem.Hint);
  Result.Enabled := AItem.Enabled;
  Result.Visible := AItem.Visible;
end;

class function TRadCommandSource.PathOf(AItem: TMenuItem): string;
var
  LParent: TMenuItem;
begin
  Result := '';
  LParent := AItem.Parent;
  while Assigned(LParent) and (LParent.Caption <> '') do
  begin
    if Result = '' then
      Result := StripHotkey(LParent.Caption)
    else
      Result := StripHotkey(LParent.Caption) + CPathSeparator + Result;
    LParent := LParent.Parent;
  end;
end;

procedure TRadCommandSource.Walk(AParent: TMenuItem; const APath: string; AList: TList<TRadDeskCommandInfo>);
var
  LItem: TMenuItem;
  LPath: string;
  I: Integer;
begin
  for I := 0 to AParent.Count - 1 do
  begin
    LItem := AParent.Items[I];
    if not IsShown(LItem) then
      Continue;
    if LItem.Count > 0 then
    begin
      LPath := StripHotkey(LItem.Caption);
      if APath <> '' then
        LPath := APath + CPathSeparator + LPath;
      Walk(LItem, LPath, AList);
    end
    else if (LItem.Name <> '') and IsCommand(LItem) then
      AList.Add(MenuInfo(LItem, APath));
  end;
end;

class function TRadCommandSource.IsShown(AItem: TMenuItem): Boolean;
begin
  if AItem.IsLine then
    Exit(False);
  if Assigned(AItem.Action) then
    AItem.Action.Update;
  Result := AItem.Visible;
end;

class function TRadCommandSource.IsCommand(AItem: TMenuItem): Boolean;
begin
  Result := (AItem.Count = 0) and not AItem.IsLine and (Assigned(AItem.OnClick) or Assigned(AItem.Action));
end;

procedure TRadCommandSource.Enumerate(AList: TList<TRadDeskCommandInfo>);
var
  LList: TCustomActionList;
  LMenu: TMenu;
  I: Integer;
begin
  for LList in FLists do
    for I := 0 to LList.ActionCount - 1 do
      if LList.Actions[I].Name <> '' then
        AList.Add(ActionInfo(LList.Actions[I]));
  for LMenu in FMenus do
    Walk(LMenu.Items, '', AList);
end;

function TRadCommandSource.Find(const AName: string; out AInfo: TRadDeskCommandInfo): Boolean;
var
  LAction: TContainedAction;
  LItem: TMenuItem;
begin
  LAction := FindAction(AName);
  if Assigned(LAction) then
  begin
    AInfo := ActionInfo(LAction);
    Exit(True);
  end;
  LItem := FindMenuItem(AName);
  Result := Assigned(LItem) and (LItem.Count = 0) and not LItem.IsLine;
  if Result then
    AInfo := MenuInfo(LItem, PathOf(LItem));
end;

function TRadCommandSource.Execute(const AName: string): Boolean;
var
  LAction: TContainedAction;
  LItem: TMenuItem;
begin
  LAction := FindAction(AName);
  if Assigned(LAction) then
    Exit(LAction.Execute);
  LItem := FindMenuItem(AName);
  Result := Assigned(LItem) and LItem.Enabled and (LItem.Count = 0);
  if Result then
    LItem.Click;
end;

{ TRADCommandDragObject }

constructor TRADCommandDragObject.Create(AControl: TControl; AItem: TMenuItem);
begin
  inherited Create(AControl);
  FItem := AItem;
end;

constructor TRADCommandDragObject.CreateId(AControl: TControl; const AId: string);
begin
  CreateIds(AControl, [AId]);
end;

constructor TRADCommandDragObject.CreateIds(AControl: TControl; const AIds: TArray<string>);
begin
  inherited Create(AControl);
  FIds := Copy(AIds);
end;

function TRADCommandDragObject.IdIn(ACommands: TRADCommands): string;
begin
  Result := '';
  if Length(FIds) > 0 then
    Result := FIds[0];
  if (Result = '') and Assigned(ACommands) then
    Result := ACommands.IdOf(FItem);
end;

function TRADCommandDragObject.IdsIn(ACommands: TRADCommands): TArray<string>;
var
  LId: string;
begin
  if Length(FIds) > 1 then
    Exit(Copy(FIds));
  LId := IdIn(ACommands);
  if LId = '' then
    Result := nil
  else
    Result := [LId];
end;

{ TRADCommandSourceItem }

procedure TRADCommandSourceItem.Assign(ASource: TPersistent);
begin
  if ASource is TRADCommandSourceItem then
  begin
    FPrefix := TRADCommandSourceItem(ASource).Prefix;
    ActionList := TRADCommandSourceItem(ASource).ActionList;
    Menu := TRADCommandSourceItem(ASource).Menu;
    Changed(False);
  end
  else
    inherited Assign(ASource);
end;

function TRADCommandSourceItem.GetDisplayName: string;
begin
  Result := '';
  if Assigned(FActionList) then
    Result := FActionList.Name;
  if Assigned(FMenu) and (Result <> '') then
    Result := Result + ', ' + FMenu.Name
  else if Assigned(FMenu) then
    Result := FMenu.Name;
  if Result = '' then
    Result := inherited GetDisplayName;
end;

procedure TRADCommandSourceItem.Watch(AComponent: TComponent);
begin
  if Assigned(AComponent) and (Collection.Owner is TComponent) then
    AComponent.FreeNotification(TComponent(Collection.Owner));
end;

procedure TRADCommandSourceItem.SetActionList(AValue: TCustomActionList);
begin
  if FActionList = AValue then
    Exit;
  FActionList := AValue;
  Watch(AValue);
  Changed(False);
end;

procedure TRADCommandSourceItem.SetMenu(AValue: TMenu);
begin
  if FMenu = AValue then
    Exit;
  FMenu := AValue;
  Watch(AValue);
  Changed(False);
end;

procedure TRADCommandSourceItem.SetPrefix(const AValue: string);
begin
  if FPrefix = AValue then
    Exit;
  FPrefix := AValue.Trim;
  Changed(False);
end;

function TRADCommandSourceItem.ActionPrefix: string;
begin
  Result := FPrefix;
  if Result = '' then
    Result := RAD_COMMANDS_ACTION_PREFIX;
end;

function TRADCommandSourceItem.MenuPrefix: string;
begin
  Result := FPrefix;
  if Result = '' then
    Result := RAD_COMMANDS_MENU_PREFIX;
end;

{ TRADCommandSources }

constructor TRADCommandSources.Create(AOwner: TRADCommands);
begin
  inherited Create(AOwner, TRADCommandSourceItem);
end;

function TRADCommandSources.Add: TRADCommandSourceItem;
begin
  Result := TRADCommandSourceItem(inherited Add);
end;

function TRADCommandSources.GetItem(AIndex: Integer): TRADCommandSourceItem;
begin
  Result := TRADCommandSourceItem(inherited GetItem(AIndex));
end;

procedure TRADCommandSources.Update(AItem: TCollectionItem);
begin
  inherited Update(AItem);
  if Owner is TRADCommands then
    TRADCommands(Owner).SourcesChanged;
end;

{ TCommandsProvider }

constructor TCommandsProvider.Create(AOwner: TRADCommands);
begin
  inherited Create;
  FOwner := AOwner;
  FInner := TRadSearchCommandProvider.Create(AOwner.FCatalog, RAD_COMMANDS_SEARCH_KEY, '');
end;

function TCommandsProvider.Key: string;
begin
  Result := RAD_COMMANDS_SEARCH_KEY;
end;

function TCommandsProvider.Caption: string;
begin
  Result := FOwner.SearchCaption;
end;

procedure TCommandsProvider.Search(const AQuery: string; AMax: Integer; AHits: TList<TRadSearchHit>);
begin
  FInner.Search(AQuery, AMax, AHits);
end;

function TCommandsProvider.Find(const AId: string; out AHit: TRadSearchHit): Boolean;
begin
  Result := FInner.Find(AId, AHit);
end;

function TCommandsProvider.Execute(const AId: string): Boolean;
begin
  Result := FOwner.Run(AId);
end;

procedure TCommandsProvider.Invalidate;
begin
  FInner.Invalidate;
end;

{ TRADCommands }

constructor TRADCommands.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FSearchCaption := SRadCommandsCaption;
  FCountUsage := True;
  FBuilt := TList<string>.Create;
  FListeners := TList<TNotifyEvent>.Create;
  FCatalog := TRadDeskCommands.Create;
  FCatalog.Allow := Allowed;
  FEngine := TRadSearchEngine.Create;
  FEngine.Add(TCommandsProvider.Create(Self));
  FEngine.Usage.OnChange := UsageChanged;
  FSources := TRADCommandSources.Create(Self);
end;

destructor TRADCommands.Destroy;
begin
  FListeners.Clear;
  FreeAndNil(FSources);
  FreeAndNil(FEngine);
  FreeAndNil(FCatalog);
  FListeners.Free;
  FBuilt.Free;
  inherited Destroy;
end;

procedure TRADCommands.Loaded;
begin
  inherited Loaded;
  SourcesChanged;
end;

procedure TRADCommands.Notification(AComponent: TComponent; Operation: TOperation);
var
  I: Integer;
begin
  inherited Notification(AComponent, Operation);
  if (Operation <> opRemove) or not Assigned(FSources) then
    Exit;
  for I := 0 to FSources.Count - 1 do
  begin
    if FSources[I].ActionList = AComponent then
      FSources[I].ActionList := nil;
    if FSources[I].Menu = AComponent then
      FSources[I].Menu := nil;
  end;
end;

procedure TRADCommands.SetSources(AValue: TRADCommandSources);
begin
  FSources.Assign(AValue);
end;

procedure TRADCommands.SetCountUsage(AValue: Boolean);
begin
  FCountUsage := AValue;
  FEngine.CountOnExecute := AValue;
end;

function TRADCommands.GetUsage: TRadSearchUsage;
begin
  Result := FEngine.Usage;
end;

function TRADCommands.IsSearchCaptionStored: Boolean;
begin
  Result := FSearchCaption <> SRadCommandsCaption;
end;

function TRADCommands.Allowed(const AId: string): Boolean;
begin
  Result := True;
  if Assigned(FOnAllow) then
    FOnAllow(Self, AId, Result);
end;

procedure TRADCommands.UsageChanged(Sender: TObject);
begin
  if Assigned(FOnUsageChange) then
    FOnUsageChange(Self);
end;

class function TRADCommands.UsageKey(const AId: string): string;
begin
  Result := RAD_COMMANDS_SEARCH_KEY + '|' + AId;
end;

procedure TRADCommands.SourcesChanged;
begin
  if (csLoading in ComponentState) or (csDestroying in ComponentState) then
    Exit;
  BuildSources;
  Invalidate;
end;

procedure TRADCommands.CollectSources(ASources: TList<IRadDeskCommandSource>);

  function SourceFor(const APrefix: string): TRadCommandSource;
  var
    LSource: IRadDeskCommandSource;
  begin
    for LSource in ASources do
      if SameText(LSource.Prefix, APrefix) then
        Exit(LSource as TRadCommandSource);
    Result := TRadCommandSource.Create(APrefix);
    ASources.Add(Result);
  end;

var
  I: Integer;
begin
  for I := 0 to FSources.Count - 1 do
  begin
    if Assigned(FSources[I].ActionList) then
      SourceFor(FSources[I].ActionPrefix).AddList(FSources[I].ActionList);
    if Assigned(FSources[I].Menu) then
      SourceFor(FSources[I].MenuPrefix).AddMenu(FSources[I].Menu);
  end;
end;

procedure TRADCommands.BuildSources;
var
  LSources: TList<IRadDeskCommandSource>;
  LSource: IRadDeskCommandSource;
  LPrefix: string;
begin
  for LPrefix in FBuilt do
    FCatalog.Remove(LPrefix);
  FBuilt.Clear;
  LSources := TList<IRadDeskCommandSource>.Create;
  try
    CollectSources(LSources);
    for LSource in LSources do
    begin
      FCatalog.Add(LSource);
      FBuilt.Add(LSource.Prefix);
    end;
  finally
    LSources.Free;
  end;
end;

procedure TRADCommands.AddSource(const ASource: IRadDeskCommandSource);
begin
  FCatalog.Add(ASource);
  Invalidate;
end;

procedure TRADCommands.RemoveSource(const APrefix: string);
begin
  FCatalog.Remove(APrefix);
  Invalidate;
end;

function TRADCommands.All: TRadDeskCommandInfos;
begin
  Result := FCatalog.All;
end;

function TRADCommands.IdOf(AItem: TMenuItem): string;
var
  LMenu: TMenu;
  I: Integer;
begin
  Result := '';
  if not Assigned(AItem) or (AItem.Name = '') or not TRadCommandSource.IsCommand(AItem) then
    Exit;
  LMenu := AItem.GetParentMenu;
  if not Assigned(LMenu) then
    Exit;
  for I := 0 to FSources.Count - 1 do
    if FSources[I].Menu = LMenu then
      Exit(TRadDeskCommands.MakeId(FSources[I].MenuPrefix, AItem.Name));
end;

function TRADCommands.Resolve(const AId: string; out AInfo: TRadDeskCommandInfo): TRadDeskResolve;
begin
  Result := FCatalog.Resolve(AId, AInfo);
end;

function TRADCommands.Run(const AId: string): Boolean;
begin
  Result := FCatalog.Execute(AId);
  if Result and Assigned(FOnExecuted) then
    FOnExecuted(Self, AId);
end;

function TRADCommands.Execute(const AId: string): Boolean;
begin
  Result := Run(AId);
  if Result and FCountUsage then
    Usage.Add(UsageKey(AId));
end;

function TRADCommands.Search(const AText: string): TRadSearchHits;
begin
  Result := FEngine.Search(AText);
end;

function TRADCommands.Frequent(AMax: Integer): TRadSearchHits;
begin
  Result := FEngine.Frequent(AMax);
end;

procedure TRADCommands.Invalidate;
begin
  FEngine.Invalidate;
  NotifyListeners;
end;

procedure TRADCommands.AddChangeListener(const AEvent: TNotifyEvent);
begin
  if Assigned(AEvent) and not FListeners.Contains(AEvent) then
    FListeners.Add(AEvent);
end;

procedure TRADCommands.RemoveChangeListener(const AEvent: TNotifyEvent);
begin
  if Assigned(FListeners) then
    FListeners.Remove(AEvent);
end;

procedure TRADCommands.NotifyListeners;
var
  LEvent: TNotifyEvent;
begin
  // A copy: a listener may remove itself while being notified.
  for LEvent in FListeners.ToArray do
    LEvent(Self);
end;

end.
