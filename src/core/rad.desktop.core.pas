unit rad.desktop.core;

(* Model of the ERP desktop (docs/specs/rad.desktop.md): layout (groups, items, look settings, JSON,
   company/user merge), grid packing and keyboard navigation, widget data and providers, and the
   company layer over TRadAppStorage. RTL and mORMot only. *)

interface

uses
  System.SysUtils,
  System.Classes,
  System.Types,
  System.Generics.Collections,
  mormot.core.base,
  mormot.core.variants,
  rad.formstate.core,
  rad.formstate.store;

// ===== rad.desktop.core =====
(* Model of the ERP desktop (docs/specs/rad.desktop.md): groups of shortcuts and widgets placed on a
   cell grid, JSON round trip, company/user layer merge, grid packing and keyboard navigation.
   RTL + mORMot only; the VCL view lives in rad.desktop.view. *)

const
  RAD_DESK_SCHEMA = 1;
  /// <summary>A tile (one shortcut) is this many cells wide and high.</summary>
  RAD_DESK_TILE_CELLS = 2;
  /// <summary>Smallest box group width in cells (two tiles).</summary>
  RAD_DESK_MIN_GROUP_COLS = 4;
  RAD_DESK_DEFAULT_GROUP_COLS = 8;
  /// <summary>A folder group is one tile on the grid.</summary>
  RAD_DESK_FOLDER_CELLS = 2;
  /// <summary>Tiles per row in an opened folder panel.</summary>
  RAD_DESK_FOLDER_PANEL_TILES = 4;
  /// <summary>TRadDeskSettings.Theme: follow the application's DevExpress skin.</summary>
  RAD_DESK_THEME_SKIN = 2;
  /// <summary>TRadDeskSettings.Theme: the user's own palette (TRadDeskSettings.Palette) over the skin.</summary>
  RAD_DESK_THEME_CUSTOM = 3;
  /// <summary>Color name meaning "the theme decides", as clDefault does in DevExpress.</summary>
  RAD_DESK_COLOR_DEFAULT = 'clDefault';
  /// <summary>DevExpress named colors; each skin shows them in its own palette.</summary>
  RAD_DESK_SKIN_COLORS: array[0..4] of string = ('@Primary', '@Success', '@Warning', '@Danger', '@Question');

type
  ERadDesktop = class(Exception);

  /// <summary>dkFile: a file, folder or program on disk, opened by the shell (Target is its path).
  /// dkPage: a menu page (Target is its key), opened through the view's OnOpenPage.</summary>
  TRadDeskItemKind = (dkShortcut, dkWidget, dkDashboard, dkFile, dkPage);
  /// <summary>gsIcon: one shortcut lying on the desktop itself, no frame (2x2 cells).</summary>
  TRadDeskGroupStyle = (gsBox, gsFolder, gsIcon);
  /// <summary>Widget size in tiles: 1x1, 2x1, 2x2.</summary>
  TRadDeskSize = (dsSmall, dsWide, dsLarge);
  TRadDeskDirection = (ddLeft, ddUp, ddRight, ddDown);
  /// <summary>How icons are lined up: ioTopDown fills a column downwards, then the next one to the right;
  /// ioLeftRight fills a row to the right, then the next one below.</summary>
  TRadDeskIconOrder = (ioTopDown, ioLeftRight);

  TRadDeskItem = class
  private
    FId: string;
    FKind: TRadDeskItemKind;
    FTarget: string;
    FCaption: string;
    FSize: TRadDeskSize;
    FSettings: string;
  public
    /// <summary>An empty AId gets a new unique id.</summary>
    constructor Create(AKind: TRadDeskItemKind; const ATarget: string; const AId: string = '');
    function Clone: TRadDeskItem;
    /// <summary>Width and height in tiles: 1x1, 2x1 or 2x2 by Size; a large shortcut shows a bigger icon.</summary>
    function TileSpan: TPoint;
    property Id: string read FId;
    property Kind: TRadDeskItemKind read FKind write FKind;
    /// <summary>Command id ('act:actFatura'), widget provider id, dashboard name or file path.</summary>
    property Target: string read FTarget write FTarget;
    /// <summary>Empty: the caption comes from the command or the provider.</summary>
    property Caption: string read FCaption write FCaption;
    property Size: TRadDeskSize read FSize write FSize;
    /// <summary>Provider-specific JSON, opaque to the desktop.</summary>
    property Settings: string read FSettings write FSettings;
  end;

  TRadDeskItems = TObjectList<TRadDeskItem>;

  TRadDeskGroup = class
  private
    FId: string;
    FTitle: string;
    FColor: Cardinal;
    FColorName: string;
    FStyle: TRadDeskGroupStyle;
    FCol: Integer;
    FRow: Integer;
    FCols: Integer;
    FCollapsed: Boolean;
    FItems: TRadDeskItems;
    procedure SetCols(AValue: Integer);
  public
    constructor Create(const ATitle: string; const AId: string = '');
    destructor Destroy; override;
    function Clone: TRadDeskGroup;
    function IndexOfItem(const AId: string): Integer;
    function FindItem(const AId: string): TRadDeskItem;
    property Id: string read FId;
    property Title: string read FTitle write FTitle;
    /// <summary>ARGB accent; 0 means the theme's default.</summary>
    property Color: Cardinal read FColor write FColor;
    /// <summary>'@Primary'-style skin color, '#RRGGBB' or 'clRed'; wins over Color when it resolves.
    /// Resolved by the view, so the color follows the user's skin.</summary>
    property ColorName: string read FColorName write FColorName;
    property Style: TRadDeskGroupStyle read FStyle write FStyle;
    /// <summary>Top-left cell. Pixels are never stored: the cell survives DPI and resolution changes.</summary>
    property Col: Integer read FCol write FCol;
    property Row: Integer read FRow write FRow;
    /// <summary>Width in cells for a box group (rounded up to whole tiles); a folder ignores it.</summary>
    property Cols: Integer read FCols write SetCols;
    property Collapsed: Boolean read FCollapsed write FCollapsed;
    property Items: TRadDeskItems read FItems;
  end;

  TRadDeskGroups = TObjectList<TRadDeskGroup>;

  /// <summary>bkTheme: the theme's own wallpaper (a gradient with soft glows). bkThemeFlat: the theme's
  /// wallpaper colour alone, one flat colour that still follows the skin. Appended last: saved as Ord.</summary>
  TRadDeskBackKind = (bkTheme, bkColor, bkGradient, bkPicture, bkThemeFlat);
  TRadDeskPictureMode = (pmFill, pmFit, pmStretch, pmCenter, pmTile);

const
  RAD_DESK_FONT_DEFAULT = 12;
  RAD_DESK_FONT_MIN = 9;
  RAD_DESK_FONT_MAX = 24;
  /// <summary>Icon sizes a user can pick (96-DPI pixels); 0 in the settings = the view's IconSize.</summary>
  RAD_DESK_ICON_SIZES: array[0..3] of Integer = (16, 24, 32, 48);
  RAD_DESK_ICON_DEFAULT = 32;

