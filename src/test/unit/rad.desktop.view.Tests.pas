unit rad.desktop.view.Tests;

interface

uses
  DUnitX.TestFramework,
  Winapi.Windows,
  Winapi.Messages,
  Winapi.ShellAPI,
  Winapi.ShlObj,
  System.SysUtils,
  System.Classes,
  System.Types,
  System.IOUtils,
  System.Diagnostics,
  System.Generics.Collections,
  Vcl.Forms,
  Vcl.Controls,
  Vcl.Menus,
  Vcl.Dialogs,
  mormot.core.base,
  mormot.core.variants,
  rad.formstate.core,
  rad.formstate.store,
  rad.formstate.component,
  rad.desktop.core,
  rad.desktop.commands,
  rad.commands,
  rad.desktop.view,
  rad.desktop.theme,
  Vcl.Graphics,
  cxLookAndFeels,
  cxLookAndFeelPainters,
  dxCoreGraphics,
  dxSkinsCore,
  dxSkinWXI,
  dxSkinOffice2019Black,
  rad.desktop.picker,
  rad.desktop.appearance,
  rad.desktop.color,
  rad.desktop.dialogs,
  cxGraphics,
  dxGDIPlusClasses,
  // After dxGDIPlusClasses: it declares FontStyleBold with another type.
  Winapi.GDIPAPI,
  Winapi.GDIPOBJ,
  rad.desktop;

type
  TRanList = class
  public
    Ran: TList<string>;
    constructor Create;
    destructor Destroy; override;
  end;

  [TestFixture]
  TDesktopViewTests = class
  private
    FForm: TForm;
    FView: TRADDesktopView;
    FCmds: TRADCommands;
    FWidgets: TRadDeskWidgets;
    FRan: TRanList;
    FChanges: Integer;
    FDenied: string;
    FMenuHit: TRadDeskHitKind;
    FSkinName: string;
    FNativeStyle: Boolean;
    FAppError: string;
    procedure AppException(Sender: TObject; E: Exception);
    procedure AllowCmd(Sender: TObject; const AId: string; var AAllowed: Boolean);
    procedure MenuShown(Sender: TObject; const AHit: TRadDeskHit; const AScreenPoint: TPoint;
      var AHandled: Boolean);
    procedure ViewChanged(Sender: TObject);
    procedure MenuStop(Sender: TObject);
    procedure SendAsked(Sender: TObject; AItem: TRadDeskItem);
    procedure PrepareItemMenu(AMenus: TRadDeskMenus; const ATarget: string);
    procedure ConfirmYes(Sender: TObject; const AMessage: string; var AConfirmed: Boolean);
    procedure Seed;
    function TileOf(const ATarget: string): TRadDeskTileView;
    procedure Click(const P: TPoint);
    procedure DoubleClick(const P: TPoint);
    procedure Drag(const AFrom, ATo: TPoint);
  public
    [Setup] procedure Setup;
    [TearDown] procedure TearDown;
    [Test] procedure Arrange_GroupsDoNotOverlap_TilesInsideGroups;
    [Test] procedure HitTest_TileTitleBodyDesktop;
    [Test] procedure Click_ExecutesCommand;
    [Test] procedure Click_DoubleByDefault_SingleClickSetting;
    [Test] procedure Files_CaptionStateIconOpen;
    [Test] procedure DropFiles_FromExplorer_GroupDesktopLocked;
    [Test] procedure Menus_FileEntries_StreamFromDfm;
    [Test] procedure Menus_ItemActsOnSelection;
    [Test] procedure Undo_RedoResetAndDepth;
    [Test] procedure Select_CtrlClickLassoEsc_DeleteMany;
    [Test] procedure Delete_WhileDragging_IsIgnored;
    [Test] procedure DragMany_ToDesktopKeepsOrder_ThenIntoGroup;
    [Test] procedure Files_PortablePath_RevealArgs;
    [Test] procedure Frequent_GroupFromUsage;
    [Test] procedure AlignIcons_OneColumnInReadingOrder;
    [Test] procedure AlignIcons_RowsAndSelectedOnly;
    [Test] procedure Icons_SvgScaled_BitmapNative_SizeSettings;
    [Test] procedure Shortcut_LargeTile_BiggerIcon_AlsoAsLooseIcon;
    [Test] procedure Caption_WholeLinesOnly;
    [Test] procedure Denied_Hidden_Missing_Broken;
    [Test] procedure DragItem_ToOtherGroup_Moves;
    [Test] procedure DropMenuItem_OnGroupAndDesktop_AddsShortcut;
    [Test] procedure DragItem_ToDesktop_CreatesGroup;
    [Test] procedure DragGroup_OntoAnother_NoOverlapLeft;
    [Test] procedure Locked_NoDrag;
    [Test] procedure Keyboard_ArrowsAndEnter;
    [Test] procedure Keyboard_TypeToFind;
    [Test] procedure Keyboard_ContextMenu_NoFocus_OpensDesktopMenu;
    [Test] procedure Folder_ClickOpens_EscCloses;
    [Test] procedure Collapse_ShrinksGroup;
    [Test] procedure Widget_ErrorStaysOnTile;
    [Test] procedure Snapshot_WritesPng;
    [Test] procedure Wall_ThemeFlat_OneColourOfTheTheme;
    [Test] procedure Fonts_SizeScalesText_UnknownFontFallsBack;
    [Test] procedure Gallery_SkinColoursInBothRows;
    [Test] procedure Appearance_FontAndFlatWall_LoadRead;
    [Test] procedure Dpi_TilesScale;
    [Test] procedure Narrow_GroupsStayVisible_StoredCellKept;
    [Test] procedure Reduced_InRemoteOrForced;
    [Test] procedure Perf_200Tiles_SceneAndOverlay;
    [Test] procedure LooseShortcuts_AreIconGroups;
    [Test] procedure Icon_DropOnIcon_MakesFolder;
    [Test] procedure Icon_DragToDesktop_MovesWithoutNewGroup;
    [Test] procedure Item_DraggedOutOfIcon_RemovesEmptyIcon;
    [Test] procedure Group_Drag_GhostAndTargetPainted;
    [Test] procedure Hover_ShowsFullCaptionAsHint;
    [Test] procedure Hover_ResetLayout_IsCleared;
    [Test] procedure Settings_CellSize_ScalesTiles;
    [Test] procedure Background_BadPicture_FallsBackToTheme;
    [Test] procedure Picture_Place_Modes;
    [Test] procedure Dither_SameSeedSamePixels;
    [Test] procedure SkinColor_NoSkin_UsesDevExpressFallback;
    [Test] procedure SkinColor_Skin_ComesFromPalette;
    [Test] procedure PaletteColors_NoSkinEmpty_WXIMatchesPalette;
    [Test] procedure SkinTheme_FollowsSkinChangeLive;
    [Test] procedure SkinTheme_SurfacesAreTheSkinsOwn_NoAccentTint;
    [Test] procedure GroupColorName_FollowsSkinChangeLive;
    [Test] procedure Widget_TimerRefreshAfterDue_NoOverflow;
    [Test] procedure ThemeKind_DefaultFollowsSkin;
    [Test] procedure Picker_CategoryChecksAll_SearchKeepsChecks;
    [Test] procedure Appearance_LegacySkinValue_ShowsDefault;
    [Test] procedure ColorForm_SkinColorStoredByName;
    [Test] procedure Palette_Json_RoundTrip_OnlySetRoles;
    [Test] procedure Palette_Empty_LeavesThemeAlone_SetRoleKeepsAlpha;
    [Test] procedure Palette_LoadFromTheme_ApplyTo_Reproduces;
    [Test] procedure Custom_DeveloperPalette_ThenUserPaletteWins;
    [Test] procedure PaletteForm_EditRow_ChangesPalette;
    [Test] procedure Appearance_CustomItem_IsThemeThree;
    [Test] procedure Appearance_PresetsAndTemplates;
    [Test] procedure Palette_Values_CompactAndOlderShorter;
    [Test] procedure Appearance_TabOrder_FollowsLayout;
    [Test] procedure SearchPopup_NearRightEdge_StaysOnMonitor;
  end;

  [TestFixture]
  TDesktopStoreTests = class
  private
    FRoot: string;
    FStorage: TRadAppStorage;
    FDesk: TRadDeskStore;
    function NewDesktopForm(AListed: Boolean; out AView: TRADDesktopView;
      out AStore: TRadPropertiesStore): TForm;
    function UserSection: IDocDict;
  public
    [Setup] procedure Setup;
    [TearDown] procedure TearDown;
    [Test] procedure Combine_NothingSaved_FalseAndEmpty;
    [Test] procedure SaveBase_VersionGrows_UserWithoutLayoutGetsBase;
    [Test] procedure Combine_MergesNewBaseIntoUser;
    [Test] procedure View_ListedInStore_UserLayoutInFormRecord;
    [Test] procedure View_Reset_ShowsBaseAndDropsSection;
    [Test] procedure View_SaveAsBase_IsSharedByAnotherUser;
    [Test] procedure View_OldUserRecord_MovesIntoTheFormRecord;
    [Test] procedure View_NotListed_SavesNothing;
    [Test] procedure View_OwnWidgets_HaveTheClock;
    [Test] procedure PageScope_LayersApartFromTheDesktop;
  end;

implementation

uses
  System.Math,
  Vcl.Imaging.pngimage,
  dxCore,
  cxLabel,
  rad.search.core,
  rad.search;

// Average colour of a 9 x 9 block of a snapshot: the wallpaper is dithered by +-2 per channel.
function AverageAt(AView: TRADDesktopView; X, Y: Integer): TColor;
var
  LFile: string;
  LPng: TPngImage;
  LBmp: TBitmap;
  I, J: Integer;
  R, G, B: Integer;
  C: TColor;
begin
  LFile := TPath.Combine(TPath.GetTempPath, 'raddesk_wall.png');
  AView.SaveSnapshot(LFile);
  LPng := TPngImage.Create;
  try
    LPng.LoadFromFile(LFile);
    LBmp := TBitmap.Create;
    try
      LBmp.Assign(LPng);
      R := 0;
      G := 0;
      B := 0;
      for I := -4 to 4 do
        for J := -4 to 4 do
        begin
          C := LBmp.Canvas.Pixels[X + I, Y + J];
          Inc(R, GetRValue(C));
          Inc(G, GetGValue(C));
          Inc(B, GetBValue(C));
        end;
      Result := RGB(R div 81, G div 81, B div 81);
    finally
      LBmp.Free;
    end;
  finally
    LPng.Free;
  end;
  TFile.Delete(LFile);
end;

function ColorGap(A, B: TColor): Integer;
begin
  Result := Abs(GetRValue(A) - GetRValue(B)) + Abs(GetGValue(A) - GetGValue(B)) + Abs(GetBValue(A) - GetBValue(B));
end;

// Pixels of AColor (within a tolerance) on the row at AY between AX0 and AX1 of a snapshot.
function CountOnRow(AView: TRADDesktopView; AY, AX0, AX1: Integer; AColor: TColor): Integer;
var
  LFile: string;
  LPng: TPngImage;
  LBmp: TBitmap;
  X: Integer;
begin
  Result := 0;
  LFile := TPath.Combine(TPath.GetTempPath, 'raddesk_icons.png');
  AView.SaveSnapshot(LFile);
  LPng := TPngImage.Create;
  try
    LPng.LoadFromFile(LFile);
    LBmp := TBitmap.Create;
    try
      LBmp.Assign(LPng);
      for X := AX0 to AX1 do
        if ColorGap(LBmp.Canvas.Pixels[X, AY], AColor) < 120 then
          Inc(Result);
    finally
      LBmp.Free;
    end;
  finally
    LPng.Free;
  end;
  TFile.Delete(LFile);
end;

// A 16x16 TcxImageList: 0 = a red SVG square (vector), 1 = a blue bitmap square.
function NewIconList(AOwner: TComponent): TcxImageList;
var
  LSvg: TdxSmartImage;
  LStream: TStringStream;
  LBmp: TBitmap;
begin
  Result := TcxImageList.Create(AOwner);
  Result.SetSize(16, 16);
  LSvg := TdxSmartImage.Create;
  try
    LStream := TStringStream.Create('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16">' +
      '<rect width="16" height="16" fill="#FF0000"/></svg>', TEncoding.UTF8);
    try
      LSvg.LoadFromStream(LStream);
    finally
      LStream.Free;
    end;
    Result.Add(LSvg);
  finally
    LSvg.Free;
  end;
  LBmp := TBitmap.Create;
  try
    LBmp.PixelFormat := pf32bit;
    LBmp.SetSize(16, 16);
    LBmp.Canvas.Brush.Color := clBlue;
    LBmp.Canvas.FillRect(Rect(0, 0, 16, 16));
    Result.Add(LBmp, nil);
  finally
    LBmp.Free;
  end;
end;

procedure UseSkin(const ASkin: string);
begin
  RootLookAndFeel.NativeStyle := False;
  RootLookAndFeel.SkinName := ASkin;
end;

type
  TViewAccess = class(TRADDesktopView);

  TListSource = class(TInterfacedObject, IRadDeskCommandSource)
  private
    FRan: TRanList;
  public
    constructor Create(ARan: TRanList);
    function Prefix: string;
    procedure Enumerate(AList: TList<TRadDeskCommandInfo>);
    function Find(const AName: string; out AInfo: TRadDeskCommandInfo): Boolean;
    function Execute(const AName: string): Boolean;
  end;

const
  CNames: array[0..5] of string = ('Fatura', 'Irsaliye', 'Kasa', 'Banka', 'Cek', 'Senet');

// Image index of a test command: its place in CNames (an image list may hold only the first few).
function IndexOfName(const AName: string): Integer;
begin
  for Result := 0 to High(CNames) do
    if CNames[Result] = AName then
      Exit;
  Result := -1;
end;

constructor TRanList.Create;
begin
  inherited Create;
  Ran := TList<string>.Create;
end;

destructor TRanList.Destroy;
begin
  Ran.Free;
  inherited Destroy;
end;

constructor TListSource.Create(ARan: TRanList);
begin
  inherited Create;
  FRan := ARan;
end;

function TListSource.Prefix: string;
begin
  Result := 't';
end;

procedure TListSource.Enumerate(AList: TList<TRadDeskCommandInfo>);
var
  LName: string;
begin
  for LName in CNames do
    AList.Add(TRadDeskCommandInfo.Make('t:' + LName, LName, 'Test', IndexOfName(LName)));
end;

