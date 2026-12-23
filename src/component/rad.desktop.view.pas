unit rad.desktop.view;

(* TRADDesktopView: the ERP desktop surface (docs/specs/rad.desktop.md). One window that paints
   itself with GDI+: frosted groups on a wallpaper, shortcut and widget tiles, folder panels.
   Geometry is derived from the cell grid of rad.desktop.core on every arrange; nothing is stored
   in pixels. Scene (wallpaper + groups + tiles) is cached; hover, focus and drag are overlays. *)

interface

uses
  Winapi.Windows,
  Winapi.Messages,
  System.SysUtils,
  System.Classes,
  System.Types,
  System.Generics.Collections,
  Vcl.Controls,
  Vcl.Graphics,
  Vcl.ExtCtrls,
  Vcl.ImgList,
  Winapi.GDIPAPI,
  Winapi.GDIPOBJ,
  mormot.core.base,
  mormot.core.variants,
  rad.formstate.core,
  rad.formstate.store,
  rad.desktop.core,
  rad.desktop.commands,
  rad.commands,
  rad.desktop.theme;

type
  TRadDeskHitKind = (hkNone, hkDesktop, hkGroupTitle, hkGroupBody, hkGroupGrip, hkFolder, hkPanel, hkItem);
  TRadDeskEffects = (deAuto, deFull, deReduced);
  /// <summary>dmLasso: a frame drawn from the empty desktop selects the tiles it touches.</summary>
  TRadDeskDragMode = (dmNone, dmItem, dmGroup, dmResize, dmLasso);

  TRadDeskHit = record
    Kind: TRadDeskHitKind;
    Group: TRadDeskGroup;
    Item: TRadDeskItem;
    class function None: TRadDeskHit; static;
  end;

  TRadDeskTileView = record
    Item: TRadDeskItem;
    Group: TRadDeskGroup;
    Rect: TRect;
    State: TRadDeskResolve;
    Caption: string;
    ImageIndex: Integer;
    Enabled: Boolean;
    InPanel: Boolean;
  end;

  TRadDeskGroupView = record
    Group: TRadDeskGroup;
    Rect: TRect;
    Cells: TRect;
    TitleRect: TRect;
    GripRect: TRect;
    Accent: Cardinal;
    Count: Integer;
  end;

  TRadDeskItemEvent = procedure(Sender: TObject; AItem: TRadDeskItem) of object;
  TRadDeskExecuteEvent = procedure(Sender: TObject; AItem: TRadDeskItem; var AHandled: Boolean) of object;
  TRadDeskConfirmEvent = procedure(Sender: TObject; const AMessage: string; var AConfirmed: Boolean) of object;
  TRadDeskMenuEvent = procedure(Sender: TObject; const AHit: TRadDeskHit; const AScreenPoint: TPoint;
    var AHandled: Boolean) of object;

  TRadDeskFileState = (fsMissing, fsFile, fsFolder, fsRemote);

  /// <summary>The shell side of file shortcuts: state and icon per path, cached so painting never touches
  /// the disk. A network path is never probed (a lost share would freeze every repaint); the shell
  /// reports it when it is opened.</summary>
  TRadDeskFiles = class
  private
    FStates: TDictionary<string, TRadDeskFileState>;
    FIcons: TDictionary<string, HICON>;
  public
    constructor Create;
    destructor Destroy; override;
    function State(const APath: string): TRadDeskFileState;
    /// <summary>Shell icon in the largest system size (16, 32, 48) not above AMax; owned by the cache.</summary>
    function Icon(const APath: string; AMax: Integer; out ASize: Integer): HICON;
    /// <summary>Drops what is known about APath, so the next paint looks again.</summary>
    procedure Forget(const APath: string);
    /// <summary>File name without its extension, as Explorer shows it; a folder keeps its whole name.</summary>
    class function CaptionOf(const APath: string; AFolder: Boolean): string; static;
    /// <summary>Opens with the default verb, like a double click in Explorer; the shell shows its own errors.</summary>
    class function Open(AWnd: HWND; const APath: string): Boolean; static;
    /// <summary>A path under the user's profile (or Public) as '%USERPROFILE%\...', so a layout that follows
    /// the user to another machine still finds it.</summary>
    class function Portable(const APath: string): string; static;
    /// <summary>Environment variables expanded ('%USERPROFILE%\Desktop' to 'C:\Users\ali\Desktop').</summary>
    class function Expand(const APath: string): string; static;
    /// <summary>explorer.exe arguments that show APath selected; a missing file opens its nearest existing
    /// folder; '' when nothing is left.</summary>
    class function ExplorerArgs(const APath: string): string; static;
    /// <summary>Opens Explorer on ExplorerArgs.</summary>
    class function Reveal(AWnd: HWND; const APath: string): Boolean; static;
  end;

  /// <remarks>Keeps the user's layout as an IRadStateful: list it in the form's TRadPropertiesStore.Items.
  /// The company layer lives in that store's TRadAppStorage under 'desktop\base'.</remarks>
  TRADDesktopView = class(TCustomControl, IRadStateful, IRadStateAlways)
  private
    FLayout: TRadDeskLayout;
    FCommands: TRADCommands;
    FWidgets: TRadDeskWidgets;
    FOwnWidgets: TRadDeskWidgets;
    FSaveTimer: TTimer;
    FHasUserLayout: Boolean;
    FOldUser: string;
    FImages: TCustomImageList;
    FImageLink: TChangeLink;
    FWallpaper: TPicture;
    FSkinWatcher: TRadDeskSkinWatcher;
    FPalette: TRadDeskPalette;
    FUserPalette: TRadDeskPalette;
    FUserPaletteJson: string;
    FThemeKind: TRadDeskThemeKind;
    FTheme: TRadDeskTheme;
    FCellSize: Integer;
    FIconSize: Integer;
    FLocked: Boolean;
    FEffects: TRadDeskEffects;
    FAllowDashboards: Boolean;
    FAllowFiles: Boolean;
    FFiles: TRadDeskFiles;
    FCanEditBase: Boolean;
    FGroups: TArray<TRadDeskGroupView>;
    FTiles: TList<TRadDeskTileView>;
    FPanelGroup: TRadDeskGroup;
    FPanelRect: TRect;
    FArranged: Boolean;
    FContentHeight: Integer;
    FScrollY: Integer;
    FWall: TGPBitmap;
    FWallBlur: TGPBitmap;
    FWallValid: Boolean;
    FWallSignature: string;
    FPicture: TGraphic;
    FPicturePath: string;
    FScene: TBitmap;
    FSceneValid: Boolean;
    FBuffer: TBitmap;
    FHot: TRadDeskHit;
    FFocusId: string;
    FPress: TRadDeskHit;
    FPressPoint: TPoint;
    FPressed: Boolean;
    FPressDouble: Boolean;
    FPressCtrl: Boolean;
    FSelection: TList<string>;
    FLassoBase: TArray<string>;
    FLasso: TRect;
    FUndo: TList<RawUtf8>;
    FRedo: TList<RawUtf8>;
    FLastJson: RawUtf8;
    FDragMode: TRadDeskDragMode;
    FDragPoint: TPoint;
    FDragOffset: TPoint;
    FGhost: TGPBitmap;
    FGhostRect: TRect;
    FDirty: TRect;
    FData: TObjectDictionary<string, TRadDeskWidgetData>;
    FDue: TDictionary<string, UInt64>;
    FTimer: TTimer;
    FFind: string;
    FFindTick: UInt64;
    FMenus: TObject;
    FOnExecute: TRadDeskExecuteEvent;
    FOnChange: TNotifyEvent;
    FLayoutListeners: TList<TNotifyEvent>;
    FOnOpenDashboard: TRadDeskItemEvent;
    FOnOpenPage: TRadDeskItemEvent;
    FOnBack: TNotifyEvent;
    FOnSendToDesktop: TRadDeskItemEvent;
    FDragOutIds: TArray<string>;
    FPageKey: string;
    FPageBase: TRadDeskLayout;
    FOnConfirm: TRadDeskConfirmEvent;
    FOnContextMenu: TRadDeskMenuEvent;
    procedure SaveTimerTick(Sender: TObject);
    function NewStore(AStorage: TRadAppStorage): TRadDeskStore;
    procedure MergePage;
    procedure SavePage;
    function FreeCell(const ASize: TPoint): TPoint;
    function FindShortcut(const AId: string): TRadDeskItem;
    function DragOut(X, Y: Integer): Boolean;
    procedure FreeViewObjects;
    function Back: Boolean;
    function BackKey(AKey: Word; AShift: TShiftState): Boolean;
    procedure Reloaded;
    function DeskStorage: TRadAppStorage;
    procedure SkipOldProperty(AReader: TReader);
    procedure SetImages(AValue: TCustomImageList);
    procedure SetWallpaper(AValue: TPicture);
    procedure SetThemeKind(AValue: TRadDeskThemeKind);
    procedure SetPalette(AValue: TRadDeskPalette);
    procedure PaletteChanged(Sender: TObject);
    procedure BuildTheme;
    procedure SetCellSize(AValue: Integer);
    procedure SetIconSize(AValue: Integer);
    function IconPx: Integer;
    function HasListImage(const ATile: TRadDeskTileView): Boolean;
    function IsVectorImage(AIndex: Integer): Boolean;
    procedure SetEffects(AValue: TRadDeskEffects);
    procedure SetCommands(AValue: TRADCommands);
    procedure CommandsChanged(Sender: TObject);
    procedure SetWidgets(AValue: TRadDeskWidgets);
    procedure ImagesChanged(Sender: TObject);
    procedure WallpaperChanged(Sender: TObject);
    procedure SkinChanged(Sender: TObject);
    procedure TimerTick(Sender: TObject);
    function Px(AValue: Integer): Integer;
    function CaptionStyle: Integer;
    function Cell: Integer;
    function GridColumns: Integer;
    function GroupPixelRect(const ACells: TRect): TRect;
    function TileSlot(const AContent: TRect; ATileCols, ATileRows: Integer): TSize;
    procedure Arrange;
    procedure ArrangeGroup(AGroup: TRadDeskGroup; out AView: TRadDeskGroupView; AIndex: Integer);
    procedure ArrangePanel;
    function VisibleTiles(AGroup: TRadDeskGroup; AInPanel: Boolean): TList<TRadDeskTileView>;
    procedure PlaceTiles(ATiles: TList<TRadDeskTileView>; const AContent: TRect; ATileCols: Integer);
    procedure NeedArranged;
    function GetTiles: TList<TRadDeskTileView>;
    function GetGroupViews: TArray<TRadDeskGroupView>;
    function GetPanelRect: TRect;
    procedure BuildWall;
    function EffectiveThemeKind: TRadDeskThemeKind;
    function WallSignature: string;
    function BackPicture: TGraphic;
    procedure PaintBackground(ABitmap: TBitmap);
    procedure BuildScene;
    procedure PaintGroup(G: TGPGraphics; const AView: TRadDeskGroupView);
    procedure PaintFolder(G: TGPGraphics; const AView: TRadDeskGroupView);
    procedure PaintPanel(G: TGPGraphics);
    procedure PaintTile(G: TGPGraphics; const ATile: TRadDeskTileView);
    procedure PaintCaptionPlate(G: TGPGraphics; const AText: string; ASize: Single; const ARect: TGPRectF;
      ALightText: Boolean);
    function ShadowFor(ALightText: Boolean): Cardinal;
    procedure PaintCaption(G: TGPGraphics; const AText: string; const ARect: TGPRectF; AColor: Cardinal;
      AOnWallpaper: Boolean);
    procedure PaintShortcut(G: TGPGraphics; const ATile: TRadDeskTileView; AAccent: Cardinal);
    procedure PaintWidget(G: TGPGraphics; const ATile: TRadDeskTileView; AAccent: Cardinal);
    procedure PaintWidgetText(G: TGPGraphics; LData: TRadDeskWidgetData; const ARect: TGPRectF);
    procedure PaintWidgetLine(G: TGPGraphics; const ALine: string; const ARect: TGPRectF);
    procedure PaintWidgetChart(G: TGPGraphics; LData: TRadDeskWidgetData; const ARect: TGPRectF; AAccent: Cardinal);
    procedure PaintDashboard(G: TGPGraphics; const ATile: TRadDeskTileView; AAccent: Cardinal);
    procedure PaintIcons;
    procedure PaintEmptyHint(G: TGPGraphics);
    procedure PaintOverlay(G: TGPGraphics);
    procedure PaintDragGhost(G: TGPGraphics);
    procedure PaintGhostImage(G: TGPGraphics; ARadius: Single);
    procedure PaintScrollHint(G: TGPGraphics);
    function TileIconRect(const ATile: TRadDeskTileView): TRect;
    function AccentOf(AGroup: TRadDeskGroup): Cardinal;
    function GroupViewOf(AGroup: TRadDeskGroup; out AView: TRadDeskGroupView): Boolean;
    function TileIndexOf(const AItemId: string): Integer;
    procedure NotifyLayoutListeners;
    function ResolveFile(const APath: string; var AInfo: TRadDeskCommandInfo): TRadDeskResolve;
    function FileIcon(const ATile: TRadDeskTileView; out ASize: Integer): HICON;
    procedure SetAllowFiles(AValue: Boolean);
    procedure AcceptFiles;
    procedure AddItems(AGroup: TRadDeskGroup; AKind: TRadDeskItemKind; const ATargets: TArray<string>);
    procedure AddLooseItems(AKind: TRadDeskItemKind; const ATargets: TArray<string>; const ACell: TPoint);
    procedure DropTargets(AKind: TRadDeskItemKind; const ATargets: TArray<string>; const APoint: TPoint);
    procedure Commit;
    procedure RecordUndo;
    procedure RestoreJson(const AJson: RawUtf8);
    procedure SetSelection(const AIds: TArray<string>);
    procedure ToggleSelected(const AItemId: string);
    procedure UpdateLasso(const APoint: TPoint);
    procedure DropItems(const APoint: TPoint);
    procedure DropManyOnDesktop(const AIds: TArray<string>);
    procedure MoveMany(const AIds: TArray<string>; ATarget: TRadDeskGroup; AIndex: Integer);
    procedure DeleteEmptyIcons;
    function OriginCell(const AItemId: string): TPoint;
    function StoredTarget(AKind: TRadDeskItemKind; const ATarget: string): string;
    function WidgetData(AItem: TRadDeskItem): TRadDeskWidgetData;
    procedure RefreshWidgets(AForce: Boolean);
    procedure SyncTimer;
    procedure SetHot(const AHit: TRadDeskHit);
    function HitRect(const AHit: TRadDeskHit): TRect;
    procedure UpdateHint;
    procedure InvalidateRect(const ARect: TRect);
    procedure CaptureGhost(const ARect: TRect);
    function DragDirtyRect: TRect;
    function DragTargetCells: TRect;
    function DragTargetRect: TRect;
    procedure EndDrag;
    procedure StartDrag;
    procedure DropItem(const APoint: TPoint);
    procedure DropOnIcon(ATarget: TRadDeskGroup; const AItemIds: TArray<string>);
    procedure DropOnDesktop(ASource: TRadDeskGroup; const AItemId: string);
    procedure PlaceGroup(AGroup: TRadDeskGroup; const ACell: TPoint);
    function NewIcon(AKind: TRadDeskItemKind; const ATarget: string; const ACell: TPoint): TRadDeskGroup;
    procedure DropGroup(const APoint: TPoint);
    procedure DropResize(const APoint: TPoint);
    function DropIndex(AGroup: TRadDeskGroup; const APoint: TPoint): Integer;
    procedure ClickHit(const AHit: TRadDeskHit; ADouble: Boolean);
    procedure MoveFocus(ADir: TRadDeskDirection);
    function ControlKey(AKey: Word; AShift: TShiftState): Boolean;
    procedure FindByText(AChar: Char);
    procedure ScrollBy(ADelta: Integer);
    procedure ShowContextMenu(const AHit: TRadDeskHit; const AScreen: TPoint);
    procedure WMEraseBkgnd(var Message: TWMEraseBkgnd); message WM_ERASEBKGND;
    procedure WMGetDlgCode(var Message: TWMGetDlgCode); message WM_GETDLGCODE;
    procedure WMDropFiles(var Message: TWMDropFiles); message WM_DROPFILES;
    procedure WMAppCommand(var Message: TMessage); message WM_APPCOMMAND;
    procedure CMFontChanged(var Message: TMessage); message CM_FONTCHANGED;
  protected
    procedure CreateWnd; override;
    /// <summary>Opens a file shortcut through the shell; override to open it some other way.</summary>
    function OpenFile(const APath: string): Boolean; virtual;
    /// <summary>Shows a file shortcut's file in Explorer; override to show it some other way.</summary>
    function RevealFile(const APath: string): Boolean; virtual;
    procedure Paint; override;
    function RenderBuffer(const ARect: TRect): TRect;
    procedure Resize; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure DblClick; override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
    procedure KeyPress(var Key: Char); override;
    function DoMouseWheel(Shift: TShiftState; WheelDelta: Integer; MousePos: TPoint): Boolean; override;
    procedure DoContextPopup(MousePos: TPoint; var Handled: Boolean); override;
    /// <summary>Px of a text size, scaled by the user's font size (Settings.FontSize).</summary>
    function FontPx(AValue: Integer): Integer;
    /// <summary>The user's font (Settings.FontName) when installed, else the view's Font.Name.</summary>
    function TextFont: string;
    /// <summary>Accepts a menu item dragged from the menu tree (TRADCommandDragObject).</summary>
    procedure DragOver(Source: TObject; X, Y: Integer; State: TDragState; var Accept: Boolean); override;
    procedure CMMouseLeave(var Message: TMessage); message CM_MOUSELEAVE;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    procedure ChangeScale(M, D: Integer; isDpiChange: Boolean); override;
    procedure DoEnter; override;
    procedure DoExit; override;
    procedure DefineProperties(AFiler: TFiler); override;
    /// <summary>Logs a warning when no TRadPropertiesStore lists the view: the user's layout would not be saved.</summary>
    procedure Loaded; override;
  public
    const SaveDelayMs = 1500;
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// <summary>IRadStateful: the user's layout, nothing after a reset (the company layer shows).</summary>
    procedure SaveState(const ADoc: IDocDict);
    /// <summary>IRadStateful: the user's layout (or an older version's record) merged with the company layer.</summary>
    procedure LoadState(const ADoc: IDocDict);
    /// <summary>Adds a widget kind that tiles can show; the clock is there from the start.</summary>
    procedure RegisterWidget(const AProvider: IRadDeskWidgetProvider);
    /// <summary>AEvent runs after every layout change, including LoadState; OnChange stays the host's.</summary>
    procedure AddLayoutListener(const AEvent: TNotifyEvent);
    procedure RemoveLayoutListener(const AEvent: TNotifyEvent);
    /// <summary>Caption, image and state of an item as its tile shows them (permission included).</summary>
    function ResolveItem(AItem: TRadDeskItem; out AInfo: TRadDeskCommandInfo): TRadDeskResolve;
    /// <summary>Re-arranges and repaints after the layout was changed in code; raises OnChange.</summary>
    procedure Changed;
    /// <summary>Re-arranges and repaints without raising OnChange (data or permission changed).</summary>
    procedure Rebuild;
    function HitTest(const APoint: TPoint): TRadDeskHit;
    /// <summary>A dropped menu item becomes a shortcut: in the group or folder under the point, else on
    /// the desktop itself.</summary>
    procedure DragDrop(Source: TObject; X, Y: Integer); override;
    procedure DoStartDrag(var DragObject: TDragObject); override;
    /// <summary>Command id of a drag source the view takes; '' when it is not one or the view is Locked.</summary>
    function DroppedCommand(Source: TObject): string;
    /// <summary>Grid cell under a client point (scroll included).</summary>
    function CellAt(const APoint: TPoint): TPoint;
    function ReducedEffects: Boolean;
    procedure OpenFolder(AGroup: TRadDeskGroup);
    procedure CloseFolder;
    /// <summary>Runs a shortcut through Commands, a file through the shell, a dashboard through OnOpenDashboard.</summary>
    function ExecuteItem(AItem: TRadDeskItem): Boolean;
    function NewGroup(const ATitle: string; AStyle: TRadDeskGroupStyle; const ACell: TPoint): TRadDeskGroup;
    procedure AddShortcuts(AGroup: TRadDeskGroup; const AIds: TArray<string>);
    /// <summary>Puts each command on the desktop itself (no group), side by side from ACell.</summary>
    procedure AddLooseShortcuts(const AIds: TArray<string>; const ACell: TPoint);
    /// <summary>Puts a command on the desktop in the first free cell. False when Locked or already there
    /// (the existing tile gets selected).</summary>
    function PlaceShortcut(const AId: string): Boolean;
    /// <summary>PlaceShortcut for several commands as one change (one undo step). Returns how many were added;
    /// when all of them are there already, those tiles get selected.</summary>
    function PlaceShortcuts(const AIds: TArray<string>): Integer;
    /// <summary>A shortcut tile that OnSendToDesktop can take ("Masaüstüne gönder" in its menu).</summary>
    function CanSendToDesktop(AItem: TRadDeskItem): Boolean;
    /// <summary>Raises OnSendToDesktop once for AItem; the handler reads SendTargets for the whole selection.</summary>
    function SendToDesktop(AItem: TRadDeskItem): Boolean;
    /// <summary>Command ids to send when the user acts on AItem: the shortcuts among ActionItems.</summary>
    function SendTargets(AItem: TRadDeskItem): TArray<string>;
    /// <summary>Adds files, folders or programs by path; a double click opens them through the shell.</summary>
    procedure AddFiles(AGroup: TRadDeskGroup; const APaths: TArray<string>);
    procedure AddLooseFiles(const APaths: TArray<string>; const ACell: TPoint);
    /// <summary>Files dropped from Explorer: into the group or folder under the point, else on the desktop.
    /// Ignored when Locked or not AllowFiles.</summary>
    procedure DropFiles(const APaths: TArray<string>; const APoint: TPoint);
    function AddWidget(AGroup: TRadDeskGroup; const AProviderId: string): TRadDeskItem;
    function AddDashboard(AGroup: TRadDeskGroup; const AName: string): TRadDeskItem;
    procedure ToggleCollapsed(AGroup: TRadDeskGroup);
    /// <summary>Asks through OnConfirm (or a message box), then removes.</summary>
    function RemoveGroup(AGroup: TRadDeskGroup): Boolean;
    function RemoveItem(AItem: TRadDeskItem): Boolean;
    /// <summary>Asks once for all of them, then removes them.</summary>
    function RemoveItems(const AItems: TArray<TRadDeskItem>): Boolean;
    /// <summary>Gives all of them the size as one change.</summary>
    procedure ResizeItems(const AItems: TArray<TRadDeskItem>; ASize: TRadDeskSize);
    /// <summary>Steps back through the last layout changes (moves, adds, removals, look, reset); Ctrl+Z.</summary>
    function Undo: Boolean;
    /// <summary>Steps forward again after Undo; Ctrl+Y.</summary>
    function Redo: Boolean;
    function CanUndo: Boolean;
    function CanRedo: Boolean;
    /// <summary>Forgets the history: the current layout becomes the point Undo stops at. LoadState does it.</summary>
    procedure ClearUndo;
    function IsSelected(const AItemId: string): Boolean;
    /// <summary>Selected items still on the desktop, in the order they were selected.</summary>
    function SelectedItems: TArray<TRadDeskItem>;
    /// <summary>What a menu entry on AItem acts on: the selection when AItem is in it, else AItem alone.</summary>
    function ActionItems(AItem: TRadDeskItem): TArray<TRadDeskItem>;
    procedure SelectItems(const AIds: TArray<string>);
    /// <summary>Every visible tile; Ctrl+A.</summary>
    procedure SelectAll;
    /// <summary>Shows a file shortcut's file selected in Explorer.</summary>
    function RevealItem(AItem: TRadDeskItem): Boolean;
    /// <summary>A box with the most used commands (Commands' usage counts) at ACell; nil when nothing was
    /// used yet. A snapshot: the user arranges it like any other group.</summary>
    function AddFrequent(const ACell: TPoint): TRadDeskGroup;
    /// <summary>Lines the icons on the desktop up from the top-left of their area: in columns (ioTopDown)
    /// or rows (ioLeftRight). ASelectedOnly moves only the selected icons; the rest stay where they are.</summary>
    procedure AlignIcons(AOrder: TRadDeskIconOrder = ioTopDown; ASelectedOnly: Boolean = False);
    /// <summary>Selected tiles that lie on the desktop as icons (the ones AlignIcons can move).</summary>
    function SelectedIconCount: Integer;
    function Confirm(const AMessage: string): Boolean;
    /// <summary>Fetches every widget now.</summary>
    procedure RefreshAllWidgets;
    /// <summary>Writes what is on screen (scene and overlays) as PNG.</summary>
    procedure SaveSnapshot(const AFileName: string);
    /// <summary>Opens the look dialog (tile size, theme, background) with live preview.</summary>
    procedure EditAppearance;
    /// <summary>What a new custom palette starts from: the skin theme with Palette laid over it.</summary>
    function CustomBase: TRadDeskTheme;
    /// <summary>Sets the user's look in code and saves it with the layout.</summary>
    procedure ApplySettings(const ASettings: TRadDeskSettings);
    /// <summary>Drops the user's layout and shows the company layer.</summary>
    procedure DoResetLayout;
    /// <summary>Saves the current layout as the company layer (administrators, CanEditBase).</summary>
    procedure DoSaveAsBase;
    /// <summary>Writes a pending layout change now instead of after SaveDelayMs.</summary>
    procedure SaveNow;
    function FocusedItem: TRadDeskItem;
    procedure FocusItem(const AItemId: string);
    /// <summary>Shows a menu page instead of the desktop: APage's groups (copied, laid out row by row) are
    /// the bottom layer under the page's company and user layers ('desktop\pages\<AKey>'); APage.Settings
    /// is the look. Saves the previous page's pending change first. The view must not be in a store.</summary>
    procedure ShowPage(const AKey: string; APage: TRadDeskLayout);
    /// <summary>The menu page shown; '' while the view is the desktop.</summary>
    property PageKey: string read FPageKey;
    property Layout: TRadDeskLayout read FLayout;
    /// <summary>The view's own list (with the clock) unless another one is assigned; nil goes back to it.</summary>
    property Widgets: TRadDeskWidgets read FWidgets write SetWidgets;
    property Theme: TRadDeskTheme read FTheme;
    /// <summary>Arranged tiles of this frame (arranges first when needed).</summary>
    property Tiles: TList<TRadDeskTileView> read GetTiles;
    property GroupViews: TArray<TRadDeskGroupView> read GetGroupViews;
    property PanelGroup: TRadDeskGroup read FPanelGroup;
    property PanelRect: TRect read GetPanelRect;
    property DragMode: TRadDeskDragMode read FDragMode;
    /// <summary>The selection frame while dmLasso, in client pixels.</summary>
    property LassoRect: TRect read FLasso;
    property ScrollY: Integer read FScrollY;
  published
    property Align;
    property Anchors;
    property Constraints;
    property Font;
    property ParentFont;
    property ShowHint default True;
    property ParentShowHint default False;
    property TabOrder;
    property TabStop default True;
    property Visible;
    property Images: TCustomImageList read FImages write SetImages;
    /// <summary>The application's command catalogue; shortcuts resolve and run through it.</summary>
    property Commands: TRADCommands read FCommands write SetCommands;
    property Wallpaper: TPicture read FWallpaper write SetWallpaper;
    property ThemeKind: TRadDeskThemeKind read FThemeKind write SetThemeKind default tkSkin;
    /// <summary>Every colour of the desktop; used when ThemeKind is tkCustom (or the user picks
    /// "Özel"). clDefault leaves a colour to the skin.</summary>
    property Palette: TRadDeskPalette read FPalette write SetPalette;
    /// <summary>Grid cell in 96-DPI pixels; a tile is two cells.</summary>
    property CellSize: Integer read FCellSize write SetCellSize default 48;
    /// <summary>Shortcut icon size in 96-DPI pixels; the user's choice (Settings.IconSize) wins. SVG images
    /// of a TcxImageList are drawn at this size whatever the list's own size; bitmaps keep theirs, since
    /// stretching blurs them. A large (2x2) shortcut doubles it.</summary>
    property IconSize: Integer read FIconSize write SetIconSize default RAD_DESK_ICON_DEFAULT;
    /// <summary>No drag, no edit menu: the layout cannot change.</summary>
    property Locked: Boolean read FLocked write FLocked default False;
    /// <summary>deAuto reduces blur and refresh rates in a remote desktop session.</summary>
    property Effects: TRadDeskEffects read FEffects write SetEffects default deAuto;
    property AllowDashboards: Boolean read FAllowDashboards write FAllowDashboards default True;
    /// <summary>Lets users put files and programs on the desktop (menu and Explorer drop) and open them.
    /// False also hides the file shortcuts already saved.</summary>
    property AllowFiles: Boolean read FAllowFiles write SetAllowFiles default True;
    /// <summary>Shows "Save as company default" in the desktop menu.</summary>
    property CanEditBase: Boolean read FCanEditBase write FCanEditBase default False;
    property OnExecute: TRadDeskExecuteEvent read FOnExecute write FOnExecute;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
    property OnOpenDashboard: TRadDeskItemEvent read FOnOpenDashboard write FOnOpenDashboard;
    /// <summary>A menu page tile (dkPage) was opened; TRadDeskMenuTree sets it on its Sayfa.</summary>
    property OnOpenPage: TRadDeskItemEvent read FOnOpenPage write FOnOpenPage;
    /// <summary>Back asked by Backspace, Alt+Left, Alt+Up or the mouse back button; TRadDeskMenuTree sets it.</summary>
    property OnBack: TNotifyEvent read FOnBack write FOnBack;
    /// <summary>"Masaüstüne gönder" on a shortcut tile; SendTargets(AItem) gives every selected one.
    /// TRadDeskMenuTree sets it on its Sayfa.</summary>
    property OnSendToDesktop: TRadDeskItemEvent read FOnSendToDesktop write FOnSendToDesktop;
    property OnConfirm: TRadDeskConfirmEvent read FOnConfirm write FOnConfirm;
    /// <summary>Set AHandled to replace the built-in menus.</summary>
    property OnContextMenu: TRadDeskMenuEvent read FOnContextMenu write FOnContextMenu;
  end;