type
  /// <summary>The user's look: saved with the layout, so it follows the user to every machine.</summary>
  TRadDeskSettings = record
    /// <summary>Grid cell in 96-DPI pixels; 0 = the view's CellSize.</summary>
    CellSize: Integer;
    /// <summary>-1 = the view's ThemeKind, 0 dark, 1 light, RAD_DESK_THEME_SKIN the DevExpress skin.</summary>
    Theme: Integer;
    BackKind: TRadDeskBackKind;
    /// <summary>ARGB. bkColor uses Color1; bkGradient goes Color1 (top) to Color2 (bottom).</summary>
    BackColor1: Cardinal;
    BackColor2: Cardinal;
    /// <summary>File path (jpg, png, bmp, gif, tif, webp with codec, svg).</summary>
    BackPicture: string;
    PictureMode: TRadDeskPictureMode;
    /// <summary>0..80: percent of darkening over a picture so text stays readable.</summary>
    Dim: Integer;
    /// <summary>JSON object of the user's colours (TRadDeskPalette.ToJson); used when Theme is
    /// RAD_DESK_THEME_CUSTOM. Opaque here: the core has no colour roles.</summary>
    Palette: string;
    /// <summary>The user's saved palettes, compact: {"Mor":[2132,45435,...,216]} (TRadDeskPalette.ToValues).</summary>
    Templates: string;
    /// <summary>Font of every desktop text; '' = the view's Font.Name.</summary>
    FontName: string;
    /// <summary>Shortcut caption size in 96-DPI pixels, 0 = the default (12); every other desktop text
    /// scales with it. RAD_DESK_FONT_MIN..RAD_DESK_FONT_MAX.</summary>
    FontSize: Integer;
    /// <summary>Shortcut captions in bold.</summary>
    CaptionBold: Boolean;
    /// <summary>A soft plate behind captions lying on the wallpaper, so they read on any picture.</summary>
    CaptionPlate: Boolean;
    /// <summary>Open items with one click; False (default) = double click, as on the Windows desktop.</summary>
    SingleClick: Boolean;
    /// <summary>Icon size in 96-DPI pixels, one of RAD_DESK_ICON_SIZES; 0 = the view's IconSize.</summary>
    IconSize: Integer;
    /// <summary>Selecting a menu group in the menu tree shows its page (default True).</summary>
    MenuPages: Boolean;
    class function Default: TRadDeskSettings; static;
  end;

  TRadDeskLayout = class  private
    FGroups: TRadDeskGroups;
    FRemoved: TStringList;
    FBaseVersion: Integer;
    FSettings: TRadDeskSettings;
    procedure ReadGroups(const AArr: PDocVariantData);
    procedure ReadSettings(const AObj: PDocVariantData);
    procedure ReadViewSettings(const AObj: PDocVariantData);
    function SettingsToDoc: Variant;
    function GroupToDoc(AGroup: TRadDeskGroup): Variant;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Clear;
    procedure Assign(ASource: TRadDeskLayout);
    function ToJson: RawUtf8;
    /// <summary>False (layout untouched) for text that is not a desktop document.</summary>
    function FromJson(const AJson: RawUtf8): Boolean;
    function IndexOfGroup(const AId: string): Integer;
    function FindGroup(const AId: string): TRadDeskGroup;
    /// <summary>Group holding the item, or nil.</summary>
    function GroupOfItem(const AItemId: string; out AIndex: Integer): TRadDeskGroup;
    function AddGroup(const ATitle: string; AStyle: TRadDeskGroupStyle = gsBox): TRadDeskGroup;
    /// <summary>Removes and remembers the id so a merge never brings a company group back.</summary>
    procedure DeleteGroup(const AId: string);
    procedure DeleteItem(const AItemId: string);
    /// <summary>Moves an item to AGroup at AIndex (-1: end); False when either is unknown.</summary>
    function MoveItem(const AItemId: string; AGroup: TRadDeskGroup; AIndex: Integer): Boolean;
    /// <summary>Adds company groups and items the user has neither nor removed; takes ABase's version.</summary>
    procedure MergeBase(ABase: TRadDeskLayout);
    property Groups: TRadDeskGroups read FGroups;
    /// <summary>Ids the user removed; consulted by MergeBase.</summary>
    property Removed: TStringList read FRemoved;
    /// <summary>Version of the company layer; the user layer records the one it was merged with.</summary>
    property BaseVersion: Integer read FBaseVersion write FBaseVersion;
    property Settings: TRadDeskSettings read FSettings write FSettings;
  end;

  TRadDeskSpans = TArray<TPoint>;

  TRadDeskPacked = record
    /// <summary>Position of each span in tiles, same order as the input.</summary>
    Cells: TArray<TPoint>;
    /// <summary>Rows of tiles used (at least 1).</summary>
    Rows: Integer;
  end;

  /// <summary>Cell grid arithmetic. Pure functions, no state.</summary>
  TRadDeskGrid = class abstract
  private
    class function PlacementOrder(const ARects: TArray<TRect>; AFixed: Integer): TArray<Integer>; static;
    class function DropBelow(const ARect: TRect; APlaced: TList<TRect>): TRect; static;
    class function IsFree(const ARect: TRect; const AFixed: TArray<TRect>; APlaced: TList<TRect>): Boolean; static;
    class function IconOrder(const AIcons: TArray<TRect>; AOrder: TRadDeskIconOrder): TArray<Integer>; static;
  public
    /// <summary>Packs spans (tiles) left to right, top to bottom, first fit, into AColumns tiles.</summary>
    class function Pack(const ASpans: TRadDeskSpans; AColumns: Integer): TRadDeskPacked; static;
    /// <summary>Box width in tiles.</summary>
    class function TileColumns(AGroup: TRadDeskGroup): Integer; static;
    /// <summary>Height in cells: title row + content (only the title when collapsed).</summary>
    class function GroupRows(AGroup: TRadDeskGroup; AContentTileRows: Integer): Integer; static;
    /// <summary>Cells an icon (gsIcon) covers: its tile span in cells, so a large shortcut is 4x4.</summary>
    class function IconCells(AGroup: TRadDeskGroup): TPoint; static;
    /// <summary>Pushes every group overlapping another one down until none overlap; AFixed stays put.</summary>
    class procedure Resolve(const ARects: TArray<TRect>; AFixed: Integer; out AMoved: TArray<TRect>); static;
    /// <summary>Clamps a rectangle into AColumns cells (left edge first); height is kept.</summary>
    class function Clamp(const ARect: TRect; AColumns: Integer): TRect; static;
    /// <summary>Top-left cell, row by row, where ASize cells overlap none of AUsed within AColumns.</summary>
    class function FreeCell(const AUsed: TArray<TRect>; const ASize: TPoint; AColumns: Integer): TPoint; static;
    /// <summary>Lines icons up from the top-left corner of the area they cover, on even cells, skipping
    /// AFixed. ioTopDown: columns ending at row ARows, icons taken left then top. ioLeftRight: rows ending
    /// at column AColumns, icons taken top then left.</summary>
    class function ArrangeIcons(const AFixed, AIcons: TArray<TRect>; AColumns, ARows: Integer;
      AOrder: TRadDeskIconOrder = ioTopDown): TArray<TRect>; static;
  end;

  /// <summary>Keyboard helpers: nearest rectangle in a direction and Turkish-aware type-to-find.</summary>
  TRadDeskNav = class abstract
  public
    /// <summary>Index of the nearest rectangle from ACurrent in ADir, or -1.</summary>
    class function Nearest(const ARects: TArray<TRect>; ACurrent: Integer;
      ADir: TRadDeskDirection): Integer; static;
    /// <summary>TRadSearchMatch.Fold: lower case, Turkish letters folded to ASCII, '&amp;' removed.</summary>
    class function Fold(const AText: string): string; static;
    /// <summary>First caption after AStart (wrapping) that starts with AText, else one that contains it; -1.</summary>
    class function Find(const ACaptions: TArray<string>; AStart: Integer; const AText: string): Integer; static;
  end;

  /// <summary>Text codes of the enums in JSON.</summary>
  TRadDeskCodes = class abstract
  public
    class function KindCode(AKind: TRadDeskItemKind): RawUtf8; static;
    class function KindOf(const ACode: RawUtf8; out AKind: TRadDeskItemKind): Boolean; static;
    class function StyleCode(AStyle: TRadDeskGroupStyle): RawUtf8; static;
    class function StyleOf(const ACode: RawUtf8): TRadDeskGroupStyle; static;
    class function SizeCode(ASize: TRadDeskSize): RawUtf8; static;
    class function SizeOf(const ACode: RawUtf8): TRadDeskSize; static;
    class function NewId: string; static;
  end;

// ===== rad.desktop.widgets =====
(* Widget data and providers of the ERP desktop (docs/specs/rad.desktop.md). A provider fills data;
   the view's templates draw it. A provider never paints, so a slow or broken one cannot damage the
   desktop: its error is shown on its own tile. RTL only. *)