function TListSource.Find(const AName: string; out AInfo: TRadDeskCommandInfo): Boolean;
var
  LName: string;
begin
  for LName in CNames do
    if SameText(LName, AName) then
    begin
      AInfo := TRadDeskCommandInfo.Make('t:' + LName, LName, 'Test', IndexOfName(LName));
      Exit(True);
    end;
  Result := False;
end;

function TListSource.Execute(const AName: string): Boolean;
begin
  FRan.Ran.Add(AName);
  Result := True;
end;

{ TDesktopViewTests }

procedure TDesktopViewTests.ViewChanged(Sender: TObject);
begin
  Inc(FChanges);
end;

procedure TDesktopViewTests.ConfirmYes(Sender: TObject; const AMessage: string; var AConfirmed: Boolean);
begin
  AConfirmed := True;
end;

procedure TDesktopViewTests.AppException(Sender: TObject; E: Exception);
begin
  // An exception in a timer or paint handler would open a dialog and hang the run; record it instead.
  FAppError := E.ClassName + ': ' + E.Message + Format(' @ %p', [ExceptAddr]);
end;

procedure TDesktopViewTests.AllowCmd(Sender: TObject; const AId: string; var AAllowed: Boolean);
begin
  AAllowed := AId <> FDenied;
end;

procedure TDesktopViewTests.Setup;
begin
  FAppError := '';
  Application.OnException := AppException;
  FSkinName := RootLookAndFeel.SkinName;
  FNativeStyle := RootLookAndFeel.NativeStyle;
  FRan := TRanList.Create;
  FCmds := TRADCommands.Create(nil);
  FCmds.AddSource(TListSource.Create(FRan));
  FDenied := '';
  FCmds.OnAllow := AllowCmd;
  FWidgets := TRadDeskWidgets.Create;
  FForm := TForm.CreateNew(nil);
  FForm.SetBounds(0, 0, 1200, 800);
  FForm.Position := poDesigned;
  FView := TRADDesktopView.Create(FForm);
  FView.Parent := FForm;
  FView.Align := alClient;
  FView.Effects := deFull;
  FView.Commands := FCmds;
  FView.Widgets := FWidgets;
  FView.OnChange := ViewChanged;
  FView.OnConfirm := ConfirmYes;
  FChanges := 0;
  Seed;
  FForm.Show;
  Application.ProcessMessages;
end;

procedure TDesktopViewTests.TearDown;
begin
  FForm.Free;
  FWidgets.Free;
  FCmds.Free;
  FRan.Free;
  RootLookAndFeel.SkinName := FSkinName;
  RootLookAndFeel.NativeStyle := FNativeStyle;
  Application.OnException := nil;
end;

procedure TDesktopViewTests.Seed;
var
  G: TRadDeskGroup;
begin
  G := FView.Layout.AddGroup('A');
  G.Items.Add(TRadDeskItem.Create(dkShortcut, 't:Fatura', 'a1'));
  G.Items.Add(TRadDeskItem.Create(dkShortcut, 't:Irsaliye', 'a2'));
  G.Items.Add(TRadDeskItem.Create(dkShortcut, 't:Kasa', 'a3'));
  G := FView.Layout.AddGroup('B');
  G.Col := 10;
  G.Items.Add(TRadDeskItem.Create(dkShortcut, 't:Banka', 'b1'));
  G.Items.Add(TRadDeskItem.Create(dkShortcut, 't:Yok', 'b2'));
  G := FView.Layout.AddGroup('K', gsFolder);
  G.Col := 20;
  G.Items.Add(TRadDeskItem.Create(dkShortcut, 't:Cek', 'k1'));
  FView.Rebuild;
end;

function TDesktopViewTests.TileOf(const ATarget: string): TRadDeskTileView;
var
  LTile: TRadDeskTileView;
begin
  FView.HitTest(Point(0, 0));
  for LTile in FView.Tiles do
    if LTile.Item.Target = ATarget then
      Exit(LTile);
  raise EAssertionFailed.Create('tile not found: ' + ATarget);
end;

procedure ClickAt(AView: TControl; const P: TPoint);
begin
  AView.Perform(WM_LBUTTONDOWN, MK_LBUTTON, MakeLParam(P.X, P.Y));
  AView.Perform(WM_LBUTTONUP, 0, MakeLParam(P.X, P.Y));
end;

// What Windows sends for a double click: down, up, double-click down, up.
procedure DoubleClickAt(AView: TControl; const P: TPoint);
begin
  ClickAt(AView, P);
  AView.Perform(WM_LBUTTONDBLCLK, MK_LBUTTON, MakeLParam(P.X, P.Y));
  AView.Perform(WM_LBUTTONUP, 0, MakeLParam(P.X, P.Y));
end;

procedure TDesktopViewTests.Click(const P: TPoint);
begin
  ClickAt(FView, P);
end;

procedure TDesktopViewTests.DoubleClick(const P: TPoint);
begin
  DoubleClickAt(FView, P);
end;

procedure TDesktopViewTests.Drag(const AFrom, ATo: TPoint);
begin
  FView.Perform(WM_LBUTTONDOWN, MK_LBUTTON, MakeLParam(AFrom.X, AFrom.Y));
  FView.Perform(WM_MOUSEMOVE, MK_LBUTTON, MakeLParam(AFrom.X + 20, AFrom.Y + 20));
  FView.Perform(WM_MOUSEMOVE, MK_LBUTTON, MakeLParam(ATo.X, ATo.Y));
  FView.Perform(WM_LBUTTONUP, 0, MakeLParam(ATo.X, ATo.Y));
end;

procedure TDesktopViewTests.Arrange_GroupsDoNotOverlap_TilesInsideGroups;
var
  LGroups: TArray<TRadDeskGroupView>;
  LTile: TRadDeskTileView;
  LView: TRadDeskGroupView;
  I, J: Integer;
  LDummy: TRect;
begin
  FView.HitTest(Point(0, 0));
  LGroups := FView.GroupViews;
  Assert.AreEqual(3, Integer(Length(LGroups)));
  for I := 0 to High(LGroups) do
    for J := I + 1 to High(LGroups) do
      Assert.IsFalse(IntersectRect(LDummy, LGroups[I].Rect, LGroups[J].Rect));
  for LTile in FView.Tiles do
    for LView in LGroups do
      if LView.Group = LTile.Group then
        Assert.IsTrue(LView.Rect.Contains(LTile.Rect), LTile.Item.Id + ' outside its group');
end;

procedure TDesktopViewTests.HitTest_TileTitleBodyDesktop;
var
  LView: TRadDeskGroupView;
begin
  Assert.IsTrue(FView.HitTest(TileOf('t:Fatura').Rect.CenterPoint).Kind = hkItem);
  LView := FView.GroupViews[0];
  Assert.IsTrue(FView.HitTest(LView.TitleRect.CenterPoint).Kind = hkGroupTitle);
  Assert.IsTrue(FView.HitTest(Point(LView.Rect.Left + 4, LView.Rect.Bottom - 30)).Kind = hkGroupBody);
  Assert.IsTrue(FView.HitTest(Point(FView.ClientWidth - 5, FView.ClientHeight - 5)).Kind = hkDesktop);
  Assert.IsTrue(FView.HitTest(FView.GroupViews[2].Rect.CenterPoint).Kind = hkFolder);
end;

type
  TOpenRecorder = class(TRADDesktopView)
  protected
    function OpenFile(const APath: string): Boolean; override;
    function RevealFile(const APath: string): Boolean; override;
  public
    Opened: TArray<string>;
    Revealed: TArray<string>;
  end;

function TOpenRecorder.OpenFile(const APath: string): Boolean;
begin
  Opened := Opened + [APath];
  Result := True;
end;

function TOpenRecorder.RevealFile(const APath: string): Boolean;
begin
  Revealed := Revealed + [APath];
  Result := True;
end;

procedure CtrlClickAt(AView: TControl; const P: TPoint);
begin
  AView.Perform(WM_LBUTTONDOWN, MK_LBUTTON or MK_CONTROL, MakeLParam(P.X, P.Y));
  AView.Perform(WM_LBUTTONUP, MK_CONTROL, MakeLParam(P.X, P.Y));
end;

function IconGroups(ALayout: TRadDeskLayout): Integer;
var
  G: TRadDeskGroup;
begin
  Result := 0;
  for G in ALayout.Groups do
    if G.Style = gsIcon then
      Inc(Result);
end;

function IconOf(ALayout: TRadDeskLayout; const AItemId: string): TRadDeskGroup;
var
  LIndex: Integer;
begin
  Result := ALayout.GroupOfItem(AItemId, LIndex);
  if not Assigned(Result) or (Result.Style <> gsIcon) then
    raise EAssertionFailed.Create('not an icon: ' + AItemId);
end;

function NewTempDir: string;
begin
  Result := TPath.Combine(TPath.GetTempPath, 'rad_desk_files_' + TPath.GetGUIDFileName);
  ForceDirectories(Result);
end;

function FileTile(AView: TRADDesktopView; const APath: string): TRadDeskTileView;
var
  LTile: TRadDeskTileView;
begin
  AView.HitTest(Point(0, 0));
  for LTile in AView.Tiles do
    if TRadDeskFiles.Expand(LTile.Item.Target) = APath then
      Exit(LTile);
  raise EAssertionFailed.Create('file tile not found: ' + APath);
end;

// An HDROP as Explorer builds it: DROPFILES header, then the wide paths, double #0 at the end.
function MakeHDrop(const APaths: array of string; const APoint: TPoint): HDROP;
var
  LList, LPath: string;
  LMem: HGLOBAL;
  LDrop: PDropFiles;
begin
  LList := '';
  for LPath in APaths do
    LList := LList + LPath + #0;
  LList := LList + #0;
  LMem := GlobalAlloc(GMEM_MOVEABLE or GMEM_ZEROINIT, SizeOf(TDropFiles) + Length(LList) * SizeOf(Char));
  LDrop := GlobalLock(LMem);
  try
    LDrop^.pFiles := SizeOf(TDropFiles);
    LDrop^.pt := APoint;
    LDrop^.fWide := True;
    Move(PChar(LList)^, (PByte(LDrop) + SizeOf(TDropFiles))^, Length(LList) * SizeOf(Char));
  finally
    GlobalUnlock(LMem);
  end;
  Result := HDROP(LMem);
end;

procedure TDesktopViewTests.Click_DoubleByDefault_SingleClickSetting;
var
  S: TRadDeskSettings;
begin
  Click(TileOf('t:Kasa').Rect.CenterPoint);
  Assert.AreEqual(0, FRan.Ran.Count, 'one click only selects, as on the Windows desktop');
  Assert.AreEqual('t:Kasa', FView.FocusedItem.Target);
  DoubleClick(TileOf('t:Kasa').Rect.CenterPoint);
  Assert.AreEqual(1, FRan.Ran.Count, 'a double click opens it once');
  S := FView.Layout.Settings;
  S.SingleClick := True;
  FView.ApplySettings(S);
  Click(TileOf('t:Fatura').Rect.CenterPoint);
  Assert.AreEqual(2, FRan.Ran.Count, 'SingleClick: one click opens');
  DoubleClick(TileOf('t:Fatura').Rect.CenterPoint);
  Assert.AreEqual(3, FRan.Ran.Count, 'SingleClick: the second press of a double click does not open it again');
end;

procedure TDesktopViewTests.Files_CaptionStateIconOpen;
var
  LDir, LFile, LFolder, LGone: string;
  LView: TOpenRecorder;
  LTile: TRadDeskTileView;
  LFiles: TRadDeskFiles;
  LSize: Integer;
begin
  LDir := NewTempDir;
  try
    LFile := TPath.Combine(LDir, 'Rapor 2026.txt');
    TFile.WriteAllText(LFile, 'x');
    LFolder := TPath.Combine(LDir, 'Arsiv v1.2');
    ForceDirectories(LFolder);
    LGone := TPath.Combine(LDir, 'Yok.pdf');
    LView := TOpenRecorder.Create(FForm);
    try
      LView.Parent := FForm;
      LView.Align := alClient;
      LView.AddLooseFiles([LFile, LFolder, LGone], Point(0, 0));
      Assert.AreEqual(3, LView.Layout.Groups.Count, 'loose files are icon groups');
      LTile := FileTile(LView, LFile);
      Assert.AreEqual('Rapor 2026', LTile.Caption, 'the extension is hidden, as in Explorer');
      Assert.IsTrue(LTile.State = crOk);
      Assert.IsTrue(LTile.Group.Style = gsIcon);
      Assert.AreEqual('Arsiv v1.2', FileTile(LView, LFolder).Caption, 'a folder keeps its whole name');
      Assert.IsTrue(FileTile(LView, LGone).State = crMissing);
      ClickAt(LView, LTile.Rect.CenterPoint);
      Assert.AreEqual(0, Integer(Length(LView.Opened)));
      DoubleClickAt(LView, FileTile(LView, LFile).Rect.CenterPoint);
      Assert.AreEqual(1, Integer(Length(LView.Opened)));
      Assert.AreEqual(LFile, LView.Opened[0]);
      LView.AllowFiles := False;
      LView.HitTest(Point(0, 0));
      Assert.AreEqual(0, LView.Tiles.Count, 'AllowFiles False hides every file tile');
    finally
      LView.Free;
    end;
    LFiles := TRadDeskFiles.Create;
    try
      Assert.IsTrue(LFiles.Icon(LFile, 48, LSize) <> 0, 'the shell icon of the file');
      Assert.AreEqual(48, LSize);
      Assert.IsTrue(LFiles.Icon(LGone, 40, LSize) <> 0, 'a missing file still gets the icon of its type');
      Assert.AreEqual(32, LSize, 'the largest system size that fits, never stretched');
    finally
      LFiles.Free;
    end;
  finally
    TDirectory.Delete(LDir, True);
  end;
end;

procedure TDesktopViewTests.DropFiles_FromExplorer_GroupDesktopLocked;
var
  LDir, LFile: string;
  LGroups: Integer;
  LFree: TPoint;