implementation

uses
  System.Math,
  System.StrUtils,
  System.UITypes,
  Winapi.ShellAPI,
  Winapi.CommCtrl,
  Vcl.Forms,
  Vcl.Dialogs,
  dxMessageDialog,
  Vcl.Imaging.pngimage,
  cxCustomCanvas,
  cxGraphics,
  cxImageList,
  mormot.core.unicode,
  mormot.core.log,
  rad.search.core,
  rad.formstate.component,
  rad.desktop.appearance,
  rad.desktop.dialogs;

const
  IID_IImageList: TGUID = '{46EB5926-582E-4017-9FDF-E8998DAA0950}';
  CShellIconSizes: array[0..2] of Integer = (16, 32, 48);
  CShellIconLists: array[0..2] of Integer = (SHIL_SMALL, SHIL_LARGE, SHIL_EXTRALARGE);
  MSGFLT_ALLOW = 1;
  WM_COPYGLOBALDATA = $0049;

// Per window (Winapi.Windows has only the process-wide ChangeWindowMessageFilter).
function ChangeWindowMessageFilterEx(AWnd: HWND; AMessage: UINT; AAction: DWORD; AFilter: Pointer): BOOL;
  stdcall; external user32 name 'ChangeWindowMessageFilterEx' delayed;

const
  // Measured in ERPPlus (2026-11-15): a form rewritten without its store lost every layout change silently.
  SNoStore = 'rad.desktop %s: no TRadPropertiesStore lists it in Items, the user''s layout is not saved';

const
  CMargin = 20;
  CGap = 12;
  CPad = 6;
  CRadius = 14;
  CTileRadius = 10;
  CShadow = 18;
  CBlurDownscale = 4;
  CBlurRadius = 4;
  CReducedMinInterval = 5000;
  CTimerInterval = 1000;
  CFindResetMs = 1000;
  CTitleFont = 13;
  CCaptionFont = 12;
  // Caption on the wallpaper: text at or above this luma counts as light.
  CLightText = 128;
  CDarkShadow = $C0000000;
  CLightShadow = $B0FFFFFF;
  CDarkPlate = $A0000000;
  CLightPlate = $D0FFFFFF;
  CValueFont = 26;
  CSmallFont = 11;
  // One caption line below an icon (12 px text), scaled with the user's font size. Two lines left a 48 px
  // icon at 36 px in a default tile (measured): the user's choice wins, a long caption shrinks instead.
  CCaptionRoom = 18;
  CScrollStep = 60;
  CTitleBandAlpha = $2A;
  CCountAlpha = $B0;
  CSlotFill = $16;
  CSlotLine = $50;
  CHintEmptyDesktop = 'Masaüstü boş. Sağ tıklayıp bir grup ekleyin.';
  CHintEmptyGroup = 'Sağ tıklayıp kısayol ekleyin ya da buraya sürükleyin.';
  CNewGroupTitle = 'Yeni grup';
  CNewFolderTitle = 'Yeni klasör';
  CFrequentTitle = 'Sık kullanılanlar';
  CFrequentCount = 8;
  CUndoDepth = 20;
  CSelectAlpha = $40;
  CLassoAlpha = $28;
  CPortableVars: array[0..1] of string = ('USERPROFILE', 'PUBLIC');
  SRemoveOne = '"%s" kaldırılsın mı?';
  SRemoveMany = 'Seçilen %d öğe kaldırılsın mı?';

{ TRadDeskHit }

class function TRadDeskHit.None: TRadDeskHit;
begin
  Result := Default(TRadDeskHit);
end;

function SameHit(const A, B: TRadDeskHit): Boolean;
begin
  Result := (A.Kind = B.Kind) and (A.Group = B.Group) and (A.Item = B.Item);
end;

function MissingCaption(const ATarget: string): string;
var
  LPrefix: string;
begin
  if not TRadDeskCommands.SplitId(ATarget, LPrefix, Result) then
    Result := ATarget;
end;

{ TRadDeskFiles }

constructor TRadDeskFiles.Create;
begin
  inherited Create;
  FStates := TDictionary<string, TRadDeskFileState>.Create;
  FIcons := TDictionary<string, HICON>.Create;
end;

destructor TRadDeskFiles.Destroy;
var
  LIcon: HICON;
begin
  for LIcon in FIcons.Values do
    if LIcon <> 0 then
      DestroyIcon(LIcon);
  FIcons.Free;
  FStates.Free;
  inherited Destroy;
end;

function IsNetworkPath(const APath: string): Boolean;
var
  LDrive: string;
begin
  if APath.StartsWith('\\') then
    Exit(True);
  LDrive := ExtractFileDrive(APath);
  Result := (LDrive <> '') and (GetDriveType(PChar(IncludeTrailingPathDelimiter(LDrive))) = DRIVE_REMOTE);
end;

function TRadDeskFiles.State(const APath: string): TRadDeskFileState;
var
  LPath: string;
begin
  LPath := Expand(APath);
  if FStates.TryGetValue(LPath, Result) then
    Exit;
  if IsNetworkPath(LPath) then
    Result := fsRemote
  else if DirectoryExists(LPath) then
    Result := fsFolder
  else if FileExists(LPath) then
    Result := fsFile
  else
    Result := fsMissing;
  FStates.Add(LPath, Result);
end;

function TRadDeskFiles.Icon(const APath: string; AMax: Integer; out ASize: Integer): HICON;
var
  I: Integer;
  LKey: string;
  LInfo: TSHFileInfo;
  LFlags, LAttr: Cardinal;
  LList: IUnknown;
begin
  I := High(CShellIconSizes);
  while (I > 0) and (CShellIconSizes[I] > AMax) do
    Dec(I);
  ASize := CShellIconSizes[I];
  LKey := IntToStr(ASize) + '|' + Expand(APath);
  if FIcons.TryGetValue(LKey, Result) then
    Exit;
  Result := 0;
  LFlags := SHGFI_SYSICONINDEX;
  LAttr := 0;
  // A missing or network file gets the icon of its type, without touching the disk.
  if State(APath) in [fsMissing, fsRemote] then
  begin
    LFlags := LFlags or SHGFI_USEFILEATTRIBUTES;
    LAttr := FILE_ATTRIBUTE_NORMAL;
  end;
  LInfo := Default(TSHFileInfo);
  if (SHGetFileInfo(PChar(Expand(APath)), LAttr, LInfo, SizeOf(LInfo), LFlags) <> 0) and
    Succeeded(SHGetImageList(CShellIconLists[I], IID_IImageList, Pointer(LList))) then
    Result := ImageList_GetIcon(HIMAGELIST(NativeUInt(Pointer(LList))), LInfo.iIcon, ILD_TRANSPARENT);
  FIcons.Add(LKey, Result);
end;

procedure TRadDeskFiles.Forget(const APath: string);
var
  LSize: Integer;
  LKey: string;
  LIcon: HICON;
begin
  FStates.Remove(Expand(APath));
  for LSize in CShellIconSizes do
  begin
    LKey := IntToStr(LSize) + '|' + Expand(APath);
    if FIcons.TryGetValue(LKey, LIcon) then
    begin
      if LIcon <> 0 then
        DestroyIcon(LIcon);
      FIcons.Remove(LKey);
    end;
  end;
end;

class function TRadDeskFiles.CaptionOf(const APath: string; AFolder: Boolean): string;
begin
  Result := ExtractFileName(ExcludeTrailingPathDelimiter(Expand(APath)));
  if not AFolder then
    Result := ChangeFileExt(Result, '');
  if Result = '' then
    Result := Expand(APath); // a drive root such as 'D:\'
end;

class function TRadDeskFiles.Open(AWnd: HWND; const APath: string): Boolean;
var
  LInfo: TShellExecuteInfo;
  LDir, LPath: string;
begin
  LPath := Expand(APath);
  LDir := ExtractFileDir(LPath);
  LInfo := Default(TShellExecuteInfo);
  LInfo.cbSize := SizeOf(LInfo);
  LInfo.Wnd := AWnd;
  LInfo.lpFile := PChar(LPath);
  LInfo.lpDirectory := PChar(LDir);
  LInfo.nShow := SW_SHOWNORMAL;
  Result := ShellExecuteEx(@LInfo);
end;

class function TRadDeskFiles.Portable(const APath: string): string;
var
  LVar, LValue: string;
begin
  Result := APath;
  for LVar in CPortableVars do
  begin
    LValue := ExcludeTrailingPathDelimiter(GetEnvironmentVariable(LVar));
    // Whole folder names only: C:\Users\ali must not match C:\Users\aliveli.
    if (LValue <> '') and APath.StartsWith(LValue, True) and
      ((Length(APath) = Length(LValue)) or (APath.Chars[Length(LValue)] = PathDelim)) then
      Exit('%' + LVar + '%' + APath.Substring(Length(LValue)));
  end;
end;

class function TRadDeskFiles.Expand(const APath: string): string;
var
  LLen: DWORD;
begin
  if not APath.Contains('%') then
    Exit(APath);
  LLen := ExpandEnvironmentStrings(PChar(APath), nil, 0);
  if LLen = 0 then
    Exit(APath);
  SetLength(Result, LLen);
  LLen := ExpandEnvironmentStrings(PChar(APath), PChar(Result), LLen);
  SetLength(Result, Max(0, Integer(LLen) - 1));
end;

class function TRadDeskFiles.ExplorerArgs(const APath: string): string;
var
  LPath, LDir: string;
begin
  LPath := ExcludeTrailingPathDelimiter(Expand(APath));
  if FileExists(LPath) or DirectoryExists(LPath) then
    Exit('/select,"' + LPath + '"');
  LDir := ExtractFileDir(LPath);
  while (LDir <> '') and not DirectoryExists(LDir) and (ExtractFileDir(LDir) <> LDir) do
    LDir := ExtractFileDir(LDir);
  if (LDir <> '') and DirectoryExists(LDir) then
    Result := '"' + LDir + '"'
  else
    Result := '';
end;

class function TRadDeskFiles.Reveal(AWnd: HWND; const APath: string): Boolean;
var
  LArgs: string;
begin
  LArgs := ExplorerArgs(APath);
  Result := (LArgs <> '') and (ShellExecute(AWnd, 'open', 'explorer.exe', PChar(LArgs), nil, SW_SHOWNORMAL) > 32);
end;

{ TRADDesktopView }

