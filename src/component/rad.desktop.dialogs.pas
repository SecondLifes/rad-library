unit rad.desktop.dialogs;

(* Context menus of the ERP desktop. The menus are designed in the DFM; only the data-driven entries
   (widget providers) are created in code. Standard popup menus: a TdxSkinController skins them
   (UseSkinsInPopupMenus, True by default). Questions use the DevExpress input dialog. *)

interface

uses
  System.SysUtils,
  System.Classes,
  System.Types,
  Vcl.Menus,
  Vcl.Dialogs,
  Vcl.Graphics;

type
  TRadDeskMenus = class(TDataModule)
    pmDesktop: TPopupMenu;
    miNewGroup: TMenuItem;
    miNewFolder: TMenuItem;
    miDeskSep1: TMenuItem;
    miAddLoose: TMenuItem;
    miAddFile: TMenuItem;
    miAddFrequent: TMenuItem;
    miUndo: TMenuItem;
    miRedo: TMenuItem;
    miAlignIcons: TMenuItem;
    miAlignDown: TMenuItem;
    miAlignRight: TMenuItem;
    miAlignSep: TMenuItem;
    miAlignSelDown: TMenuItem;
    miAlignSelRight: TMenuItem;
    miTheme: TMenuItem;
    miDeskSep2: TMenuItem;
    miReset: TMenuItem;
    miSaveBase: TMenuItem;
    pmGroup: TPopupMenu;
    miGroupAdd: TMenuItem;
    miGroupFile: TMenuItem;
    miGroupWidget: TMenuItem;
    miGroupDashboard: TMenuItem;
    miGroupSep1: TMenuItem;
    miGroupRename: TMenuItem;
    miGroupColor: TMenuItem;
    miGroupStyle: TMenuItem;
    miGroupCollapse: TMenuItem;
    miGroupSep2: TMenuItem;
    miGroupDelete: TMenuItem;
    pmItem: TPopupMenu;
    miItemOpen: TMenuItem;
    miItemLocation: TMenuItem;
    miItemSendDesk: TMenuItem;
    miItemRename: TMenuItem;
    miItemSize: TMenuItem;
    miItemAlign: TMenuItem;
    miItemAlignDown: TMenuItem;
    miItemAlignRight: TMenuItem;
    miSizeSmall: TMenuItem;
    miSizeWide: TMenuItem;
    miSizeLarge: TMenuItem;
    miItemSep1: TMenuItem;
    miItemRemove: TMenuItem;
    odFiles: TFileOpenDialog;
    procedure miNewGroupClick(Sender: TObject);
    procedure miNewFolderClick(Sender: TObject);
    procedure miAddLooseClick(Sender: TObject);
    procedure miAddFileClick(Sender: TObject);
    procedure miAddFrequentClick(Sender: TObject);
    procedure miUndoClick(Sender: TObject);
    procedure miRedoClick(Sender: TObject);
    procedure miAlignClick(Sender: TObject);
    procedure miItemLocationClick(Sender: TObject);
    procedure miThemeClick(Sender: TObject);
    procedure miResetClick(Sender: TObject);
    procedure miSaveBaseClick(Sender: TObject);
    procedure miGroupAddClick(Sender: TObject);
    procedure miGroupFileClick(Sender: TObject);
    procedure miGroupDashboardClick(Sender: TObject);
    procedure miGroupRenameClick(Sender: TObject);
    procedure miGroupColorClick(Sender: TObject);
    procedure miGroupStyleClick(Sender: TObject);
    procedure miGroupCollapseClick(Sender: TObject);
    procedure miGroupDeleteClick(Sender: TObject);
    procedure miItemOpenClick(Sender: TObject);
    procedure miItemSendDeskClick(Sender: TObject);
    procedure miItemRenameClick(Sender: TObject);
    procedure miSizeClick(Sender: TObject);
    procedure miItemRemoveClick(Sender: TObject);
    procedure DataModuleDestroy(Sender: TObject);
  private
    FView: TObject;
    FGroupId: string;
    FItemId: string;
    FCell: TPoint;
    procedure BuildWidgets;
    function PickFiles(out APaths: TArray<string>): Boolean;
    procedure WidgetClick(Sender: TObject);
    procedure PrepareDesktop;
    procedure PrepareGroup;
    procedure PrepareItem;
  public
    /// <summary>Shows the menu that fits AHit (a TRadDeskHit) for AView (a TRADDesktopView).</summary>
    procedure Popup(AView: TObject; const AHit; const AScreen: TPoint);
  end;

implementation

{%CLASSGROUP 'Vcl.Controls.TControl'}

{$R *.dfm}

uses
  System.UITypes,
  dxInputDialogs,
  dxMessageDialog,
  rad.desktop.core,
  rad.desktop.picker,
  rad.desktop.color,
  rad.desktop.view;