begin
  LDir := NewTempDir;
  try
    LFile := TPath.Combine(LDir, 'Teklif.txt');
    TFile.WriteAllText(LFile, 'x');
    FView.HitTest(Point(0, 0));
    FView.Perform(WM_DROPFILES, WPARAM(MakeHDrop([LFile], FView.GroupViews[0].Rect.CenterPoint)), 0);
    Assert.IsTrue(FView.Layout.Groups[0].Items.Last.Kind = dkFile, 'dropped on a group: into the group');
    Assert.AreEqual(LFile, TRadDeskFiles.Expand(FView.Layout.Groups[0].Items.Last.Target));
    LGroups := FView.Layout.Groups.Count;
    LFree := Point(FView.ClientWidth - 300, FView.ClientHeight - 200);
    Assert.IsTrue(FView.HitTest(LFree).Kind = hkDesktop);
    FView.Perform(WM_DROPFILES, WPARAM(MakeHDrop([LFile, LFile], LFree)), 0);
    Assert.AreEqual(LGroups + 2, FView.Layout.Groups.Count, 'dropped on the desktop: one icon each');
    FView.Locked := True;
    FView.DropFiles([LFile], LFree);
    Assert.AreEqual(LGroups + 2, FView.Layout.Groups.Count, 'a locked desktop takes nothing');
  finally
    TDirectory.Delete(LDir, True);
  end;
end;

procedure TDesktopViewTests.Menus_FileEntries_StreamFromDfm;
var
  LMenus: TRadDeskMenus;
begin
  LMenus := TRadDeskMenus.Create(nil);
  try
    Assert.IsNotNull(LMenus.odFiles);
    Assert.IsTrue(fdoAllowMultiSelect in LMenus.odFiles.Options);
    Assert.IsTrue(LMenus.pmDesktop.Items.IndexOf(LMenus.miAddFile) >= 0);
    Assert.IsTrue(LMenus.pmGroup.Items.IndexOf(LMenus.miGroupFile) >= 0);
    Assert.AreEqual(5, LMenus.miAlignIcons.Count, 'top down, left right, separator, two for the selection');
    Assert.AreEqual(2, LMenus.miItemAlign.Count);
  finally
    LMenus.Free;
  end;
end;

procedure TDesktopViewTests.MenuStop(Sender: TObject);
begin
  Abort;
end;

procedure TDesktopViewTests.SendAsked(Sender: TObject; AItem: TRadDeskItem);
begin
end;

// Runs Popup up to the modal menu loop: the entries are prepared, nothing is shown.
procedure TDesktopViewTests.PrepareItemMenu(AMenus: TRadDeskMenus; const ATarget: string);
var
  LHit: TRadDeskHit;
begin
  LHit := TRadDeskHit.None;
  LHit.Kind := hkItem;
  LHit.Group := TileOf(ATarget).Group;
  LHit.Item := TileOf(ATarget).Item;
  AMenus.pmItem.OnPopup := MenuStop;
  try
    AMenus.Popup(FView, LHit, Point(0, 0));
  except
    on EAbort do
      ;
  end;
end;

procedure TDesktopViewTests.Menus_ItemActsOnSelection;
var
  LMenus: TRadDeskMenus;
begin
  FView.OnSendToDesktop := SendAsked;
  LMenus := TRadDeskMenus.Create(nil);
  try
    FView.SelectItems(['a1', 'a2']);
    PrepareItemMenu(LMenus, 't:Fatura');
    Assert.AreEqual('Seçilen 2 öğeyi masaüstüne gönder', LMenus.miItemSendDesk.Caption);
    LMenus.miSizeWide.Click;
    Assert.IsTrue(TileOf('t:Fatura').Item.Size = dsWide);
    Assert.IsTrue(TileOf('t:Irsaliye').Item.Size = dsWide, 'the whole selection is resized');
    Assert.IsTrue(TileOf('t:Kasa').Item.Size = dsSmall, 'the rest is not');
    Assert.AreEqual(1, FChanges, 'one change, one undo step');
    PrepareItemMenu(LMenus, 't:Kasa');
    Assert.AreEqual('Masaüstüne gönder', LMenus.miItemSendDesk.Caption, 'outside the selection: one tile');
    LMenus.miSizeLarge.Click;
    Assert.IsTrue(TileOf('t:Kasa').Item.Size = dsLarge);
    Assert.IsTrue(TileOf('t:Fatura').Item.Size = dsWide);
  finally
    LMenus.Free;
  end;
end;

procedure TDesktopViewTests.Undo_RedoResetAndDepth;
var
  LGroups, N, I: Integer;
begin
  FView.AddLooseShortcuts(['t:Senet'], Point(0, 14));
  FView.RemoveItem(FView.Layout.Groups[3].Items[0]);
  Assert.AreEqual(3, FView.Layout.Groups.Count, 'removing an icon''s only item removes the icon, not just the item');
  FView.ClearUndo;
  Assert.IsFalse(FView.CanUndo);
  FView.AddLooseShortcuts(['t:Senet'], Point(0, 14));
  FView.RemoveItem(FView.Layout.Groups[0].Items[0]);
  Assert.AreEqual('a2', FView.Layout.Groups[0].Items[0].Id);
  Assert.IsTrue(FView.Undo, 'the removal comes back');
  Assert.AreEqual('a1', FView.Layout.Groups[0].Items[0].Id);
  Assert.IsTrue(FView.Undo, 'the added icon goes');
  Assert.AreEqual(0, IconGroups(FView.Layout));
  Assert.IsFalse(FView.Undo, 'nothing before the history started');
  Assert.IsTrue(FView.Redo);
  Assert.AreEqual(1, IconGroups(FView.Layout));
  FView.AddLooseShortcuts(['t:Cek'], Point(4, 14));
  Assert.IsFalse(FView.CanRedo, 'a new change drops what was undone');
  LGroups := FView.Layout.Groups.Count;
  FView.DoResetLayout;
  Assert.AreEqual(0, FView.Layout.Groups.Count, 'no company layer here: reset empties');
  Assert.IsTrue(FView.Undo, 'a reset can be undone');
  Assert.AreEqual(LGroups, FView.Layout.Groups.Count);
  FView.ClearUndo;
  for I := 1 to 25 do
    FView.AddLooseShortcuts(['t:Senet'], Point(0, 14 + 2 * I));
  N := 0;
  while FView.Undo do
    Inc(N);
  Assert.AreEqual(20, N, 'the history keeps the last 20 steps');
  FView.AddLooseShortcuts(['t:Senet'], Point(0, 14));
  FView.Locked := True;
  Assert.IsFalse(FView.Undo, 'a locked desktop does not change');
end;

procedure TDesktopViewTests.Select_CtrlClickLassoEsc_DeleteMany;
var
  LStart: TPoint;
begin
  Click(TileOf('t:Fatura').Rect.CenterPoint);
  CtrlClickAt(FView, TileOf('t:Kasa').Rect.CenterPoint);
  Assert.AreEqual(2, Integer(Length(FView.SelectedItems)), 'Ctrl+click adds');
  Assert.AreEqual(0, FRan.Ran.Count, 'Ctrl+click never opens');
  CtrlClickAt(FView, TileOf('t:Kasa').Rect.CenterPoint);
  Assert.IsFalse(FView.IsSelected('a3'), 'and takes out again');
  Click(TileOf('t:Kasa').Rect.CenterPoint);
  Assert.AreEqual(1, Integer(Length(FView.SelectedItems)), 'a plain click selects one');
  LStart := Point(3, 3);
  Assert.IsTrue(FView.HitTest(LStart).Kind = hkDesktop);
  Drag(LStart, TileOf('t:Irsaliye').Rect.CenterPoint);
  Assert.IsTrue(FView.IsSelected('a1') and FView.IsSelected('a2'), 'the frame selects what it touches');
  Assert.IsFalse(FView.IsSelected('a3'));
  Assert.IsTrue(FView.LassoRect.IsEmpty, 'the frame goes when the button is up');
  Assert.AreEqual(0, FChanges, 'selecting does not change the layout');
  FView.Perform(WM_KEYDOWN, VK_ESCAPE, 0);
  Assert.AreEqual(0, Integer(Length(FView.SelectedItems)), 'Esc clears');
  FView.SelectItems(['a1', 'a2']);
  FView.Perform(WM_KEYDOWN, VK_DELETE, 0);
  Assert.AreEqual(1, FView.Layout.Groups[0].Items.Count, 'Delete removes the whole selection');
  Assert.AreEqual(1, FChanges, 'in one step');
  FView.SelectAll;
  Assert.AreEqual(FView.Tiles.Count, Integer(Length(FView.SelectedItems)));
end;

procedure TDesktopViewTests.Delete_WhileDragging_IsIgnored;
var
  LFrom, LTo: TPoint;
  LCount: Integer;
begin
  // Delete freed the dragged tile while the button was still down; the drop then read the freed item.
  LCount := FView.Tiles.Count;
  LFrom := TileOf('t:Fatura').Rect.CenterPoint;
  LTo := Point(LFrom.X + 120, LFrom.Y + 90);
  // Button down, no move yet: the release reads FPress.Item (SameHit, SetSelection, ClickHit).
  FView.Perform(WM_LBUTTONDOWN, MK_LBUTTON, MakeLParam(LFrom.X, LFrom.Y));
  FView.Perform(WM_KEYDOWN, VK_DELETE, 0);
  Assert.AreEqual(LCount, FView.Tiles.Count, 'Delete while the button is down removes nothing');
  Assert.AreEqual(0, FChanges, 'and changes nothing');
  FView.Perform(WM_LBUTTONUP, 0, MakeLParam(LFrom.X, LFrom.Y));
  // A drag too.
  FView.Perform(WM_LBUTTONDOWN, MK_LBUTTON, MakeLParam(LFrom.X, LFrom.Y));
  FView.Perform(WM_MOUSEMOVE, MK_LBUTTON, MakeLParam(LFrom.X + 20, LFrom.Y + 20));
  FView.Perform(WM_KEYDOWN, VK_DELETE, 0);
  Assert.AreEqual(0, FChanges, 'Delete during a drag changes nothing');
  FView.Perform(WM_MOUSEMOVE, MK_LBUTTON, MakeLParam(LTo.X, LTo.Y));
  FView.Perform(WM_LBUTTONUP, 0, MakeLParam(LTo.X, LTo.Y));
end;

procedure TDesktopViewTests.DragMany_ToDesktopKeepsOrder_ThenIntoGroup;
var
  LFree: TPoint;
  LBefore: Integer;
begin
  Click(TileOf('t:Fatura').Rect.CenterPoint);
  CtrlClickAt(FView, TileOf('t:Kasa').Rect.CenterPoint);
  LFree := Point(FView.ClientWidth - 400, FView.ClientHeight - 200);
  Assert.IsTrue(FView.HitTest(LFree).Kind = hkDesktop);
  Drag(TileOf('t:Kasa').Rect.CenterPoint, LFree);
  Assert.AreEqual(2, IconGroups(FView.Layout), 'both left the box as icons');
  Assert.AreEqual(1, FView.Layout.Groups[0].Items.Count);
  Assert.IsTrue(IconOf(FView.Layout, 'a1').Col < IconOf(FView.Layout, 'a3').Col, 'they keep their order');
  Assert.AreEqual(1, FChanges, 'one step');
  LBefore := FView.Layout.Groups[1].Items.Count;
  FView.HitTest(Point(0, 0));
  Drag(TileOf('t:Kasa').Rect.CenterPoint, FView.GroupViews[1].TitleRect.CenterPoint);
  Assert.AreEqual(LBefore + 2, FView.Layout.Groups[1].Items.Count, 'both went into group B');
  Assert.AreEqual(0, IconGroups(FView.Layout), 'no empty icon is left behind');
  Assert.IsTrue(FView.Undo);
  Assert.AreEqual(2, IconGroups(FView.Layout), 'undo puts them back on the desktop');
end;

procedure TDesktopViewTests.Files_PortablePath_RevealArgs;
var
  LProfile, LPath, LDir, LFile: string;
  LView: TOpenRecorder;
begin
  LProfile := ExcludeTrailingPathDelimiter(GetEnvironmentVariable('USERPROFILE'));
  LPath := LProfile + '\Desktop\Satış.xlsx';
  Assert.AreEqual('%USERPROFILE%\Desktop\Satış.xlsx', TRadDeskFiles.Portable(LPath));
  Assert.AreEqual(LPath, TRadDeskFiles.Expand(TRadDeskFiles.Portable(LPath)));
  Assert.AreEqual(LProfile + 'x\a.txt', TRadDeskFiles.Portable(LProfile + 'x\a.txt'), 'whole folder names only');
  Assert.AreEqual('D:\Rapor\a.pdf', TRadDeskFiles.Portable('D:\Rapor\a.pdf'));
  LDir := NewTempDir;
  try
    LFile := TPath.Combine(LDir, 'a.txt');
    TFile.WriteAllText(LFile, 'x');
    Assert.AreEqual('/select,"' + LFile + '"', TRadDeskFiles.ExplorerArgs(LFile));
    Assert.AreEqual('"' + LDir + '"', TRadDeskFiles.ExplorerArgs(TPath.Combine(LDir, 'yok\b.txt')),
      'a missing file opens its nearest existing folder');
  finally
    TDirectory.Delete(LDir, True);
  end;
  LView := TOpenRecorder.Create(FForm);
  try
    LView.Parent := FForm;
    LView.AddLooseFiles([LPath], Point(0, 0));
    Assert.AreEqual('%USERPROFILE%\Desktop\Satış.xlsx', LView.Layout.Groups[0].Items[0].Target,
      'stored portable, so it works on the user''s other machines');
    Assert.IsTrue(LView.RevealItem(LView.Layout.Groups[0].Items[0]));
    Assert.AreEqual(LPath, LView.Revealed[0], 'revealed with the variable expanded');
  finally
    LView.Free;
  end;
end;

procedure TDesktopViewTests.Frequent_GroupFromUsage;
var
  G: TRadDeskGroup;
begin
  Assert.IsNull(FView.AddFrequent(Point(0, 20)), 'nothing used yet');
  DoubleClick(TileOf('t:Kasa').Rect.CenterPoint);
  DoubleClick(TileOf('t:Kasa').Rect.CenterPoint);
  DoubleClick(TileOf('t:Fatura').Rect.CenterPoint);
  G := FView.AddFrequent(Point(0, 20));
  Assert.IsNotNull(G);
  Assert.AreEqual('Sık kullanılanlar', G.Title);
  Assert.AreEqual(2, G.Items.Count);
  Assert.AreEqual('t:Kasa', G.Items[0].Target, 'most used first');
  Assert.AreEqual('t:Fatura', G.Items[1].Target);
end;

procedure TDesktopViewTests.AlignIcons_OneColumnInReadingOrder;
var
  LLeft, LRight: TRadDeskGroup;