type
  TRadDeskTrend = (dtNone, dtUp, dtDown);

  /// <summary>What a provider fills. Plain members only: scripts call these (no overloads, no defaults).</summary>
  TRadDeskWidgetData = class(TPersistent)
  private
    FTitle: string;
    FValue: string;
    FSubText: string;
    FTrend: TRadDeskTrend;
    FColor: Cardinal;
    FColorName: string;
    FLines: TStrings;
    FPoints: TList<Double>;
    FError: string;
    FUpdated: TDateTime;
    FSettings: string;
    function GetPoint(AIndex: Integer): Double;
    function GetPointCount: Integer;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Clear;
    procedure Assign(ASource: TPersistent); override;
    /// <summary>One row of a list widget.</summary>
    procedure AddLine(const AText: string);
    /// <summary>One value of the mini chart.</summary>
    procedure AddPoint(AValue: Double);
    /// <summary>Text of everything drawn; equal signatures need no repaint.</summary>
    function Signature: string;
    property Points[AIndex: Integer]: Double read GetPoint;
    property PointCount: Integer read GetPointCount;
    property Lines: TStrings read FLines;
  published
    property Title: string read FTitle write FTitle;
    /// <summary>The big text of a KPI tile ('₺1,2M').</summary>
    property Value: string read FValue write FValue;
    property SubText: string read FSubText write FSubText;
    property Trend: TRadDeskTrend read FTrend write FTrend;
    /// <summary>ARGB accent; 0 uses the group's color.</summary>
    property Color: Cardinal read FColor write FColor;
    /// <summary>'@Danger', '@Success'... (DevExpress skin colors), '#RRGGBB' or 'clRed'; wins over Color.</summary>
    property ColorName: string read FColorName write FColorName;
    /// <summary>Set by the desktop when Fetch raised; drawn instead of the content.</summary>
    property Error: string read FError write FError;
    property Updated: TDateTime read FUpdated write FUpdated;
    /// <summary>The item's own settings JSON, given to the provider before Fetch (read it from a script).</summary>
    property Settings: string read FSettings write FSettings;
  end;

  IRadDeskWidgetProvider = interface
    ['{2C7E9B14-5A3D-4F18-9E62-7D1B0A4C8F35}']
    function Id: string;
    function Caption: string;
    function DefaultSize: TRadDeskSize;
    /// <summary>Refresh period in milliseconds; 0 fetches once.</summary>
    function Interval: Integer;
    /// <summary>Called on the main thread; ASettings is the item's opaque JSON.</summary>
    procedure Fetch(const ASettings: string; AData: TRadDeskWidgetData);
  end;

  TRadDeskWidgets = class
  private
    FProviders: TList<IRadDeskWidgetProvider>;
  public
    constructor Create;
    destructor Destroy; override;
    /// <summary>Replaces a provider with the same id.</summary>
    procedure Add(const AProvider: IRadDeskWidgetProvider);
    procedure Remove(const AId: string);
    function Find(const AId: string): IRadDeskWidgetProvider;
    function All: TArray<IRadDeskWidgetProvider>;
    /// <summary>Fetches into AData; an exception becomes AData.Error and never escapes.</summary>
    class procedure SafeFetch(const AProvider: IRadDeskWidgetProvider; const ASettings: string;
      AData: TRadDeskWidgetData); static;
  end;

  /// <summary>Built-in provider 'clock': time as value, long date as subtext.</summary>
  TRadDeskClockWidget = class(TInterfacedObject, IRadDeskWidgetProvider)
  public
    function Id: string;
    function Caption: string;
    function DefaultSize: TRadDeskSize;
    function Interval: Integer;
    procedure Fetch(const ASettings: string; AData: TRadDeskWidgetData);
  end;

  /// <summary>Provider whose Fetch is an anonymous method; handy for hosts and tests.</summary>
  TRadDeskFuncWidget = class(TInterfacedObject, IRadDeskWidgetProvider)
  private
    FId: string;
    FCaption: string;
    FSize: TRadDeskSize;
    FInterval: Integer;
    FFetch: TProc<string, TRadDeskWidgetData>;
  public
    constructor Create(const AId, ACaption: string; ASize: TRadDeskSize; AInterval: Integer;
      const AFetch: TProc<string, TRadDeskWidgetData>);
    function Id: string;
    function Caption: string;
    function DefaultSize: TRadDeskSize;
    function Interval: Integer;
    procedure Fetch(const ASettings: string; AData: TRadDeskWidgetData);
  end;

// ===== rad.desktop.store =====
(* The company layer of the ERP desktop, 'desktop\base' in a TRadAppStorage, shared by every user.
   The user's own layout is not here: it is the view's section of its form's record (the view is an
   IRadStateful listed by a TRadPropertiesStore). Loading merges new company groups and items into it.
   A menu page keeps both layers itself, under 'desktop\pages\<key>\base' and '...\user.<name>'. *)

const
  RAD_DESK_STATE_SCOPE = 'desktop';
  RAD_DESK_STATE_BASE = 'base';
  /// <summary>Records written before the user layout moved into the form record: 'desktop\user.<name>'.</summary>
  RAD_DESK_STATE_USER_PREFIX = 'user.';
  RAD_DESK_STATE_PAGES = 'pages';

type
  TRadDeskStore = class
  private
    FStorage: TRadAppStorage;
    FScope: string;
    function Read(const AKey: string; ALayout: TRadDeskLayout): Boolean;
    function BaseKey: string;
    function UserKey(const AUser: string): string;
  public
    /// <summary>The storage is not owned and must outlive the store. AScope: the desktop, or PageScope.</summary>
    constructor Create(AStorage: TRadAppStorage; const AScope: string = RAD_DESK_STATE_SCOPE);
    /// <summary>Scope of a menu page: 'desktop\pages\<AKey>'.</summary>
    class function PageScope(const AKey: string): string; static;
    /// <summary>The company layer alone; False (layout cleared) when there is none.</summary>
    function LoadBase(ALayout: TRadDeskLayout): Boolean;
    /// <summary>AUser (nil: the user never saved) with new company content merged in into ALayout, or the
    /// company layer alone. False when neither exists (ALayout cleared).</summary>
    function Combine(AUser, ALayout: TRadDeskLayout): Boolean;
    /// <summary>Writes ALayout as the company layer with the next version; the removed list is dropped.</summary>
    procedure SaveBase(ALayout: TRadDeskLayout);
    /// <summary>A user layout saved by an older version under 'desktop\user.<name>'.</summary>
    function LoadOldUser(const AUser: string; ALayout: TRadDeskLayout): Boolean;
    /// <summary>The user's own layer under the scope ('<scope>\user.<name>'); False when there is none.</summary>
    function LoadUser(const AUser: string; ALayout: TRadDeskLayout): Boolean;
    procedure SaveUser(const AUser: string; ALayout: TRadDeskLayout);
    procedure DeleteUser(const AUser: string);
    property Storage: TRadAppStorage read FStorage;
    property Scope: string read FScope;
  end;

implementation

uses
  System.Math,
  System.Generics.Defaults,
  mormot.core.unicode,
  mormot.core.json,
  rad.search.match;

// ===== rad.desktop.core =====

const
  CKindCodes: array[TRadDeskItemKind] of RawUtf8 = ('shortcut', 'widget', 'dashboard', 'file', 'page');
  CStyleCodes: array[TRadDeskGroupStyle] of RawUtf8 = ('box', 'folder', 'icon');
  CSizeCodes: array[TRadDeskSize] of RawUtf8 = ('small', 'wide', 'large');
  CMaxResolvePasses = 1000;
  /// Secondary axis offset weighs this much more than the primary distance.
  CNavSideWeight = 2;

{ TRadDeskCodes }

class function TRadDeskCodes.KindCode(AKind: TRadDeskItemKind): RawUtf8;
begin
  Result := CKindCodes[AKind];
end;

class function TRadDeskCodes.KindOf(const ACode: RawUtf8; out AKind: TRadDeskItemKind): Boolean;
var
  LKind: TRadDeskItemKind;
begin
  for LKind := Low(TRadDeskItemKind) to High(TRadDeskItemKind) do
    if CKindCodes[LKind] = ACode then
    begin
      AKind := LKind;
      Exit(True);
    end;
  Result := False;
end;

class function TRadDeskCodes.StyleCode(AStyle: TRadDeskGroupStyle): RawUtf8;
begin
  Result := CStyleCodes[AStyle];
end;

class function TRadDeskCodes.StyleOf(const ACode: RawUtf8): TRadDeskGroupStyle;
var
  LStyle: TRadDeskGroupStyle;
begin
  for LStyle := Low(TRadDeskGroupStyle) to High(TRadDeskGroupStyle) do
    if CStyleCodes[LStyle] = ACode then
      Exit(LStyle);
  Result := gsBox;
end;

class function TRadDeskCodes.SizeCode(ASize: TRadDeskSize): RawUtf8;
begin
  Result := CSizeCodes[ASize];
end;

class function TRadDeskCodes.SizeOf(const ACode: RawUtf8): TRadDeskSize;
var
  LSize: TRadDeskSize;
begin
  for LSize := Low(TRadDeskSize) to High(TRadDeskSize) do
    if CSizeCodes[LSize] = ACode then
      Exit(LSize);
  Result := dsSmall;
end;