constructor TRADDesktopView.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle + [csOpaque, csCaptureMouse, csClickEvents, csDoubleClicks]
    - [csAcceptsControls];
  TabStop := True;
  ShowHint := True;
  ParentShowHint := False;
  Width := 640;
  Height := 400;
  FLayout := TRadDeskLayout.Create;
  FPageBase := TRadDeskLayout.Create;
  FTiles := TList<TRadDeskTileView>.Create;
  FScene := TBitmap.Create;
  FScene.PixelFormat := pf32bit;
  FBuffer := TBitmap.Create;
  FBuffer.PixelFormat := pf32bit;
  FWallpaper := TPicture.Create;
  FWallpaper.OnChange := WallpaperChanged;
  FImageLink := TChangeLink.Create;
  FImageLink.OnChange := ImagesChanged;
  FData := TObjectDictionary<string, TRadDeskWidgetData>.Create([doOwnsValues]);
  FDue := TDictionary<string, UInt64>.Create;
  FTimer := TTimer.Create(Self);
  FTimer.Enabled := False;
  FTimer.Interval := CTimerInterval;
  FTimer.OnTimer := TimerTick;
  FCellSize := 48;
  FIconSize := RAD_DESK_ICON_DEFAULT;
  FAllowDashboards := True;
  FAllowFiles := True;
  FFiles := TRadDeskFiles.Create;
  FSelection := TList<string>.Create;
  FLayoutListeners := TList<TNotifyEvent>.Create;
  FUndo := TList<RawUtf8>.Create;
  FRedo := TList<RawUtf8>.Create;
  FThemeKind := tkSkin;
  FTheme := TRadDeskTheme.ForKind(FThemeKind);
  Font.Name := 'Segoe UI';
  FPalette := TRadDeskPalette.Create;
  FPalette.OnChange := PaletteChanged;
  FUserPalette := TRadDeskPalette.Create;
  FSkinWatcher := TRadDeskSkinWatcher.Create(SkinChanged);
  FOwnWidgets := TRadDeskWidgets.Create;
  FOwnWidgets.Add(TRadDeskClockWidget.Create);
  FWidgets := FOwnWidgets;
  FSaveTimer := TTimer.Create(Self);
  FSaveTimer.Enabled := False;
  FSaveTimer.Interval := SaveDelayMs;
  FSaveTimer.OnTimer := SaveTimerTick;
  FLastJson := FLayout.ToJson;
end;

destructor TRADDesktopView.Destroy;
begin
  try
    // Pages have no form store: a pending page save would be lost on close otherwise.
    if FSaveTimer.Enabled and (FPageKey <> '') then
      SavePage;
  finally
    FreeViewObjects;
    inherited Destroy;
  end;
end;

procedure TRADDesktopView.FreeViewObjects;
begin
  if Assigned(FCommands) then
    FCommands.RemoveChangeListener(CommandsChanged);
  FreeAndNil(FSkinWatcher);
  FUserPalette.Free;
  FPalette.Free;
  FTimer.Enabled := False;
  FGhost.Free;
  FMenus.Free;
  FImageLink.Free;
  FWall.Free;
  FWallBlur.Free;
  FPicture.Free;
  FData.Free;
  FDue.Free;
  FWallpaper.Free;
  FBuffer.Free;
  FScene.Free;
  FTiles.Free;
  FLayout.Free;
  FPageBase.Free;
  FOwnWidgets.Free;
  FFiles.Free;
  FSelection.Free;
  FUndo.Free;
  FRedo.Free;
  FreeAndNil(FLayoutListeners);
end;

procedure TRADDesktopView.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited Notification(AComponent, Operation);
  if (Operation = opRemove) and (AComponent = FImages) then
  begin
    FImages := nil;
    Rebuild;
  end;
  if (Operation = opRemove) and (AComponent = FCommands) then
  begin
    FCommands := nil;
    Rebuild;
  end;
end;

procedure TRADDesktopView.CreateWnd;
begin
  inherited CreateWnd;
  AcceptFiles;
end;

procedure TRADDesktopView.AcceptFiles;
var
  LAccept: Boolean;
begin
  if not HandleAllocated then
    Exit;
  LAccept := FAllowFiles and not (csDesigning in ComponentState);
  DragAcceptFiles(Handle, LAccept);
  if not LAccept then
    Exit;
  // An ERP run as administrator would otherwise refuse drops from a normal Explorer (UIPI).
  ChangeWindowMessageFilterEx(Handle, WM_DROPFILES, MSGFLT_ALLOW, nil);
  ChangeWindowMessageFilterEx(Handle, WM_COPYDATA, MSGFLT_ALLOW, nil);
  ChangeWindowMessageFilterEx(Handle, WM_COPYGLOBALDATA, MSGFLT_ALLOW, nil);
end;

procedure TRADDesktopView.SetAllowFiles(AValue: Boolean);
begin
  if FAllowFiles = AValue then
    Exit;
  FAllowFiles := AValue;
  AcceptFiles;
  Rebuild;
end;

// The mouse back button arrives as APPCOMMAND_BROWSER_BACKWARD; the VCL does not handle it.
procedure TRADDesktopView.WMAppCommand(var Message: TMessage);
const
  CBrowserBackward = 1;
begin
  // LParamHi, not HiWord(LParam): the mouse sets bit 15, LParam goes negative and HiWord's DWORD fails {$R+}.
  if ((Message.LParamHi and not $F000) = CBrowserBackward) and Back then
    Message.Result := 1
  else
    inherited;
end;

procedure TRADDesktopView.WMDropFiles(var Message: TWMDropFiles);
var
  LPaths: TArray<string>;
  LPoint: TPoint;
  I: Integer;
begin
  try
    SetLength(LPaths, DragQueryFile(Message.Drop, $FFFFFFFF, nil, 0));
    for I := 0 to High(LPaths) do
    begin
      SetLength(LPaths[I], DragQueryFile(Message.Drop, I, nil, 0));
      DragQueryFile(Message.Drop, I, PChar(LPaths[I]), Length(LPaths[I]) + 1);
    end;
    DragQueryPoint(Message.Drop, LPoint);
  finally
    DragFinish(Message.Drop);
  end;
  Message.Result := 0;
  DropFiles(LPaths, LPoint);
end;

procedure TRADDesktopView.SetImages(AValue: TCustomImageList);
begin
  if FImages = AValue then
    Exit;
  if Assigned(FImages) then
  begin
    FImages.UnRegisterChanges(FImageLink);
    FImages.RemoveFreeNotification(Self);
  end;
  FImages := AValue;
  if Assigned(FImages) then
  begin
    FImages.RegisterChanges(FImageLink);
    FImages.FreeNotification(Self);
  end;
  Rebuild;
end;

procedure TRADDesktopView.SetWallpaper(AValue: TPicture);
begin
  FWallpaper.Assign(AValue);
end;

procedure TRADDesktopView.SetThemeKind(AValue: TRadDeskThemeKind);
begin
  if FThemeKind = AValue then
    Exit;
  FThemeKind := AValue;
  FTheme := TRadDeskTheme.ForKind(AValue);
  FWallValid := False;
  Rebuild;
end;

procedure TRADDesktopView.SetCellSize(AValue: Integer);
begin
  AValue := EnsureRange(AValue, 24, 96);
  if FCellSize = AValue then
    Exit;
  FCellSize := AValue;
  Rebuild;
end;

procedure TRADDesktopView.SetIconSize(AValue: Integer);
begin
  AValue := EnsureRange(AValue, RAD_DESK_ICON_SIZES[0], RAD_DESK_ICON_SIZES[High(RAD_DESK_ICON_SIZES)] * 2);
  if FIconSize = AValue then
    Exit;
  FIconSize := AValue;
  Rebuild;
end;

function TRADDesktopView.IconPx: Integer;
begin
  if FLayout.Settings.IconSize > 0 then
    Result := Px(FLayout.Settings.IconSize)
  else
    Result := Px(FIconSize);
end;

function TRADDesktopView.HasListImage(const ATile: TRadDeskTileView): Boolean;
begin
  Result := Assigned(FImages) and (ATile.Item.Kind = dkShortcut) and (ATile.ImageIndex >= 0) and
    (ATile.ImageIndex < FImages.Count);
end;

function TRADDesktopView.IsVectorImage(AIndex: Integer): Boolean;
begin
  Result := (FImages is TcxCustomImageList) and TcxCustomImageList(FImages).IsVectorImage(AIndex);
end;

procedure TRADDesktopView.SetEffects(AValue: TRadDeskEffects);
begin
  if FEffects = AValue then
    Exit;
  FEffects := AValue;
  FWallValid := False;
  Rebuild;
end;

procedure TRADDesktopView.SetCommands(AValue: TRADCommands);
begin
  if FCommands = AValue then
    Exit;
  if Assigned(FCommands) then
  begin
    FCommands.RemoveChangeListener(CommandsChanged);
    FCommands.RemoveFreeNotification(Self);
  end;
  FCommands := AValue;
  if Assigned(FCommands) then
  begin
    FCommands.FreeNotification(Self);
    FCommands.AddChangeListener(CommandsChanged);
  end;
  Rebuild;
end;

procedure TRADDesktopView.CommandsChanged(Sender: TObject);
begin
  Rebuild;
end;

procedure TRADDesktopView.SetWidgets(AValue: TRadDeskWidgets);
begin
  if AValue = nil then
    AValue := FOwnWidgets;
  FWidgets := AValue;
  FData.Clear;
  FDue.Clear;
  Rebuild;
end;

procedure TRADDesktopView.ImagesChanged(Sender: TObject);
begin
  Rebuild;
end;

procedure TRADDesktopView.WallpaperChanged(Sender: TObject);
begin
  FWallValid := False;
  Rebuild;
end;

procedure TRADDesktopView.SetPalette(AValue: TRadDeskPalette);
begin
  FPalette.Assign(AValue);
end;

procedure TRADDesktopView.PaletteChanged(Sender: TObject);
begin
  Rebuild;
end;

procedure TRADDesktopView.SkinChanged(Sender: TObject);
begin
  // Named colors and the skin theme are read again; the wallpaper follows through WallSignature.
  Rebuild;
end;

procedure TRADDesktopView.CMFontChanged(var Message: TMessage);
begin
  inherited;
  Rebuild;
end;

procedure TRADDesktopView.ChangeScale(M, D: Integer; isDpiChange: Boolean);
begin
  inherited ChangeScale(M, D, isDpiChange);
  FWallValid := False;
  Rebuild;
end;

function TRADDesktopView.Px(AValue: Integer): Integer;
begin
  Result := MulDiv(AValue, CurrentPPI, Screen.DefaultPixelsPerInch);
end;

function TRADDesktopView.FontPx(AValue: Integer): Integer;
var
  LSize: Integer;
begin
  LSize := FLayout.Settings.FontSize;
  if LSize <= 0 then
    LSize := RAD_DESK_FONT_DEFAULT;
  Result := Px(MulDiv(AValue, LSize, RAD_DESK_FONT_DEFAULT));
end;

function TRADDesktopView.TextFont: string;
begin
  Result := FLayout.Settings.FontName;
  if (Result = '') or (Screen.Fonts.IndexOf(Result) < 0) then
    Result := Font.Name;
end;

function TRADDesktopView.CaptionStyle: Integer;
begin
  if FLayout.Settings.CaptionBold then
    Result := FontStyleBold
  else
    Result := FontStyleRegular;
end;

function TRADDesktopView.Cell: Integer;
begin
  if FLayout.Settings.CellSize > 0 then
    Result := Max(8, Px(FLayout.Settings.CellSize))
  else
    Result := Max(8, Px(FCellSize));
end;

function TRADDesktopView.GridColumns: Integer;
begin
  Result := Max(RAD_DESK_MIN_GROUP_COLS, (ClientWidth - 2 * Px(CMargin)) div Cell);
end;

function TRADDesktopView.ReducedEffects: Boolean;
begin
  Result := (FEffects = deReduced) or ((FEffects = deAuto) and (GetSystemMetrics(SM_REMOTESESSION) <> 0));
end;

procedure TRADDesktopView.Changed;
begin
  RecordUndo;
  Commit;
end;

procedure TRADDesktopView.RecordUndo;
var
  LNow: RawUtf8;
begin
  LNow := FLayout.ToJson;
  if LNow = FLastJson then
    Exit;
  FUndo.Add(FLastJson);
  if FUndo.Count > CUndoDepth then
    FUndo.Delete(0);
  FRedo.Clear;
  FLastJson := LNow;
end;

procedure TRADDesktopView.RestoreJson(const AJson: RawUtf8);
begin
  // FromJson frees every group and item: nothing may still point into the old ones.
  FPanelGroup := nil;
  FPress := TRadDeskHit.None;
  FSelection.Clear;
  FLayout.FromJson(AJson);
  FLastJson := FLayout.ToJson;
  Commit;
end;

function TRADDesktopView.CanUndo: Boolean;
begin
  Result := (FUndo.Count > 0) and not FLocked;
end;

function TRADDesktopView.CanRedo: Boolean;
begin
  Result := (FRedo.Count > 0) and not FLocked;
end;

function TRADDesktopView.Undo: Boolean;
var
  LJson: RawUtf8;
begin
  Result := CanUndo;
  if not Result then
    Exit;
  LJson := FUndo.Last;
  FUndo.Delete(FUndo.Count - 1);
  FRedo.Add(FLastJson);
  RestoreJson(LJson);
end;

function TRADDesktopView.Redo: Boolean;
var
  LJson: RawUtf8;
begin
  Result := CanRedo;
  if not Result then
    Exit;
  LJson := FRedo.Last;
  FRedo.Delete(FRedo.Count - 1);
  FUndo.Add(FLastJson);
  RestoreJson(LJson);
end;

procedure TRADDesktopView.ClearUndo;
begin
  FUndo.Clear;
  FRedo.Clear;
  FLastJson := FLayout.ToJson;
end;

procedure TRADDesktopView.Commit;
begin
  // The layout may have freed what this points to.
  FHot := TRadDeskHit.None;
  Rebuild;
  FHasUserLayout := True;
  if not (csDesigning in ComponentState) then
  begin
    FSaveTimer.Enabled := False; // restart: written SaveDelayMs after the last edit
    FSaveTimer.Enabled := True;
  end;
  if Assigned(FOnChange) then
    FOnChange(Self);
  NotifyLayoutListeners;
end;

procedure TRADDesktopView.AddLayoutListener(const AEvent: TNotifyEvent);
begin
  if Assigned(AEvent) and not FLayoutListeners.Contains(AEvent) then
    FLayoutListeners.Add(AEvent);
end;

procedure TRADDesktopView.RemoveLayoutListener(const AEvent: TNotifyEvent);
begin
  if Assigned(FLayoutListeners) then
    FLayoutListeners.Remove(AEvent);
end;

procedure TRADDesktopView.NotifyLayoutListeners;
var
  LEvent: TNotifyEvent;
begin
  // A copy: a listener may remove itself while being notified.
  for LEvent in FLayoutListeners.ToArray do
    LEvent(Self);
end;

procedure TRADDesktopView.BuildTheme;
var
  LKind: TRadDeskThemeKind;
begin
  LKind := EffectiveThemeKind;
  if LKind in [tkSkin, tkCustom] then
    FTheme := TRadDeskSkin.Theme
  else
    FTheme := TRadDeskTheme.ForKind(LKind);
  // Not yet created while the constructor sets the font (which rebuilds).
  if (LKind <> tkCustom) or not Assigned(FPalette) then
    Exit;
  // Developer's palette first, then the user's: the user has the last word on their own desktop.
  FPalette.ApplyTo(FTheme);
  if FLayout.Settings.Theme = RAD_DESK_THEME_CUSTOM then
  begin
    if FUserPaletteJson <> FLayout.Settings.Palette then
    begin
      FUserPaletteJson := FLayout.Settings.Palette;
      FUserPalette.FromJson(FUserPaletteJson);
    end;
    FUserPalette.ApplyTo(FTheme);
  end;
end;

function TRADDesktopView.CustomBase: TRadDeskTheme;
begin
  Result := TRadDeskSkin.Theme;
  FPalette.ApplyTo(Result);
end;

procedure TRADDesktopView.Rebuild;
begin
  BuildTheme;
  FArranged := False;
  FSceneValid := False;
  if HandleAllocated then
    Invalidate;
  SyncTimer;
end;

function TRADDesktopView.GetTiles: TList<TRadDeskTileView>;
begin
  NeedArranged;
  Result := FTiles;
end;

function TRADDesktopView.GetGroupViews: TArray<TRadDeskGroupView>;
begin
  NeedArranged;
  Result := FGroups;
end;

function TRADDesktopView.GetPanelRect: TRect;
begin
  NeedArranged;
  Result := FPanelRect;
end;

procedure TRADDesktopView.NeedArranged;
begin
  if not FArranged then
    Arrange;
end;

procedure TRADDesktopView.Resize;
begin
  inherited Resize;
  FWallValid := False;
  Rebuild;
end;

{ --- resolve and data --- }

function TRADDesktopView.ResolveItem(AItem: TRadDeskItem; out AInfo: TRadDeskCommandInfo): TRadDeskResolve;
var
  LProvider: IRadDeskWidgetProvider;
begin
  AInfo := TRadDeskCommandInfo.Make(AItem.Target, AItem.Caption, '');
  case AItem.Kind of
    dkShortcut:
      if Assigned(FCommands) then
        Result := FCommands.Resolve(AItem.Target, AInfo)
      else
        Result := crMissing;
    dkWidget:
      begin
        LProvider := nil;
        if Assigned(FWidgets) then
          LProvider := FWidgets.Find(AItem.Target);
        if Assigned(LProvider) then
        begin
          AInfo.Caption := LProvider.Caption;
          Result := crOk;
        end
        else
          Result := crMissing;
      end;
    dkFile:
      Result := ResolveFile(AItem.Target, AInfo);
    dkPage:
      Result := crOk;
  else
    if FAllowDashboards then
      Result := crOk
    else
      Result := crHidden;
  end;
  if AItem.Caption <> '' then
    AInfo.Caption := AItem.Caption;
  if AInfo.Caption = '' then
    AInfo.Caption := MissingCaption(AItem.Target);
end;

function TRADDesktopView.ResolveFile(const APath: string; var AInfo: TRadDeskCommandInfo): TRadDeskResolve;
var
  LState: TRadDeskFileState;
begin
  if not FAllowFiles then
    Exit(crHidden);
  LState := FFiles.State(APath);
  AInfo.Caption := TRadDeskFiles.CaptionOf(APath, LState = fsFolder);
  if LState = fsMissing then
    Result := crMissing
  else
    Result := crOk;
end;

function TRADDesktopView.WidgetData(AItem: TRadDeskItem): TRadDeskWidgetData;
begin
  if not FData.TryGetValue(AItem.Id, Result) then
  begin
    Result := TRadDeskWidgetData.Create;
    FData.Add(AItem.Id, Result);
  end;
end;

procedure TRADDesktopView.RefreshWidgets(AForce: Boolean);
var
  LGroup: TRadDeskGroup;
  LItem: TRadDeskItem;
  LProvider: IRadDeskWidgetProvider;
  LNow, LDue: UInt64;
  LInterval: Integer;
  LAny: Boolean;
  LBefore: string;
begin
  if not Assigned(FWidgets) then
    Exit;
  // 64-bit ticks: no wrap after 49 days, and no unsigned subtraction that {$Q+} hosts trap.
  LNow := TThread.GetTickCount64;
  LAny := False;
  for LGroup in FLayout.Groups do
    for LItem in LGroup.Items do
    begin
      if LItem.Kind <> dkWidget then
        Continue;
      LProvider := FWidgets.Find(LItem.Target);
      if not Assigned(LProvider) then
        Continue;
      if not AForce and FDue.TryGetValue(LItem.Id, LDue) and (LDue > LNow) then
        Continue;
      LBefore := WidgetData(LItem).Signature;
      TRadDeskWidgets.SafeFetch(LProvider, LItem.Settings, WidgetData(LItem));
      LAny := LAny or (WidgetData(LItem).Signature <> LBefore);
      LInterval := LProvider.Interval;
      if (LInterval > 0) and ReducedEffects then
        LInterval := Max(LInterval, CReducedMinInterval);
      if LInterval <= 0 then
        FDue.AddOrSetValue(LItem.Id, High(UInt64))
      else
        FDue.AddOrSetValue(LItem.Id, LNow + UInt64(LInterval));
    end;
  if LAny then
  begin
    FSceneValid := False;
    Invalidate;
  end;
end;

procedure TRADDesktopView.RefreshAllWidgets;
begin
  RefreshWidgets(True);
end;

procedure TRADDesktopView.SyncTimer;
var
  LGroup: TRadDeskGroup;
  LItem: TRadDeskItem;
  LHas: Boolean;
begin
  LHas := False;
  if Assigned(FWidgets) then
    for LGroup in FLayout.Groups do
      for LItem in LGroup.Items do
        LHas := LHas or (LItem.Kind = dkWidget);
  FTimer.Enabled := LHas and not (csDesigning in ComponentState);
end;

procedure TRADDesktopView.TimerTick(Sender: TObject);
begin
  RefreshWidgets(False);
end;

{ --- arrange --- }

function TRADDesktopView.GroupPixelRect(const ACells: TRect): TRect;
var
  LHalf: Integer;