begin
  FView.AddLooseShortcuts(['t:Senet'], Point(15, 13));
  FView.AddLooseShortcuts(['t:Cek'], Point(19, 11));
  LLeft := FView.Layout.Groups[3];
  LRight := FView.Layout.Groups[4];
  Assert.IsTrue(LLeft.Col < LRight.Col);
  FView.AlignIcons;
  Assert.AreEqual(LLeft.Col, LRight.Col, 'one column');
  Assert.AreEqual(0, LLeft.Col mod 2, 'on even cells');
  Assert.AreEqual(0, LLeft.Row mod 2);
  Assert.AreEqual(LLeft.Row + RAD_DESK_TILE_CELLS, LRight.Row, 'the one further left comes first, right below');
end;

procedure TDesktopViewTests.AlignIcons_RowsAndSelectedOnly;
var
  LA, LB, LC: TRadDeskGroup;
  LCol, LRow: Integer;
begin
  FView.AddLooseShortcuts(['t:Senet'], Point(15, 13));
  FView.AddLooseShortcuts(['t:Cek'], Point(19, 11));
  FView.AddLooseShortcuts(['t:Kasa'], Point(13, 9));
  LA := FView.Layout.Groups[3];
  LB := FView.Layout.Groups[4];
  LC := FView.Layout.Groups[5];
  FView.AlignIcons(ioLeftRight);
  Assert.AreEqual(LC.Row, LB.Row, 'one row');
  Assert.AreEqual(LC.Row, LA.Row);
  Assert.AreEqual(LC.Col + RAD_DESK_TILE_CELLS, LB.Col, 'the topmost first, then right');
  Assert.AreEqual(LB.Col + RAD_DESK_TILE_CELLS, LA.Col);
  // The right-most one is left out: aligning everything would put it under the other two.
  LCol := LA.Col;
  LRow := LA.Row;
  FView.SelectItems([LC.Items[0].Id, LB.Items[0].Id]);
  Assert.AreEqual(2, FView.SelectedIconCount);
  FView.AlignIcons(ioTopDown, True);
  Assert.AreEqual(LCol, LA.Col, 'an icon outside the selection stays');
  Assert.AreEqual(LRow, LA.Row);
  Assert.AreEqual(LC.Col, LB.Col, 'the selected two form a column');
  Assert.AreEqual(LC.Row + RAD_DESK_TILE_CELLS, LB.Row);
end;

function IconWidth(AView: TRADDesktopView; const ATile: TRadDeskTileView; AColor: TColor): Integer;
begin
  // A row a few pixels below the icon's top edge, across the whole tile.
  Result := CountOnRow(AView, ATile.Rect.Top + 10, ATile.Rect.Left, ATile.Rect.Right - 1, AColor);
end;

procedure TDesktopViewTests.Icons_SvgScaled_BitmapNative_SizeSettings;
var
  S: TRadDeskSettings;
begin
  FView.Images := NewIconList(FForm);
  Assert.AreEqual(RAD_DESK_ICON_DEFAULT, FView.IconSize);
  Assert.AreEqual(32, IconWidth(FView, TileOf('t:Fatura'), clRed), 1,
    'a 16x16 SVG is drawn at the default 32 px, as a TcxButton''s SVGOptions would');
  Assert.AreEqual(16, IconWidth(FView, TileOf('t:Irsaliye'), clBlue), 1, 'a bitmap keeps its own size');
  FView.IconSize := 24;
  Assert.AreEqual(24, IconWidth(FView, TileOf('t:Fatura'), clRed), 1, 'the developer''s size');
  S := FView.Layout.Settings;
  S.IconSize := 48;
  FView.ApplySettings(S);
  Assert.AreEqual(48, IconWidth(FView, TileOf('t:Fatura'), clRed), 1, 'the user''s size wins');
  Assert.AreEqual(16, IconWidth(FView, TileOf('t:Irsaliye'), clBlue), 1);
end;

procedure TDesktopViewTests.Shortcut_LargeTile_BiggerIcon_AlsoAsLooseIcon;
var
  LTile: TRadDeskTileView;
  LIcon: TRadDeskGroup;
begin
  FView.Images := NewIconList(FForm);
  FView.Layout.Groups[0].Items[0].Size := dsLarge;
  FView.Changed;
  LTile := TileOf('t:Fatura');
  Assert.IsTrue(LTile.Rect.Height > TileOf('t:Irsaliye').Rect.Height * 3 div 2, 'a large shortcut is two tiles high');
  Assert.AreEqual(64, IconWidth(FView, LTile, clRed), 1, 'and shows its icon twice as big');
  FView.AddLooseShortcuts(['t:Senet'], Point(0, 14));
  LIcon := FView.Layout.Groups[3];
  LIcon.Items[0].Size := dsLarge;
  FView.Changed;
  FView.HitTest(Point(0, 0));
  Assert.AreEqual(4, FView.GroupViews[3].Cells.Width, 'a large icon on the desktop covers 4x4 cells');
  Assert.AreEqual(4, FView.GroupViews[3].Cells.Height);
  Assert.IsTrue(TileOf('t:Senet').Rect.Width > TileOf('t:Irsaliye').Rect.Width * 3 div 2);
end;

procedure TDesktopViewTests.Caption_WholeLinesOnly;
const
  CLine = 18; // one 14 px line with its spacing
var
  LBmp: TBitmap;
  G: TGPGraphics;
  X, Y, LInk: Integer;
begin
  LBmp := TBitmap.Create;
  try
    LBmp.PixelFormat := pf32bit;
    LBmp.SetSize(80, 40);
    LBmp.Canvas.Brush.Color := clWhite;
    LBmp.Canvas.FillRect(Rect(0, 0, 80, 40));
    G := TGPGraphics.Create(LBmp.Canvas.Handle);
    try
      // Room for one and a half lines of a caption that needs two.
      TRadDeskDraw.Text(G, 'Depolar Arası Transfer', 'Segoe UI', 14, FontStyleBold,
        MakeRect(0.0, 0, 80, CLine * 1.5), $FF000000, StringAlignmentCenter, StringAlignmentNear, True);
    finally
      G.Free;
    end;
    LInk := 0;
    for Y := CLine + 2 to Round(CLine * 1.5) do
      for X := 0 to 79 do
        if ColorGap(LBmp.Canvas.Pixels[X, Y], clWhite) > 200 then
          Inc(LInk);
    Assert.AreEqual(0, LInk, 'the second line is not drawn at all rather than cut in half');
    // Room for nearly two lines: the second one shows, as it did before whole lines were enforced.
    LBmp.Canvas.FillRect(Rect(0, 0, 80, 40));
    G := TGPGraphics.Create(LBmp.Canvas.Handle);
    try
      TRadDeskDraw.Text(G, 'Depolar Arası Transfer', 'Segoe UI', 14, FontStyleBold,
        MakeRect(0.0, 0, 80, CLine * 1.85), $FF000000, StringAlignmentCenter, StringAlignmentNear, True);
    finally
      G.Free;
    end;
    LInk := 0;
    for Y := CLine + 2 to CLine * 2 - 2 do
      for X := 0 to 79 do
        if ColorGap(LBmp.Canvas.Pixels[X, Y], clWhite) > 200 then
          Inc(LInk);
    Assert.IsTrue(LInk > 20, 'a mostly visible second line is drawn');
  finally
    LBmp.Free;
  end;
end;

procedure TDesktopViewTests.Click_ExecutesCommand;
begin
  DoubleClick(TileOf('t:Kasa').Rect.CenterPoint);
  Assert.AreEqual(1, FRan.Ran.Count);
  Assert.AreEqual('Kasa', FRan.Ran[0]);
  Assert.AreEqual(0, FChanges, 'a click does not change the layout');
end;

procedure TDesktopViewTests.Denied_Hidden_Missing_Broken;
var
  LTile: TRadDeskTileView;
begin
  Assert.IsTrue(TileOf('t:Yok').State = crMissing);
  DoubleClick(TileOf('t:Yok').Rect.CenterPoint);
  Assert.AreEqual(0, FRan.Ran.Count, 'a broken shortcut never runs');
  FDenied := 't:Banka';
  FCmds.Invalidate;   // the view listens; no Rebuild call here
  FView.HitTest(Point(0, 0));
  for LTile in FView.Tiles do
    Assert.AreNotEqual('t:Banka', LTile.Item.Target, 'denied is not drawn');
  Assert.IsFalse(FCmds.Execute('t:Banka'));
end;

procedure TDesktopViewTests.DropMenuItem_OnGroupAndDesktop_AddsShortcut;
var
  LMenu: TMainMenu;
  LItem: TMenuItem;
  LDrag, LOther: TDragControlObjectEx;
  LAccept: Boolean;
  LBody: TPoint;
  LCount: Integer;
  LGroup: TRadDeskGroup;
begin
  LMenu := TMainMenu.Create(FForm);
  LItem := TMenuItem.Create(FForm);
  LItem.Name := 'miCari';
  LItem.Caption := 'Cari';
  LItem.OnClick := ViewChanged;
  LMenu.Items.Add(LItem);
  FCmds.Sources.Add.Menu := LMenu;
  LDrag := TRADCommandDragObject.Create(FForm, LItem);
  LOther := TDragControlObjectEx.Create(FForm);
  try
    LAccept := False;
    TViewAccess(FView).DragOver(LDrag, 10, 10, dsDragMove, LAccept);
    Assert.IsTrue(LAccept, 'a menu command is accepted');
    LAccept := False;
    TViewAccess(FView).DragOver(LOther, 10, 10, dsDragMove, LAccept);
    Assert.IsFalse(LAccept, 'any other drag is not');
    // Onto group A's body: the shortcut joins A.
    LCount := FView.Layout.Groups[0].Items.Count;
    LBody := Point(FView.GroupViews[0].Rect.Left + 4, FView.GroupViews[0].Rect.Bottom - 30);
    FView.DragDrop(LDrag, LBody.X, LBody.Y);
    Assert.AreEqual(LCount + 1, FView.Layout.Groups[0].Items.Count);
    Assert.AreEqual('menu:miCari', FView.Layout.Groups[0].Items[LCount].Target);
    // Onto empty desktop: a loose shortcut of its own.
    LCount := FView.Layout.Groups.Count;
    FView.DragDrop(LDrag, FView.ClientWidth - 5, FView.ClientHeight - 5);
    Assert.AreEqual(LCount + 1, FView.Layout.Groups.Count);
    LGroup := FView.Layout.Groups[LCount];
    Assert.IsTrue(LGroup.Style = gsIcon);
    Assert.AreEqual('menu:miCari', LGroup.Items[0].Target);
    Assert.AreEqual(2, FChanges, 'each drop is a layout change, so it is saved');
    FView.Locked := True;
    LAccept := False;
    TViewAccess(FView).DragOver(LDrag, 10, 10, dsDragMove, LAccept);
    Assert.IsFalse(LAccept, 'Locked: no drop');
  finally
    LOther.Free;
    LDrag.Free;
  end;
end;

procedure TDesktopViewTests.DragItem_ToOtherGroup_Moves;
var
  LTarget: TPoint;
begin
  LTarget := TileOf('t:Banka').Rect.CenterPoint;
  Drag(TileOf('t:Fatura').Rect.CenterPoint, Point(LTarget.X + 30, LTarget.Y));
  Assert.AreEqual(2, FView.Layout.Groups[0].Items.Count);
  Assert.AreEqual(3, FView.Layout.Groups[1].Items.Count);
  Assert.AreEqual('a1', FView.Layout.Groups[1].Items[1].Id, 'dropped after Banka');
  Assert.AreEqual(1, FChanges);
  Assert.AreEqual(0, FRan.Ran.Count, 'a drag is not a click');
end;

procedure TDesktopViewTests.DragItem_ToDesktop_CreatesGroup;
begin
  Drag(TileOf('t:Kasa').Rect.CenterPoint, Point(200, 700));
  Assert.AreEqual(4, FView.Layout.Groups.Count);
  Assert.AreEqual('a3', FView.Layout.Groups[3].Items[0].Id);
end;

procedure TDesktopViewTests.DragGroup_OntoAnother_NoOverlapLeft;
var
  LGroups: TArray<TRadDeskGroupView>;
  LFrom: TPoint;
  I, J: Integer;
  LDummy: TRect;
begin
  FView.HitTest(Point(0, 0));
  LFrom := Point(FView.GroupViews[1].TitleRect.Left + 60, FView.GroupViews[1].TitleRect.CenterPoint.Y);
  Drag(LFrom, Point(FView.GroupViews[0].TitleRect.Left + 80, FView.GroupViews[0].TitleRect.CenterPoint.Y + 20));
  Assert.AreEqual(1, FChanges);
  FView.HitTest(Point(0, 0));
  LGroups := FView.GroupViews;
  for I := 0 to High(LGroups) do
    for J := I + 1 to High(LGroups) do
      Assert.IsFalse(IntersectRect(LDummy, LGroups[I].Rect, LGroups[J].Rect));
  Assert.IsTrue(FView.Layout.Groups[1].Col < 10, 'B moved left');
end;

procedure TDesktopViewTests.Locked_NoDrag;
begin
  FView.Locked := True;
  Drag(TileOf('t:Fatura').Rect.CenterPoint, TileOf('t:Banka').Rect.CenterPoint);
  Assert.AreEqual(3, FView.Layout.Groups[0].Items.Count);
  Assert.AreEqual(0, FChanges);
end;

procedure TDesktopViewTests.Keyboard_ArrowsAndEnter;
begin
  FView.FocusItem('a1');
  FView.Perform(WM_KEYDOWN, VK_RIGHT, 0);
  Assert.AreEqual('a2', FView.FocusedItem.Id);
  FView.Perform(WM_KEYDOWN, VK_RETURN, 0);
  Assert.AreEqual('Irsaliye', FRan.Ran[0]);
end;

procedure TDesktopViewTests.Keyboard_TypeToFind;
begin
  FView.FocusItem('a1');
  FView.Perform(WM_CHAR, Ord('b'), 0);
  Assert.AreEqual('b1', FView.FocusedItem.Id);
end;

procedure TDesktopViewTests.MenuShown(Sender: TObject; const AHit: TRadDeskHit; const AScreenPoint: TPoint;
  var AHandled: Boolean);
begin
  FMenuHit := AHit.Kind;
  AHandled := True;
end;