class function TRadDeskCodes.NewId: string;
begin
  Result := System.SysUtils.LowerCase(TGUID.NewGuid.ToString.Substring(1, 13).Replace('-', ''));
end;

{ TRadDeskSettings }

class function TRadDeskSettings.Default: TRadDeskSettings;
begin
  Result := System.Default(TRadDeskSettings);
  Result.Theme := -1;
  Result.BackColor1 := $FF0B1E33;
  Result.BackColor2 := $FF123A4E;
  Result.Dim := 20;
  Result.MenuPages := True;
end;

{ TRadDeskItem }

constructor TRadDeskItem.Create(AKind: TRadDeskItemKind; const ATarget: string; const AId: string);
begin
  inherited Create;
  FKind := AKind;
  FTarget := ATarget;
  if AId = '' then
    FId := TRadDeskCodes.NewId
  else
    FId := AId;
end;

function TRadDeskItem.Clone: TRadDeskItem;
begin
  Result := TRadDeskItem.Create(FKind, FTarget, FId);
  Result.FCaption := FCaption;
  Result.FSize := FSize;
  Result.FSettings := FSettings;
end;

function TRadDeskItem.TileSpan: TPoint;
begin
  case FSize of
    dsWide: Result := Point(2, 1);
    dsLarge: Result := Point(2, 2);
  else
    Result := Point(1, 1);
  end;
end;

{ TRadDeskGroup }

constructor TRadDeskGroup.Create(const ATitle: string; const AId: string);
begin
  inherited Create;
  FItems := TRadDeskItems.Create(True);
  FTitle := ATitle;
  FCols := RAD_DESK_DEFAULT_GROUP_COLS;
  if AId = '' then
    FId := TRadDeskCodes.NewId
  else
    FId := AId;
end;

destructor TRadDeskGroup.Destroy;
begin
  FItems.Free;
  inherited Destroy;
end;

procedure TRadDeskGroup.SetCols(AValue: Integer);
begin
  if AValue < RAD_DESK_MIN_GROUP_COLS then
    AValue := RAD_DESK_MIN_GROUP_COLS;
  FCols := ((AValue + RAD_DESK_TILE_CELLS - 1) div RAD_DESK_TILE_CELLS) * RAD_DESK_TILE_CELLS;
end;

function TRadDeskGroup.Clone: TRadDeskGroup;
var
  LItem: TRadDeskItem;
begin
  Result := TRadDeskGroup.Create(FTitle, FId);
  Result.FColor := FColor;
  Result.FColorName := FColorName;
  Result.FStyle := FStyle;
  Result.FCol := FCol;
  Result.FRow := FRow;
  Result.FCols := FCols;
  Result.FCollapsed := FCollapsed;
  for LItem in FItems do
    Result.FItems.Add(LItem.Clone);
end;

function TRadDeskGroup.IndexOfItem(const AId: string): Integer;
var
  I: Integer;
begin
  for I := 0 to FItems.Count - 1 do
    if FItems[I].Id = AId then
      Exit(I);
  Result := -1;
end;

function TRadDeskGroup.FindItem(const AId: string): TRadDeskItem;
var
  LIndex: Integer;
begin
  LIndex := IndexOfItem(AId);
  if LIndex < 0 then
    Result := nil
  else
    Result := FItems[LIndex];
end;

{ TRadDeskLayout }

constructor TRadDeskLayout.Create;
begin
  inherited Create;
  FGroups := TRadDeskGroups.Create(True);
  FRemoved := TStringList.Create;
  FRemoved.Sorted := True;
  FRemoved.Duplicates := dupIgnore;
  FSettings := TRadDeskSettings.Default;
end;

destructor TRadDeskLayout.Destroy;
begin
  FRemoved.Free;
  FGroups.Free;
  inherited Destroy;
end;

procedure TRadDeskLayout.Clear;
begin
  FGroups.Clear;
  FRemoved.Clear;
  FBaseVersion := 0;
  FSettings := TRadDeskSettings.Default;
end;

procedure TRadDeskLayout.Assign(ASource: TRadDeskLayout);
var
  LGroup: TRadDeskGroup;
begin
  Clear;
  for LGroup in ASource.FGroups do
    FGroups.Add(LGroup.Clone);
  FRemoved.Assign(ASource.FRemoved);
  FBaseVersion := ASource.FBaseVersion;
  FSettings := ASource.FSettings;
end;

function TRadDeskLayout.SettingsToDoc: Variant;
var
  LPalette: Variant;
begin
  Result := _ObjFast(['cellSize', FSettings.CellSize, 'theme', FSettings.Theme,
    'backKind', Ord(FSettings.BackKind), 'backColor1', Int64(FSettings.BackColor1),
    'backColor2', Int64(FSettings.BackColor2), 'backPicture', FSettings.BackPicture,
    'pictureMode', Ord(FSettings.PictureMode), 'dim', FSettings.Dim, 'fontName', FSettings.FontName,
    'fontSize', FSettings.FontSize, 'captionBold', FSettings.CaptionBold, 'captionPlate', FSettings.CaptionPlate,
    'singleClick', FSettings.SingleClick, 'iconSize', FSettings.IconSize, 'menuPages', FSettings.MenuPages]);
  // Nested JSON, not escaped strings: the saved layout stays readable.
  if FSettings.Palette <> '' then
  begin
    LPalette := _JsonFast(StringToUtf8(FSettings.Palette));
    if _Safe(LPalette)^.IsObject then
      _Safe(Result)^.AddValue('palette', LPalette);
  end;
  if FSettings.Templates <> '' then
  begin
    LPalette := _JsonFast(StringToUtf8(FSettings.Templates));
    if _Safe(LPalette)^.IsObject then
      _Safe(Result)^.AddValue('templates', LPalette);
  end;
end;

procedure TRadDeskLayout.ReadSettings(const AObj: PDocVariantData);
var
  LInt: Integer;
  LNum: Int64;
  LText: RawUtf8;
  LPalette: PDocVariantData;
begin
  if AObj^.GetAsInteger('cellSize', LInt) then
    FSettings.CellSize := EnsureRange(LInt, 0, 96);
  if AObj^.GetAsInteger('theme', LInt) then
    FSettings.Theme := EnsureRange(LInt, -1, RAD_DESK_THEME_CUSTOM);
  if AObj^.GetAsObject('palette', LPalette) then
    FSettings.Palette := Utf8ToString(LPalette^.ToJson);
  if AObj^.GetAsObject('templates', LPalette) then
    FSettings.Templates := Utf8ToString(LPalette^.ToJson);
  if AObj^.GetAsInteger('backKind', LInt) and (LInt >= 0) and (LInt <= Ord(High(TRadDeskBackKind))) then
    FSettings.BackKind := TRadDeskBackKind(LInt);
  if AObj^.GetAsInt64('backColor1', LNum) then
    FSettings.BackColor1 := Cardinal(LNum);
  if AObj^.GetAsInt64('backColor2', LNum) then
    FSettings.BackColor2 := Cardinal(LNum);
  if AObj^.GetAsRawUtf8('backPicture', LText) then
    FSettings.BackPicture := Utf8ToString(LText);
  if AObj^.GetAsInteger('pictureMode', LInt) and (LInt >= 0) and (LInt <= Ord(High(TRadDeskPictureMode))) then
    FSettings.PictureMode := TRadDeskPictureMode(LInt);
  if AObj^.GetAsInteger('dim', LInt) then
    FSettings.Dim := EnsureRange(LInt, 0, 80);
  ReadViewSettings(AObj);
end;

function IsIconSize(AValue: Integer): Boolean;
var
  LSize: Integer;
begin
  for LSize in RAD_DESK_ICON_SIZES do
    if LSize = AValue then
      Exit(True);
  Result := False;
end;

procedure TRadDeskLayout.ReadViewSettings(const AObj: PDocVariantData);
var
  LInt: Integer;
  LText: RawUtf8;
  LBool: Boolean;