begin
  LHalf := Px(CGap) div 2;
  Result := Rect(Px(CMargin) + ACells.Left * Cell + LHalf, Px(CMargin) + ACells.Top * Cell + LHalf - FScrollY,
    Px(CMargin) + ACells.Right * Cell - LHalf, Px(CMargin) + ACells.Bottom * Cell - LHalf - FScrollY);
end;

function TRADDesktopView.TileSlot(const AContent: TRect; ATileCols, ATileRows: Integer): TSize;
begin
  Result.cx := Max(1, AContent.Width div Max(1, ATileCols));
  Result.cy := Max(1, Min(AContent.Height div Max(1, ATileRows), Cell * RAD_DESK_TILE_CELLS));
end;

function TRADDesktopView.VisibleTiles(AGroup: TRadDeskGroup; AInPanel: Boolean): TList<TRadDeskTileView>;
var
  LItem: TRadDeskItem;
  LTile: TRadDeskTileView;
  LInfo: TRadDeskCommandInfo;
begin
  Result := TList<TRadDeskTileView>.Create;
  for LItem in AGroup.Items do
  begin
    LTile := Default(TRadDeskTileView);
    LTile.Item := LItem;
    LTile.Group := AGroup;
    LTile.InPanel := AInPanel;
    LTile.State := ResolveItem(LItem, LInfo);
    if LTile.State in [crDenied, crHidden] then
      Continue;
    LTile.Caption := LInfo.Caption;
    LTile.ImageIndex := LInfo.ImageIndex;
    LTile.Enabled := (LTile.State = crOk) and LInfo.Enabled;
    Result.Add(LTile);
  end;
end;

procedure TRADDesktopView.PlaceTiles(ATiles: TList<TRadDeskTileView>; const AContent: TRect; ATileCols: Integer);
var
  LSpans: TRadDeskSpans;
  LPacked: TRadDeskPacked;
  LSlot: TSize;
  LTile: TRadDeskTileView;
  LSpan: TPoint;
  I, LInset: Integer;
begin
  SetLength(LSpans, ATiles.Count);
  for I := 0 to ATiles.Count - 1 do
    LSpans[I] := ATiles[I].Item.TileSpan;
  LPacked := TRadDeskGrid.Pack(LSpans, ATileCols);
  LSlot := TileSlot(AContent, ATileCols, LPacked.Rows);
  LInset := Px(2);
  for I := 0 to ATiles.Count - 1 do
  begin
    LTile := ATiles[I];
    LSpan := Point(Min(LSpans[I].X, ATileCols), LSpans[I].Y);
    LTile.Rect := Rect(AContent.Left + LPacked.Cells[I].X * LSlot.cx, AContent.Top + LPacked.Cells[I].Y * LSlot.cy,
      AContent.Left + (LPacked.Cells[I].X + LSpan.X) * LSlot.cx, AContent.Top + (LPacked.Cells[I].Y + LSpan.Y) * LSlot.cy);
    LTile.Rect.Inflate(-LInset, -LInset);
    FTiles.Add(LTile);
  end;
end;

procedure TRADDesktopView.ArrangeGroup(AGroup: TRadDeskGroup; out AView: TRadDeskGroupView; AIndex: Integer);
var
  LTiles: TList<TRadDeskTileView>;
  LSpans: TRadDeskSpans;
  LTileCols, LRows, I: Integer;
begin
  AView := Default(TRadDeskGroupView);
  AView.Group := AGroup;
  AView.Accent := TRadDeskSkin.ColorOf(AGroup.ColorName, FTheme.Accent(AGroup.Color, AIndex));
  LTiles := VisibleTiles(AGroup, False);
  try
    AView.Count := LTiles.Count;
    LTileCols := TRadDeskGrid.TileColumns(AGroup);
    SetLength(LSpans, LTiles.Count);
    for I := 0 to LTiles.Count - 1 do
      LSpans[I] := LTiles[I].Item.TileSpan;
    LRows := TRadDeskGrid.GroupRows(AGroup, TRadDeskGrid.Pack(LSpans, LTileCols).Rows);
    if AGroup.Style = gsIcon then
      AView.Cells := Rect(AGroup.Col, AGroup.Row, AGroup.Col + TRadDeskGrid.IconCells(AGroup).X, AGroup.Row + LRows)
    else if AGroup.Style = gsFolder then
      AView.Cells := Rect(AGroup.Col, AGroup.Row, AGroup.Col + RAD_DESK_FOLDER_CELLS, AGroup.Row + LRows)
    else
      AView.Cells := Rect(AGroup.Col, AGroup.Row, AGroup.Col + AGroup.Cols, AGroup.Row + LRows);
  finally
    LTiles.Free;
  end;
end;

procedure TRADDesktopView.ArrangePanel;
var
  LView: TRadDeskGroupView;
  LTiles: TList<TRadDeskTileView>;
  LSpans: TRadDeskSpans;
  LTileSize, W, H, I: Integer;
  LContent: TRect;
begin
  FPanelRect := TRect.Empty;
  if not Assigned(FPanelGroup) or not GroupViewOf(FPanelGroup, LView) then
    Exit;
  LTiles := VisibleTiles(FPanelGroup, True);
  try
    SetLength(LSpans, LTiles.Count);
    for I := 0 to LTiles.Count - 1 do
      LSpans[I] := LTiles[I].Item.TileSpan;
    LTileSize := Cell * RAD_DESK_TILE_CELLS;
    W := RAD_DESK_FOLDER_PANEL_TILES * LTileSize + 2 * Px(CPad);
    H := Cell + TRadDeskGrid.Pack(LSpans, RAD_DESK_FOLDER_PANEL_TILES).Rows * LTileSize + Px(CPad);
    FPanelRect := Bounds(LView.Rect.Right + Px(CGap), LView.Rect.Top, W, H);
    if FPanelRect.Right > ClientWidth - Px(CPad) then
      FPanelRect.Offset(LView.Rect.Left - Px(CGap) - W - FPanelRect.Left, 0);
    if FPanelRect.Bottom > ClientHeight - Px(CPad) then
      FPanelRect.Offset(0, Max(Px(CPad) - FPanelRect.Top, ClientHeight - Px(CPad) - FPanelRect.Bottom));
    LContent := Rect(FPanelRect.Left + Px(CPad), FPanelRect.Top + Cell, FPanelRect.Right - Px(CPad),
      FPanelRect.Bottom - Px(CPad));
    PlaceTiles(LTiles, LContent, RAD_DESK_FOLDER_PANEL_TILES);
  finally
    LTiles.Free;
  end;
end;

procedure TRADDesktopView.Arrange;
var
  LCells, LResolved: TArray<TRect>;
  LTiles: TList<TRadDeskTileView>;
  LContent: TRect;
  I: Integer;
begin
  FTiles.Clear;
  SetLength(FGroups, FLayout.Groups.Count);
  SetLength(LCells, FLayout.Groups.Count);
  for I := 0 to FLayout.Groups.Count - 1 do
  begin
    ArrangeGroup(FLayout.Groups[I], FGroups[I], I);
    LCells[I] := TRadDeskGrid.Clamp(FGroups[I].Cells, GridColumns);
  end;
  TRadDeskGrid.Resolve(LCells, -1, LResolved);
  FContentHeight := 0;
  for I := 0 to High(FGroups) do
  begin
    FGroups[I].Cells := LResolved[I];
    FGroups[I].Rect := GroupPixelRect(LResolved[I]);
    FGroups[I].TitleRect := Rect(FGroups[I].Rect.Left, FGroups[I].Rect.Top, FGroups[I].Rect.Right,
      FGroups[I].Rect.Top + Cell - Px(CGap) div 2);
    FGroups[I].GripRect := Rect(FGroups[I].Rect.Right - Px(16), FGroups[I].Rect.Bottom - Px(16),
      FGroups[I].Rect.Right, FGroups[I].Rect.Bottom);
    FContentHeight := Max(FContentHeight, FGroups[I].Rect.Bottom + FScrollY + Px(CMargin));
    if (FGroups[I].Group.Style = gsFolder) or FGroups[I].Group.Collapsed then
      Continue;
    LTiles := VisibleTiles(FGroups[I].Group, False);
    try
      if FGroups[I].Group.Style = gsIcon then
        LContent := FGroups[I].Rect
      else
        LContent := Rect(FGroups[I].Rect.Left + Px(CPad), FGroups[I].TitleRect.Bottom,
          FGroups[I].Rect.Right - Px(CPad), FGroups[I].Rect.Bottom - Px(CPad));
      if FGroups[I].Group.Style = gsIcon then
        PlaceTiles(LTiles, LContent, TRadDeskGrid.IconCells(FGroups[I].Group).X div RAD_DESK_TILE_CELLS)
      else
        PlaceTiles(LTiles, LContent, TRadDeskGrid.TileColumns(FGroups[I].Group));
    finally
      LTiles.Free;
    end;
  end;
  if Assigned(FPanelGroup) and (FLayout.Groups.IndexOf(FPanelGroup) < 0) then
    FPanelGroup := nil;
  ArrangePanel;
  FArranged := True;
end;

function TRADDesktopView.GroupViewOf(AGroup: TRadDeskGroup; out AView: TRadDeskGroupView): Boolean;
var
  I: Integer;
begin
  for I := 0 to High(FGroups) do
    if FGroups[I].Group = AGroup then
    begin
      AView := FGroups[I];
      Exit(True);
    end;
  Result := False;
end;

function TRADDesktopView.TileIndexOf(const AItemId: string): Integer;
var
  I: Integer;
begin
  for I := 0 to FTiles.Count - 1 do
    if FTiles[I].Item.Id = AItemId then
      Exit(I);
  Result := -1;
end;

function TRADDesktopView.AccentOf(AGroup: TRadDeskGroup): Cardinal;
var
  LView: TRadDeskGroupView;
begin
  if GroupViewOf(AGroup, LView) then
    Result := LView.Accent
  else
    Result := TRadDeskSkin.ColorOf(AGroup.ColorName, FTheme.Accent(AGroup.Color, 0));
end;

{ --- painting --- }

function TRADDesktopView.EffectiveThemeKind: TRadDeskThemeKind;
begin
  case FLayout.Settings.Theme of
    0: Result := tkDark;
    1: Result := tkLight;
    RAD_DESK_THEME_SKIN: Result := tkSkin;
    RAD_DESK_THEME_CUSTOM: Result := tkCustom;
  else
    Result := FThemeKind;
  end;
end;

function TRADDesktopView.WallSignature: string;
var
  S: TRadDeskSettings;
begin
  S := FLayout.Settings;
  // The theme's own colors are in it: a skin change alters them without changing any setting.
  Result := Format('%d|%d|%d|%d|%x|%x|%s|%d|%d|%d|%d|%x|%x|%x|%x', [ClientWidth, ClientHeight,
    Ord(EffectiveThemeKind), Ord(S.BackKind), S.BackColor1, S.BackColor2, S.BackPicture, Ord(S.PictureMode),
    S.Dim, Ord(ReducedEffects), CurrentPPI, FTheme.WallTop, FTheme.WallBottom, FTheme.WallGlow1,
    FTheme.WallGlow2]);
end;

function TRADDesktopView.BackPicture: TGraphic;
begin
  if FPicturePath <> FLayout.Settings.BackPicture then
  begin
    FreeAndNil(FPicture);
    FPicturePath := FLayout.Settings.BackPicture;
    FPicture := TRadDeskPicture.Load(FPicturePath);
  end;
  Result := FPicture;
end;

procedure TRADDesktopView.PaintBackground(ABitmap: TBitmap);
var
  S: TRadDeskSettings;
  G: TGPGraphics;
  R: TRect;
  LGraphic: TGraphic;
begin
  S := FLayout.Settings;
  R := Rect(0, 0, ABitmap.Width, ABitmap.Height);
  LGraphic := nil;
  if S.BackKind = bkPicture then
    LGraphic := BackPicture
  else if (S.BackKind = bkTheme) and Assigned(FWallpaper.Graphic) and not FWallpaper.Graphic.Empty then
    LGraphic := FWallpaper.Graphic;
  if S.BackKind = bkThemeFlat then
    ABitmap.Canvas.Brush.Color := TRadDeskDraw.ToColor(FTheme.WallTop)
  else
    ABitmap.Canvas.Brush.Color := TRadDeskDraw.ToColor(S.BackColor1);
  ABitmap.Canvas.FillRect(R);
  if Assigned(LGraphic) then
    TRadDeskPicture.Draw(ABitmap.Canvas, LGraphic, R, S.PictureMode);
  G := TGPGraphics.Create(ABitmap.Canvas.Handle);
  try
    TRadDeskDraw.Prepare(G);
    if Assigned(LGraphic) then
    begin
      if S.Dim > 0 then
        TRadDeskDraw.FillRound(G, TRadDeskDraw.RectF(R), 0, TRadDeskDraw.Argb(Round(S.Dim * 2.55), 0, 0, 0));
    end
    else if S.BackKind = bkGradient then
      TRadDeskDraw.Gradient(G, TRadDeskDraw.RectF(R), S.BackColor1, S.BackColor2)
    else if not (S.BackKind in [bkColor, bkThemeFlat]) then
      TRadDeskDraw.Wallpaper(G, TRadDeskDraw.RectF(R), FTheme);
  finally
    G.Free;
  end;
end;

procedure TRADDesktopView.BuildWall;
var
  LBmp, LBlur: TBitmap;
begin
  FreeAndNil(FWall);
  FreeAndNil(FWallBlur);
  LBmp := TBitmap.Create;
  try
    LBmp.PixelFormat := pf32bit;
    LBmp.SetSize(Max(1, ClientWidth), Max(1, ClientHeight));
    PaintBackground(LBmp);
    // A dark gradient has few levels per pixel step: noise of +-2 hides the bands.
    TRadDeskDraw.Dither(LBmp, 3);
    FWall := TGPBitmap.Create(LBmp.Handle, 0);
    if not ReducedEffects then
    begin
      LBlur := TRadDeskDraw.Frosted(LBmp, CBlurDownscale, Max(1, Px(CBlurRadius)));
      try
        FWallBlur := TGPBitmap.Create(LBlur.Handle, 0);
      finally
        LBlur.Free;
      end;
    end;
  finally
    LBmp.Free;
  end;
  FWallSignature := WallSignature;
  FWallValid := True;
end;

procedure TRADDesktopView.BuildScene;
var
  G: TGPGraphics;
  I: Integer;
begin
  NeedArranged;
  if not FWallValid or (FWallSignature <> WallSignature) then
    BuildWall;
  FScene.SetSize(Max(1, ClientWidth), Max(1, ClientHeight));
  G := TGPGraphics.Create(FScene.Canvas.Handle);
  try
    G.DrawImage(FWall, 0, 0);
    TRadDeskDraw.Prepare(G);
    for I := 0 to High(FGroups) do
      case FGroups[I].Group.Style of
        gsFolder: PaintFolder(G, FGroups[I]);
        gsBox: PaintGroup(G, FGroups[I]);
      end;
    for I := 0 to FTiles.Count - 1 do
      if not FTiles[I].InPanel then
        PaintTile(G, FTiles[I]);
    if Assigned(FPanelGroup) then
      PaintPanel(G);
    if Length(FGroups) = 0 then
      PaintEmptyHint(G);
  finally
    G.Free;
  end;
  PaintIcons;
  FSceneValid := True;
end;

procedure TRADDesktopView.PaintGroup(G: TGPGraphics; const AView: TRadDeskGroupView);
var
  R, LTitle: TGPRectF;
  LText: string;
  LBar: TGPRectF;
  LContent: TRect;
  LPath: TGPGraphicsPath;
  LBand, LTitleColor, LCountColor: Cardinal;
begin
  R := TRadDeskDraw.RectF(AView.Rect);
  if not ReducedEffects then
    TRadDeskDraw.Shadow(G, R, Px(CRadius), Px(CShadow), FTheme.Shadow);
  if ReducedEffects then
    TRadDeskDraw.FillRound(G, R, Px(CRadius), TRadDeskDraw.WithAlpha(FTheme.WallBottom, 235))
  else
    TRadDeskDraw.Glass(G, FWallBlur, R, Px(CRadius), FTheme, FTheme.GlassTint);
  // The group's own colour on the title strip: a white skin otherwise leaves only a 4 px bar of it.
  LPath := TRadDeskDraw.RoundPath(R, Px(CRadius));
  try
    G.SetClip(LPath, CombineModeIntersect);
    if FTheme.TitleBand <> 0 then
      LBand := FTheme.TitleBand
    else
      LBand := TRadDeskDraw.WithAlpha(AView.Accent, CTitleBandAlpha);
    TRadDeskDraw.FillRound(G, MakeRect(R.X, R.Y, R.Width, AView.TitleRect.Height), 0, LBand);
    G.ResetClip;
  finally
    LPath.Free;
  end;
  LBar := MakeRect(R.X + Px(12), R.Y + (AView.TitleRect.Height - Px(14)) / 2, Px(4), Px(14));
  TRadDeskDraw.FillRound(G, LBar, Px(2), AView.Accent);
  LTitle := MakeRect(R.X + Px(24), R.Y, R.Width - Px(64), AView.TitleRect.Height);
  if FTheme.GroupTitle <> 0 then
  begin
    LTitleColor := FTheme.GroupTitle;
    LCountColor := TRadDeskDraw.WithAlpha(FTheme.GroupTitle, CCountAlpha);
  end
  else
  begin
    LTitleColor := FTheme.Title;
    LCountColor := FTheme.SubText;
  end;
  TRadDeskDraw.Text(G, AView.Group.Title, TextFont, FontPx(CTitleFont), FontStyleBold, LTitle, LTitleColor,
    StringAlignmentNear, StringAlignmentCenter, False);
  LText := IntToStr(AView.Count);
  if AView.Group.Collapsed then
    LText := LText + '  ▸'
  else
    LText := LText + '  ▾';
  TRadDeskDraw.Text(G, LText, TextFont, FontPx(CSmallFont), FontStyleRegular,
    MakeRect(R.X + R.Width - Px(60), R.Y, Px(48), AView.TitleRect.Height), LCountColor,
    StringAlignmentFar, StringAlignmentCenter, False);
  if (AView.Count = 0) and not AView.Group.Collapsed then
  begin
    LContent := Rect(AView.Rect.Left + Px(CPad), AView.TitleRect.Bottom, AView.Rect.Right - Px(CPad),
      AView.Rect.Bottom - Px(CPad));
    TRadDeskDraw.Text(G, CHintEmptyGroup, TextFont, FontPx(CSmallFont), FontStyleRegular,
      TRadDeskDraw.RectF(LContent), FTheme.SubText, StringAlignmentCenter, StringAlignmentCenter, True);
  end;
end;

procedure TRADDesktopView.PaintFolder(G: TGPGraphics; const AView: TRadDeskGroupView);
var
  R, LIcon: TGPRectF;
  S: Single;
  LOpen: Boolean;
begin
  R := TRadDeskDraw.RectF(AView.Rect);
  LOpen := AView.Group = FPanelGroup;
  if not ReducedEffects then
    TRadDeskDraw.Shadow(G, R, Px(CRadius), Px(CShadow) / 2, FTheme.Shadow);
  if ReducedEffects then
    TRadDeskDraw.FillRound(G, R, Px(CRadius), TRadDeskDraw.WithAlpha(FTheme.WallBottom, 235))
  else if LOpen then
    TRadDeskDraw.Glass(G, FWallBlur, R, Px(CRadius), FTheme, TRadDeskDraw.WithAlpha(AView.Accent, 90))
  else
    TRadDeskDraw.Glass(G, FWallBlur, R, Px(CRadius), FTheme, FTheme.GlassTint);
  if ReducedEffects and LOpen then
    TRadDeskDraw.StrokeRound(G, R, Px(CRadius), Px(2), AView.Accent);
  S := Min(R.Width, R.Height) * 0.46;
  LIcon := MakeRect(R.X + (R.Width - S) / 2, R.Y + R.Height * 0.14, S, S * 0.86);
  TRadDeskDraw.Folder(G, LIcon, AView.Accent);
  TRadDeskDraw.Text(G, AView.Group.Title, TextFont, FontPx(CCaptionFont), FontStyleRegular,
    MakeRect(R.X + Px(4), R.Y + R.Height * 0.62, R.Width - Px(8), R.Height * 0.36), FTheme.Text,
    StringAlignmentCenter, StringAlignmentNear, True);
end;

procedure TRADDesktopView.PaintPanel(G: TGPGraphics);
var
  R: TGPRectF;
  LAccent: Cardinal;
  I: Integer;