function View(ASelf: TRadDeskMenus): TRADDesktopView; inline;
begin
  Result := TRADDesktopView(ASelf.FView);
end;

function CurrentGroup(ASelf: TRadDeskMenus): TRadDeskGroup;
begin
  Result := View(ASelf).Layout.FindGroup(ASelf.FGroupId);
end;

function CurrentItem(ASelf: TRadDeskMenus): TRadDeskItem;
var
  LIndex: Integer;
  LGroup: TRadDeskGroup;
begin
  LGroup := View(ASelf).Layout.GroupOfItem(ASelf.FItemId, LIndex);
  if Assigned(LGroup) then
    Result := LGroup.Items[LIndex]
  else
    Result := nil;
end;

procedure TRadDeskMenus.DataModuleDestroy(Sender: TObject);
begin
  FView := nil;
end;

procedure TRadDeskMenus.Popup(AView: TObject; const AHit; const AScreen: TPoint);
var
  LHit: TRadDeskHit;
begin
  LHit := TRadDeskHit(AHit);
  FView := AView;
  FGroupId := '';
  FItemId := '';
  if Assigned(LHit.Group) then
    FGroupId := LHit.Group.Id;
  if Assigned(LHit.Item) then
    FItemId := LHit.Item.Id;
  FCell := View(Self).CellAt(View(Self).ScreenToClient(AScreen));
  case LHit.Kind of
    hkItem:
      begin
        PrepareItem;
        pmItem.Popup(AScreen.X, AScreen.Y);
      end;
    hkGroupTitle, hkGroupBody, hkGroupGrip, hkFolder, hkPanel:
      if not View(Self).Locked then
      begin
        PrepareGroup;
        pmGroup.Popup(AScreen.X, AScreen.Y);
      end;
    hkDesktop:
      begin
        PrepareDesktop;
        pmDesktop.Popup(AScreen.X, AScreen.Y);
      end;
  end;
end;

procedure TRadDeskMenus.PrepareDesktop;
var
  LLocked: Boolean;
begin
  LLocked := View(Self).Locked;
  miNewGroup.Visible := not LLocked;
  miNewFolder.Visible := not LLocked;
  miDeskSep1.Visible := not LLocked;
  miAddLoose.Visible := not LLocked and Assigned(View(Self).Commands);
  miAddFile.Visible := not LLocked and View(Self).AllowFiles;
  miAddFrequent.Visible := not LLocked and Assigned(View(Self).Commands);
  miUndo.Visible := not LLocked;
  miUndo.Enabled := View(Self).CanUndo;
  miRedo.Visible := not LLocked;
  miRedo.Enabled := View(Self).CanRedo;
  miAlignIcons.Visible := not LLocked;
  // Selected-only needs two icons to line up; a box tile cannot leave its box this way.
  miAlignSep.Visible := View(Self).SelectedIconCount > 1;
  miAlignSelDown.Visible := miAlignSep.Visible;
  miAlignSelRight.Visible := miAlignSep.Visible;
  miReset.Visible := not LLocked;
  miSaveBase.Visible := View(Self).CanEditBase;
  // A menu page takes the desktop's look; changing it here would be lost on the next page.
  miTheme.Visible := View(Self).PageKey = '';
end;

procedure TRadDeskMenus.PrepareGroup;
var
  LGroup: TRadDeskGroup;
begin
  LGroup := CurrentGroup(Self);
  if not Assigned(LGroup) then
    Exit;
  BuildWidgets;
  miGroupDashboard.Visible := View(Self).AllowDashboards;
  miGroupFile.Visible := View(Self).AllowFiles;
  if LGroup.Style = gsFolder then
    miGroupStyle.Caption := 'Kutuya dönüştür'
  else
    miGroupStyle.Caption := 'Klasöre dönüştür';
  miGroupCollapse.Visible := LGroup.Style = gsBox;
  if LGroup.Collapsed then
    miGroupCollapse.Caption := 'Genişlet'
  else
    miGroupCollapse.Caption := 'Daralt';
end;

procedure TRadDeskMenus.PrepareItem;
var
  LItem: TRadDeskItem;
  LEdit: Boolean;
  LSend: Integer;