procedure TDesktopViewTests.Keyboard_ContextMenu_NoFocus_OpensDesktopMenu;
begin
  // Shift+F10 / Menü tuşu (lParam -1): odakta kutucuk yoksa masaüstü menüsü açılmalı; yeni kullanıcı
  // masaüstüne boş başlar ve fare olmadan grup ekleyebilmeli.
  FView.FocusItem('');
  FMenuHit := hkNone;
  FView.OnContextMenu := MenuShown;
  FView.Perform(WM_CONTEXTMENU, FView.Handle, -1);
  Assert.AreEqual(Ord(hkDesktop), Ord(FMenuHit));
  FView.FocusItem('a1');
  FView.Perform(WM_CONTEXTMENU, FView.Handle, -1);
  Assert.AreEqual(Ord(hkItem), Ord(FMenuHit));
end;

procedure TDesktopViewTests.Folder_ClickOpens_EscCloses;
begin
  FView.HitTest(Point(0, 0));
  Click(FView.GroupViews[2].Rect.CenterPoint);
  Assert.IsNull(FView.PanelGroup, 'one click does not open a folder');
  DoubleClick(FView.GroupViews[2].Rect.CenterPoint);
  Assert.IsTrue(FView.PanelGroup = FView.Layout.Groups[2]);
  Assert.IsFalse(FView.PanelRect.IsEmpty);
  Assert.IsTrue(TileOf('t:Cek').InPanel);
  DoubleClick(TileOf('t:Cek').Rect.CenterPoint);
  Assert.AreEqual('Cek', FRan.Ran[0]);
  FView.Perform(WM_KEYDOWN, VK_ESCAPE, 0);
  Assert.IsNull(FView.PanelGroup);
end;

procedure TDesktopViewTests.Collapse_ShrinksGroup;
var
  LBefore: Integer;
begin
  FView.HitTest(Point(0, 0));
  LBefore := FView.GroupViews[0].Rect.Height;
  FView.ToggleCollapsed(FView.Layout.Groups[0]);
  FView.HitTest(Point(0, 0));
  Assert.IsTrue(FView.GroupViews[0].Rect.Height < LBefore div 2);
  Assert.IsTrue(FView.Layout.Groups[0].Collapsed);
  Assert.AreEqual(1, FChanges);
end;

procedure TDesktopViewTests.Widget_ErrorStaysOnTile;
var
  LItem: TRadDeskItem;
  LFile: string;
begin
  FWidgets.Add(TRadDeskFuncWidget.Create('boom', 'Boom', dsWide, 0,
    procedure(ASettings: string; AData: TRadDeskWidgetData)
    begin
      raise EInvalidOpException.Create('veri yok');
    end));
  LItem := FView.AddWidget(FView.Layout.Groups[0], 'boom');
  Assert.IsNotNull(LItem);
  FView.RefreshAllWidgets;
  LFile := TPath.Combine(TPath.GetTempPath, 'raddesk_widget.png');
  FView.SaveSnapshot(LFile);
  Assert.IsTrue(TFile.Exists(LFile));
  TFile.Delete(LFile);
end;

procedure TDesktopViewTests.Wall_ThemeFlat_OneColourOfTheTheme;
var
  S: TRadDeskSettings;
  X, LMid, LLow: Integer;
begin
  UseSkin('WXI');
  // Right edge, below the seeded groups (all on row 0).
  X := FView.ClientWidth - 12;
  LMid := FView.ClientHeight div 2;
  LLow := FView.ClientHeight - 12;
  S := FView.Layout.Settings;
  S.Theme := RAD_DESK_THEME_SKIN;
  S.BackKind := bkTheme;
  FView.ApplySettings(S);
  Assert.IsTrue(ColorGap(AverageAt(FView, X, LMid), AverageAt(FView, X, LLow)) > 8,
    'the theme wallpaper is a gradient');
  S.BackKind := bkThemeFlat;
  FView.ApplySettings(S);
  Assert.IsTrue(ColorGap(AverageAt(FView, X, LMid), AverageAt(FView, X, LLow)) <= 6, 'flat: one colour');
  Assert.IsTrue(ColorGap(AverageAt(FView, X, LLow), TRadDeskDraw.ToColor(FView.Theme.WallTop)) <= 9,
    'the theme''s wallpaper colour');
end;

procedure TDesktopViewTests.Fonts_SizeScalesText_UnknownFontFallsBack;
var
  S: TRadDeskSettings;
  LBase: Integer;
begin
  LBase := TViewAccess(FView).FontPx(12);
  Assert.AreEqual(FView.Font.Name, TViewAccess(FView).TextFont);
  S := FView.Layout.Settings;
  S.FontSize := 24;
  S.FontName := 'Courier New';
  FView.ApplySettings(S);
  Assert.AreEqual(2 * LBase, TViewAccess(FView).FontPx(12), 'every size scales with the caption size');
  Assert.AreEqual('Courier New', TViewAccess(FView).TextFont);
  S.FontName := 'Böyle Bir Yazı Tipi Yok';
  FView.ApplySettings(S);
  Assert.AreEqual(FView.Font.Name, TViewAccess(FView).TextFont, 'a font missing on this machine falls back');
end;

procedure TDesktopViewTests.Gallery_SkinColoursInBothRows;
var
  LSet: dxCore.TColors;
  I, J: Integer;
begin
  UseSkin('WXI');
  SetLength(LSet, 20);
  for I := 0 to High(LSet) do
    LSet[I] := clNone;
  TRadDeskSkin.FillGallery(LSet);
  Assert.AreEqual(Integer(RootLookAndFeel.Painter.DefaultContentColor), Integer(LSet[0]));
  Assert.AreEqual(Integer($FAFAFA), Integer(LSet[2]), 'the group box caption as painted');
  Assert.AreEqual(Integer(TRadDeskDraw.ToColor(TRadDeskSkin.ColorOf('@Primary', 0))), Integer(LSet[5]));
  // WXI's palette has dozens of colours: the standard row is all skin, no near copies.
  for I := 10 to 19 do
  begin
    Assert.AreNotEqual(Integer(clNone), Integer(LSet[I]), 'slot ' + IntToStr(I));
    for J := 0 to I - 1 do
      Assert.IsTrue(ColorGap(LSet[I], LSet[J]) >= 24, Format('slots %d and %d are near copies', [J, I]));
  end;
end;

procedure TDesktopViewTests.Appearance_FontAndFlatWall_LoadRead;
var
  LForm: TRadDeskAppearanceForm;
  S, R: TRadDeskSettings;
begin
  LForm := TRadDeskAppearanceForm.Create(nil);
  try
    S := TRadDeskSettings.Default;
    S.BackKind := bkThemeFlat;
    S.FontName := 'Tahoma';
    S.FontSize := 15;
    S.CaptionBold := True;
    S.CaptionPlate := True;
    S.SingleClick := True;
    LForm.Load(S);
    Assert.IsTrue(LForm.chkSingleClick.Checked);
    Assert.AreEqual(4, LForm.cbBack.ItemIndex, '"Tema (düz renk)" is the fifth item');
    Assert.AreEqual('Tahoma', LForm.cbFont.FontName);
    Assert.AreEqual(15, Integer(LForm.seFontSize.Value));
    R := LForm.Read;
    Assert.IsTrue(R.BackKind = bkThemeFlat);
    Assert.AreEqual('Tahoma', R.FontName);
    Assert.AreEqual(15, R.FontSize);
    Assert.IsTrue(R.CaptionBold);
    Assert.IsTrue(R.CaptionPlate);
    Assert.IsTrue(R.SingleClick);
    S.IconSize := 48;
    LForm.Load(S);
    Assert.AreEqual(4, LForm.cbIconSize.ItemIndex, '48 x 48 is the fifth item');
    Assert.AreEqual(48, LForm.Read.IconSize);
    LForm.Load(TRadDeskSettings.Default);
    Assert.AreEqual(0, LForm.cbIconSize.ItemIndex, 'default: the component''s IconSize');
    Assert.AreEqual(0, LForm.Read.IconSize);
    Assert.IsFalse(LForm.Read.SingleClick, 'default: double click');
    Assert.AreEqual(12, Integer(LForm.seFontSize.Value), 'the default size is shown as 12');
    Assert.AreEqual(0, LForm.Read.FontSize, 'and saved as 0');
  finally
    LForm.Free;
  end;
end;

procedure TDesktopViewTests.Snapshot_WritesPng;
var
  LFile: string;
  LBytes: TBytes;
begin
  LFile := TPath.Combine(TPath.GetTempPath, 'raddesk_snapshot.png');
  FView.SaveSnapshot(LFile);
  LBytes := TFile.ReadAllBytes(LFile);
  TFile.Delete(LFile);
  Assert.IsTrue(Length(LBytes) > 1000);
  Assert.AreEqual(Byte($89), LBytes[0]);
  Assert.AreEqual(Byte(Ord('P')), LBytes[1]);
end;

procedure TDesktopViewTests.Dpi_TilesScale;
var
  LBefore, LAfter: Integer;
begin
  LBefore := TileOf('t:Fatura').Rect.Width;
  // CurrentPPI of a windowed control is GetDpiForWindow (96 in this runner) unless the form is not Scaled;
  // then it is the value ChangeScale records - what VCL calls on WM_DPICHANGED.
  FForm.Scaled := False;
  TViewAccess(FView).ChangeScale(144, 96, True);
  LAfter := TileOf('t:Fatura').Rect.Width;
  Assert.IsTrue((LAfter > LBefore * 1.3) and (LAfter < LBefore * 1.7),
    Format('96 dpi %d px, 144 dpi %d px, form ppi %d, view ppi %d', [LBefore, LAfter, FForm.CurrentPPI,
      FView.CurrentPPI]));
end;

procedure TDesktopViewTests.Narrow_GroupsStayVisible_StoredCellKept;
var
  LView: TRadDeskGroupView;
begin
  FForm.Width := 520;
  Application.ProcessMessages;
  FView.HitTest(Point(0, 0));
  for LView in FView.GroupViews do
    Assert.IsTrue(LView.Rect.Right <= FView.ClientWidth, LView.Group.Title + ' outside');
  Assert.AreEqual(10, FView.Layout.Groups[1].Col, 'the stored cell is not rewritten by a resize');
  Assert.AreEqual(0, FChanges);
end;

procedure TDesktopViewTests.Reduced_InRemoteOrForced;
begin
  FView.Effects := deReduced;
  Assert.IsTrue(FView.ReducedEffects);
  FView.Effects := deFull;
  Assert.IsFalse(FView.ReducedEffects);
  FView.Effects := deAuto;
  Assert.AreEqual(GetSystemMetrics(SM_REMOTESESSION) <> 0, FView.ReducedEffects);
end;

procedure TDesktopViewTests.Perf_200Tiles_SceneAndOverlay;
const
  CRuns = 5;
var
  G: TRadDeskGroup;
  I, J: Integer;
  LWatch: TStopwatch;
  LScene, LOverlay: Double;
begin
  FView.Layout.Clear;
  for I := 0 to 9 do
  begin
    G := FView.Layout.AddGroup('Grup ' + IntToStr(I));
    G.Col := (I mod 2) * 12;
    G.Row := (I div 2) * 12;
    G.Cols := 12;
    for J := 0 to 19 do
      G.Items.Add(TRadDeskItem.Create(dkShortcut, 't:' + CNames[J mod Length(CNames)]));
  end;
  FView.Rebuild;
  FView.Repaint;
  LWatch := TStopwatch.StartNew;
  for I := 1 to CRuns do
  begin
    FView.Rebuild;
    FView.Repaint;
  end;
  LScene := LWatch.Elapsed.TotalMilliseconds / CRuns;
  LWatch := TStopwatch.StartNew;
  for I := 1 to CRuns do
  begin
    FView.Invalidate;
    FView.Repaint;
  end;
  LOverlay := LWatch.Elapsed.TotalMilliseconds / CRuns;
  TFile.AppendAllText(TPath.Combine(TPath.GetTempPath, 'raddesk_perf.txt'),
    Format('%d-bit, 200 tiles, %dx%d: scene rebuild %.1f ms, overlay-only repaint %.1f ms',
    [SizeOf(Pointer) * 8, FView.ClientWidth, FView.ClientHeight, LScene, LOverlay]) + sLineBreak);
  Assert.AreEqual(200, FView.Tiles.Count);
  Assert.IsTrue(LOverlay < LScene, 'hover/focus repaint must not rebuild the scene');
end;

function IconCount(ALayout: TRadDeskLayout): Integer;
var
  G: TRadDeskGroup;
begin
  Result := 0;
  for G in ALayout.Groups do
    if G.Style = gsIcon then
      Inc(Result);
end;

procedure TDesktopViewTests.LooseShortcuts_AreIconGroups;
begin
  FView.AddLooseShortcuts(['t:Senet', 't:Cek'], Point(0, 14));
  Assert.AreEqual(2, IconCount(FView.Layout));
  Assert.AreEqual(1, FChanges);
  Assert.IsTrue(TileOf('t:Senet').Group.Style = gsIcon);
  Assert.IsTrue(TileOf('t:Senet').Rect.Width > 60, 'an icon tile is a whole tile wide, not a quarter');
  DoubleClick(TileOf('t:Senet').Rect.CenterPoint);
  Assert.AreEqual('Senet', FRan.Ran[0]);
end;

procedure TDesktopViewTests.Icon_DropOnIcon_MakesFolder;
var
  LGroups: Integer;
begin
  FView.AddLooseShortcuts(['t:Senet'], Point(0, 14));
  FView.AddLooseShortcuts(['t:Cek'], Point(6, 14));
  LGroups := FView.Layout.Groups.Count;
  Drag(TileOf('t:Senet').Rect.CenterPoint, TileOf('t:Cek').Rect.CenterPoint);
  Assert.AreEqual(0, IconCount(FView.Layout), 'both icons went into the folder');
  Assert.AreEqual(LGroups - 1, FView.Layout.Groups.Count);
  Assert.IsTrue(FView.Layout.Groups.Last.Style = gsFolder);
  Assert.AreEqual(2, FView.Layout.Groups.Last.Items.Count);
end;

procedure TDesktopViewTests.Icon_DragToDesktop_MovesWithoutNewGroup;
var
  LIcon: TRadDeskGroup;
  LGroups, LRowBefore: Integer;
  LTo: TPoint;
begin
  FView.AddLooseShortcuts(['t:Senet'], Point(0, 14));
  LIcon := TileOf('t:Senet').Group;
  LGroups := FView.Layout.Groups.Count;
  LRowBefore := LIcon.Row;
  LTo := Point(FView.ClientWidth - 80, FView.ClientHeight - 80);
  Drag(TileOf('t:Senet').Rect.CenterPoint, LTo);
  Assert.AreEqual(LGroups, FView.Layout.Groups.Count);
  Assert.IsTrue((LIcon.Col <> 0) or (LIcon.Row <> LRowBefore), 'the icon moved to the dropped cell');
