unit rad.desktop;

(* Entry unit of the ERP desktop (docs/specs/rad.desktop.md, share/rules/single-entry-facade.md).
   A host adds only this unit. Commands come from a TRADCommands on the form (DesktopView1.Commands,
   Sources = ActionList1, MainMenu1; permission in its OnAllow). The form's TRadPropertiesStore lists
   DesktopView1 in Items; that is all the setup there is:

     DesktopView1.RegisterWidget(TRadDeskFuncWidget.Create(...));
     TRadDesktop.MenuAgaci(TreeList1, MainMenu1, Images, Self).Doldur;

   Saves are debounced: a change is written SaveDelayMs after the last edit, and with the form. *)

interface

uses
  System.SysUtils,
  System.Classes,
  Vcl.Menus,
  Vcl.ImgList,
  cxTL,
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
  TRadDeskSettings = rad.desktop.core.TRadDeskSettings;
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
  TRADCommandDragObject = rad.commands.TRADCommandDragObject;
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
  TRadDeskFiles = rad.desktop.view.TRadDeskFiles;
  TRadDeskIconOrder = rad.desktop.core.TRadDeskIconOrder;

const
  dkShortcut = rad.desktop.core.dkShortcut;
  dkWidget = rad.desktop.core.dkWidget;
  dkDashboard = rad.desktop.core.dkDashboard;
  dkFile = rad.desktop.core.dkFile;
  dkPage = rad.desktop.core.dkPage;
  ioTopDown = rad.desktop.core.ioTopDown;
  ioLeftRight = rad.desktop.core.ioLeftRight;
  gsBox = rad.desktop.core.gsBox;
  gsFolder = rad.desktop.core.gsFolder;
  gsIcon = rad.desktop.core.gsIcon;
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
  /// <summary>Helpers of the ERP desktop. The view needs no setup call: list it in the form's
  /// TRadPropertiesStore.Items and it keeps the user's layout; RegisterWidget adds widget kinds.</summary>
  TRadDesktop = class abstract
  public
    /// <summary>Shows AMenu as a navigation tree in ATree (double click/Enter runs the item, Suz filters
    /// it). The returned object belongs to AOwner; call Doldur after login and after permission or menu
    /// changes.</summary>
    class function MenuAgaci(ATree: TcxTreeList; AMenu: TMenu; AImages: TCustomImageList;  AOwner: TComponent): TRadDeskMenuTree; static;
  end;

implementation

class function TRadDesktop.MenuAgaci(ATree: TcxTreeList; AMenu: TMenu; AImages: TCustomImageList; AOwner: TComponent): TRadDeskMenuTree;
begin
  Result := TRadDeskMenuTree.Create(AOwner);
  try
    Result.Bagla(ATree, AMenu, AImages);
  except
    Result.Free;
    raise;
  end;
end;

end.