begin
  if AObj^.GetAsRawUtf8('fontName', LText) then
    FSettings.FontName := Trim(Utf8ToString(LText));
  // 0 stays 0 (default); anything else is clamped to a readable range.
  if AObj^.GetAsInteger('fontSize', LInt) and (LInt <> 0) then
    FSettings.FontSize := EnsureRange(LInt, RAD_DESK_FONT_MIN, RAD_DESK_FONT_MAX);
  if AObj^.GetAsBoolean('captionBold', LBool) then
    FSettings.CaptionBold := LBool;
  if AObj^.GetAsBoolean('captionPlate', LBool) then
    FSettings.CaptionPlate := LBool;
  if AObj^.GetAsBoolean('singleClick', LBool) then
    FSettings.SingleClick := LBool;
  if AObj^.GetAsBoolean('menuPages', LBool) then
    FSettings.MenuPages := LBool;
  // Anything but a listed size (an edited or future value) falls back to the view's default.
  if AObj^.GetAsInteger('iconSize', LInt) then
    FSettings.IconSize := IfThen(IsIconSize(LInt), LInt, 0);
end;

function TRadDeskLayout.GroupToDoc(AGroup: TRadDeskGroup): Variant;
var
  LItems: TDocVariantData;
  LItem: TRadDeskItem;
begin
  LItems.InitFast(dvArray);
  for LItem in AGroup.Items do
    LItems.AddItem(_ObjFast(['id', LItem.Id, 'kind', TRadDeskCodes.KindCode(LItem.Kind),
      'target', LItem.Target, 'caption', LItem.Caption, 'size', TRadDeskCodes.SizeCode(LItem.Size),
      'settings', LItem.Settings]));
  Result := _ObjFast(['id', AGroup.Id, 'title', AGroup.Title, 'color', Int64(AGroup.Color),
    'colorName', AGroup.ColorName, 'style', TRadDeskCodes.StyleCode(AGroup.Style), 'col', AGroup.Col, 'row', AGroup.Row,
    'cols', AGroup.Cols, 'collapsed', AGroup.Collapsed, 'items', Variant(LItems)]);
end;

function TRadDeskLayout.ToJson: RawUtf8;
var
  LDoc, LGroups, LRemoved: TDocVariantData;
  LGroup: TRadDeskGroup;
  I: Integer;
begin
  LGroups.InitFast(dvArray);
  for LGroup in FGroups do
    LGroups.AddItem(GroupToDoc(LGroup));
  LRemoved.InitFast(dvArray);
  for I := 0 to FRemoved.Count - 1 do
    LRemoved.AddItem(FRemoved[I]);
  LDoc.InitFast(dvObject);
  LDoc.AddValue('schema', RAD_DESK_SCHEMA);
  LDoc.AddValue('baseVersion', FBaseVersion);
  LDoc.AddValue('removed', Variant(LRemoved));
  LDoc.AddValue('groups', Variant(LGroups));
  LDoc.AddValue('settings', SettingsToDoc);
  Result := LDoc.ToJson;
end;

function ReadItem(const AObj: PDocVariantData): TRadDeskItem;
var
  LId, LCode, LText: RawUtf8;
  LKind: TRadDeskItemKind;
begin
  Result := nil;
  if not AObj^.GetAsRawUtf8('id', LId) or (LId = '') then
    Exit;
  if not AObj^.GetAsRawUtf8('kind', LCode) or not TRadDeskCodes.KindOf(LCode, LKind) then
    Exit;
  AObj^.GetAsRawUtf8('target', LText);
  Result := TRadDeskItem.Create(LKind, Utf8ToString(LText), Utf8ToString(LId));
  if AObj^.GetAsRawUtf8('caption', LText) then
    Result.Caption := Utf8ToString(LText);
  if AObj^.GetAsRawUtf8('size', LCode) then
    Result.Size := TRadDeskCodes.SizeOf(LCode);
  if AObj^.GetAsRawUtf8('settings', LText) then
    Result.Settings := Utf8ToString(LText);
end;

procedure ReadItems(AGroup: TRadDeskGroup; const AObj: PDocVariantData);
var
  LArr: PDocVariantData;
  LItem: TRadDeskItem;
  I: Integer;
begin
  if not AObj^.GetAsArray('items', LArr) then
    Exit;
  for I := 0 to LArr^.Count - 1 do
  begin
    LItem := ReadItem(_Safe(LArr^.Values[I]));
    if Assigned(LItem) and (AGroup.IndexOfItem(LItem.Id) < 0) then
      AGroup.Items.Add(LItem)
    else
      LItem.Free;
  end;
end;

function ReadGroup(const AObj: PDocVariantData): TRadDeskGroup;
var
  LId, LText: RawUtf8;
  LNum: Int64;
  LInt: Integer;
  LBool: Boolean;
begin
  Result := nil;
  if not AObj^.GetAsRawUtf8('id', LId) or (LId = '') then
    Exit;
  AObj^.GetAsRawUtf8('title', LText);
  Result := TRadDeskGroup.Create(Utf8ToString(LText), Utf8ToString(LId));
  if AObj^.GetAsInt64('color', LNum) then
    Result.Color := Cardinal(LNum);
  if AObj^.GetAsRawUtf8('colorName', LText) then
    Result.ColorName := Utf8ToString(LText);
  if AObj^.GetAsRawUtf8('style', LText) then
    Result.Style := TRadDeskCodes.StyleOf(LText);
  if AObj^.GetAsInteger('col', LInt) then
    Result.Col := System.Math.Max(0, LInt);
  if AObj^.GetAsInteger('row', LInt) then
    Result.Row := System.Math.Max(0, LInt);
  if AObj^.GetAsInteger('cols', LInt) then
    Result.Cols := LInt;
  if AObj^.GetAsBoolean('collapsed', LBool) then
    Result.Collapsed := LBool;
  ReadItems(Result, AObj);
end;

procedure TRadDeskLayout.ReadGroups(const AArr: PDocVariantData);
var
  LGroup: TRadDeskGroup;
  I: Integer;
begin
  for I := 0 to AArr^.Count - 1 do
  begin
    LGroup := ReadGroup(_Safe(AArr^.Values[I]));
    if Assigned(LGroup) and (IndexOfGroup(LGroup.Id) < 0) then
      FGroups.Add(LGroup)
    else
      LGroup.Free;
  end;
end;

// Alan yoksa ya da beklenen türdeyse True. Yanlış türdeki bir alan eskiden sessizce atlanır, düzen boşalırdı.
function FieldKindOk(const ADoc: TDocVariantData; const AName: RawUtf8; AKind: TDocVariantKind): Boolean;
var
  LValue: PVariant;
begin
  LValue := ADoc.GetPVariantByPath(AName);
  Result := (LValue = nil) or (_Safe(LValue^)^.Kind = AKind);
end;

function TRadDeskLayout.FromJson(const AJson: RawUtf8): Boolean;
var
  LDoc: TDocVariantData;
  LArr: PDocVariantData;
  LSchema, LVersion, I: Integer;
begin
  Result := IsValidJson(AJson) and LDoc.InitJson(AJson, JSON_FAST) and (LDoc.Kind = dvObject)
    and LDoc.GetAsInteger('schema', LSchema) and (LSchema >= 1) and (LSchema <= RAD_DESK_SCHEMA)
    and FieldKindOk(LDoc, 'groups', dvArray) and FieldKindOk(LDoc, 'removed', dvArray)
    and FieldKindOk(LDoc, 'settings', dvObject);
  if not Result then
    Exit;   // mevcut düzen olduğu gibi kalır
  Clear;
  if LDoc.GetAsInteger('baseVersion', LVersion) then
    FBaseVersion := LVersion;
  if LDoc.GetAsArray('removed', LArr) then
    for I := 0 to LArr^.Count - 1 do
      FRemoved.Add(VariantToString(LArr^.Values[I]));
  if LDoc.GetAsArray('groups', LArr) then
    ReadGroups(LArr);
  if LDoc.GetAsObject('settings', LArr) then
    ReadSettings(LArr);
end;

function TRadDeskLayout.IndexOfGroup(const AId: string): Integer;
var
  I: Integer;
begin
  for I := 0 to FGroups.Count - 1 do
    if FGroups[I].Id = AId then
      Exit(I);
  Result := -1;
end;

function TRadDeskLayout.FindGroup(const AId: string): TRadDeskGroup;
var
  LIndex: Integer;
begin
  LIndex := IndexOfGroup(AId);
  if LIndex < 0 then
    Result := nil
  else
    Result := FGroups[LIndex];
end;

function TRadDeskLayout.GroupOfItem(const AItemId: string; out AIndex: Integer): TRadDeskGroup;
var
  LGroup: TRadDeskGroup;
begin
  for LGroup in FGroups do
  begin
    AIndex := LGroup.IndexOfItem(AItemId);
    if AIndex >= 0 then
      Exit(LGroup);
  end;
  AIndex := -1;
  Result := nil;
end;