end;

procedure TDesktopViewTests.Item_DraggedOutOfIcon_RemovesEmptyIcon;
begin
  FView.AddLooseShortcuts(['t:Senet'], Point(0, 14));
  Drag(TileOf('t:Senet').Rect.CenterPoint, TileOf('t:Fatura').Rect.CenterPoint);
  Assert.AreEqual(0, IconCount(FView.Layout));
  Assert.AreEqual(4, FView.Layout.Groups[0].Items.Count);
end;

procedure TDesktopViewTests.Group_Drag_GhostAndTargetPainted;
var
  LFrom: TPoint;
  LFile: string;
begin
  FView.HitTest(Point(0, 0));
  LFrom := Point(FView.GroupViews[0].TitleRect.Left + 60, FView.GroupViews[0].TitleRect.CenterPoint.Y);
  FView.Perform(WM_LBUTTONDOWN, MK_LBUTTON, MakeLParam(LFrom.X, LFrom.Y));
  FView.Perform(WM_MOUSEMOVE, MK_LBUTTON, MakeLParam(LFrom.X + 30, LFrom.Y + 30));
  FView.Perform(WM_MOUSEMOVE, MK_LBUTTON, MakeLParam(LFrom.X + 300, LFrom.Y + 260));
  Assert.IsTrue(FView.DragMode = dmGroup);
  LFile := TPath.Combine(TPath.GetTempPath, 'raddesk_ghost.png');
  FView.SaveSnapshot(LFile);
  Assert.IsTrue(TFile.Exists(LFile));
  TFile.Delete(LFile);
  FView.Perform(WM_KEYDOWN, VK_ESCAPE, 0);
  FView.Perform(WM_LBUTTONUP, 0, MakeLParam(LFrom.X + 300, LFrom.Y + 260));
  Assert.IsTrue(FView.DragMode = dmNone);
  Assert.AreEqual(0, FChanges, 'Esc cancels the move');
end;

procedure TDesktopViewTests.Hover_ShowsFullCaptionAsHint;
var
  P: TPoint;
begin
  P := TileOf('t:Irsaliye').Rect.CenterPoint;
  FView.Perform(WM_MOUSEMOVE, 0, MakeLParam(P.X, P.Y));
  Assert.AreEqual('Irsaliye', FView.Hint);
  FView.Perform(WM_MOUSEMOVE, 0, MakeLParam(FView.ClientWidth - 5, FView.ClientHeight - 5));
  Assert.AreEqual('', FView.Hint);
end;

// The reset frees every item. A hover left on one was read by the next paint (AV, as in c4daa36).
procedure TDesktopViewTests.Hover_ResetLayout_IsCleared;
var
  P: TPoint;
begin
  P := TileOf('t:Irsaliye').Rect.CenterPoint;
  FView.Perform(WM_MOUSEMOVE, 0, MakeLParam(P.X, P.Y));
  Assert.AreEqual('Irsaliye', FView.Hint);
  FView.DoResetLayout;
  Assert.AreEqual('', FView.Hint, 'the hover went with the old layout');
  FView.Repaint;
end;

procedure TDesktopViewTests.Settings_CellSize_ScalesTiles;
var
  S: TRadDeskSettings;
  LBefore: Integer;
begin
  LBefore := TileOf('t:Fatura').Rect.Width;
  S := FView.Layout.Settings;
  S.CellSize := 64;
  FView.ApplySettings(S);
  Assert.IsTrue(TileOf('t:Fatura').Rect.Width > LBefore * 1.2);
  Assert.AreEqual(1, FChanges, 'a look change is saved like a layout change');
end;

procedure TDesktopViewTests.Background_BadPicture_FallsBackToTheme;
var
  S: TRadDeskSettings;
  LFile: string;
begin
  S := FView.Layout.Settings;
  S.BackKind := bkPicture;
  S.BackPicture := 'Z:\yok\boyle-bir-dosya.png';
  FView.ApplySettings(S);
  LFile := TPath.Combine(TPath.GetTempPath, 'raddesk_badpic.png');
  FView.SaveSnapshot(LFile);
  Assert.IsTrue(TFile.Exists(LFile));
  TFile.Delete(LFile);
  Assert.IsNull(TRadDeskPicture.Load(S.BackPicture));
  Assert.IsNull(TRadDeskPicture.Load(ParamStr(0)), 'an exe is not a picture');
end;

procedure TDesktopViewTests.Picture_Place_Modes;
var
  LTarget: TRect;
begin
  LTarget := Rect(0, 0, 400, 200);
  Assert.AreEqual<TRect>(Rect(0, -100, 400, 300), TRadDeskPicture.Place(100, 100, LTarget, pmFill));
  Assert.AreEqual<TRect>(Rect(100, 0, 300, 200), TRadDeskPicture.Place(100, 100, LTarget, pmFit));
  Assert.AreEqual<TRect>(LTarget, TRadDeskPicture.Place(100, 100, LTarget, pmStretch));
  Assert.AreEqual<TRect>(Rect(150, 50, 250, 150), TRadDeskPicture.Place(100, 100, LTarget, pmCenter));
  Assert.AreEqual<TRect>(Rect(0, 0, 100, 100), TRadDeskPicture.Place(100, 100, LTarget, pmTile));
end;

procedure TDesktopViewTests.Dither_SameSeedSamePixels;
var
  A, B: TBitmap;
  Y: Integer;
  LSame, LChanged: Boolean;
begin
  A := TBitmap.Create;
  B := TBitmap.Create;
  try
    A.PixelFormat := pf32bit;
    A.SetSize(64, 64);
    A.Canvas.Brush.Color := $00303030;
    A.Canvas.FillRect(Rect(0, 0, 64, 64));
    B.Assign(A);
    B.PixelFormat := pf32bit;
    TRadDeskDraw.Dither(A, 3);
    TRadDeskDraw.Dither(B, 3);
    LSame := True;
    LChanged := False;
    for Y := 0 to 63 do
    begin
      LSame := LSame and CompareMem(A.ScanLine[Y], B.ScanLine[Y], 64 * 4);
      LChanged := LChanged or (PCardinal(A.ScanLine[Y])^ and $FFFFFF <> $303030);
    end;
    Assert.IsTrue(LSame, 'a rebuild must not shimmer');
    Assert.IsTrue(LChanged, 'noise was added');
  finally
    B.Free;
    A.Free;
  end;
end;

// The skin tests change the application-wide look; Setup saves it and TearDown restores it.
function Luma(AArgb: Cardinal): Integer;
begin
  Result := (299 * ((AArgb shr 16) and $FF) + 587 * ((AArgb shr 8) and $FF) + 114 * (AArgb and $FF)) div 1000;
end;

procedure TDesktopViewTests.SkinColor_NoSkin_UsesDevExpressFallback;
var
  C: Cardinal;
begin
  UseSkin('');
  Assert.IsTrue(TRadDeskSkin.TryResolve('@Danger', C));
  Assert.AreEqual(Cardinal($FFFF0000), C, 'DevExpress shows @Danger as clRed without a skin');
  Assert.IsTrue(TRadDeskSkin.TryResolve('@primary', C), 'names are case-insensitive');
  Assert.AreEqual(Cardinal($FF000080), C, 'and @Primary as clNavy');
  Assert.IsTrue(TRadDeskSkin.TryResolve('#336699', C));
  Assert.AreEqual(Cardinal($FF336699), C);
  Assert.IsTrue(TRadDeskSkin.TryResolve('clLime', C));
  Assert.AreEqual(Cardinal($FF00FF00), C);
  Assert.IsFalse(TRadDeskSkin.TryResolve('clDefault', C), 'clDefault means: the theme decides');
  Assert.IsFalse(TRadDeskSkin.TryResolve('', C));
  Assert.IsFalse(TRadDeskSkin.TryResolve('@Default', C));
  Assert.IsFalse(TRadDeskSkin.TryResolve('@Yok', C));
  Assert.IsFalse(TRadDeskSkin.TryResolve('#12', C));
end;

procedure TDesktopViewTests.SkinColor_Skin_ComesFromPalette;
var
  C: Cardinal;
  LPalette: IdxColorPalette;
begin
  UseSkin('WXI');
  LPalette := RootLookAndFeel.Painter.ActiveColorPalette;
  Assert.IsNotNull(LPalette, 'WXI is a vector skin with a palette');
  Assert.IsTrue(TRadDeskSkin.TryResolve('@Danger', C));
  Assert.AreEqual(TRadDeskDraw.FromColor(TdxAlphaColors.ToColor(LPalette.GetFillColor('Red'))), C,
    '@Danger is the palette''s Red');
end;

procedure TDesktopViewTests.PaletteColors_NoSkinEmpty_WXIMatchesPalette;
var
  LColors: TArray<TRadDeskSkinColor>;
  LColor: TRadDeskSkinColor;
  LPalette: IdxColorPalette;
  LHasRed: Boolean;
begin
  UseSkin('');
  Assert.AreEqual(0, Length(TRadDeskSkin.PaletteColors), 'no skin, no palette');
  UseSkin('WXI');
  LColors := TRadDeskSkin.PaletteColors;
  Assert.IsTrue(Length(LColors) > 0, 'WXI is a vector skin with a palette');
  LPalette := RootLookAndFeel.Painter.ActiveColorPalette;
  LHasRed := False;
  for LColor in LColors do
  begin
    Assert.AreEqual(Integer(TdxAlphaColors.ToColor(LPalette.GetFillColor(LColor.Name))), Integer(LColor.Color),
      LColor.Name + ' is what the palette resolves by that name');
    LHasRed := LHasRed or (LColor.Name = 'Red');
  end;
  Assert.IsTrue(LHasRed, 'the palette lists Red, which @Danger uses');
end;

// Greyness of an ARGB colour: the largest gap between its red, green and blue.
function Tint(AArgb: Cardinal): Integer;
var
  R, G, B: Integer;
begin
  R := (AArgb shr 16) and $FF;
  G := (AArgb shr 8) and $FF;
  B := AArgb and $FF;
  Result := Max(Abs(R - G), Max(Abs(G - B), Abs(R - B)));
end;

procedure TDesktopViewTests.SkinTheme_SurfacesAreTheSkinsOwn_NoAccentTint;
const
  CGrey = 4;
var
  T: TRadDeskTheme;
  LSkin: string;
  I: Integer;
begin
  // The old theme mixed @Primary into the wallpaper: pink under TheBezier "Blackberry Shake", blue
  // here ($FFEBF3FA). WXI and Office2019Black paint neutral greys, so the desktop must be grey too.
  for LSkin in TArray<string>.Create('WXI', 'Office2019Black') do
  begin
    UseSkin(LSkin);
    T := TRadDeskSkin.Theme;
    Assert.IsTrue(Tint(T.WallTop) <= CGrey, LSkin + ' wall top ' + IntToHex(T.WallTop, 8));
    Assert.IsTrue(Tint(T.WallBottom) <= CGrey, LSkin + ' wall bottom ' + IntToHex(T.WallBottom, 8));
    Assert.IsTrue(Tint(T.WallGlow1) <= CGrey, LSkin + ' glow 1 ' + IntToHex(T.WallGlow1, 8));
    Assert.IsTrue(Tint(T.WallGlow2) <= CGrey, LSkin + ' glow 2 ' + IntToHex(T.WallGlow2, 8));
    Assert.IsTrue(Tint(T.Hover) <= CGrey, LSkin + ' hover ' + IntToHex(T.Hover, 8));
    Assert.IsTrue(Tint(T.TitleBand) <= CGrey, LSkin + ' title strip ' + IntToHex(T.TitleBand, 8));
    // User decision: no accent by default; tiles of an uncoloured group are grey, so is the focus ring.
    Assert.IsTrue(Tint(T.Focus) <= CGrey, LSkin + ' focus ' + IntToHex(T.Focus, 8));
    for I := 0 to High(T.Accents) do
      Assert.IsTrue(Tint(T.Accents[I]) <= CGrey, LSkin + ' group colour ' + IntToHex(T.Accents[I], 8));
    Assert.IsTrue(Tint(T.Accent(0, 3)) <= CGrey, LSkin + ' uncoloured group');
  end;
  UseSkin('WXI');
  T := TRadDeskSkin.Theme;
  // Measured: WXI's cxGroupBox caption is $FAFAFA on screen while DefaultHeaderColor says $AFAFAF.
  Assert.AreEqual(Cardinal($FFFAFAFA), T.TitleBand, 'title strip = the program''s group box caption');
  Assert.AreEqual(Cardinal($FF242424), T.GroupTitle, 'title text = the group box caption text');
end;

procedure TDesktopViewTests.SkinTheme_FollowsSkinChangeLive;
var
  S: TRadDeskSettings;
  C: Cardinal;
begin
  UseSkin('WXI');
  S := FView.Layout.Settings;
  S.Theme := RAD_DESK_THEME_SKIN;
  FView.ApplySettings(S);
  Assert.IsTrue(Luma(FView.Theme.WallTop) > 128, 'WXI is light');
  Assert.IsTrue(TRadDeskSkin.TryResolve('@Success', C));
  Assert.AreEqual(C, FView.Theme.Up, 'a rising trend uses @Success');
  UseSkin('Office2019Black');
  // No Rebuild call: the view listens to the skin itself.
  Assert.IsTrue(Luma(FView.Theme.WallTop) < 128, 'Office2019Black is dark');
  Assert.IsTrue(TRadDeskSkin.TryResolve('@Danger', C));
  Assert.AreEqual(C, FView.Theme.Down);
end;

procedure TDesktopViewTests.GroupColorName_FollowsSkinChangeLive;
var
  G: TRadDeskGroup;
  C: Cardinal;

  function AccentOfA: Cardinal;
  var
    LView: TRadDeskGroupView;
  begin
    Result := 0;
    for LView in FView.GroupViews do
      if LView.Group = G then
        Exit(LView.Accent);
  end;

