unit rad.desktop;

(* Entry unit of the ERP desktop (docs/specs/rad.desktop.md, share/rules/single-entry-facade.md).
   A host adds only this unit. Commands come from a TRADCommands on the form (DesktopView1.Commands,
   Sources = ActionList1, MainMenu1; permission in its OnAllow); after login:

     TRadDesktop.Kur(DesktopView1, Repository, KullaniciAdi);
     TRadDesktop.EkleWidget(...);
     TRadDesktop.MenuAgaci(TreeList1, MainMenu1, Images, Self).Doldur;   // Kur gerekmez
     TRadDesktop.Kapat;   // writes a pending save

   Saves are debounced: a change is written 1.5 s after the last edit, never in a destructor. *)

interface

uses
  System.SysUtils,
  System.Classes,
  Vcl.ExtCtrls,
  Vcl.Menus,
  Vcl.ImgList,
  cxTL,
  rad.formstate.store,
  rad.desktop.core,
  rad.desktop.commands,
  rad.desktop.theme,
  rad.commands,
  rad.desktop.menutree,
  rad.desktop.view;

type
  TRADDesktopView = rad.desktop.view.TRADDesktopView;
  TRadDeskHit = rad.desktop.view.TRadDeskHit;
  TRadDeskTileView = rad.desktop.view.TRadDeskTileView;
  TRadDeskGroupView = rad.desktop.view.TRadDeskGroupView;
  TRadDeskEffects = rad.desktop.view.TRadDeskEffects;
  TRadDeskLayout = rad.desktop.core.TRadDeskLayout;
  TRadDeskGroup = rad.desktop.core.TRadDeskGroup;
  TRadDeskItem = rad.desktop.core.TRadDeskItem;
  TRadDeskItemKind = rad.desktop.core.TRadDeskItemKind;
  TRadDeskGroupStyle = rad.desktop.core.TRadDeskGroupStyle;
  TRadDeskSize = rad.desktop.core.TRadDeskSize;
  ERadDesktop = rad.desktop.core.ERadDesktop;
  IRadDeskCommandSource = rad.desktop.commands.IRadDeskCommandSource;
  TRadDeskCommandInfo = rad.desktop.commands.TRadDeskCommandInfo;
  TRadDeskCommands = rad.desktop.commands.TRadDeskCommands;
  TRadDeskAllowFunc = rad.desktop.commands.TRadDeskAllowFunc;
  TRadDeskCmdSource = rad.desktop.commands.TRadDeskCmdSource;
  TRADCommands = rad.commands.TRADCommands;
  TRadCommandSource = rad.commands.TRadCommandSource;
  TRadDeskMenuTree = rad.desktop.menutree.TRadDeskMenuTree;
  IRadDeskWidgetProvider = rad.desktop.core.IRadDeskWidgetProvider;
  TRadDeskWidgetData = rad.desktop.core.TRadDeskWidgetData;
  TRadDeskWidgets = rad.desktop.core.TRadDeskWidgets;
  TRadDeskFuncWidget = rad.desktop.core.TRadDeskFuncWidget;
  TRadDeskClockWidget = rad.desktop.core.TRadDeskClockWidget;
  TRadDeskTrend = rad.desktop.core.TRadDeskTrend;
  TRadDeskTheme = rad.desktop.theme.TRadDeskTheme;
  TRadDeskThemeKind = rad.desktop.theme.TRadDeskThemeKind;
  TRadDeskSkin = rad.desktop.theme.TRadDeskSkin;
  TRadDeskSkinColor = rad.desktop.theme.TRadDeskSkinColor;
  TRadDeskPalette = rad.desktop.theme.TRadDeskPalette;
  TRadDeskPaletteRole = rad.desktop.theme.TRadDeskPaletteRole;
  TRadDeskStore = rad.desktop.core.TRadDeskStore;

const
  dkShortcut = rad.desktop.core.dkShortcut;
  dkWidget = rad.desktop.core.dkWidget;
  dkDashboard = rad.desktop.core.dkDashboard;
  gsBox = rad.desktop.core.gsBox;
  gsFolder = rad.desktop.core.gsFolder;
  dsSmall = rad.desktop.core.dsSmall;
  dsWide = rad.desktop.core.dsWide;
  dsLarge = rad.desktop.core.dsLarge;
  dtNone = rad.desktop.core.dtNone;
  dtUp = rad.desktop.core.dtUp;
  dtDown = rad.desktop.core.dtDown;
  tkDark = rad.desktop.theme.tkDark;
  tkLight = rad.desktop.theme.tkLight;
  /// <summary>Follow the application's DevExpress skin and palette, live.</summary>
  tkSkin = rad.desktop.theme.tkSkin;
  /// <summary>The skin theme with the view's Palette (and the user's own palette) laid over it.</summary>
  tkCustom = rad.desktop.theme.tkCustom;
  RAD_DESK_THEME_CUSTOM = rad.desktop.core.RAD_DESK_THEME_CUSTOM;
  RAD_DESK_THEME_SKIN = rad.desktop.core.RAD_DESK_THEME_SKIN;
  RAD_DESK_COLOR_DEFAULT = rad.desktop.core.RAD_DESK_COLOR_DEFAULT;
  deAuto = rad.desktop.view.deAuto;
  deFull = rad.desktop.view.deFull;
  deReduced = rad.desktop.view.deReduced;