function TRadDeskLayout.AddGroup(const ATitle: string; AStyle: TRadDeskGroupStyle): TRadDeskGroup;
begin
  Result := TRadDeskGroup.Create(ATitle);
  Result.Style := AStyle;
  FGroups.Add(Result);
end;

procedure TRadDeskLayout.DeleteGroup(const AId: string);
var
  LIndex: Integer;
  LItem: TRadDeskItem;
begin
  LIndex := IndexOfGroup(AId);
  if LIndex < 0 then
    Exit;
  FRemoved.Add(AId);
  for LItem in FGroups[LIndex].Items do
    FRemoved.Add(LItem.Id);
  FGroups.Delete(LIndex);
end;

procedure TRadDeskLayout.DeleteItem(const AItemId: string);
var
  LGroup: TRadDeskGroup;
  LIndex: Integer;
begin
  LGroup := GroupOfItem(AItemId, LIndex);
  if not Assigned(LGroup) then
    Exit;
  FRemoved.Add(AItemId);
  LGroup.Items.Delete(LIndex);
end;

function TRadDeskLayout.MoveItem(const AItemId: string; AGroup: TRadDeskGroup; AIndex: Integer): Boolean;
var
  LFrom: TRadDeskGroup;
  LIndex: Integer;
  LItem: TRadDeskItem;
begin
  LFrom := GroupOfItem(AItemId, LIndex);
  Result := Assigned(LFrom) and Assigned(AGroup) and (FGroups.IndexOf(AGroup) >= 0);
  if not Result then
    Exit;
  if (LFrom = AGroup) and (AIndex > LIndex) then
    Dec(AIndex);
  LItem := LFrom.Items.Extract(LFrom.Items[LIndex]);
  if (AIndex < 0) or (AIndex > AGroup.Items.Count) then
    AGroup.Items.Add(LItem)
  else
    AGroup.Items.Insert(AIndex, LItem);
end;

procedure TRadDeskLayout.MergeBase(ABase: TRadDeskLayout);
var
  LBase, LOwn: TRadDeskGroup;
  LItem: TRadDeskItem;
  LIndex: Integer;
begin
  for LBase in ABase.Groups do
  begin
    if FRemoved.IndexOf(LBase.Id) >= 0 then
      Continue;
    LOwn := FindGroup(LBase.Id);
    if not Assigned(LOwn) then
    begin
      LOwn := LBase.Clone;
      LOwn.Items.Clear;
      FGroups.Add(LOwn);
    end;
    for LItem in LBase.Items do
      if (FRemoved.IndexOf(LItem.Id) < 0) and not Assigned(GroupOfItem(LItem.Id, LIndex)) then
        LOwn.Items.Add(LItem.Clone);
  end;
  FBaseVersion := ABase.BaseVersion;
end;

{ TRadDeskGrid }

class function TRadDeskGrid.Pack(const ASpans: TRadDeskSpans; AColumns: Integer): TRadDeskPacked;
var
  LUsed: TList<TRect>;
  I: Integer;

  function IsFree(const ARect: TRect): Boolean;
  var
    LRect, LDummy: TRect;
  begin
    for LRect in LUsed do
      if IntersectRect(LDummy, LRect, ARect) then
        Exit(False);
    Result := True;
  end;

  function Place(const ASpan: TPoint): TPoint;
  var
    LRow, LCol: Integer;
  begin
    LRow := 0;
    repeat
      for LCol := 0 to AColumns - ASpan.X do
        if IsFree(Rect(LCol, LRow, LCol + ASpan.X, LRow + ASpan.Y)) then
          Exit(Point(LCol, LRow));
      Inc(LRow);
    until False;
  end;

var
  LSpan, LCell: TPoint;
begin
  AColumns := System.Math.Max(1, AColumns);
  SetLength(Result.Cells, Length(ASpans));
  Result.Rows := 1;
  LUsed := TList<TRect>.Create;
  try
    for I := 0 to High(ASpans) do
    begin
      LSpan := Point(System.Math.Min(System.Math.Max(1, ASpans[I].X), AColumns),
        System.Math.Max(1, ASpans[I].Y));
      LCell := Place(LSpan);
      Result.Cells[I] := LCell;
      LUsed.Add(Rect(LCell.X, LCell.Y, LCell.X + LSpan.X, LCell.Y + LSpan.Y));
      Result.Rows := System.Math.Max(Result.Rows, LCell.Y + LSpan.Y);
    end;
  finally
    LUsed.Free;
  end;
end;

class function TRadDeskGrid.TileColumns(AGroup: TRadDeskGroup): Integer;
begin
  Result := System.Math.Max(1, AGroup.Cols div RAD_DESK_TILE_CELLS);
end;

class function TRadDeskGrid.IconCells(AGroup: TRadDeskGroup): TPoint;
begin
  if AGroup.Items.Count = 0 then
    Exit(Point(RAD_DESK_FOLDER_CELLS, RAD_DESK_FOLDER_CELLS));
  Result := AGroup.Items[0].TileSpan;
  Result := Point(Result.X * RAD_DESK_TILE_CELLS, Result.Y * RAD_DESK_TILE_CELLS);
end;

class function TRadDeskGrid.GroupRows(AGroup: TRadDeskGroup; AContentTileRows: Integer): Integer;
begin
  if AGroup.Style = gsIcon then
    Exit(IconCells(AGroup).Y);
  if AGroup.Style = gsFolder then
    Exit(RAD_DESK_FOLDER_CELLS);
  Result := 1;
  if not AGroup.Collapsed then
    Inc(Result, System.Math.Max(1, AContentTileRows) * RAD_DESK_TILE_CELLS);
end;

class procedure TRadDeskGrid.Resolve(const ARects: TArray<TRect>; AFixed: Integer;
  out AMoved: TArray<TRect>);
var
  LOrder: TArray<Integer>;
  LPlaced: TList<TRect>;
  I: Integer;
begin
  AMoved := Copy(ARects);
  LOrder := PlacementOrder(AMoved, AFixed);
  LPlaced := TList<TRect>.Create;
  try
    for I in LOrder do
    begin
      AMoved[I] := DropBelow(AMoved[I], LPlaced);
      LPlaced.Add(AMoved[I]);
    end;
  finally
    LPlaced.Free;
  end;
end;

class function TRadDeskGrid.PlacementOrder(const ARects: TArray<TRect>; AFixed: Integer): TArray<Integer>;
var
  LList: TList<Integer>;
  I: Integer;
begin
  LList := TList<Integer>.Create;
  try
    for I := 0 to High(ARects) do
      if I <> AFixed then
        LList.Add(I);
    LList.Sort(TComparer<Integer>.Construct(
      function(const A, B: Integer): Integer
      begin
        Result := CompareValue(ARects[A].Top, ARects[B].Top);
        if Result = 0 then
          Result := CompareValue(ARects[A].Left, ARects[B].Left);
        if Result = 0 then
          Result := CompareValue(A, B);
      end));
    if (AFixed >= 0) and (AFixed <= High(ARects)) then
      LList.Insert(0, AFixed);
    Result := LList.ToArray;
  finally
    LList.Free;
  end;
end;

class function TRadDeskGrid.DropBelow(const ARect: TRect; APlaced: TList<TRect>): TRect;
var
  LPass: Integer;
  LMoved: Boolean;
  LOther, LDummy: TRect;
begin
  Result := ARect;
  for LPass := 1 to CMaxResolvePasses do
  begin
    LMoved := False;
    for LOther in APlaced do
      if IntersectRect(LDummy, Result, LOther) then
      begin
        Result.Offset(0, LOther.Bottom - Result.Top);
        LMoved := True;
      end;
    if not LMoved then
      Exit;
  end;
  raise ERadDesktop.Create('Grid could not be resolved');
end;

class function TRadDeskGrid.Clamp(const ARect: TRect; AColumns: Integer): TRect;
begin
  Result := ARect;
  if Result.Right > AColumns then
    Result.Offset(AColumns - Result.Right, 0);
  if Result.Left < 0 then
    Result.Offset(-Result.Left, 0);
  if Result.Top < 0 then
    Result.Offset(0, -Result.Top);
end;

function RectsOverlap(const A, B: TRect): Boolean;
begin
  // TRect.IntersectsWith counts touching edges as overlap; neighbouring cells only touch.
  Result := (A.Left < B.Right) and (B.Left < A.Right) and (A.Top < B.Bottom) and (B.Top < A.Bottom);
end;