begin
  UseSkin('');
  G := FView.Layout.Groups[0];
  G.ColorName := '@Warning';
  FView.Rebuild;
  Assert.AreEqual(Cardinal($FFFFFF00), AccentOfA, 'no skin: DevExpress shows @Warning as clYellow');
  UseSkin('WXI');
  Assert.IsTrue(TRadDeskSkin.TryResolve('@Warning', C));
  Assert.AreNotEqual(Cardinal($FFFFFF00), C, 'the skin has its own yellow');
  Assert.AreEqual(C, AccentOfA, 'the group follows the skin without a rebuild call');
  G.ColorName := RAD_DESK_COLOR_DEFAULT;
  FView.Rebuild;
  Assert.AreEqual(FView.Theme.Accent(0, 0), AccentOfA, 'clDefault: the theme picks');
end;

procedure TDesktopViewTests.Widget_TimerRefreshAfterDue_NoOverflow;
const
  CWaitMs = 3000;
var
  LCount, LStart: Integer;
  LWatch: TStopwatch;
begin
  LCount := 0;
  FWidgets.Add(TRadDeskFuncWidget.Create('tik', 'Tik', dsSmall, 1,
    procedure(ASettings: string; AData: TRadDeskWidgetData)
    begin
      Inc(LCount);
      AData.Value := IntToStr(LCount);
    end));
  FView.AddWidget(FView.Layout.Groups[0], 'tik');
  FView.RefreshAllWidgets;
  // AddWidget and RefreshAllWidgets already fetched: only a fetch after this one came from the timer.
  LStart := LCount;
  // Seen in the demo built with {$Q+}: once the due time passed, the timer raised EIntOverflow each tick.
  LWatch := TStopwatch.StartNew;
  while (LCount = LStart) and (FAppError = '') and (LWatch.ElapsedMilliseconds < CWaitMs) do
  begin
    Application.ProcessMessages;
    Sleep(10);
  end;
  Assert.AreEqual('', FAppError);
  Assert.IsTrue(LCount > LStart, 'the timer refreshed the widget again');
end;

procedure TDesktopViewTests.ThemeKind_DefaultFollowsSkin;
begin
  Assert.IsTrue(FView.ThemeKind = tkSkin, 'no setting needed to follow the program');
  Assert.AreEqual(-1, FView.Layout.Settings.Theme);
  UseSkin('Office2019Black');
  Assert.IsTrue(Luma(FView.Theme.WallTop) < 128, 'dark skin, dark desktop');
  UseSkin('WXI');
  Assert.IsTrue(Luma(FView.Theme.WallTop) > 128, 'light skin, light desktop');
  Assert.IsTrue(FView.Theme.GlassTint shr 24 >= $C0, 'on a light skin the panels are near-opaque');
end;

procedure TDesktopViewTests.Picker_CategoryChecksAll_SearchKeepsChecks;
var
  LForm: TRadDeskPickerForm;
  LCmds: TRadDeskCommandInfos;
  LIds: TArray<string>;
begin
  LCmds := [TRadDeskCommandInfo.Make('t:Fatura', 'Satış Faturası', 'Satış'),
    TRadDeskCommandInfo.Make('t:Irsaliye', 'Satış İrsaliyesi', 'Satış'),
    TRadDeskCommandInfo.Make('t:Kasa', 'Kasa Hareketleri', 'Finans')];
  LForm := TRadDeskPickerForm.Create(nil);
  try
    LForm.Load(LCmds);
    LForm.CheckCommand('t:Kasa', True);
    LIds := LForm.CheckedIds;
    Assert.AreEqual(1, Length(LIds));
    LForm.edtSearch.Text := 'İRSALİYE';
    Assert.AreEqual(1, LForm.tlCommands.Root.Count, 'Turkish-aware search leaves one category');
    LForm.edtSearch.Text := '';
    Assert.AreEqual(1, Length(LForm.CheckedIds), 'a filtered-out check survives');
    LForm.tlCommands.Root.Items[0].Checked := True;
    LIds := LForm.CheckedIds;
    Assert.AreEqual(3, Length(LIds), 'checking Satış checks both of its commands');
    Assert.AreEqual('t:Fatura', LIds[0], 'command order, not click order');
  finally
    LForm.Free;
  end;
end;

procedure TDesktopViewTests.Appearance_LegacySkinValue_ShowsDefault;
var
  LForm: TRadDeskAppearanceForm;
  S: TRadDeskSettings;
begin
  LForm := TRadDeskAppearanceForm.Create(nil);
  try
    S := TRadDeskSettings.Default;
    S.Theme := RAD_DESK_THEME_SKIN;
    LForm.Load(S);
    Assert.AreEqual(0, LForm.cbTheme.ItemIndex, 'the old explicit skin value is now the default item');
    S.Theme := 1;
    LForm.Load(S);
    Assert.AreEqual(2, LForm.cbTheme.ItemIndex);
  finally
    LForm.Free;
  end;
end;

procedure TDesktopViewTests.ColorForm_SkinColorStoredByName;
var
  LForm: TRadDeskColorForm;
begin
  UseSkin('WXI');
  LForm := TRadDeskColorForm.Create(nil);
  try
    LForm.PickColor(TRadDeskDraw.ToColor(TRadDeskSkin.ColorOf('@Danger', 0)));
    Assert.AreEqual('@Danger', LForm.ChosenName, 'a skin colour is kept by name');
    Assert.AreEqual(Cardinal(0), LForm.ChosenColor);
    LForm.PickColor(clOlive);
    Assert.AreEqual('', LForm.ChosenName);
    Assert.AreEqual(TRadDeskDraw.FromColor(clOlive), LForm.ChosenColor, 'any other colour is fixed');
  finally
    LForm.Free;
  end;
end;

procedure TDesktopViewTests.Palette_Json_RoundTrip_OnlySetRoles;
var
  A, B: TRadDeskPalette;
  LJson: string;
begin
  A := TRadDeskPalette.Create;
  B := TRadDeskPalette.Create;
  try
    Assert.AreEqual('{}', A.ToJson, 'an empty palette stores nothing');
    A.WallTop := $00302010;
    A.GroupTitleBack := clRed;
    A.GroupOpacity := 200;
    LJson := A.ToJson;
    Assert.IsTrue(LJson.Contains('"wallTop":"#102030"'), LJson);
    Assert.IsFalse(LJson.Contains('wallBottom'), 'unset roles are not written');
    Assert.IsTrue(B.FromJson(LJson));
    Assert.AreEqual(Integer($00302010), Integer(B.WallTop));
    Assert.AreEqual(Integer(clRed), Integer(B.GroupTitleBack));
    Assert.AreEqual(200, B.GroupOpacity);
    Assert.AreEqual(Integer(clDefault), Integer(B.WallBottom));
    Assert.IsFalse(B.FromJson('bozuk'));
    Assert.IsTrue(B.IsEmpty, 'broken text leaves an empty palette');
  finally
    B.Free;
    A.Free;
  end;
end;

procedure TDesktopViewTests.Palette_Empty_LeavesThemeAlone_SetRoleKeepsAlpha;
var
  P: TRadDeskPalette;
  T, LBase: TRadDeskTheme;
begin
  P := TRadDeskPalette.Create;
  try
    LBase := TRadDeskTheme.Dark;
    T := LBase;
    P.ApplyTo(T);
    Assert.AreEqual(LBase.WallTop, T.WallTop);
    Assert.AreEqual(LBase.Hover, T.Hover);
    Assert.AreEqual(Cardinal(0), T.TitleBand, 'no strip colour: the group colour tints it');
    P.Hover := clRed;
    P.GroupTitleBack := clBlue;
    P.Accent2 := clLime;
    P.ApplyTo(T);
    Assert.AreEqual((LBase.Hover and $FF000000) or $FF0000, T.Hover, 'hover stays see-through');
    Assert.AreEqual(Cardinal($FF0000FF), T.TitleBand, 'a chosen strip colour is solid');
    Assert.AreEqual(Cardinal($FF00FF00), T.Accents[1]);
    Assert.AreEqual(LBase.Accents[0], T.Accents[0]);
    Assert.AreNotEqual(Cardinal($FF00FF00), TRadDeskTheme.Dark.Accents[1], 'the theme constant is not touched');
  finally
    P.Free;
  end;
end;

procedure TDesktopViewTests.Palette_LoadFromTheme_ApplyTo_Reproduces;
var
  P: TRadDeskPalette;
  T, LBase: TRadDeskTheme;
begin
  P := TRadDeskPalette.Create;
  try
    LBase := TRadDeskTheme.Light;
    P.LoadFromTheme(LBase);
    Assert.IsFalse(P.IsEmpty);
    T := TRadDeskTheme.Light;
    P.ApplyTo(T);
    Assert.AreEqual(LBase.WallBottom, T.WallBottom);
    Assert.AreEqual(LBase.GlassTint, T.GlassTint, 'colour and box opacity both kept');
    Assert.AreEqual(LBase.Text, T.Text);
    Assert.AreEqual(LBase.Accents[7], T.Accents[7]);
  finally
    P.Free;
  end;
end;

procedure TDesktopViewTests.Custom_DeveloperPalette_ThenUserPaletteWins;
var
  S: TRadDeskSettings;
  LUser: TRadDeskPalette;
begin
  UseSkin('WXI');
  FView.Palette.GroupTitleBack := clRed;
  FView.Palette.WallTop := clNavy;
  Assert.AreEqual(TRadDeskSkin.Theme.TitleBand, FView.Theme.TitleBand, 'the palette is used only for tkCustom');
  FView.ThemeKind := tkCustom;
  Assert.AreEqual(Cardinal($FFFF0000), FView.Theme.TitleBand);
  Assert.AreEqual(Cardinal($000080), FView.Theme.WallTop and $FFFFFF);
  LUser := TRadDeskPalette.Create;
  try
    LUser.WallTop := clMaroon;
    S := FView.Layout.Settings;
    S.Theme := RAD_DESK_THEME_CUSTOM;
    S.Palette := LUser.ToJson;
  finally
    LUser.Free;
  end;
  FView.ApplySettings(S);
  Assert.AreEqual(Cardinal($800000), FView.Theme.WallTop and $FFFFFF, 'the user has the last word');
  Assert.AreEqual(Cardinal($FFFF0000), FView.Theme.TitleBand, 'the developer palette still fills the rest');
  // A white group title must not turn widget values (Title) white on their light tiles.
  FView.Palette.GroupTitleText := clWhite;
  Assert.AreEqual(Cardinal($FFFFFFFF), FView.Theme.GroupTitle);
  Assert.AreNotEqual(Cardinal($FFFFFFFF), FView.Theme.Title);
end;

procedure TDesktopViewTests.PaletteForm_EditRow_ChangesPalette;
var
  LForm: TRadDeskAppearanceForm;
  S: TRadDeskSettings;
begin
  LForm := TRadDeskAppearanceForm.Create(nil);
  try
    LForm.Base := TRadDeskTheme.Dark;
    LForm.Load(TRadDeskSettings.Default);
    LForm.EditRole(prGroupBorder, clFuchsia);
    Assert.AreEqual(Integer(clFuchsia), Integer(LForm.Palette.GroupBorder));
    Assert.AreEqual(3, LForm.cbTheme.ItemIndex, 'editing a colour switches the theme to "Özel"');
    Assert.AreEqual(Integer(TRadDeskDraw.ToColor(TRadDeskTheme.Dark.WallTop)), Integer(LForm.Palette.WallTop),
      'the other colours start from the current look');
    S := LForm.Read;
    Assert.AreEqual(RAD_DESK_THEME_CUSTOM, S.Theme);
    Assert.IsTrue(S.Palette.Contains('"groupBorder":"#FF00FF"'), S.Palette);
  finally
    LForm.Free;
  end;
end;

procedure TDesktopViewTests.Appearance_CustomItem_IsThemeThree;
var
  LForm: TRadDeskAppearanceForm;
  S: TRadDeskSettings;
begin
  LForm := TRadDeskAppearanceForm.Create(nil);
  try
    S := TRadDeskSettings.Default;
    S.Theme := RAD_DESK_THEME_CUSTOM;
    S.Palette := '{"wallTop":"#102030"}';
    LForm.Load(S);
    Assert.AreEqual(3, LForm.cbTheme.ItemIndex);
    Assert.AreEqual(Integer($00302010), Integer(LForm.Palette.WallTop));
  finally
    LForm.Free;
  end;
end;

procedure TDesktopViewTests.Appearance_PresetsAndTemplates;
var
  LForm: TRadDeskAppearanceForm;
  S: TRadDeskSettings;
  LCaptions: TArray<string>;
  LCaption: string;
begin
  UseSkin('WXI');
  LForm := TRadDeskAppearanceForm.Create(nil);
  try
    LForm.Load(TRadDeskSettings.Default);
    LCaptions := LForm.PresetCaptions;
    // User decision 2026-11-15: no list of other linked skins; the desktop follows the program's skin.
    for LCaption in LCaptions do
      Assert.IsFalse(LCaption.StartsWith('Tema: '), 'no other skin is offered: ' + LCaption);
    Assert.AreEqual('Programın teması', LCaptions[0]);
    Assert.IsTrue(LForm.ApplyPreset('Programın teması'));
    Assert.AreEqual(Integer(TRadDeskDraw.ToColor(TRadDeskSkin.Theme.WallTop)), Integer(LForm.Palette.WallTop),
      '"Uygula" with the program''s theme brings the skin''s own colours');
    Assert.AreEqual(3, LForm.cbTheme.ItemIndex, 'applying colours makes the theme "Özel"');
    LForm.EditRole(prGroupTitleBack, clMaroon);
    LForm.SaveTemplate('Bordo');
    S := LForm.Read;
    Assert.IsTrue(S.Templates.StartsWith('{"Bordo":['), 'compact: name -> values. ' + S.Templates);
    Assert.IsFalse(S.Templates.Contains('#'), 'numbers, not colour strings');
    Assert.IsTrue(TArray.IndexOf<string>(LForm.PresetCaptions, 'Şablon: Bordo') >= 0);
    LForm.ApplyPreset('Koyu');
    Assert.AreNotEqual(Integer(clMaroon), Integer(LForm.Palette.GroupTitleBack));
    Assert.IsTrue(LForm.ApplyPreset('Şablon: Bordo'));
    Assert.AreEqual(Integer(clMaroon), Integer(LForm.Palette.GroupTitleBack), 'a template brings its colours back');
    LForm.DeleteTemplate('Bordo');
    Assert.AreEqual('', LForm.Read.Templates);
  finally
    LForm.Free;
  end;
end;

procedure TDesktopViewTests.Palette_Values_CompactAndOlderShorter;
var
  P: TRadDeskPalette;
  LValues: TArray<Integer>;