begin
  LItem := CurrentItem(Self);
  if not Assigned(LItem) then
    Exit;
  LEdit := not View(Self).Locked;
  miItemRename.Visible := LEdit;
  miItemRemove.Visible := LEdit;
  miItemSep1.Visible := LEdit;
  // Every tile has a size: a large shortcut shows a bigger icon, a wide one more of its caption.
  miItemSize.Visible := LEdit;
  miItemLocation.Visible := LItem.Kind = dkFile;
  miItemSendDesk.Visible := View(Self).CanSendToDesktop(LItem);
  LSend := Length(View(Self).SendTargets(LItem));
  if LSend > 1 then
    miItemSendDesk.Caption := Format('Seçilen %d öğeyi masaüstüne gönder', [LSend])
  else
    miItemSendDesk.Caption := 'Masaüstüne gönder';
  miItemAlign.Visible := LEdit and View(Self).IsSelected(LItem.Id) and (View(Self).SelectedIconCount > 1);
  if View(Self).IsSelected(LItem.Id) and (Length(View(Self).SelectedItems) > 1) then
    miItemRemove.Caption := Format('Se'#231'ilen %d '#246#287'eyi kald'#305'r', [Length(View(Self).SelectedItems)])
  else
    miItemRemove.Caption := 'Kald'#305'r';
  miSizeSmall.Checked := LItem.Size = dsSmall;
  miSizeWide.Checked := LItem.Size = dsWide;
  miSizeLarge.Checked := LItem.Size = dsLarge;
end;

procedure TRadDeskMenus.BuildWidgets;
var
  LProvider: IRadDeskWidgetProvider;
  LItem: TMenuItem;
begin
  miGroupWidget.Clear;
  miGroupWidget.Visible := Assigned(View(Self).Widgets) and (Length(View(Self).Widgets.All) > 0);
  if not miGroupWidget.Visible then
    Exit;
  for LProvider in View(Self).Widgets.All do
  begin
    LItem := TMenuItem.Create(Self);
    LItem.Caption := LProvider.Caption;
    LItem.Hint := LProvider.Id;
    LItem.OnClick := WidgetClick;
    miGroupWidget.Add(LItem);
  end;
end;

procedure TRadDeskMenus.miGroupColorClick(Sender: TObject);
var
  LGroup: TRadDeskGroup;
  LName: string;
  LColor: Cardinal;
begin
  LGroup := CurrentGroup(Self);
  if not Assigned(LGroup) then
    Exit;
  // A skin colour is stored by name and looked up at paint time, so it follows the user's skin.
  if not TRadDeskColorForm.Execute(LGroup.ColorName, LGroup.Color, LName, LColor) then
    Exit;
  LGroup.ColorName := LName;
  LGroup.Color := LColor;
  View(Self).Changed;
end;

procedure TRadDeskMenus.WidgetClick(Sender: TObject);
begin
  View(Self).AddWidget(CurrentGroup(Self), TMenuItem(Sender).Hint);
end;

procedure TRadDeskMenus.miNewGroupClick(Sender: TObject);
var
  LTitle: string;
begin
  LTitle := 'Yeni grup';
  if dxInputQuery('Yeni grup', 'Grup adı:', LTitle) and (LTitle.Trim <> '') then
    View(Self).NewGroup(LTitle.Trim, gsBox, FCell);
end;

procedure TRadDeskMenus.miNewFolderClick(Sender: TObject);
var
  LTitle: string;
begin
  LTitle := 'Yeni klasör';
  if dxInputQuery('Yeni klasör', 'Klasör adı:', LTitle) and (LTitle.Trim <> '') then
    View(Self).NewGroup(LTitle.Trim, gsFolder, FCell);
end;

procedure TRadDeskMenus.miAddLooseClick(Sender: TObject);
var
  LIds: TArray<string>;
begin
  if TRadDeskPickerForm.Execute(View(Self).Commands.All, LIds) then
    View(Self).AddLooseShortcuts(LIds, FCell);
end;

procedure TRadDeskMenus.miAddFileClick(Sender: TObject);
var
  LPaths: TArray<string>;
begin
  if PickFiles(LPaths) then
    View(Self).AddLooseFiles(LPaths, FCell);
end;

procedure TRadDeskMenus.miGroupFileClick(Sender: TObject);
var
  LPaths: TArray<string>;
begin
  if PickFiles(LPaths) then
    View(Self).AddFiles(CurrentGroup(Self), LPaths);
end;

function TRadDeskMenus.PickFiles(out APaths: TArray<string>): Boolean;
begin
  APaths := nil;
  Result := odFiles.Execute and (odFiles.Files.Count > 0);
  if Result then
    APaths := odFiles.Files.ToStringArray;
end;

procedure TRadDeskMenus.miThemeClick(Sender: TObject);
begin
  View(Self).EditAppearance;
end;

procedure TRadDeskMenus.miResetClick(Sender: TObject);
begin
  if View(Self).Confirm('Masaüstü şirket varsayılanına döndürülsün mü? Kendi düzeniniz silinir.') then
    View(Self).DoResetLayout;
end;

procedure TRadDeskMenus.miSaveBaseClick(Sender: TObject);
begin
  if View(Self).Confirm('Bu düzen bütün kullanıcıların varsayılanı olarak kaydedilsin mi?') then
    View(Self).DoSaveAsBase;
end;

procedure TRadDeskMenus.miGroupAddClick(Sender: TObject);
var
  LIds: TArray<string>;
begin
  if not Assigned(View(Self).Commands) then
    Exit;
  if TRadDeskPickerForm.Execute(View(Self).Commands.All, LIds) then
    View(Self).AddShortcuts(CurrentGroup(Self), LIds);
end;

procedure TRadDeskMenus.miGroupDashboardClick(Sender: TObject);
var
  LName: string;
begin
  LName := '';
  if dxInputQuery('Dashboard ekle', 'Dashboard adı:', LName) then
    View(Self).AddDashboard(CurrentGroup(Self), LName);
end;

procedure TRadDeskMenus.miGroupRenameClick(Sender: TObject);
var
  LGroup: TRadDeskGroup;
  LTitle: string;
begin
  LGroup := CurrentGroup(Self);
  if not Assigned(LGroup) then
    Exit;
  LTitle := LGroup.Title;
  if dxInputQuery('Yeniden adlandır', 'Grup adı:', LTitle) and (LTitle.Trim <> '') then
  begin
    LGroup.Title := LTitle.Trim;
    View(Self).Changed;
  end;
end;

procedure TRadDeskMenus.miGroupStyleClick(Sender: TObject);
var
  LGroup: TRadDeskGroup;
begin
  LGroup := CurrentGroup(Self);
  if not Assigned(LGroup) then
    Exit;
  if LGroup.Style = gsFolder then
    LGroup.Style := gsBox
  else
    LGroup.Style := gsFolder;
  LGroup.Collapsed := False;
  View(Self).CloseFolder;
  View(Self).Changed;
end;

procedure TRadDeskMenus.miGroupCollapseClick(Sender: TObject);
begin
  View(Self).ToggleCollapsed(CurrentGroup(Self));
end;

procedure TRadDeskMenus.miGroupDeleteClick(Sender: TObject);
begin
  View(Self).RemoveGroup(CurrentGroup(Self));
end;

procedure TRadDeskMenus.miItemOpenClick(Sender: TObject);
begin
  View(Self).ExecuteItem(CurrentItem(Self));
end;

procedure TRadDeskMenus.miItemSendDeskClick(Sender: TObject);
begin
  View(Self).SendToDesktop(CurrentItem(Self));
end;

procedure TRadDeskMenus.miItemRenameClick(Sender: TObject);
var
  LItem: TRadDeskItem;
  LCaption: string;
begin
  LItem := CurrentItem(Self);
  if not Assigned(LItem) then
    Exit;
  LCaption := LItem.Caption;
  if dxInputQuery('Yeniden adlandır', 'Başlık (boş: komutun kendi adı):', LCaption) then
  begin
    LItem.Caption := LCaption.Trim;
    View(Self).Changed;
  end;
end;

procedure TRadDeskMenus.miSizeClick(Sender: TObject);
begin
  View(Self).ResizeItems(View(Self).ActionItems(CurrentItem(Self)), TRadDeskSize(TMenuItem(Sender).Tag));
end;

procedure TRadDeskMenus.miItemRemoveClick(Sender: TObject);
var
  LItem: TRadDeskItem;
begin
  LItem := CurrentItem(Self);
  if Assigned(LItem) and View(Self).IsSelected(LItem.Id) and (Length(View(Self).SelectedItems) > 1) then
    View(Self).RemoveItems(View(Self).SelectedItems)
  else
    View(Self).RemoveItem(LItem);
end;

procedure TRadDeskMenus.miItemLocationClick(Sender: TObject);
begin
  View(Self).RevealItem(CurrentItem(Self));
end;

procedure TRadDeskMenus.miAddFrequentClick(Sender: TObject);
begin
  if not Assigned(View(Self).AddFrequent(FCell)) then
    dxMessageDlg('Hen'#252'z kullan'#305'm kayd'#305' yok: komutlar a'#231#305'ld'#305'k'#231'a burada g'#246'r'#252'n'#252'r.',
      mtInformation, [mbOK], 0);
end;

procedure TRadDeskMenus.miUndoClick(Sender: TObject);
begin
  View(Self).Undo;
end;

procedure TRadDeskMenus.miRedoClick(Sender: TObject);
begin
  View(Self).Redo;
end;

// Tag: bit 0 = left to right (else top down), bit 1 = selected icons only.
procedure TRadDeskMenus.miAlignClick(Sender: TObject);
var
  LTag: NativeInt;
begin
  LTag := TMenuItem(Sender).Tag;
  if LTag and 1 = 0 then
    View(Self).AlignIcons(ioTopDown, LTag and 2 <> 0)
  else
    View(Self).AlignIcons(ioLeftRight, LTag and 2 <> 0);
end;

end.