class function TRadDeskGrid.FreeCell(const AUsed: TArray<TRect>; const ASize: TPoint; AColumns: Integer): TPoint;
var
  LNone: TList<TRect>;
  LRow, LCol: Integer;
begin
  LNone := TList<TRect>.Create;
  try
    LRow := 0;
    while True do
    begin
      for LCol := 0 to System.Math.Max(0, AColumns - ASize.X) do
        if IsFree(Rect(LCol, LRow, LCol + ASize.X, LRow + ASize.Y), AUsed, LNone) then
          Exit(Point(LCol, LRow));
      Inc(LRow);
    end;
  finally
    LNone.Free;
  end;
end;

class function TRadDeskGrid.IsFree(const ARect: TRect; const AFixed: TArray<TRect>; APlaced: TList<TRect>): Boolean;
var
  LRect: TRect;
begin
  for LRect in AFixed do
    if RectsOverlap(ARect, LRect) then
      Exit(False);
  for LRect in APlaced do
    if RectsOverlap(ARect, LRect) then
      Exit(False);
  Result := True;
end;

class function TRadDeskGrid.IconOrder(const AIcons: TArray<TRect>; AOrder: TRadDeskIconOrder): TArray<Integer>;
var
  LIcons: TArray<TRect>;
  I: Integer;
begin
  LIcons := AIcons;
  SetLength(Result, Length(LIcons));
  for I := 0 to High(Result) do
    Result[I] := I;
  // The order the eye reads the line being built: down a column, left first; along a row, top first.
  TArray.Sort<Integer>(Result, TComparer<Integer>.Construct(
    function(const A, B: Integer): Integer
    begin
      if AOrder = ioTopDown then
        Result := CompareValue(LIcons[A].Left, LIcons[B].Left) * 2 + CompareValue(LIcons[A].Top, LIcons[B].Top)
      else
        Result := CompareValue(LIcons[A].Top, LIcons[B].Top) * 2 + CompareValue(LIcons[A].Left, LIcons[B].Left);
      if Result = 0 then
        Result := A - B;
    end));
end;

function IconCorner(const AIcons: TArray<TRect>): TPoint;
var
  I: Integer;
begin
  Result := AIcons[0].TopLeft;
  for I := 1 to High(AIcons) do
    Result := Point(Min(Result.X, AIcons[I].Left), Min(Result.Y, AIcons[I].Top));
  // Even cells: icons then sit on the tile grid, two cells each, and line up with each other.
  Result := Point(Result.X and not 1, Result.Y and not 1);
end;

class function TRadDeskGrid.ArrangeIcons(const AFixed, AIcons: TArray<TRect>; AColumns, ARows: Integer;
  AOrder: TRadDeskIconOrder): TArray<TRect>;
var
  LPlaced: TList<TRect>;
  LOrigin, LCursor: TPoint;
  I: Integer;

  // Next free slot along the line; at its end the next line starts. With no line left the last one
  // grows on, so every icon gets a place.
  function NextSlot(const ASize: TSize): TRect;
  begin
    repeat
      if AOrder = ioTopDown then
      begin
        if (LCursor.Y + ASize.cy > Max(ARows, LOrigin.Y + ASize.cy)) and (LCursor.X + 2 * ASize.cx <= AColumns) then
          LCursor := Point(LCursor.X + ASize.cx, LOrigin.Y);
      end
      else if (LCursor.X + ASize.cx > AColumns) and (LCursor.X > LOrigin.X) then
        LCursor := Point(LOrigin.X, LCursor.Y + ASize.cy);
      Result := Bounds(LCursor.X, LCursor.Y, ASize.cx, ASize.cy);
      if AOrder = ioTopDown then
        Inc(LCursor.Y, ASize.cy)
      else
        Inc(LCursor.X, ASize.cx);
    until IsFree(Result, AFixed, LPlaced);
  end;

begin
  Result := Copy(AIcons);
  if Length(AIcons) = 0 then
    Exit;
  LOrigin := IconCorner(AIcons);
  LCursor := LOrigin;
  LPlaced := TList<TRect>.Create;
  try
    for I in IconOrder(AIcons, AOrder) do
    begin
      Result[I] := NextSlot(AIcons[I].Size);
      LPlaced.Add(Result[I]);
    end;
  finally
    LPlaced.Free;
  end;
end;

{ TRadDeskNav }

procedure NavDistance(const AFrom, ATo: TPoint; ADir: TRadDeskDirection; out AMain, ASide: Integer);
begin
  case ADir of
    ddLeft:  AMain := AFrom.X - ATo.X;
    ddRight: AMain := ATo.X - AFrom.X;
    ddUp:    AMain := AFrom.Y - ATo.Y;
  else
    AMain := ATo.Y - AFrom.Y;
  end;
  if ADir in [ddLeft, ddRight] then
    ASide := Abs(ATo.Y - AFrom.Y)
  else
    ASide := Abs(ATo.X - AFrom.X);
end;

class function TRadDeskNav.Nearest(const ARects: TArray<TRect>; ACurrent: Integer;
  ADir: TRadDeskDirection): Integer;
var
  LFrom: TPoint;
  LMain, LSide, LScore, LBest, LPass, I: Integer;
begin
  Result := -1;
  if (ACurrent < 0) or (ACurrent > High(ARects)) then
    Exit;
  LFrom := ARects[ACurrent].CenterPoint;
  // Pass 0 keeps to a 45 degree cone, so a tile half a row lower is not "below"; pass 1 takes any.
  for LPass := 0 to 1 do
  begin
    LBest := MaxInt;
    for I := 0 to High(ARects) do
    begin
      NavDistance(LFrom, ARects[I].CenterPoint, ADir, LMain, LSide);
      if (I = ACurrent) or (LMain <= 0) or ((LPass = 0) and (LSide > LMain)) then
        Continue;
      LScore := LMain + CNavSideWeight * LSide;
      if LScore < LBest then
      begin
        LBest := LScore;
        Result := I;
      end;
    end;
    if Result >= 0 then
      Exit;
  end;
end;

class function TRadDeskNav.Fold(const AText: string): string;
begin
  // Arama kutusuyla aynı kural: Türkçe harfler ASCII karşılığına katlanır (rad.search.match).
  Result := TRadSearchMatch.Fold(AText);
end;

class function TRadDeskNav.Find(const ACaptions: TArray<string>; AStart: Integer; const AText: string): Integer;
var
  LNeedle: string;
  LCount, LPass, I, LIndex: Integer;
begin
  Result := -1;
  LNeedle := Fold(AText);
  LCount := Length(ACaptions);
  if (LNeedle = '') or (LCount = 0) then
    Exit;
  for LPass := 0 to 1 do
    for I := 1 to LCount do
    begin
      LIndex := (System.Math.Max(-1, AStart) + I) mod LCount;
      if (LPass = 0) and Fold(ACaptions[LIndex]).StartsWith(LNeedle) then
        Exit(LIndex);
      if (LPass = 1) and Fold(ACaptions[LIndex]).Contains(LNeedle) then
        Exit(LIndex);
    end;
end;

// ===== rad.desktop.widgets =====

const
  CClockInterval = 1000;

{ TRadDeskWidgetData }

constructor TRadDeskWidgetData.Create;
begin
  inherited Create;
  FLines := TStringList.Create;
  FPoints := TList<Double>.Create;
end;

destructor TRadDeskWidgetData.Destroy;
begin
  FPoints.Free;
  FLines.Free;
  inherited Destroy;
end;

procedure TRadDeskWidgetData.Clear;
begin
  FTitle := '';
  FValue := '';
  FSubText := '';
  FTrend := dtNone;
  FColor := 0;
  FColorName := '';
  FError := '';
  FLines.Clear;
  FPoints.Clear;
end;

procedure TRadDeskWidgetData.Assign(ASource: TPersistent);
var
  LSrc: TRadDeskWidgetData;
begin
  if not (ASource is TRadDeskWidgetData) then
  begin
    inherited Assign(ASource);
    Exit;
  end;
  LSrc := TRadDeskWidgetData(ASource);
  FTitle := LSrc.FTitle;
  FValue := LSrc.FValue;
  FSubText := LSrc.FSubText;
  FTrend := LSrc.FTrend;
  FColor := LSrc.FColor;
  FColorName := LSrc.FColorName;
  FError := LSrc.FError;
  FUpdated := LSrc.FUpdated;
  FSettings := LSrc.FSettings;
  FLines.Assign(LSrc.FLines);
  FPoints.Clear;
  FPoints.AddRange(LSrc.FPoints);