begin
  R := TRadDeskDraw.RectF(FPanelRect);
  LAccent := AccentOf(FPanelGroup);
  TRadDeskDraw.Shadow(G, R, Px(CRadius), Px(CShadow) * 1.5, FTheme.Shadow);
  if ReducedEffects then
    TRadDeskDraw.FillRound(G, R, Px(CRadius), TRadDeskDraw.WithAlpha(FTheme.WallBottom, 245))
  else
    TRadDeskDraw.Glass(G, FWallBlur, R, Px(CRadius), FTheme, TRadDeskDraw.WithAlpha(FTheme.GlassTint,
      Min(255, (FTheme.GlassTint shr 24) * 2)));
  TRadDeskDraw.FillRound(G, MakeRect(R.X + Px(12), R.Y + (Cell - Px(14)) / 2, Px(4), Px(14)), Px(2), LAccent);
  TRadDeskDraw.Text(G, FPanelGroup.Title, TextFont, FontPx(CTitleFont), FontStyleBold,
    MakeRect(R.X + Px(24), R.Y, R.Width - Px(36), Cell), FTheme.Title, StringAlignmentNear,
    StringAlignmentCenter, False);
  if FPanelGroup.Items.Count = 0 then
    TRadDeskDraw.Text(G, CHintEmptyGroup, TextFont, FontPx(CSmallFont), FontStyleRegular,
      MakeRect(R.X + Px(CPad), R.Y + Cell, R.Width - 2 * Px(CPad), R.Height - Cell - Px(CPad)), FTheme.SubText,
      StringAlignmentCenter, StringAlignmentCenter, True);
  for I := 0 to FTiles.Count - 1 do
    if FTiles[I].InPanel then
      PaintTile(G, FTiles[I]);
end;

procedure TRADDesktopView.PaintTile(G: TGPGraphics; const ATile: TRadDeskTileView);
var
  LAccent: Cardinal;
begin
  LAccent := AccentOf(ATile.Group);
  case ATile.Item.Kind of
    dkWidget: PaintWidget(G, ATile, LAccent);
    dkDashboard: PaintDashboard(G, ATile, LAccent);
  else
    PaintShortcut(G, ATile, LAccent);
  end;
end;

function TRADDesktopView.TileIconRect(const ATile: TRadDeskTileView): TRect;
var
  S: Integer;
begin
  S := IconPx;
  if ATile.Item.Size = dsLarge then
    S := S * 2;
  // The caption keeps at least one line; only a tile too small for that shrinks the icon.
  S := Max(Px(8), Min(S, Min(ATile.Rect.Width - Px(16), ATile.Rect.Height - FontPx(CCaptionRoom) - Px(10))));
  // A bitmap stays at its own size: stretched it would blur.
  if HasListImage(ATile) and not IsVectorImage(ATile.ImageIndex) then
    S := FImages.Width;
  Result := Bounds(ATile.Rect.Left + (ATile.Rect.Width - S) div 2, ATile.Rect.Top + Px(6), S, S);
end;

procedure TRADDesktopView.PaintCaption(G: TGPGraphics; const AText: string; const ARect: TGPRectF;
  AColor: Cardinal; AOnWallpaper: Boolean);
var
  LSize: Single;
  LShadow: TGPRectF;
  LLight: Boolean;
begin
  // A long caption first shrinks (down to 10 px) to fit its lines; only then is it cut, and the tooltip
  // still shows it whole.
  LSize := TRadDeskDraw.FitWrapped(G, AText, TextFont, FontPx(CCaptionFont), FontPx(10), CaptionStyle,
    ARect.Width, ARect.Height);
  if AOnWallpaper and (FTheme.WallText <> 0) then
    AColor := FTheme.WallText;
  if AOnWallpaper then
  begin
    LLight := TRadDeskDraw.Luma(AColor) >= CLightText;
    if FLayout.Settings.CaptionPlate then
      PaintCaptionPlate(G, AText, LSize, ARect, LLight)
    else
    begin
      // The shadow is the opposite of the text: a black copy under dark text on a light wallpaper doubled
      // every letter and made it hard to read (ERPPlus, TheBezier, 2026-11-15).
      LShadow := ARect;
      LShadow.X := LShadow.X + 1;
      LShadow.Y := LShadow.Y + 1;
      TRadDeskDraw.Text(G, AText, TextFont, LSize, CaptionStyle, LShadow, ShadowFor(LLight), StringAlignmentCenter,
        StringAlignmentNear, True);
    end;
  end;
  TRadDeskDraw.Text(G, AText, TextFont, LSize, CaptionStyle, ARect, AColor, StringAlignmentCenter,
    StringAlignmentNear, True);
end;

function TRADDesktopView.ShadowFor(ALightText: Boolean): Cardinal;
begin
  if ALightText then
    Result := CDarkShadow
  else
    Result := CLightShadow;
end;

// A rounded plate as big as the text: light under dark text, dark under light text.
procedure TRADDesktopView.PaintCaptionPlate(G: TGPGraphics; const AText: string; ASize: Single;
  const ARect: TGPRectF; ALightText: Boolean);
var
  LBox: TGPRectF;
  LColor: Cardinal;
begin
  LBox := TRadDeskDraw.TextBounds(G, AText, TextFont, ASize, CaptionStyle, ARect);
  LBox := MakeRect(LBox.X - Px(4), LBox.Y - Px(1), LBox.Width + Px(8), LBox.Height + Px(2));
  if ALightText then
    LColor := CDarkPlate
  else
    LColor := CLightPlate;
  TRadDeskDraw.FillRound(G, LBox, Px(4), LColor);
end;

procedure TRADDesktopView.PaintShortcut(G: TGPGraphics; const ATile: TRadDeskTileView; AAccent: Cardinal);
var
  LIcon: TRect;
  LColor, LText: Cardinal;
  LBadge: TGPRectF;
  LSize: Integer;
begin
  LIcon := TileIconRect(ATile);
  LText := FTheme.Text;
  if not ATile.Enabled then
    LText := FTheme.SubText;
  if not HasListImage(ATile) and (FileIcon(ATile, LSize) = 0) then
  begin
    LColor := AAccent;
    if ATile.State <> crOk then
      LColor := $FF6B7280;
    if ATile.Item.Kind = dkPage then
      TRadDeskDraw.Folder(G, TRadDeskDraw.RectF(LIcon), LColor)
    else
      TRadDeskDraw.Monogram(G, TRadDeskDraw.RectF(LIcon), ATile.Caption, LColor, TextFont);
  end;
  if ATile.State = crMissing then
  begin
    LBadge := MakeRect(Single(LIcon.Right - Px(8)), LIcon.Top - Px(6), Px(16), Px(16));
    TRadDeskDraw.FillRound(G, LBadge, Px(8), FTheme.Broken);
    TRadDeskDraw.Text(G, '!', TextFont, FontPx(11), FontStyleBold, LBadge, $FF1F2937, StringAlignmentCenter,
      StringAlignmentCenter, False);
  end;
  PaintCaption(G, ATile.Caption, MakeRect(Single(ATile.Rect.Left + Px(2)), LIcon.Bottom + Px(4),
    ATile.Rect.Width - Px(4), ATile.Rect.Bottom - LIcon.Bottom - Px(4)), LText, ATile.Group.Style = gsIcon);
end;

procedure TRADDesktopView.PaintWidget(G: TGPGraphics; const ATile: TRadDeskTileView; AAccent: Cardinal);
var
  R, LText, LChart: TGPRectF;
  LData: TRadDeskWidgetData;
  LTitle: string;
begin
  R := TRadDeskDraw.RectF(ATile.Rect);
  LData := WidgetData(ATile.Item);
  // The widget's own color ('@Danger' for a bad KPI) wins over the group's.
  if LData.Color <> 0 then
    AAccent := LData.Color;
  AAccent := TRadDeskSkin.ColorOf(LData.ColorName, AAccent);
  TRadDeskDraw.FillRound(G, R, Px(CTileRadius), TRadDeskDraw.WithAlpha(AAccent, 52));
  TRadDeskDraw.StrokeRound(G, R, Px(CTileRadius), 1, TRadDeskDraw.WithAlpha(AAccent, 110));
  LTitle := ATile.Item.Caption;
  if LTitle = '' then
    LTitle := IfThen(LData.Title <> '', LData.Title, ATile.Caption);
  TRadDeskDraw.Text(G, LTitle, TextFont, FontPx(CSmallFont), FontStyleBold,
    MakeRect(R.X + Px(12), R.Y + Px(8), R.Width - Px(24), Px(18)), FTheme.SubText, StringAlignmentNear,
    StringAlignmentNear, False);
  if ATile.State <> crOk then
    LData.Error := 'Widget bulunamadı: ' + ATile.Item.Target;
  if LData.Error <> '' then
  begin
    TRadDeskDraw.Text(G, '⚠ ' + LData.Error, TextFont, FontPx(CSmallFont), FontStyleRegular,
      MakeRect(R.X + Px(12), R.Y + Px(30), R.Width - Px(24), R.Height - Px(38)), FTheme.Broken,
      StringAlignmentNear, StringAlignmentNear, True);
    Exit;
  end;
  // A short tile puts the chart beside the value, a tall one below the text.
  LText := MakeRect(R.X + Px(12), R.Y + Px(26), R.Width - Px(24), R.Height - Px(32));
  LChart := MakeRect(0.0, 0, 0, 0);
  if LData.PointCount >= 2 then
    if R.Height < Px(150) then
    begin
      LText.Width := R.Width * 0.56 - Px(12);
      LChart := MakeRect(R.X + R.Width * 0.58, R.Y + Px(30), R.Width * 0.42 - Px(12), R.Height - Px(44));
    end
    else
      LChart := MakeRect(R.X + Px(10), R.Y + R.Height * 0.62, R.Width - Px(20), R.Height * 0.32);
  PaintWidgetText(G, LData, LText);
  if LChart.Width > 0 then
    PaintWidgetChart(G, LData, LChart, AAccent);
end;

procedure TRADDesktopView.PaintWidgetText(G: TGPGraphics; LData: TRadDeskWidgetData; const ARect: TGPRectF);
var
  LSize, Y, LTrend: Single;
  I: Integer;
begin
  LTrend := 0;
  LSize := TRadDeskDraw.FitSize(G, LData.Value, TextFont, FontPx(CValueFont), FontPx(13), FontStyleBold,
    ARect.Width - LTrend);
  TRadDeskDraw.Text(G, LData.Value, TextFont, LSize, FontStyleBold,
    MakeRect(ARect.X, ARect.Y, ARect.Width - LTrend, LSize * 1.4), FTheme.Title, StringAlignmentNear,
    StringAlignmentNear, False);
  // The trend sits beside the title (top right), so the value keeps the whole width of a small tile.
  if LData.Trend <> dtNone then
    TRadDeskDraw.Triangle(G, MakeRect(ARect.X + ARect.Width - Px(10), ARect.Y - Px(15), Px(10), Px(8)),
      LData.Trend = dtUp, IfThen(LData.Trend = dtUp, FTheme.Up, FTheme.Down));
  Y := ARect.Y + LSize * 1.35;
  TRadDeskDraw.Text(G, LData.SubText, TextFont, FontPx(CSmallFont), FontStyleRegular,
    MakeRect(ARect.X, Y, ARect.Width, Px(16)), FTheme.SubText, StringAlignmentNear, StringAlignmentNear, False);
  Y := Y + Px(22);
  for I := 0 to LData.Lines.Count - 1 do
  begin
    if Y + Px(16) > ARect.Y + ARect.Height then
      Break;
    PaintWidgetLine(G, LData.Lines[I], MakeRect(ARect.X, Y, ARect.Width, Px(17)));
    Y := Y + Px(19);
  end;
end;

procedure TRADDesktopView.PaintWidgetLine(G: TGPGraphics; const ALine: string; const ARect: TGPRectF);
var
  LTab: Integer;
  LRight: Single;