begin
  P := TRadDeskPalette.Create;
  try
    P.WallTop := $00302010;
    P.GroupOpacity := 200;
    LValues := P.ToValues;
    Assert.AreEqual(Ord(High(TRadDeskPaletteRole)) + 2, Length(LValues), 'one per role + opacity');
    Assert.AreEqual($00302010, LValues[0]);
    Assert.AreEqual(-1, LValues[1], 'unset: the theme decides');
    Assert.AreEqual(200, LValues[High(LValues)]);
    // Saved before later roles existed: only two colours, then the opacity.
    P.FromValues([$00102030, $00405060, 150]);
    Assert.AreEqual($00102030, Integer(P.WallTop));
    Assert.AreEqual($00405060, Integer(P.WallBottom));
    Assert.AreEqual(Integer(clDefault), Integer(P.WallGlow1), 'the opacity is not read as a colour');
    Assert.AreEqual(150, P.GroupOpacity);
  finally
    P.Free;
  end;
end;

{ TDesktopStoreTests }

procedure TDesktopStoreTests.Setup;
begin
  FRoot := TPath.Combine(TPath.GetTempPath, 'raddesk_store_' + TRadDeskCodes.NewId);
  FStorage := TRadAppStorage.Create(nil);
  FStorage.Folder := FRoot;
  FStorage.User := 'ali';
  FDesk := TRadDeskStore.Create(FStorage);
end;

procedure TDesktopStoreTests.TearDown;
begin
  FreeAndNil(FDesk);
  FreeAndNil(FStorage);
  if TDirectory.Exists(FRoot) then
    TDirectory.Delete(FRoot, True);
end;

function TDesktopStoreTests.NewDesktopForm(AListed: Boolean; out AView: TRADDesktopView;
  out AStore: TRadPropertiesStore): TForm;
begin
  Result := TForm.CreateNew(nil);
  AView := TRADDesktopView.Create(Result);
  AView.Name := 'Desktop1';
  AView.Parent := Result;
  AStore := TRadPropertiesStore.Create(Result);
  if AListed then
    AStore.Items.Add.Component := AView; // the store chooses the view, not the other way round
  AStore.Load;
end;

function TDesktopStoreTests.UserSection: IDocDict;
var
  LData: RawByteString;
  LDoc, LCustom: IDocDict;
  LError: string;
begin
  Result := nil;
  if FStorage.Load('ali\TForm', @LData) and TRadStateDoc.Parse(LData, LDoc, LError) and
    LDoc.Get('custom', LCustom) and LCustom.Get('Desktop1', Result) then
    Result := Result.Copy;
end;

procedure TDesktopStoreTests.Combine_NothingSaved_FalseAndEmpty;
var
  LLayout: TRadDeskLayout;
begin
  LLayout := TRadDeskLayout.Create;
  try
    LLayout.AddGroup('x');
    Assert.IsFalse(FDesk.Combine(nil, LLayout));
    Assert.AreEqual(0, LLayout.Groups.Count);
    Assert.IsFalse(FDesk.LoadBase(LLayout));
  finally
    LLayout.Free;
  end;
end;

procedure TDesktopStoreTests.SaveBase_VersionGrows_UserWithoutLayoutGetsBase;
var
  LBase, LLoaded: TRadDeskLayout;
begin
  LBase := TRadDeskLayout.Create;
  LLoaded := TRadDeskLayout.Create;
  try
    LBase.AddGroup('Ortak');
    LBase.Removed.Add('kalmamali');
    FDesk.SaveBase(LBase);
    Assert.AreEqual(1, LBase.BaseVersion);
    FDesk.SaveBase(LBase);
    Assert.AreEqual(2, LBase.BaseVersion);
    Assert.IsTrue(FileExists(TPath.Combine(FRoot, 'desktop\base.state')), 'one company record, no user in its key');
    Assert.IsTrue(FDesk.Combine(nil, LLoaded));
    Assert.AreEqual('Ortak', LLoaded.Groups[0].Title);
    Assert.AreEqual(0, LLoaded.Removed.Count, 'the company layer carries no removed list');
    Assert.AreEqual(2, LLoaded.BaseVersion);
  finally
    LLoaded.Free;
    LBase.Free;
  end;
end;

procedure TDesktopStoreTests.Combine_MergesNewBaseIntoUser;
var
  LBase, LUser, LLoaded: TRadDeskLayout;
begin
  LBase := TRadDeskLayout.Create;
  LUser := TRadDeskLayout.Create;
  LLoaded := TRadDeskLayout.Create;
  try
    LBase.AddGroup('Ortak').Items.Add(TRadDeskItem.Create(dkShortcut, 'act:a', 'o1'));
    FDesk.SaveBase(LBase);
    FDesk.Combine(nil, LUser);
    LUser.Groups[0].Title := 'Benim';
    LUser.AddGroup('Kişisel');
    LBase.Groups[0].Items.Add(TRadDeskItem.Create(dkShortcut, 'act:b', 'o2'));
    LBase.AddGroup('Yeni ortak');
    FDesk.SaveBase(LBase);
    Assert.IsTrue(FDesk.Combine(LUser, LLoaded));
    Assert.AreEqual(3, LLoaded.Groups.Count);
    Assert.AreEqual('Benim', LLoaded.Groups[0].Title, 'the user rename survives');
    Assert.AreEqual(2, LLoaded.Groups[0].Items.Count, 'the new company item arrives');
  finally
    LLoaded.Free;
    LUser.Free;
    LBase.Free;
  end;
end;

procedure TDesktopStoreTests.View_ListedInStore_UserLayoutInFormRecord;
var
  LForm: TForm;
  LView: TRADDesktopView;
  LStore: TRadPropertiesStore;
  LBase: TRadDeskLayout;
begin
  LBase := TRadDeskLayout.Create;
  try
    LBase.AddGroup('Ortak');
    FDesk.SaveBase(LBase);
  finally
    LBase.Free;
  end;
  LForm := NewDesktopForm(True, LView, LStore);
  try
    Assert.AreEqual('Ortak', LView.Layout.Groups[0].Title, 'no user layout yet: the company layer');
    LView.NewGroup('Benim', gsBox, Point(0, 4));
    Assert.IsNull(UserSection, 'debounced: nothing written yet');
    LView.SaveNow;
    Assert.IsNotNull(UserSection, 'the user layout is the view''s section of the form record');
  finally
    LForm.Free;
  end;
  LForm := NewDesktopForm(True, LView, LStore);
  try
    Assert.AreEqual(2, LView.Layout.Groups.Count, 'restored: company group and the user''s own');
  finally
    LForm.Free;
  end;
end;

procedure TDesktopStoreTests.View_Reset_ShowsBaseAndDropsSection;
var
  LForm: TForm;
  LView: TRADDesktopView;
  LStore: TRadPropertiesStore;
  LBase: TRadDeskLayout;
begin
  LBase := TRadDeskLayout.Create;
  try
    LBase.AddGroup('Ortak');
    FDesk.SaveBase(LBase);
  finally
    LBase.Free;
  end;
  LForm := NewDesktopForm(True, LView, LStore);
  try
    LView.NewGroup('Benim', gsBox, Point(0, 4));
    LView.SaveNow;
    Assert.IsNotNull(UserSection);
    LView.DoResetLayout;
    Assert.AreEqual(1, LView.Layout.Groups.Count, 'the company layer');
    Assert.IsNull(UserSection, 'the user section is gone');
  finally
    LForm.Free;
  end;
end;

procedure TDesktopStoreTests.View_SaveAsBase_IsSharedByAnotherUser;
var
  LForm: TForm;
  LView: TRADDesktopView;
  LStore: TRadPropertiesStore;
begin
  LForm := NewDesktopForm(True, LView, LStore);
  try
    LView.NewGroup('Şirket', gsBox, Point(0, 0));
    LView.DoSaveAsBase;
  finally
    LForm.Free;
  end;
  FStorage.User := 'veli';
  LForm := NewDesktopForm(True, LView, LStore);
  try
    Assert.AreEqual(1, LView.Layout.Groups.Count);
    Assert.AreEqual('Şirket', LView.Layout.Groups[0].Title, 'another user sees the company layer');
  finally
    LForm.Free;
  end;
end;

procedure TDesktopStoreTests.View_OldUserRecord_MovesIntoTheFormRecord;
var
  LForm: TForm;
  LView: TRADDesktopView;
  LStore: TRadPropertiesStore;
  LOld: TRadDeskLayout;
  LData: RawByteString;
begin
  LOld := TRadDeskLayout.Create;
  try
    LOld.AddGroup('Eski');
    LData := LOld.ToJson;
    FStorage.Save('desktop\user.ali', @LData); // what an older version wrote
  finally
    LOld.Free;
  end;
  LForm := NewDesktopForm(True, LView, LStore);
  try
    Assert.AreEqual('Eski', LView.Layout.Groups[0].Title, 'the old record is read');
    LView.SaveNow;
    Assert.IsNotNull(UserSection, 'written into the form record');
    Assert.IsFalse(FStorage.Load('desktop\user.ali', @LData), 'and the old record is gone');
  finally
    LForm.Free;
  end;
end;

procedure TDesktopStoreTests.PageScope_LayersApartFromTheDesktop;
var
  LPage: TRadDeskStore;
  LLayout: TRadDeskLayout;
begin
  LPage := TRadDeskStore.Create(FStorage, TRadDeskStore.PageScope('miFinans'));
  LLayout := TRadDeskLayout.Create;
  try
    LLayout.AddGroup('Page');
    LPage.SaveUser(' Ali ', LLayout);
    LPage.SaveBase(LLayout);
    Assert.IsTrue(TFile.Exists(TPath.Combine(FRoot, 'desktop\pages\miFinans\user.ali.state')));
    Assert.IsTrue(TFile.Exists(TPath.Combine(FRoot, 'desktop\pages\miFinans\base.state')));
    Assert.IsFalse(FDesk.LoadBase(LLayout), 'the desktop company layer is a different key');
    Assert.IsTrue(LPage.LoadUser('ali', LLayout));
    Assert.AreEqual('Page', LLayout.Groups[0].Title);
    LPage.DeleteUser('ali');
    Assert.IsFalse(LPage.LoadUser('ali', LLayout));
  finally
    LLayout.Free;
    LPage.Free;
  end;
end;

procedure TDesktopStoreTests.View_NotListed_SavesNothing;
var
  LForm: TForm;
  LView: TRADDesktopView;
  LStore: TRadPropertiesStore;
begin
  LForm := NewDesktopForm(False, LView, LStore);
  try
    LView.NewGroup('Benim', gsBox, Point(0, 0));
    LView.SaveNow;
    Assert.IsNull(TRadPropertiesStore.StoreOf(LView));
    Assert.IsNull(UserSection);
  finally
    LForm.Free;
  end;
end;

procedure TDesktopStoreTests.View_OwnWidgets_HaveTheClock;
var
  LView: TRADDesktopView;
begin
  LView := TRADDesktopView.Create(nil);
  try
    Assert.IsNotNull(LView.Widgets);
    Assert.IsTrue(LView.Widgets.Find('clock') <> nil, 'the clock is there from the start');
    LView.RegisterWidget(TRadDeskFuncWidget.Create('ciro', 'Ciro', dsWide, 60000, nil));
    Assert.IsTrue(LView.Widgets.Find('ciro') <> nil);
  finally
    LView.Free;
  end;
end;


// Two combos shared TabOrder 1 in the DFM. FixupTabList puts the later one in the slot and pushes the
// other to the end of the list, so Tab went from Kutucuk boyutu to Tema and reached Ikon last.
procedure TDesktopViewTests.Appearance_TabOrder_FollowsLayout;
const
  CSameRow = 4;
var
  LForm: TRadDeskAppearanceForm;
  LList: System.Classes.TList;
  LPrev, LCtl: TWinControl;
  I: Integer;
begin
  LForm := TRadDeskAppearanceForm.Create(nil);
  try
    Assert.AreEqual(1, Integer(LForm.cbIconSize.TabOrder), 'Ikon right after Kutucuk boyutu');
    LList := System.Classes.TList.Create;
    try
      LForm.tsGeneral.GetTabOrderList(LList);
      LPrev := nil;
      for I := 0 to LList.Count - 1 do
      begin
        LCtl := TWinControl(LList[I]);
        // A cxLabel sits in the tab list but CanFocus is False outside a grid cell: Tab skips it.
        if (LCtl.Parent <> LForm.tsGeneral) or not LCtl.TabStop or (LCtl is TcxCustomLabel) then
          Continue;
        if Assigned(LPrev) then
          Assert.IsTrue(LCtl.Top >= LPrev.Top - CSameRow,
            Format('%s (Top %d) comes after %s (Top %d)', [LCtl.Name, LCtl.Top, LPrev.Name, LPrev.Top]));
        LPrev := LCtl;
      end;
    finally
      LList.Free;
    end;
  finally
    LForm.Free;
  end;
end;

// ShowAt clamped only the vertical position: a search box near the monitor's right edge opened the
// list past it.
procedure TDesktopViewTests.SearchPopup_NearRightEdge_StaysOnMonitor;
const
  CMinWidth = 380;
var
  LPopup: TRadSearchPopup;
  LHits: TRadSearchHits;
  LWork, LAnchor, LWin: TRect;
begin
  SetLength(LHits, 1);
  LHits[0].Provider := 'p';
  LHits[0].Id := '1';
  LHits[0].Caption := 'Cari kartlar';
  LHits[0].ImageIndex := -1;
  LWork := Screen.PrimaryMonitor.WorkareaRect;
  LAnchor := Rect(LWork.Right - 120, LWork.Top + 100, LWork.Right - 20, LWork.Top + 124);
  LPopup := TRadSearchPopup.Create(nil);
  try
    LPopup.Fill(LHits,
      function(const AKey: string): string
      begin
        Result := '';
      end);
    LPopup.ShowAt(LAnchor, CMinWidth, 0);
    Assert.IsTrue(LPopup.Shown);
    Winapi.Windows.GetWindowRect(LPopup.Handle, LWin);
    Assert.IsTrue(LWin.Right <= LWork.Right, Format('right %d > work area %d', [LWin.Right, LWork.Right]));
    Assert.IsTrue(LWin.Left >= LWork.Left, Format('left %d < work area %d', [LWin.Left, LWork.Left]));
    Assert.IsTrue(LWin.Width >= CMinWidth, 'keeps the minimum width when the monitor has room');
    LPopup.HidePopup;
  finally
    LPopup.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TDesktopViewTests);
  TDUnitX.RegisterTestFixture(TDesktopStoreTests);

end.