end;

procedure TRadDeskWidgetData.AddLine(const AText: string);
begin
  FLines.Add(AText);
end;

procedure TRadDeskWidgetData.AddPoint(AValue: Double);
begin
  FPoints.Add(AValue);
end;

function TRadDeskWidgetData.Signature: string;
var
  LPoint: Double;
  LBuilder: TStringBuilder;
begin
  LBuilder := TStringBuilder.Create;
  try
    LBuilder.Append(FTitle).Append(#1).Append(FValue).Append(#1).Append(FSubText).Append(#1)
      .Append(Ord(FTrend)).Append(#1).Append(FColor).Append(#1).Append(FColorName).Append(#1).Append(FError).Append(#1).Append(FLines.Text);
    for LPoint in FPoints do
      LBuilder.Append(#1).Append(LPoint);
    Result := LBuilder.ToString;
  finally
    LBuilder.Free;
  end;
end;

function TRadDeskWidgetData.GetPoint(AIndex: Integer): Double;
begin
  Result := FPoints[AIndex];
end;

function TRadDeskWidgetData.GetPointCount: Integer;
begin
  Result := FPoints.Count;
end;

{ TRadDeskWidgets }

constructor TRadDeskWidgets.Create;
begin
  inherited Create;
  FProviders := TList<IRadDeskWidgetProvider>.Create;
end;

destructor TRadDeskWidgets.Destroy;
begin
  FProviders.Free;
  inherited Destroy;
end;

procedure TRadDeskWidgets.Add(const AProvider: IRadDeskWidgetProvider);
begin
  if not Assigned(AProvider) then
    raise EArgumentNilException.Create('AProvider');
  Remove(AProvider.Id);
  FProviders.Add(AProvider);
end;

procedure TRadDeskWidgets.Remove(const AId: string);
var
  I: Integer;
begin
  for I := FProviders.Count - 1 downto 0 do
    if SameText(FProviders[I].Id, AId) then
      FProviders.Delete(I);
end;

function TRadDeskWidgets.Find(const AId: string): IRadDeskWidgetProvider;
var
  LProvider: IRadDeskWidgetProvider;
begin
  for LProvider in FProviders do
    if SameText(LProvider.Id, AId) then
      Exit(LProvider);
  Result := nil;
end;

function TRadDeskWidgets.All: TArray<IRadDeskWidgetProvider>;
begin
  Result := FProviders.ToArray;
end;

class procedure TRadDeskWidgets.SafeFetch(const AProvider: IRadDeskWidgetProvider;
  const ASettings: string; AData: TRadDeskWidgetData);
begin
  AData.Clear;
  AData.Settings := ASettings;
  try
    AProvider.Fetch(ASettings, AData);
  except
    // Top-level boundary: one widget's failure is drawn on its tile and must not reach the host.
    on E: Exception do
    begin
      AData.Clear;
      AData.Error := E.Message;
    end;
  end;
  AData.Updated := Now;
end;

{ TRadDeskClockWidget }

function TRadDeskClockWidget.Id: string;
begin
  Result := 'clock';
end;

function TRadDeskClockWidget.Caption: string;
begin
  Result := 'Saat';
end;

function TRadDeskClockWidget.DefaultSize: TRadDeskSize;
begin
  Result := dsWide;
end;

function TRadDeskClockWidget.Interval: Integer;
begin
  Result := CClockInterval;
end;

procedure TRadDeskClockWidget.Fetch(const ASettings: string; AData: TRadDeskWidgetData);
begin
  AData.Title := Caption;
  AData.Value := FormatDateTime('hh:nn', Now);
  AData.SubText := FormatDateTime('dddd, d mmmm yyyy', Now);
end;

{ TRadDeskFuncWidget }

constructor TRadDeskFuncWidget.Create(const AId, ACaption: string; ASize: TRadDeskSize;
  AInterval: Integer; const AFetch: TProc<string, TRadDeskWidgetData>);
begin
  inherited Create;
  FId := AId;
  FCaption := ACaption;
  FSize := ASize;
  FInterval := AInterval;
  FFetch := AFetch;
end;

function TRadDeskFuncWidget.Id: string;
begin
  Result := FId;
end;

function TRadDeskFuncWidget.Caption: string;
begin
  Result := FCaption;
end;

function TRadDeskFuncWidget.DefaultSize: TRadDeskSize;
begin
  Result := FSize;
end;

function TRadDeskFuncWidget.Interval: Integer;
begin
  Result := FInterval;
end;

procedure TRadDeskFuncWidget.Fetch(const ASettings: string; AData: TRadDeskWidgetData);
begin
  if Assigned(FFetch) then
    FFetch(ASettings, AData);
end;

// ===== rad.desktop.store =====

constructor TRadDeskStore.Create(AStorage: TRadAppStorage; const AScope: string);
begin
  inherited Create;
  if not Assigned(AStorage) then
    raise EArgumentNilException.Create('AStorage');
  FStorage := AStorage;
  FScope := AScope;
end;

class function TRadDeskStore.PageScope(const AKey: string): string;
begin
  Result := RAD_DESK_STATE_SCOPE + RAD_APP_STORAGE_SEPARATOR + RAD_DESK_STATE_PAGES + RAD_APP_STORAGE_SEPARATOR + AKey;
end;

function TRadDeskStore.BaseKey: string;
begin
  Result := FScope + RAD_APP_STORAGE_SEPARATOR + RAD_DESK_STATE_BASE;
end;

function TRadDeskStore.UserKey(const AUser: string): string;
begin
  Result := FScope + RAD_APP_STORAGE_SEPARATOR + RAD_DESK_STATE_USER_PREFIX + System.SysUtils.LowerCase(AUser.Trim);
end;

function TRadDeskStore.LoadUser(const AUser: string; ALayout: TRadDeskLayout): Boolean;
begin
  Result := Read(UserKey(AUser), ALayout);
end;

procedure TRadDeskStore.SaveUser(const AUser: string; ALayout: TRadDeskLayout);
var
  LData: RawByteString;
begin
  LData := ALayout.ToJson;
  FStorage.Save(UserKey(AUser), @LData);
end;

procedure TRadDeskStore.DeleteUser(const AUser: string);
begin
  FStorage.Delete(UserKey(AUser));
end;

function TRadDeskStore.Read(const AKey: string; ALayout: TRadDeskLayout): Boolean;
var
  LData: RawByteString;
begin
  Result := FStorage.Load(AKey, @LData) and ALayout.FromJson(LData);
end;

function TRadDeskStore.LoadBase(ALayout: TRadDeskLayout): Boolean;
begin
  Result := Read(BaseKey, ALayout);
  if not Result then
    ALayout.Clear;
end;

function TRadDeskStore.Combine(AUser, ALayout: TRadDeskLayout): Boolean;
var
  LBase: TRadDeskLayout;
  LHasBase: Boolean;
begin
  LBase := TRadDeskLayout.Create;
  try
    LHasBase := Read(BaseKey, LBase);
    ALayout.Clear;
    if AUser <> nil then
    begin
      ALayout.Assign(AUser);
      if LHasBase then
        ALayout.MergeBase(LBase);
      Exit(True);
    end;
    if LHasBase then
      ALayout.Assign(LBase);
    Result := LHasBase;
  finally
    LBase.Free;
  end;
end;

procedure TRadDeskStore.SaveBase(ALayout: TRadDeskLayout);
var
  LOld, LNew: TRadDeskLayout;
  LData: RawByteString;
begin
  LOld := TRadDeskLayout.Create;
  LNew := TRadDeskLayout.Create;
  try
    Read(BaseKey, LOld);
    LNew.Assign(ALayout);
    LNew.Removed.Clear;
    LNew.BaseVersion := LOld.BaseVersion + 1;
    LData := LNew.ToJson;
    FStorage.Save(BaseKey, @LData);
    ALayout.BaseVersion := LNew.BaseVersion;
  finally
    LNew.Free;
    LOld.Free;
  end;
end;

function TRadDeskStore.LoadOldUser(const AUser: string; ALayout: TRadDeskLayout): Boolean;
begin
  Result := (AUser.Trim <> '') and Read(RAD_DESK_STATE_SCOPE + RAD_APP_STORAGE_SEPARATOR +
    RAD_DESK_STATE_USER_PREFIX + System.SysUtils.LowerCase(AUser.Trim), ALayout);
end;

end.