begin
  // 'left<TAB>right': the right part (an amount) is right-aligned, the left part gives way.
  LTab := ALine.IndexOf(#9);
  if LTab < 0 then
  begin
    TRadDeskDraw.Text(G, ALine, TextFont, FontPx(CSmallFont + 1), FontStyleRegular, ARect, FTheme.Text,
      StringAlignmentNear, StringAlignmentNear, False);
    Exit;
  end;
  TRadDeskDraw.Text(G, ALine.Substring(LTab + 1), TextFont, FontPx(CSmallFont + 1), FontStyleBold, ARect, FTheme.Title,
    StringAlignmentFar, StringAlignmentNear, False);
  LRight := TRadDeskDraw.TextWidth(G, ALine.Substring(LTab + 1), TextFont, FontPx(CSmallFont + 1), FontStyleBold);
  TRadDeskDraw.Text(G, ALine.Substring(0, LTab), TextFont, FontPx(CSmallFont + 1), FontStyleRegular,
    MakeRect(ARect.X, ARect.Y, Max(0, ARect.Width - LRight - Px(8)), ARect.Height), FTheme.Text,
    StringAlignmentNear, StringAlignmentNear, False);
end;

procedure TRADDesktopView.PaintWidgetChart(G: TGPGraphics; LData: TRadDeskWidgetData; const ARect: TGPRectF;
  AAccent: Cardinal);
var
  LPoints: TArray<Double>;
  LColor: Cardinal;
  I: Integer;
begin
  LColor := TRadDeskDraw.Shade(AAccent, 0.35);
  SetLength(LPoints, LData.PointCount);
  for I := 0 to LData.PointCount - 1 do
    LPoints[I] := LData.Points[I];
  TRadDeskDraw.Sparkline(G, ARect, LPoints, LColor);
end;

procedure TRADDesktopView.PaintDashboard(G: TGPGraphics; const ATile: TRadDeskTileView; AAccent: Cardinal);
var
  R, LIcon: TGPRectF;
  LBrush: TGPLinearGradientBrush;
  LPath: TGPGraphicsPath;
  S: Single;
begin
  R := TRadDeskDraw.RectF(ATile.Rect);
  LPath := TRadDeskDraw.RoundPath(R, Px(CTileRadius));
  try
    LBrush := TGPLinearGradientBrush.Create(R, TRadDeskDraw.WithAlpha(AAccent, 200),
      TRadDeskDraw.WithAlpha(TRadDeskDraw.Shade(AAccent, -0.35), 200), LinearGradientModeForwardDiagonal);
    try
      G.FillPath(LBrush, LPath);
    finally
      LBrush.Free;
    end;
  finally
    LPath.Free;
  end;
  S := Min(R.Width, R.Height) * 0.34;
  LIcon := MakeRect(R.X + Px(12), R.Y + Px(12), S, S);
  TRadDeskDraw.Bars(G, LIcon, $F0FFFFFF);
  TRadDeskDraw.Text(G, ATile.Caption, TextFont, FontPx(CCaptionFont + 1), FontStyleBold,
    MakeRect(R.X + Px(12), R.Y + R.Height - Px(44), R.Width - Px(24), Px(40)), $FFFFFFFF,
    StringAlignmentNear, StringAlignmentFar, True);
end;

procedure TRADDesktopView.PaintIcons;
const
  DrawModes: array[Boolean] of TcxImageDrawMode = (idmDisabled, idmNormal);
var
  LTile: TRadDeskTileView;
  LIcon: TRect;
  LHandle: HICON;
  LSize: Integer;
begin
  for LTile in FTiles do
  begin
    LIcon := TileIconRect(LTile);
    LHandle := FileIcon(LTile, LSize);
    // Drawn at its own size, centred: a system icon stretched by DrawIconEx looks blurred.
    if LHandle <> 0 then
      DrawIconEx(FScene.Canvas.Handle, LIcon.Left + (LIcon.Width - LSize) div 2,
        LIcon.Top + (LIcon.Height - LSize) div 2, LHandle, LSize, LSize, 0, 0, DI_NORMAL)
    else if HasListImage(LTile) and IsVectorImage(LTile.ImageIndex) then
      // An SVG is rendered at the target size, so it stays sharp at any IconSize (as TcxButton's SVGOptions).
      TdxImageDrawer.DrawImage(FScene.Canvas, LIcon, nil, FImages, LTile.ImageIndex, ifmProportionalStretch,
        DrawModes[LTile.Enabled])
    else if HasListImage(LTile) then
      FImages.Draw(FScene.Canvas, LIcon.Left, LIcon.Top, LTile.ImageIndex, LTile.Enabled);
  end;
end;

function TRADDesktopView.FileIcon(const ATile: TRadDeskTileView; out ASize: Integer): HICON;
begin
  ASize := 0;
  if ATile.Item.Kind <> dkFile then
    Exit(0);
  Result := FFiles.Icon(ATile.Item.Target, TileIconRect(ATile).Width, ASize);
end;

procedure TRADDesktopView.PaintEmptyHint(G: TGPGraphics);
var
  LColor: Cardinal;
begin
  LColor := FTheme.SubText;
  if FTheme.WallText <> 0 then
    LColor := TRadDeskDraw.WithAlpha(FTheme.WallText, CCountAlpha);
  TRadDeskDraw.Text(G, CHintEmptyDesktop, TextFont, FontPx(CTitleFont + 2), FontStyleRegular,
    MakeRect(0.0, 0, ClientWidth, ClientHeight), LColor, StringAlignmentCenter,
    StringAlignmentCenter, True);
end;

procedure TRADDesktopView.PaintOverlay(G: TGPGraphics);
var
  I: Integer;
  LView: TRadDeskGroupView;
  R: TGPRectF;
begin
  for I := 0 to FTiles.Count - 1 do
    if IsSelected(FTiles[I].Item.Id) then
      TRadDeskDraw.FillRound(G, TRadDeskDraw.RectF(FTiles[I].Rect), Px(CTileRadius),
        TRadDeskDraw.WithAlpha(FTheme.Focus, CSelectAlpha));
  if not FLasso.IsEmpty then
  begin
    TRadDeskDraw.FillRound(G, TRadDeskDraw.RectF(FLasso), Px(2), TRadDeskDraw.WithAlpha(FTheme.Focus, CLassoAlpha));
    TRadDeskDraw.StrokeRound(G, TRadDeskDraw.RectF(FLasso), Px(2), Px(1), FTheme.Focus);
  end;
  if FHot.Kind = hkItem then
  begin
    I := TileIndexOf(FHot.Item.Id);
    if I >= 0 then
      TRadDeskDraw.FillRound(G, TRadDeskDraw.RectF(FTiles[I].Rect), Px(CTileRadius),
        IfThen(FPressed and (FDragMode = dmNone), FTheme.Pressed, FTheme.Hover));
  end;
  if (FHot.Kind in [hkFolder, hkGroupTitle, hkGroupGrip]) and GroupViewOf(FHot.Group, LView) then
  begin
    if FHot.Kind = hkFolder then
      R := TRadDeskDraw.RectF(LView.Rect)
    else
      R := TRadDeskDraw.RectF(LView.TitleRect);
    TRadDeskDraw.FillRound(G, R, Px(CRadius), FTheme.Hover);
    if (FHot.Group.Style = gsBox) and not FLocked then
      TRadDeskDraw.Text(G, '◢', TextFont, FontPx(12), FontStyleRegular, TRadDeskDraw.RectF(LView.GripRect),
        FTheme.SubText, StringAlignmentCenter, StringAlignmentCenter, False);
  end;
  I := TileIndexOf(FFocusId);
  if Focused and (I >= 0) then
    TRadDeskDraw.StrokeRound(G, TRadDeskDraw.RectF(FTiles[I].Rect), Px(CTileRadius), Px(2), FTheme.Focus);
  if FDragMode <> dmNone then
    PaintDragGhost(G);
  PaintScrollHint(G);
end;

function TRADDesktopView.DragTargetCells: TRect;
var
  LView: TRadDeskGroupView;
  LCell: TPoint;
begin
  Result := TRect.Empty;
  if not GroupViewOf(FPress.Group, LView) then
    Exit;
  LCell := CellAt(Point(FDragPoint.X - FDragOffset.X + Cell div 2, FDragPoint.Y - FDragOffset.Y + Cell div 2));
  if FDragMode = dmGroup then
    Result := Rect(LCell.X, LCell.Y, LCell.X + LView.Cells.Width, LCell.Y + LView.Cells.Height)
  else
    Result := Rect(LView.Cells.Left, LView.Cells.Top, Max(LView.Cells.Left + RAD_DESK_MIN_GROUP_COLS,
      CellAt(FDragPoint).X + 1), LView.Cells.Bottom);
  Result := TRadDeskGrid.Clamp(Result, GridColumns);
end;

function TRADDesktopView.DragTargetRect: TRect;
var
  LHit: TRadDeskHit;
  LView: TRadDeskGroupView;
  LCell: TPoint;
begin
  Result := TRect.Empty;
  case FDragMode of
    dmGroup, dmResize:
      Result := GroupPixelRect(DragTargetCells);
    dmItem:
      begin
        LHit := HitTest(FDragPoint);
        if LHit.Kind = hkPanel then
          Result := FPanelRect
        else if (LHit.Kind in [hkItem, hkFolder, hkGroupTitle, hkGroupBody, hkGroupGrip]) and Assigned(LHit.Group)
          and GroupViewOf(LHit.Group, LView) then
          Result := LView.Rect
        else if LHit.Kind = hkDesktop then
        begin
          LCell := CellAt(Point(FDragPoint.X - FDragOffset.X + Cell div 2, FDragPoint.Y - FDragOffset.Y + Cell div 2));
          Result := GroupPixelRect(Rect(LCell.X, LCell.Y, LCell.X + RAD_DESK_TILE_CELLS, LCell.Y + RAD_DESK_TILE_CELLS));
        end;
      end;
  end;
end;

procedure TRADDesktopView.PaintDragGhost(G: TGPGraphics);
var
  LTarget: TRect;
  LRadius: Single;
begin
  if FDragMode = dmItem then
    LRadius := Px(CTileRadius)
  else
    LRadius := Px(CRadius);
  // Where it was: dimmed, so the dragged thing reads as lifted off its place.
  if not FGhostRect.IsEmpty then
    TRadDeskDraw.FillRound(G, TRadDeskDraw.RectF(FGhostRect), LRadius, TRadDeskDraw.WithAlpha(FTheme.WallTop, 150));
  // Where it lands: a faint neutral slot in the wallpaper. A colored box here read as a second,
  // lagging shadow of the ghost (user feedback 2026-11-05).
  LTarget := DragTargetRect;
  if not LTarget.IsEmpty then
  begin
    TRadDeskDraw.FillRound(G, TRadDeskDraw.RectF(LTarget), LRadius, TRadDeskDraw.WithAlpha(FTheme.Text, CSlotFill));
    TRadDeskDraw.StrokeRound(G, TRadDeskDraw.RectF(LTarget), LRadius, Px(1),
      TRadDeskDraw.WithAlpha(FTheme.Text, CSlotLine));
  end;
  if not Assigned(FGhost) then
    Exit;
  PaintGhostImage(G, LRadius);
end;

procedure TRADDesktopView.PaintGhostImage(G: TGPGraphics; ARadius: Single);
var
  R, LBadge: TGPRectF;
  LPath: TGPGraphicsPath;
  LAttr: TGPImageAttributes;
  LMatrix: TColorMatrix;
  LRadius: Single;
begin
  LRadius := ARadius;
  // The ghost follows the cursor pixel by pixel; only the target snaps.
  R := MakeRect(Single(FDragPoint.X - FDragOffset.X), FDragPoint.Y - FDragOffset.Y, FGhostRect.Width,
    FGhostRect.Height);
  TRadDeskDraw.Shadow(G, R, LRadius, Px(CShadow) * 1.4, FTheme.Shadow);
  FillChar(LMatrix, SizeOf(LMatrix), 0);
  LMatrix[0, 0] := 1;
  LMatrix[1, 1] := 1;
  LMatrix[2, 2] := 1;
  LMatrix[3, 3] := 0.78;
  LMatrix[4, 4] := 1;
  LAttr := TGPImageAttributes.Create;
  LPath := TRadDeskDraw.RoundPath(R, LRadius);
  try
    LAttr.SetColorMatrix(LMatrix, ColorMatrixFlagsDefault, ColorAdjustTypeBitmap);
    G.SetClip(LPath, CombineModeIntersect);
    G.DrawImage(FGhost, R, 0, 0, FGhostRect.Width, FGhostRect.Height, UnitPixel, LAttr);
    G.ResetClip;
  finally
    LPath.Free;
    LAttr.Free;
  end;
  // Several tiles travel together: the count on the ghost, as Explorer shows it.
  if (FDragMode = dmItem) and (FSelection.Count > 1) then
  begin
    LBadge := MakeRect(R.X + R.Width - Px(14), R.Y - Px(6), Px(22), Px(22));
    TRadDeskDraw.FillRound(G, LBadge, Px(11), FTheme.Focus);
    TRadDeskDraw.Text(G, IntToStr(FSelection.Count), TextFont, FontPx(11), FontStyleBold, LBadge, $FFFFFFFF,
      StringAlignmentCenter, StringAlignmentCenter, False);
  end;
end;

procedure TRADDesktopView.PaintScrollHint(G: TGPGraphics);
var
  LTrack, LThumb: Single;
begin
  if FContentHeight <= ClientHeight then
    Exit;
  LTrack := ClientHeight - Px(16);
  LThumb := Max(Px(24), LTrack * ClientHeight / FContentHeight);
  TRadDeskDraw.FillRound(G, MakeRect(ClientWidth - Px(7), Px(8) + (LTrack - LThumb) * FScrollY /
    Max(1, FContentHeight - ClientHeight), Px(4), LThumb), Px(2), TRadDeskDraw.WithAlpha(FTheme.Text, 90));
end;

// Scene plus overlays into FBuffer, within ARect (client pixels); the part left is the result.
function TRADDesktopView.RenderBuffer(const ARect: TRect): TRect;
var
  G: TGPGraphics;
begin
  if not FSceneValid then
    BuildScene;
  if (FBuffer.Width <> FScene.Width) or (FBuffer.Height <> FScene.Height) then
    FBuffer.SetSize(FScene.Width, FScene.Height);
  IntersectRect(Result, ARect, Rect(0, 0, FScene.Width, FScene.Height));
  if Result.IsEmpty then
    Exit;
  BitBlt(FBuffer.Canvas.Handle, Result.Left, Result.Top, Result.Width, Result.Height, FScene.Canvas.Handle,
    Result.Left, Result.Top, SRCCOPY);
  G := TGPGraphics.Create(FBuffer.Canvas.Handle);
  try
    G.SetClip(MakeRect(Result.Left, Result.Top, Result.Width, Result.Height));
    TRadDeskDraw.Prepare(G);
    PaintOverlay(G);
  finally
    G.Free;
  end;
end;

procedure TRADDesktopView.Paint;
var
  R: TRect;
begin
  // Only the invalidated part is copied and repainted: a hover or a drag step touches a few tiles.
  R := RenderBuffer(Canvas.ClipRect);
  if not R.IsEmpty then
    BitBlt(Canvas.Handle, R.Left, R.Top, R.Width, R.Height, FBuffer.Canvas.Handle, R.Left, R.Top, SRCCOPY);
end;

procedure TRADDesktopView.WMEraseBkgnd(var Message: TWMEraseBkgnd);
begin
  Message.Result := 1;
end;

procedure TRADDesktopView.SaveSnapshot(const AFileName: string);
var
  LPng: TPngImage;
begin
  HandleNeeded;
  // The whole view, not the window's clip: hidden or covered (a locked screen) the clip is empty and an
  // older picture was saved (measured: nine demo shots came out identical).
  RenderBuffer(Rect(0, 0, ClientWidth, ClientHeight));
  LPng := TPngImage.Create;
  try
    LPng.Assign(FBuffer);
    LPng.SaveToFile(AFileName);
  finally
    LPng.Free;
  end;
end;

{ --- hit testing --- }

function TRADDesktopView.HitTest(const APoint: TPoint): TRadDeskHit;
var
  I: Integer;
begin
  NeedArranged;
  Result := TRadDeskHit.None;
  if not ClientRect.Contains(APoint) then
    Exit;
  Result.Kind := hkDesktop;
  if Assigned(FPanelGroup) and FPanelRect.Contains(APoint) then
  begin
    Result.Kind := hkPanel;
    Result.Group := FPanelGroup;
    for I := 0 to FTiles.Count - 1 do
      if FTiles[I].InPanel and FTiles[I].Rect.Contains(APoint) then
      begin
        Result.Kind := hkItem;
        Result.Item := FTiles[I].Item;
        Exit;
      end;
    Exit;
  end;
  for I := 0 to FTiles.Count - 1 do
    if not FTiles[I].InPanel and FTiles[I].Rect.Contains(APoint) then
    begin
      Result.Kind := hkItem;
      Result.Item := FTiles[I].Item;
      Result.Group := FTiles[I].Group;
      Exit;
    end;
  for I := High(FGroups) downto 0 do
    if (FGroups[I].Group.Style <> gsIcon) and FGroups[I].Rect.Contains(APoint) then
    begin
      Result.Group := FGroups[I].Group;
      if FGroups[I].Group.Style = gsFolder then
        Result.Kind := hkFolder
      else if FGroups[I].GripRect.Contains(APoint) and not FGroups[I].Group.Collapsed then
        Result.Kind := hkGroupGrip
      else if FGroups[I].TitleRect.Contains(APoint) then
        Result.Kind := hkGroupTitle
      else
        Result.Kind := hkGroupBody;
      Exit;
    end;
end;

function TRADDesktopView.DroppedCommand(Source: TObject): string;
begin
  Result := '';
  // A tile dragged out and back in is not a new shortcut.
  if FLocked or not Assigned(FCommands) or not (Source is TRADCommandDragObject) or
    (TRADCommandDragObject(Source).Control = Self) then
    Exit;
  Result := TRADCommandDragObject(Source).IdIn(FCommands);
end;

procedure TRADDesktopView.DragOver(Source: TObject; X, Y: Integer; State: TDragState; var Accept: Boolean);
begin
  inherited DragOver(Source, X, Y, State, Accept);
  if not Accept then
    Accept := DroppedCommand(Source) <> '';
end;

procedure TRADDesktopView.DragDrop(Source: TObject; X, Y: Integer);
begin
  inherited DragDrop(Source, X, Y);
  if DroppedCommand(Source) <> '' then
    DropTargets(dkShortcut, TRADCommandDragObject(Source).IdsIn(FCommands), Point(X, Y));
end;

procedure TRADDesktopView.DropFiles(const APaths: TArray<string>; const APoint: TPoint);
begin
  if FLocked or not FAllowFiles then
    Exit;
  DropTargets(dkFile, APaths, APoint);
end;

procedure TRADDesktopView.DropTargets(AKind: TRadDeskItemKind; const ATargets: TArray<string>;
  const APoint: TPoint);
var
  LHit: TRadDeskHit;
begin
  if Length(ATargets) = 0 then
    Exit;
  LHit := HitTest(APoint);
  if Assigned(LHit.Group) and (LHit.Group.Style <> gsIcon) then
    AddItems(LHit.Group, AKind, ATargets)
  else
    AddLooseItems(AKind, ATargets, CellAt(APoint));
end;

function TRADDesktopView.CellAt(const APoint: TPoint): TPoint;
begin
  Result.X := Max(0, Floor((APoint.X - Px(CMargin)) / Cell));
  Result.Y := Max(0, Floor((APoint.Y + FScrollY - Px(CMargin)) / Cell));
end;

{ --- mouse --- }

procedure TRADDesktopView.SetHot(const AHit: TRadDeskHit);
begin
  if SameHit(AHit, FHot) then
    Exit;
  InvalidateRect(HitRect(FHot));
  FHot := AHit;
  InvalidateRect(HitRect(FHot));
  UpdateHint;
end;

procedure TRADDesktopView.UpdateHint;
var
  LHint: string;
  I: Integer;
begin
  // The full caption: a long one may be shrunk or cut on its tile.
  LHint := '';
  if (FHot.Kind = hkItem) and Assigned(FHot.Item) then
  begin
    I := TileIndexOf(FHot.Item.Id);
    if I >= 0 then
      LHint := FTiles[I].Caption;
    if FHot.Item.Kind = dkFile then
      LHint := LHint + sLineBreak + TRadDeskFiles.Expand(FHot.Item.Target);
  end
  else if (FHot.Kind in [hkFolder, hkGroupTitle]) and Assigned(FHot.Group) then
    LHint := FHot.Group.Title;
  if Hint = LHint then
    Exit;
  Hint := LHint;
  Application.CancelHint;
end;

function TRADDesktopView.HitRect(const AHit: TRadDeskHit): TRect;
var
  I: Integer;
  LView: TRadDeskGroupView;
begin
  Result := TRect.Empty;
  if (AHit.Kind = hkItem) and Assigned(AHit.Item) then
  begin
    I := TileIndexOf(AHit.Item.Id);
    if I >= 0 then
      Result := FTiles[I].Rect;
  end
  else if (AHit.Kind in [hkFolder, hkGroupTitle, hkGroupGrip, hkGroupBody]) and GroupViewOf(AHit.Group, LView) then
    Result := LView.Rect;
  if not Result.IsEmpty then
    Result.Inflate(Px(4), Px(4));
end;

procedure TRADDesktopView.InvalidateRect(const ARect: TRect);
var
  R: TRect;
begin
  if not HandleAllocated or ARect.IsEmpty then
    Exit;
  R := ARect;
  Winapi.Windows.InvalidateRect(Handle, @R, False);
end;

procedure TRADDesktopView.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
  if CanFocus and not Focused then
    SetFocus;
  if Button <> mbLeft then
    Exit;
  FPress := HitTest(Point(X, Y));
  FPressPoint := Point(X, Y);
  FPressed := True;
  FPressDouble := ssDouble in Shift;
  FPressCtrl := ssCtrl in Shift;
  if FPress.Kind = hkItem then
  begin
    FFocusId := FPress.Item.Id;
    // Ctrl+click adds or takes out; a plain press on a selected tile keeps the selection for a drag.
    if FPressCtrl then
      ToggleSelected(FPress.Item.Id)
    else if not IsSelected(FPress.Item.Id) then
      SetSelection([FPress.Item.Id]);
  end
  else if (FPress.Kind = hkDesktop) and not FPressCtrl then
    SetSelection([]);
  Invalidate;
end;

procedure TRADDesktopView.CaptureGhost(const ARect: TRect);
var
  LBmp: TBitmap;
begin
  FreeAndNil(FGhost);
  FGhostRect := ARect;
  if ARect.IsEmpty then
    Exit;
  // The ghost is what the user sees now (scene pixels), so the dragged thing looks lifted, not redrawn.
  LBmp := TBitmap.Create;
  try
    LBmp.PixelFormat := pf32bit;
    LBmp.SetSize(ARect.Width, ARect.Height);
    BitBlt(LBmp.Canvas.Handle, 0, 0, ARect.Width, ARect.Height, FScene.Canvas.Handle, ARect.Left, ARect.Top, SRCCOPY);
    FGhost := TGPBitmap.Create(LBmp.Handle, 0);
  finally
    LBmp.Free;
  end;
end;

procedure TRADDesktopView.StartDrag;
var
  LView: TRadDeskGroupView;
  I: Integer;
begin
  case FPress.Kind of
    hkItem: FDragMode := dmItem;
    hkGroupTitle, hkFolder: FDragMode := dmGroup;
    hkGroupGrip: FDragMode := dmResize;
    hkDesktop:
      begin
        FDragMode := dmLasso;
        FLassoBase := nil;
        if FPressCtrl then
          FLassoBase := FSelection.ToArray;
        Exit;
      end;
  else
    FDragMode := dmNone;
  end;
  if not FSceneValid then
    BuildScene;
  FGhostRect := TRect.Empty;
  if (FDragMode in [dmGroup, dmResize]) and GroupViewOf(FPress.Group, LView) then
  begin
    FDragOffset := Point(FPressPoint.X - LView.Rect.Left, FPressPoint.Y - LView.Rect.Top);
    if FDragMode = dmGroup then
      CaptureGhost(LView.Rect);
  end;
  if FDragMode = dmItem then
  begin
    I := TileIndexOf(FPress.Item.Id);
    if I >= 0 then
    begin
      FDragOffset := Point(FPressPoint.X - FTiles[I].Rect.Left, FPressPoint.Y - FTiles[I].Rect.Top);
      CaptureGhost(FTiles[I].Rect);
    end;
  end;
  if (FDragMode = dmGroup) and (FPress.Group = FPanelGroup) then
    CloseFolder;
  FDirty := TRect.Empty;
end;

function TRADDesktopView.DragDirtyRect: TRect;
var
  LGhost: TRect;
begin
  Result := DragTargetRect;
  if not FGhostRect.IsEmpty then
  begin
    Result := TRect.Union(Result, FGhostRect);
    LGhost := Bounds(FDragPoint.X - FDragOffset.X, FDragPoint.Y - FDragOffset.Y, FGhostRect.Width,
      FGhostRect.Height);
    Result := TRect.Union(Result, LGhost);
  end;
  Result.Inflate(Px(CShadow) * 2, Px(CShadow) * 2);
end;

procedure TRADDesktopView.MouseMove(Shift: TShiftState; X, Y: Integer);
var
  LDirty: TRect;
begin
  inherited MouseMove(Shift, X, Y);
  if FPressed and (FDragMode = dmNone) and not FLocked and ((Abs(X - FPressPoint.X) > Mouse.DragThreshold) or
    (Abs(Y - FPressPoint.Y) > Mouse.DragThreshold)) then
    StartDrag;
  if DragOut(X, Y) then
    Exit;
  if FDragMode = dmLasso then
    UpdateLasso(Point(X, Y))
  else if FDragMode <> dmNone then
  begin
    FDragPoint := Point(X, Y);
    // Repaint only where the ghost and the target were and are: smooth on big screens and over RDP.
    LDirty := DragDirtyRect;
    InvalidateRect(TRect.Union(FDirty, LDirty));
    FDirty := LDirty;
  end
  else
    SetHot(HitTest(Point(X, Y)));
end;

procedure TRADDesktopView.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  LMode: TRadDeskDragMode;
begin
  inherited MouseUp(Button, Shift, X, Y);
  if (Button <> mbLeft) or not FPressed then
    Exit;
  FPressed := False;
  LMode := FDragMode;
  FDragPoint := Point(X, Y);
  try
    case LMode of
      dmItem: DropItem(Point(X, Y));
      dmGroup: DropGroup(Point(X, Y));
      dmResize: DropResize(Point(X, Y));
      dmLasso: ;
    else
      if SameHit(HitTest(Point(X, Y)), FPress) and not FPressCtrl then
      begin
        // A click (no drag) on one of several selected tiles selects just that one, as in Explorer.
        if FPress.Kind = hkItem then
          SetSelection([FPress.Item.Id]);
        ClickHit(FPress, FPressDouble);
      end;
    end;
  finally
    EndDrag;
  end;
end;

// A tile that can go to the desktop leaves the view as a VCL drag, so the menu tree's desktop node takes it.
function TRADDesktopView.DragOut(X, Y: Integer): Boolean;
begin
  Result := (FDragMode = dmItem) and not ClientRect.Contains(Point(X, Y)) and CanSendToDesktop(FPress.Item);
  if not Result then
    Exit;
  FDragOutIds := SendTargets(FPress.Item);
  FPressed := False;
  EndDrag;
  BeginDrag(True);
end;

procedure TRADDesktopView.DoStartDrag(var DragObject: TDragObject);
begin
  inherited DoStartDrag(DragObject);
  if not Assigned(DragObject) and (Length(FDragOutIds) > 0) then
    DragObject := TRADCommandDragObject.CreateIds(Self, FDragOutIds);
  FDragOutIds := nil;
end;

procedure TRADDesktopView.EndDrag;
begin
  FDragMode := dmNone;
  FLasso := TRect.Empty;
  FPress := TRadDeskHit.None;
  FreeAndNil(FGhost);
  FGhostRect := TRect.Empty;
  FDirty := TRect.Empty;
  Invalidate;
end;

// Opens on the second press of a double click (Windows desktop), or on the first with SingleClick; the
// second press in SingleClick mode does nothing, so a habitual double click does not open a form twice.
procedure TRADDesktopView.ClickHit(const AHit: TRadDeskHit; ADouble: Boolean);
var
  LOpen: Boolean;
begin
  LOpen := FLayout.Settings.SingleClick <> ADouble;
  case AHit.Kind of
    hkItem:
      if LOpen then
        ExecuteItem(AHit.Item);
    hkFolder:
      if LOpen then
      begin
        if FPanelGroup = AHit.Group then
          CloseFolder
        else
          OpenFolder(AHit.Group);
      end;
    hkPanel: ;
  else
    CloseFolder;
  end;
end;

procedure TRADDesktopView.DblClick;
var
  LHit: TRadDeskHit;
begin
  inherited DblClick;
  LHit := HitTest(ScreenToClient(Mouse.CursorPos));
  if (LHit.Kind = hkGroupTitle) and not FLocked then
    ToggleCollapsed(LHit.Group);
end;

procedure TRADDesktopView.CMMouseLeave(var Message: TMessage);
begin
  inherited;
  SetHot(TRadDeskHit.None);
end;

function TRADDesktopView.DoMouseWheel(Shift: TShiftState; WheelDelta: Integer; MousePos: TPoint): Boolean;
begin
  Result := inherited DoMouseWheel(Shift, WheelDelta, MousePos);
  if not Result then
  begin
    ScrollBy(-Sign(WheelDelta) * Px(CScrollStep));
    Result := True;
  end;
end;

procedure TRADDesktopView.ScrollBy(ADelta: Integer);
var
  LNew: Integer;
begin
  NeedArranged;
  LNew := EnsureRange(FScrollY + ADelta, 0, Max(0, FContentHeight - ClientHeight));
  if LNew = FScrollY then
    Exit;
  FScrollY := LNew;
  Rebuild;
end;

{ --- drop --- }

function TRADDesktopView.DropIndex(AGroup: TRadDeskGroup; const APoint: TPoint): Integer;
var
  I: Integer;
  LTile: TRadDeskTileView;
begin
  for I := 0 to FTiles.Count - 1 do
  begin
    LTile := FTiles[I];
    if (LTile.Group = AGroup) and LTile.Rect.Contains(APoint) then
    begin
      Result := AGroup.IndexOfItem(LTile.Item.Id);
      if APoint.X > LTile.Rect.CenterPoint.X then
        Inc(Result);
      Exit;
    end;
  end;
  Result := -1;
end;

procedure TRADDesktopView.DropOnIcon(ATarget: TRadDeskGroup; const AItemIds: TArray<string>);
var
  LFolder: TRadDeskGroup;
  LCell: TPoint;
  LId: string;
begin
  // Icon on icon makes a folder of them, the way a phone home screen does.
  LCell := Point(ATarget.Col, ATarget.Row);
  LFolder := FLayout.AddGroup(CNewFolderTitle, gsFolder);
  LFolder.Col := LCell.X;
  LFolder.Row := LCell.Y;
  FLayout.MoveItem(ATarget.Items[0].Id, LFolder, -1);
  for LId in AItemIds do
    FLayout.MoveItem(LId, LFolder, -1);
  DeleteEmptyIcons;
  PlaceGroup(LFolder, LCell);
end;

procedure TRADDesktopView.DropOnDesktop(ASource: TRadDeskGroup; const AItemId: string);
var
  LCell: TPoint;
  LIcon: TRadDeskGroup;
begin
  LCell := CellAt(Point(FDragPoint.X - FDragOffset.X + Cell div 2, FDragPoint.Y - FDragOffset.Y + Cell div 2));
  if ASource.Style = gsIcon then
  begin
    PlaceGroup(ASource, LCell);
    Exit;
  end;
  LIcon := FLayout.AddGroup('', gsIcon);
  FLayout.MoveItem(AItemId, LIcon, -1);
  PlaceGroup(LIcon, LCell);
end;

procedure TRADDesktopView.DropItem(const APoint: TPoint);
var
  LHit: TRadDeskHit;
  LSource, LTarget: TRadDeskGroup;
  LItemId: string;
  LIndex: Integer;
begin
  LItemId := FPress.Item.Id;
  if (FSelection.Count > 1) and IsSelected(LItemId) then
  begin
    DropItems(APoint);
    Exit;
  end;
  LSource := FLayout.GroupOfItem(LItemId, LIndex);
  if not Assigned(LSource) then
    Exit;
  LHit := HitTest(APoint);
  if (LHit.Kind = hkItem) and (LHit.Item = FPress.Item) and (LSource.Style = gsIcon) then
    LHit.Kind := hkDesktop;
  LTarget := LHit.Group;
  if (LHit.Kind = hkItem) and not Assigned(LTarget) then
    LTarget := FPanelGroup;
  case LHit.Kind of
    hkDesktop:
      DropOnDesktop(LSource, LItemId);
    hkItem:
      if LHit.Item = FPress.Item then
        Exit
      else if LTarget.Style = gsIcon then
        DropOnIcon(LTarget, [LItemId])
      else
        FLayout.MoveItem(LItemId, LTarget, DropIndex(LTarget, APoint));
    hkPanel, hkFolder, hkGroupTitle, hkGroupBody, hkGroupGrip:
      FLayout.MoveItem(LItemId, LTarget, -1);
  else
    Exit;
  end;
  DeleteEmptyIcons;
  FFocusId := LItemId;
  Changed;
end;

function TRADDesktopView.OriginCell(const AItemId: string): TPoint;
var
  I: Integer;
  LRect: TRect;
begin
  I := TileIndexOf(AItemId);
  if I < 0 then
    Exit(Point(0, 0));
  if FTiles[I].Group.Style = gsIcon then
    Exit(Point(FTiles[I].Group.Col, FTiles[I].Group.Row));
  LRect := FTiles[I].Rect;
  Result := CellAt(Point(LRect.Left + Cell div 2, LRect.Top + Cell div 2));
end;

procedure TRADDesktopView.MoveMany(const AIds: TArray<string>; ATarget: TRadDeskGroup; AIndex: Integer);
var
  LId: string;
begin
  for LId in AIds do
  begin
    FLayout.MoveItem(LId, ATarget, AIndex);
    if AIndex >= 0 then
      AIndex := ATarget.IndexOfItem(LId) + 1;
  end;
end;

// Every tile keeps its place relative to the one under the cursor; tiles out of a box become icons.
procedure TRADDesktopView.DropManyOnDesktop(const AIds: TArray<string>);
var
  LCells: TArray<TPoint>;
  LShift: TPoint;
  LSource, LIcon: TRadDeskGroup;
  LIndex, I: Integer;
begin
  SetLength(LCells, Length(AIds));
  for I := 0 to High(AIds) do
    LCells[I] := OriginCell(AIds[I]); // before any move: PlaceGroup re-arranges the tiles
  LShift := CellAt(Point(FDragPoint.X - FDragOffset.X + Cell div 2, FDragPoint.Y - FDragOffset.Y + Cell div 2));
  LShift := LShift - OriginCell(FPress.Item.Id);
  for I := 0 to High(AIds) do
  begin
    LSource := FLayout.GroupOfItem(AIds[I], LIndex);
    if not Assigned(LSource) then
      Continue;
    LIcon := LSource;
    if LSource.Style <> gsIcon then
    begin
      LIcon := FLayout.AddGroup('', gsIcon);
      FLayout.MoveItem(AIds[I], LIcon, -1);
    end;
    PlaceGroup(LIcon, Point(Max(0, LCells[I].X + LShift.X), Max(0, LCells[I].Y + LShift.Y)));
  end;
end;

procedure TRADDesktopView.DropItems(const APoint: TPoint);
var
  LHit: TRadDeskHit;
  LIds: TArray<string>;
  LItem: TRadDeskItem;
  LTarget, LSource: TRadDeskGroup;
  LIndex: Integer;
begin
  for LItem in SelectedItems do
    LIds := LIds + [LItem.Id];
  LHit := HitTest(APoint);
  if (LHit.Kind = hkItem) and IsSelected(LHit.Item.Id) then
  begin
    // Let go over one of the dragged tiles: icons move on the desktop, a box keeps its tiles.
    LSource := FLayout.GroupOfItem(LHit.Item.Id, LIndex);
    if not Assigned(LSource) or (LSource.Style <> gsIcon) then
      Exit;
    LHit.Kind := hkDesktop;
  end;
  LTarget := LHit.Group;
  if (LHit.Kind = hkItem) and not Assigned(LTarget) then
    LTarget := FPanelGroup;
  if (LHit.Kind <> hkDesktop) and not Assigned(LTarget) then
    Exit;
  case LHit.Kind of
    hkDesktop: DropManyOnDesktop(LIds);
    hkItem:
      if LTarget.Style = gsIcon then
        DropOnIcon(LTarget, LIds)
      else
        MoveMany(LIds, LTarget, DropIndex(LTarget, APoint));
    hkPanel, hkFolder, hkGroupTitle, hkGroupBody, hkGroupGrip: MoveMany(LIds, LTarget, -1);
  else
    Exit;
  end;
  DeleteEmptyIcons;
  FFocusId := FPress.Item.Id;
  Changed;
end;

procedure TRADDesktopView.DropGroup(const APoint: TPoint);
var
  LCells: TRect;
begin
  LCells := DragTargetCells;
  if LCells.IsEmpty then
    Exit;
  PlaceGroup(FPress.Group, LCells.TopLeft);
  Changed;
end;
procedure TRADDesktopView.DropResize(const APoint: TPoint);
var
  LView: TRadDeskGroupView;
begin
  if not GroupViewOf(FPress.Group, LView) then
    Exit;
  FPress.Group.Col := LView.Cells.Left;
  FPress.Group.Row := LView.Cells.Top;
  FPress.Group.Cols := Min(GridColumns, CellAt(APoint).X + 1) - LView.Cells.Left;
  Changed;
end;

{ --- operations --- }

procedure TRADDesktopView.OpenFolder(AGroup: TRadDeskGroup);
begin
  FPanelGroup := AGroup;
  Rebuild;
end;

procedure TRADDesktopView.CloseFolder;
begin
  if not Assigned(FPanelGroup) then
    Exit;
  FPanelGroup := nil;
  Rebuild;
end;

function TRADDesktopView.ExecuteItem(AItem: TRadDeskItem): Boolean;
var
  LHandled: Boolean;
begin
  Result := False;
  if not Assigned(AItem) then
    Exit;
  LHandled := False;
  if Assigned(FOnExecute) then
    FOnExecute(Self, AItem, LHandled);
  if LHandled then
    Exit(True);
  case AItem.Kind of
    dkShortcut:
      Result := Assigned(FCommands) and FCommands.Execute(AItem.Target);
    dkFile:
      Result := FAllowFiles and OpenFile(TRadDeskFiles.Expand(AItem.Target));
    dkDashboard:
      if FAllowDashboards and Assigned(FOnOpenDashboard) then
      begin
        FOnOpenDashboard(Self, AItem);
        Result := True;
      end;
    dkWidget:
      begin
        FDue.Remove(AItem.Id);
        RefreshWidgets(False);
        Result := True;
      end;
    dkPage:
      if Assigned(FOnOpenPage) then
      begin
        FOnOpenPage(Self, AItem);
        Result := True;
      end;
  end;
end;

function TRADDesktopView.RevealItem(AItem: TRadDeskItem): Boolean;
begin
  Result := Assigned(AItem) and (AItem.Kind = dkFile) and RevealFile(TRadDeskFiles.Expand(AItem.Target));
end;

function TRADDesktopView.RevealFile(const APath: string): Boolean;
begin
  Result := TRadDeskFiles.Reveal(Handle, APath);
end;

function TRADDesktopView.AddFrequent(const ACell: TPoint): TRadDeskGroup;
var
  LHit: TRadSearchHit;
begin
  Result := nil;
  if not Assigned(FCommands) then
    Exit;
  for LHit in FCommands.Frequent(CFrequentCount) do
    if LHit.Provider = RAD_COMMANDS_SEARCH_KEY then
    begin
      if not Assigned(Result) then
        Result := FLayout.AddGroup(CFrequentTitle, gsBox);
      Result.Items.Add(TRadDeskItem.Create(dkShortcut, LHit.Id));
    end;
  if not Assigned(Result) then
    Exit;
  PlaceGroup(Result, ACell);
  Changed;
end;

function TRADDesktopView.SelectedIconCount: Integer;
var
  LGroup: TRadDeskGroup;
begin
  Result := 0;
  for LGroup in FLayout.Groups do
    if (LGroup.Style = gsIcon) and (LGroup.Items.Count > 0) and IsSelected(LGroup.Items[0].Id) then
      Inc(Result);
end;

procedure TRADDesktopView.AlignIcons(AOrder: TRadDeskIconOrder; ASelectedOnly: Boolean);
var
  LFixed, LIcons, LDone: TArray<TRect>;
  LGroups: TArray<TRadDeskGroup>;
  LGroup: TRadDeskGroup;
  I: Integer;
begin
  NeedArranged;
  for I := 0 to High(FGroups) do
  begin
    LGroup := FGroups[I].Group;
    // Icons left out of a selected-only run stay put and are kept clear of, like the boxes.
    if (LGroup.Style = gsIcon) and (not ASelectedOnly or ((LGroup.Items.Count > 0) and
      IsSelected(LGroup.Items[0].Id))) then
    begin
      LIcons := LIcons + [FGroups[I].Cells];
      LGroups := LGroups + [FGroups[I].Group];
    end
    else
      LFixed := LFixed + [FGroups[I].Cells];
  end;
  LDone := TRadDeskGrid.ArrangeIcons(LFixed, LIcons, GridColumns, Max(1, (ClientHeight + FScrollY) div Cell),
    AOrder);
  for I := 0 to High(LGroups) do
  begin
    LGroups[I].Col := LDone[I].Left;
    LGroups[I].Row := LDone[I].Top;
  end;
  if Length(LGroups) > 0 then
    Changed;
end;

function TRADDesktopView.OpenFile(const APath: string): Boolean;
begin
  Result := TRadDeskFiles.Open(Handle, APath);
  // The file may have come back (a USB stick) or gone: look again on the next paint.
  FFiles.Forget(APath);
  Rebuild;
end;

procedure TRADDesktopView.PlaceGroup(AGroup: TRadDeskGroup; const ACell: TPoint);
var
  LCells, LResolved: TArray<TRect>;
  LIndex, I: Integer;
begin
  // Arranged views match FLayout.Groups one to one; AGroup goes to ACell and pushes the others down.
  FArranged := False;
  Arrange;
  LIndex := FLayout.Groups.IndexOf(AGroup);
  if LIndex < 0 then
    Exit;
  SetLength(LCells, Length(FGroups));
  for I := 0 to High(FGroups) do
    LCells[I] := FGroups[I].Cells;
  LCells[LIndex] := TRadDeskGrid.Clamp(Rect(ACell.X, ACell.Y, ACell.X + FGroups[LIndex].Cells.Width,
    ACell.Y + FGroups[LIndex].Cells.Height), GridColumns);
  TRadDeskGrid.Resolve(LCells, LIndex, LResolved);
  for I := 0 to High(FGroups) do
  begin
    FGroups[I].Group.Col := LResolved[I].Left;
    FGroups[I].Group.Row := LResolved[I].Top;
  end;
end;

function TRADDesktopView.NewGroup(const ATitle: string; AStyle: TRadDeskGroupStyle;
  const ACell: TPoint): TRadDeskGroup;
begin
  Result := FLayout.AddGroup(ATitle, AStyle);
  Result.Col := ACell.X;
  Result.Row := ACell.Y;
  PlaceGroup(Result, ACell);
  Changed;
end;

function TRADDesktopView.NewIcon(AKind: TRadDeskItemKind; const ATarget: string;
  const ACell: TPoint): TRadDeskGroup;
begin
  Result := FLayout.AddGroup('', gsIcon);
  Result.Items.Add(TRadDeskItem.Create(AKind, ATarget));
  Result.Col := ACell.X;
  Result.Row := ACell.Y;
  PlaceGroup(Result, ACell);
end;

procedure TRADDesktopView.AddLooseItems(AKind: TRadDeskItemKind; const ATargets: TArray<string>;
  const ACell: TPoint);
var
  I: Integer;
begin
  if Length(ATargets) = 0 then
    Exit;
  for I := 0 to High(ATargets) do
    NewIcon(AKind, StoredTarget(AKind, ATargets[I]), Point(ACell.X + I * RAD_DESK_TILE_CELLS, ACell.Y));
  Changed;
end;

procedure TRADDesktopView.AddItems(AGroup: TRadDeskGroup; AKind: TRadDeskItemKind;
  const ATargets: TArray<string>);
var
  LTarget: string;
begin
  if not Assigned(AGroup) or (Length(ATargets) = 0) then
    Exit;
  for LTarget in ATargets do
    AGroup.Items.Add(TRadDeskItem.Create(AKind, StoredTarget(AKind, LTarget)));
  Changed;
end;

function TRADDesktopView.StoredTarget(AKind: TRadDeskItemKind; const ATarget: string): string;
begin
  if AKind = dkFile then
    Result := TRadDeskFiles.Portable(ATarget)
  else
    Result := ATarget;
end;

procedure TRADDesktopView.AddLooseShortcuts(const AIds: TArray<string>; const ACell: TPoint);
begin
  AddLooseItems(dkShortcut, AIds, ACell);
end;

function TRADDesktopView.PlaceShortcut(const AId: string): Boolean;
begin
  Result := PlaceShortcuts([AId]) > 0;
end;

function TRADDesktopView.PlaceShortcuts(const AIds: TArray<string>): Integer;
var
  LId: string;
  LItem: TRadDeskItem;
  LThere: TArray<string>;
begin
  Result := 0;
  if FLocked then
    Exit;
  for LId in AIds do
  begin
    if LId = '' then
      Continue;
    LItem := FindShortcut(LId);
    if Assigned(LItem) then
      LThere := LThere + [LItem.Id]
    else
    begin
      NewIcon(dkShortcut, LId, FreeCell(Point(RAD_DESK_TILE_CELLS, RAD_DESK_TILE_CELLS)));
      FArranged := False; // the next FreeCell must see the cells NewIcon settled
      Inc(Result);
    end;
  end;
  if Result > 0 then
    Changed
  else if Length(LThere) > 0 then
    SelectItems(LThere);
end;

function TRADDesktopView.FindShortcut(const AId: string): TRadDeskItem;
var
  LGroup: TRadDeskGroup;
  LItem: TRadDeskItem;
begin
  for LGroup in FLayout.Groups do
    for LItem in LGroup.Items do
      if (LItem.Kind = dkShortcut) and SameText(LItem.Target, AId) then
        Exit(LItem);
  Result := nil;
end;

function TRADDesktopView.FreeCell(const ASize: TPoint): TPoint;
var
  LUsed: TArray<TRect>;
  I: Integer;
begin
  NeedArranged;
  SetLength(LUsed, Length(FGroups));
  for I := 0 to High(FGroups) do
    LUsed[I] := FGroups[I].Cells;
  Result := TRadDeskGrid.FreeCell(LUsed, ASize, GridColumns);
end;

function TRADDesktopView.CanSendToDesktop(AItem: TRadDeskItem): Boolean;
begin
  Result := Assigned(FOnSendToDesktop) and Assigned(AItem) and (AItem.Kind = dkShortcut);
end;

function TRADDesktopView.SendToDesktop(AItem: TRadDeskItem): Boolean;
begin
  Result := CanSendToDesktop(AItem);
  if Result then
    FOnSendToDesktop(Self, AItem);
end;

function TRADDesktopView.SendTargets(AItem: TRadDeskItem): TArray<string>;
var
  LItem: TRadDeskItem;
begin
  Result := nil;
  for LItem in ActionItems(AItem) do
    if CanSendToDesktop(LItem) then
      Result := Result + [LItem.Target];
end;

procedure TRADDesktopView.ResizeItems(const AItems: TArray<TRadDeskItem>; ASize: TRadDeskSize);
var
  LItem: TRadDeskItem;
begin
  if Length(AItems) = 0 then
    Exit;
  for LItem in AItems do
    LItem.Size := ASize;
  Changed;
end;

procedure TRADDesktopView.AddShortcuts(AGroup: TRadDeskGroup; const AIds: TArray<string>);
begin
  AddItems(AGroup, dkShortcut, AIds);
end;

procedure TRADDesktopView.AddLooseFiles(const APaths: TArray<string>; const ACell: TPoint);
begin
  AddLooseItems(dkFile, APaths, ACell);
end;

procedure TRADDesktopView.AddFiles(AGroup: TRadDeskGroup; const APaths: TArray<string>);
begin
  AddItems(AGroup, dkFile, APaths);
end;

function TRADDesktopView.AddWidget(AGroup: TRadDeskGroup; const AProviderId: string): TRadDeskItem;
var
  LProvider: IRadDeskWidgetProvider;
begin
  Result := nil;
  if not Assigned(AGroup) or not Assigned(FWidgets) then
    Exit;
  LProvider := FWidgets.Find(AProviderId);
  if not Assigned(LProvider) then
    Exit;
  Result := TRadDeskItem.Create(dkWidget, LProvider.Id);
  Result.Size := LProvider.DefaultSize;
  AGroup.Items.Add(Result);
  Changed;
  RefreshWidgets(False);
end;

function TRADDesktopView.AddDashboard(AGroup: TRadDeskGroup; const AName: string): TRadDeskItem;
begin
  Result := nil;
  if not Assigned(AGroup) or (AName.Trim = '') then
    Exit;
  Result := TRadDeskItem.Create(dkDashboard, AName.Trim);
  Result.Size := dsWide;
  AGroup.Items.Add(Result);
  Changed;
end;

procedure TRADDesktopView.ToggleCollapsed(AGroup: TRadDeskGroup);
begin
  if not Assigned(AGroup) or (AGroup.Style = gsFolder) then
    Exit;
  AGroup.Collapsed := not AGroup.Collapsed;
  Changed;
end;

function TRADDesktopView.Confirm(const AMessage: string): Boolean;
begin
  if Assigned(FOnConfirm) then
  begin
    Result := False;
    FOnConfirm(Self, AMessage, Result);
  end
  else
    Result := dxMessageDlg(AMessage, mtConfirmation, [mbYes, mbNo], 0) = mrYes;
end;

function TRADDesktopView.RemoveGroup(AGroup: TRadDeskGroup): Boolean;
begin
  Result := Assigned(AGroup) and Confirm(Format('"%s" grubu ve içindeki %d öğe kaldırılsın mı?',
    [AGroup.Title, AGroup.Items.Count]));
  if not Result then
    Exit;
  if FPanelGroup = AGroup then
    FPanelGroup := nil;
  FLayout.DeleteGroup(AGroup.Id);
  Changed;
end;

function TRADDesktopView.RemoveItem(AItem: TRadDeskItem): Boolean;
begin
  Result := Assigned(AItem) and RemoveItems([AItem]);
end;

function TRADDesktopView.RemoveItems(const AItems: TArray<TRadDeskItem>): Boolean;
var
  LInfo: TRadDeskCommandInfo;
  LIds: TArray<string>;
  LId: string;
  I: Integer;
begin
  Result := Length(AItems) > 0;
  if not Result then
    Exit;
  if Length(AItems) = 1 then
  begin
    ResolveItem(AItems[0], LInfo);
    Result := Confirm(Format(SRemoveOne, [LInfo.Caption]));
  end
  else
    Result := Confirm(Format(SRemoveMany, [Length(AItems)]));
  if not Result then
    Exit;
  SetLength(LIds, Length(AItems));
  for I := 0 to High(AItems) do
    LIds[I] := AItems[I].Id; // the items are freed below
  for LId in LIds do
  begin
    FData.Remove(LId);
    FDue.Remove(LId);
    FSelection.Remove(LId);
    if FFocusId = LId then
      FFocusId := '';
    FLayout.DeleteItem(LId);
  end;
  DeleteEmptyIcons;
  Changed;
end;

procedure TRADDesktopView.DeleteEmptyIcons;
var
  I: Integer;
begin
  // An icon is one item on the desktop; without it the group is an invisible block of cells.
  for I := FLayout.Groups.Count - 1 downto 0 do
    if (FLayout.Groups[I].Style = gsIcon) and (FLayout.Groups[I].Items.Count = 0) then
    begin
      if FPanelGroup = FLayout.Groups[I] then
        FPanelGroup := nil;
      FLayout.DeleteGroup(FLayout.Groups[I].Id);
    end;
end;

procedure TRADDesktopView.EditAppearance;
var
  LOld, LNew: TRadDeskSettings;
begin
  LOld := FLayout.Settings;
  if TRadDeskAppearanceForm.Execute(LOld, CustomBase,
    procedure(ASettings: TRadDeskSettings)
    begin
      FLayout.Settings := ASettings;
      Rebuild;
      Update;
    end, LNew) then
  begin
    FLayout.Settings := LNew;
    Changed;
  end
  else
  begin
    FLayout.Settings := LOld;
    Rebuild;
  end;
end;

procedure TRADDesktopView.ApplySettings(const ASettings: TRadDeskSettings);
begin
  FLayout.Settings := ASettings;
  Changed;
end;

{ state }

procedure TRADDesktopView.Loaded;
begin
  inherited Loaded;
  if (csDesigning in ComponentState) or (Owner = nil) then
    Exit;
  if TRadPropertiesStore.StoreOf(Self) = nil then
    TSynLog.Add.Log(sllWarning, StringToUtf8(SNoStore), [Name]);
end;

function TRADDesktopView.DeskStorage: TRadAppStorage;
var
  LStore: TRadPropertiesStore;
begin
  LStore := TRadPropertiesStore.StoreOf(Self);
  if LStore <> nil then
    Result := LStore.Storage
  else
    Result := TRadAppStorage.Default;
end;

procedure TRADDesktopView.SaveState(const ADoc: IDocDict);
begin
  if FHasUserLayout and (FPageKey = '') then
    ADoc.Update(DocDict(FLayout.ToJson, mFastFloat)); // empty after a reset: the section goes away
end;

procedure TRADDesktopView.LoadState(const ADoc: IDocDict);
var
  LStorage: TRadAppStorage;
  LUser: TRadDeskLayout;
  LStore: TRadDeskStore;
begin
  LStorage := DeskStorage;
  LUser := TRadDeskLayout.Create;
  try
    FHasUserLayout := (ADoc.Len > 0) and LUser.FromJson(ADoc.Json);
    FOldUser := '';
    if not FHasUserLayout and (LStorage <> nil) and (LStorage.User <> '') then
    begin
      LStore := TRadDeskStore.Create(LStorage);
      try
        FHasUserLayout := LStore.LoadOldUser(LStorage.User, LUser);
      finally
        LStore.Free;
      end;
      if FHasUserLayout then
        FOldUser := LStorage.User; // moved into the form record on the next save, then deleted
    end;
    if LStorage = nil then
    begin
      FLayout.Clear;
      if FHasUserLayout then
        FLayout.Assign(LUser);
    end
    else
    begin
      LStore := TRadDeskStore.Create(LStorage);
      try
        if FHasUserLayout then
          LStore.Combine(LUser, FLayout)
        else
          LStore.Combine(nil, FLayout);
      finally
        LStore.Free;
      end;
    end;
  finally
    LUser.Free;
  end;
  if FOldUser <> '' then
    FSaveTimer.Enabled := True;
  Reloaded;
end;

procedure TRADDesktopView.Reloaded;
begin
  // The old layout's items are freed: a hover still pointing at one fails on the next paint (ERPPlus AV).
  FHot := TRadDeskHit.None;
  UpdateHint;
  CloseFolder;
  FSelection.Clear;
  ClearUndo;
  Rebuild;
  RefreshAllWidgets;
  NotifyLayoutListeners;
end;

function TRADDesktopView.NewStore(AStorage: TRadAppStorage): TRadDeskStore;
begin
  if FPageKey = '' then
    Result := TRadDeskStore.Create(AStorage)
  else
    Result := TRadDeskStore.Create(AStorage, TRadDeskStore.PageScope(FPageKey));
end;

procedure TRADDesktopView.MergePage;
var
  LVersion, LCols, I: Integer;
  LSize: TPoint;
begin
  if FPageKey = '' then
    Exit;
  FLayout.Settings := FPageBase.Settings;
  // Placed for the current width each time: a user who never moved a tile sees it fit the window.
  if FPageBase.Groups.Count > 0 then
  begin
    LSize := TRadDeskGrid.IconCells(FPageBase.Groups[0]);
    LCols := Max(1, GridColumns div LSize.X);
    for I := 0 to FPageBase.Groups.Count - 1 do
    begin
      FPageBase.Groups[I].Col := (I mod LCols) * LSize.X;
      FPageBase.Groups[I].Row := (I div LCols) * LSize.Y;
    end;
  end;
  LVersion := FLayout.BaseVersion; // the company layer's, not the menu's
  FLayout.MergeBase(FPageBase);
  FLayout.BaseVersion := LVersion;
end;

procedure TRADDesktopView.SavePage;
var
  LStorage: TRadAppStorage;
  LStore: TRadDeskStore;
begin
  LStorage := DeskStorage;
  if LStorage = nil then
    Exit;
  LStore := NewStore(LStorage);
  try
    if FHasUserLayout then
      LStore.SaveUser(LStorage.User, FLayout)
    else
      LStore.DeleteUser(LStorage.User); // after a reset: the company and menu layers show again
  finally
    LStore.Free;
  end;
end;

procedure TRADDesktopView.ShowPage(const AKey: string; APage: TRadDeskLayout);
var
  LStorage: TRadAppStorage;
  LUser: TRadDeskLayout;
  LStore: TRadDeskStore;
begin
  if AKey = '' then
    raise EArgumentException.Create('AKey');
  if not Assigned(APage) then
    raise EArgumentNilException.Create('APage');
  if (FPageKey <> '') and FSaveTimer.Enabled then
    SaveNow;
  FPageKey := AKey;
  FPageBase.Assign(APage);
  FHasUserLayout := False;
  FLayout.Clear;
  LStorage := DeskStorage;
  if LStorage <> nil then
  begin
    LUser := TRadDeskLayout.Create;
    LStore := NewStore(LStorage);
    try
      FHasUserLayout := LStore.LoadUser(LStorage.User, LUser);
      if FHasUserLayout then
        LStore.Combine(LUser, FLayout)
      else
        LStore.Combine(nil, FLayout);
    finally
      LStore.Free;
      LUser.Free;
    end;
  end;
  MergePage;
  FScrollY := 0;
  Reloaded;
end;

procedure TRADDesktopView.SaveNow;
var
  LStorage: TRadAppStorage;
begin
  FSaveTimer.Enabled := False;
  if FPageKey <> '' then
  begin
    SavePage;
    Exit;
  end;
  if not TRadPropertiesStore.SaveFor(Self) or (FOldUser = '') then
    Exit;
  LStorage := DeskStorage;
  if LStorage <> nil then
    LStorage.Delete(RAD_DESK_STATE_SCOPE + RAD_APP_STORAGE_SEPARATOR + RAD_DESK_STATE_USER_PREFIX +
      System.SysUtils.LowerCase(FOldUser.Trim));
  FOldUser := '';
end;

procedure TRADDesktopView.SaveTimerTick(Sender: TObject);
begin
  SaveNow;
end;

procedure TRADDesktopView.DoResetLayout;
var
  LStorage: TRadAppStorage;
  LStore: TRadDeskStore;
begin
  FSaveTimer.Enabled := False;
  CloseFolder;
  // The items are freed below: a hover or press left on one is read by the next paint (as in Reloaded).
  FHot := TRadDeskHit.None;
  FPress := TRadDeskHit.None;
  UpdateHint;
  LStorage := DeskStorage;
  if LStorage = nil then
    FLayout.Clear
  else
  begin
    LStore := NewStore(LStorage);
    try
      LStore.Combine(nil, FLayout);
    finally
      LStore.Free;
    end;
  end;
  MergePage;
  FHasUserLayout := False;
  FSelection.Clear;
  // Undoable: Undo brings the user's own layout back (and saves it again).
  RecordUndo;
  Rebuild;
  RefreshAllWidgets;
  SaveNow; // the record loses the user's section, so the company layer shows next time too
end;

procedure TRADDesktopView.DoSaveAsBase;
var
  LStorage: TRadAppStorage;
  LStore: TRadDeskStore;
begin
  LStorage := DeskStorage;
  if LStorage = nil then
    raise ERadDesktop.Create('No TRadAppStorage: the company layout cannot be saved');
  LStore := NewStore(LStorage);
  try
    LStore.SaveBase(FLayout);
  finally
    LStore.Free;
  end;
  FHasUserLayout := True;
  SaveNow;
end;

procedure TRADDesktopView.RegisterWidget(const AProvider: IRadDeskWidgetProvider);
begin
  FWidgets.Add(AProvider);
  Rebuild;
  RefreshAllWidgets;
end;

procedure TRADDesktopView.DefineProperties(AFiler: TFiler);
begin
  inherited;
  // Published before the view kept its own state; old DFMs may still carry them.
  AFiler.DefineProperty('OnResetLayout', SkipOldProperty, nil, False);
  AFiler.DefineProperty('OnSaveAsBase', SkipOldProperty, nil, False);
end;

procedure TRADDesktopView.SkipOldProperty(AReader: TReader);
begin
  AReader.SkipValue;
end;

function TRADDesktopView.FocusedItem: TRadDeskItem;
var
  I: Integer;
begin
  NeedArranged;
  I := TileIndexOf(FFocusId);
  if I < 0 then
    Result := nil
  else
    Result := FTiles[I].Item;
end;

procedure TRADDesktopView.FocusItem(const AItemId: string);
begin
  FFocusId := AItemId;
  if AItemId = '' then
    SetSelection([])
  else
    SetSelection([AItemId]);
end;

function TRADDesktopView.IsSelected(const AItemId: string): Boolean;
begin
  Result := FSelection.Contains(AItemId);
end;

function TRADDesktopView.SelectedItems: TArray<TRadDeskItem>;
var
  LId: string;
  LGroup: TRadDeskGroup;
  LIndex: Integer;
begin
  Result := nil;
  for LId in FSelection do
  begin
    LGroup := FLayout.GroupOfItem(LId, LIndex);
    if Assigned(LGroup) then
      Result := Result + [LGroup.Items[LIndex]];
  end;
end;

function TRADDesktopView.ActionItems(AItem: TRadDeskItem): TArray<TRadDeskItem>;
begin
  if not Assigned(AItem) then
    Result := nil
  else if IsSelected(AItem.Id) then
    Result := SelectedItems
  else
    Result := [AItem];
end;

procedure TRADDesktopView.SelectItems(const AIds: TArray<string>);
begin
  SetSelection(AIds);
end;

procedure TRADDesktopView.SelectAll;
var
  LIds: TArray<string>;
  LTile: TRadDeskTileView;
begin
  NeedArranged;
  for LTile in FTiles do
    LIds := LIds + [LTile.Item.Id];
  SetSelection(LIds);
end;

procedure TRADDesktopView.SetSelection(const AIds: TArray<string>);
var
  LId: string;
begin
  FSelection.Clear;
  for LId in AIds do
    if not FSelection.Contains(LId) then
      FSelection.Add(LId);
  Invalidate;
end;

procedure TRADDesktopView.ToggleSelected(const AItemId: string);
begin
  if FSelection.Remove(AItemId) < 0 then
    FSelection.Add(AItemId);
  Invalidate;
end;

procedure TRADDesktopView.UpdateLasso(const APoint: TPoint);
var
  LIds: TArray<string>;
  LTile: TRadDeskTileView;
  LDummy: TRect;
begin
  FLasso := TRect.Create(Min(FPressPoint.X, APoint.X), Min(FPressPoint.Y, APoint.Y), Max(FPressPoint.X, APoint.X),
    Max(FPressPoint.Y, APoint.Y));
  LIds := FLassoBase;
  for LTile in FTiles do
    if IntersectRect(LDummy, LTile.Rect, FLasso) then
      LIds := LIds + [LTile.Item.Id];
  SetSelection(LIds);
end;

{ --- keyboard --- }

procedure TRADDesktopView.WMGetDlgCode(var Message: TWMGetDlgCode);
begin
  inherited;
  Message.Result := Message.Result or DLGC_WANTARROWS or DLGC_WANTCHARS;
end;

procedure TRADDesktopView.DoEnter;
begin
  inherited DoEnter;
  NeedArranged;
  if (TileIndexOf(FFocusId) < 0) and (FTiles.Count > 0) then
    FFocusId := FTiles[0].Item.Id;
  Invalidate;
end;

procedure TRADDesktopView.DoExit;
begin
  inherited DoExit;
  Invalidate;
end;

procedure TRADDesktopView.MoveFocus(ADir: TRadDeskDirection);
var
  LRects: TArray<TRect>;
  LCurrent, LNext, I: Integer;
begin
  NeedArranged;
  if FTiles.Count = 0 then
    Exit;
  SetLength(LRects, FTiles.Count);
  for I := 0 to FTiles.Count - 1 do
    LRects[I] := FTiles[I].Rect;
  LCurrent := TileIndexOf(FFocusId);
  if LCurrent < 0 then
    LNext := 0
  else
    LNext := TRadDeskNav.Nearest(LRects, LCurrent, ADir);
  if LNext >= 0 then
    FocusItem(FTiles[LNext].Item.Id); // the selection follows, as with the arrow keys in Explorer
end;

procedure TRADDesktopView.KeyDown(var Key: Word; Shift: TShiftState);
var
  LItem: TRadDeskItem;
begin
  inherited KeyDown(Key, Shift);
  if BackKey(Key, Shift) then
  begin
    Key := 0;
    Exit;
  end;
  LItem := FocusedItem;
  case Key of
    VK_LEFT: MoveFocus(ddLeft);
    VK_RIGHT: MoveFocus(ddRight);
    VK_UP: MoveFocus(ddUp);
    VK_DOWN: MoveFocus(ddDown);
    VK_RETURN: ExecuteItem(LItem);
    VK_ESCAPE:
      begin
        FDragMode := dmNone;
        FPressed := False;
        FLasso := TRect.Empty;
        SetSelection([]);
        CloseFolder;
      end;
    VK_DELETE:
      // Not while the button is down: the release reads the pressed item, which Delete would free.
      if FLocked or FPressed then
        Exit
      else if FSelection.Count > 0 then
        RemoveItems(SelectedItems)
      else
        RemoveItem(LItem);
  else
    if not ControlKey(Key, Shift) then
      Exit;
  end;
  Key := 0;
end;

// Backspace, Alt+Left, Alt+Up; True when OnBack took it.
function TRADDesktopView.BackKey(AKey: Word; AShift: TShiftState): Boolean;
begin
  Result := (((AShift = []) and (AKey = VK_BACK)) or
    ((AShift = [ssAlt]) and ((AKey = VK_LEFT) or (AKey = VK_UP)))) and Back;
end;

function TRADDesktopView.Back: Boolean;
begin
  Result := Assigned(FOnBack);
  if Result then
    FOnBack(Self);
end;

// Ctrl+Z, Ctrl+Y (also Ctrl+Shift+Z), Ctrl+A; True when the key was one of them.
function TRADDesktopView.ControlKey(AKey: Word; AShift: TShiftState): Boolean;
begin
  Result := ssCtrl in AShift;
  if not Result then
    Exit;
  case AKey of
    Ord('Z'):
      if ssShift in AShift then
        Redo
      else
        Undo;
    Ord('Y'): Redo;
    Ord('A'): SelectAll;
  else
    Result := False;
  end;
end;

procedure TRADDesktopView.FindByText(AChar: Char);
var
  LCaptions: TArray<string>;
  I, LFound: Integer;
begin
  NeedArranged;
  if TThread.GetTickCount64 - FFindTick > CFindResetMs then
    FFind := '';
  FFindTick := TThread.GetTickCount64;
  FFind := FFind + AChar;
  SetLength(LCaptions, FTiles.Count);
  for I := 0 to FTiles.Count - 1 do
    LCaptions[I] := FTiles[I].Caption;
  if Length(FFind) = 1 then
    LFound := TRadDeskNav.Find(LCaptions, TileIndexOf(FFocusId), FFind)
  else
    LFound := TRadDeskNav.Find(LCaptions, TileIndexOf(FFocusId) - 1, FFind);
  if LFound >= 0 then
    FocusItem(FTiles[LFound].Item.Id);
end;

procedure TRADDesktopView.KeyPress(var Key: Char);
begin
  inherited KeyPress(Key);
  if Key >= ' ' then
  begin
    FindByText(Key);
    Key := #0;
  end;
end;

{ --- context menu --- }

procedure TRADDesktopView.DoContextPopup(MousePos: TPoint; var Handled: Boolean);
var
  LHit: TRadDeskHit;
  LScreen: TPoint;
begin
  inherited DoContextPopup(MousePos, Handled);
  if Handled then
    Exit;
  if (MousePos.X < 0) and (MousePos.Y < 0) then
  begin
    LHit := TRadDeskHit.None;
    LHit.Item := FocusedItem;
    if Assigned(LHit.Item) then
    begin
      LHit.Kind := hkItem;
      LHit.Group := FTiles[TileIndexOf(FFocusId)].Group;
      MousePos := FTiles[TileIndexOf(FFocusId)].Rect.CenterPoint;
    end
    else
    begin
      // Odakta kutucuk yok (boş masaüstü dahil): klavyeyle de masaüstü menüsü açılır.
      LHit.Kind := hkDesktop;
      MousePos := Point(Px(CMargin), Px(CMargin));
    end;
  end
  else
  begin
    LHit := HitTest(MousePos);
    // Right click on a tile outside the selection makes it the selection, as in Explorer.
    if (LHit.Kind = hkItem) and not IsSelected(LHit.Item.Id) then
    begin
      FFocusId := LHit.Item.Id;
      SetSelection([LHit.Item.Id]);
    end;
  end;
  LScreen := ClientToScreen(MousePos);
  ShowContextMenu(LHit, LScreen);
  Handled := True;
end;

procedure TRADDesktopView.ShowContextMenu(const AHit: TRadDeskHit; const AScreen: TPoint);
var
  LHandled: Boolean;
begin
  LHandled := False;
  if Assigned(FOnContextMenu) then
    FOnContextMenu(Self, AHit, AScreen, LHandled);
  if LHandled then
    Exit;
  if not Assigned(FMenus) then
    FMenus := TRadDeskMenus.Create(nil);
  TRadDeskMenus(FMenus).Popup(Self, AHit, AScreen);
end;

end.