type
  /// <summary>Wires one desktop view after login: the user's layout, widgets and debounced saving.
  /// Commands are not set here: the view's Commands property points at a TRADCommands.</summary>
  TRadDesktop = class abstract
  private
    class var FView: TRADDesktopView;
    class var FStore: TRadDeskStore;
    class var FWidgets: TRadDeskWidgets;
    class var FTimer: TTimer;
    class var FDirty: Boolean;
    class procedure ViewChanged(Sender: TObject);
    class procedure TimerFired(Sender: TObject);
    class procedure ResetRequested(Sender: TObject);
    class procedure SaveAsBaseRequested(Sender: TObject);
    class procedure CheckReady; static;
  public
    const SaveDelayMs = 1500;
    /// <summary>Binds AView, loads the company and user layers and starts widgets.</summary>
    /// <param name="ARepository">Not owned; must outlive the desktop (until Kapat).</param>
    class procedure Kur(AView: TRADDesktopView; ARepository: TRadStateRepository; const AUser: string); static;
    /// <summary>Shows AMenu as a navigation tree in ATree (click/Enter runs the item, Suz filters it).
    /// Independent of Kur. The returned object belongs to AOwner; call Doldur after login and after
    /// permission or menu changes.</summary>
    class function MenuAgaci(ATree: TcxTreeList; AMenu: TMenu; AImages: TCustomImageList;
      AOwner: TComponent): TRadDeskMenuTree; static;
    class procedure EkleWidget(const AProvider: IRadDeskWidgetProvider); static;
    /// <summary>Writes a pending change now.</summary>
    class procedure Kaydet; static;
    /// <summary>Deletes the user's layout and shows the company layer.</summary>
    class procedure Sifirla; static;
    /// <summary>Saves the current layout as the company layer (administrators).</summary>
    class procedure VarsayilanYap; static;
    /// <summary>Writes a pending change and releases everything; the view stays as it is.</summary>
    class procedure Kapat; static;
    class function Hazir: Boolean; static;
    class property View: TRADDesktopView read FView;
    class property Widgets: TRadDeskWidgets read FWidgets;
    class property Store: TRadDeskStore read FStore;
  end;

implementation

class procedure TRadDesktop.CheckReady;
begin
  if not Hazir then
    raise ERadDesktop.Create('TRadDesktop.Kur was not called');
end;

class function TRadDesktop.Hazir: Boolean;
begin
  Result := Assigned(FView) and Assigned(FStore);
end;

class procedure TRadDesktop.Kur(AView: TRADDesktopView; ARepository: TRadStateRepository; const AUser: string);
begin
  if not Assigned(AView) then
    raise EArgumentNilException.Create('AView');
  if Hazir then
    Kapat;
  FStore := TRadDeskStore.Create(ARepository, AUser);
  FWidgets := TRadDeskWidgets.Create;
  FWidgets.Add(TRadDeskClockWidget.Create);
  FTimer := TTimer.Create(nil);
  FTimer.Enabled := False;
  FTimer.Interval := SaveDelayMs;
  FTimer.OnTimer := TimerFired;
  FView := AView;
  FView.Widgets := FWidgets;
  FView.OnChange := ViewChanged;
  FView.OnResetLayout := ResetRequested;
  FView.OnSaveAsBase := SaveAsBaseRequested;
  FStore.Load(FView.Layout);
  FView.Rebuild;
  FView.RefreshAllWidgets;
end;

class function TRadDesktop.MenuAgaci(ATree: TcxTreeList; AMenu: TMenu; AImages: TCustomImageList;
  AOwner: TComponent): TRadDeskMenuTree;
begin
  Result := TRadDeskMenuTree.Create(AOwner);
  try
    Result.Bagla(ATree, AMenu, AImages);
  except
    Result.Free;
    raise;
  end;
end;

class procedure TRadDesktop.EkleWidget(const AProvider: IRadDeskWidgetProvider);
begin
  CheckReady;
  FWidgets.Add(AProvider);
  FView.Rebuild;
  FView.RefreshAllWidgets;
end;

class procedure TRadDesktop.ViewChanged(Sender: TObject);
begin
  FDirty := True;
  FTimer.Enabled := False;
  FTimer.Enabled := True;
end;

class procedure TRadDesktop.TimerFired(Sender: TObject);
begin
  Kaydet;
end;

class procedure TRadDesktop.Kaydet;
begin
  if not Hazir then
    Exit;
  FTimer.Enabled := False;
  if FDirty then
    FStore.SaveUser(FView.Layout);
  FDirty := False;
end;

class procedure TRadDesktop.Sifirla;
begin
  CheckReady;
  FTimer.Enabled := False;
  FDirty := False;
  FStore.ResetUser;
  FView.CloseFolder;
  FStore.Load(FView.Layout);
  FView.Rebuild;
  FView.RefreshAllWidgets;
end;

class procedure TRadDesktop.ResetRequested(Sender: TObject);
begin
  Sifirla;
end;

class procedure TRadDesktop.VarsayilanYap;
begin
  CheckReady;
  FStore.SaveBase(FView.Layout);
  FDirty := True;
  Kaydet;
end;

class procedure TRadDesktop.SaveAsBaseRequested(Sender: TObject);
begin
  VarsayilanYap;
end;

class procedure TRadDesktop.Kapat;
begin
  Kaydet;
  if Assigned(FView) then
  begin
    FView.OnChange := nil;
    FView.OnResetLayout := nil;
    FView.OnSaveAsBase := nil;
    FView.Widgets := nil;
  end;
  FView := nil;
  FreeAndNil(FTimer);
  FreeAndNil(FWidgets);
  FreeAndNil(FStore);
  FDirty := False;
end;

end.
