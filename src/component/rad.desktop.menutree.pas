unit rad.desktop.menutree;

(* Bir TMenu'yü TcxTreeList'e aktarır; ağaç menünün ikinci yüzü olur. Giriş birimi rad.desktop:

     FMenuAgaci := TRadDesktop.MenuAgaci(cxTreeMenu, MainMenu, Img_X16, Self);
     FMenuAgaci.Doldur;               // girişten ve yetki değişikliğinden sonra yeniden
     FMenuAgaci.Suz(edtFiltre.Text);  // menü aramasıyla aynı eşleştirme (TRadSearchMatch)

   Görünürlük kuralı menü aramasıyla aynıdır (TRadCommandSource.IsShown/IsCommand). Tıklama ya da
   Enter öğenin Click'ini çağırır, eylemi varsa eylem çalışır; uygulamanın OnActionExecute sayacı
   bunu da sayar. Ağaç menü öğelerine işaret eder ama sahiplenmez: serbest kalan öğenin düğümü
   silinir, MDI birleştirmesi gibi menü değişikliklerinden sonra Doldur yeniden çağrılır.
   Komut düğümü sürüklenebilir: TRADCommandDragObject taşır, TRADDesktopView bırakılınca kısayol yapar.
   Ağaçtaki masaüstü dalı da bırakma yeridir: ağaçtan ya da Sayfa'dan sürüklenen komut masaüstüne kısayol olur.
   Ağaç düğüm taşımaz (OnMoveTo); ilk kurulumda bütün gruplar kapalıdır.
   Masaustu verilirse kullanıcının masaüstü ilk kök düğüm olur (MasaustuBasligi): kutular ve klasörler
   alt düğüm, kısayol, dosya ve panolar yaprak; masaüstü değişince ağaç kendini yeniden kurar.
   Sayfa verilirse seçilen menü grubunun çocukları o görünümde döşeme olur (alt menü klasör, komut kısayol);
   klasör döşemesi açılınca ağaçta o menü seçilir. Masaustu.Layout.Settings.MenuPages kapalıysa sayfa yok.
   Geri gösterilen yerin (menü grubu; yaprakta kendi grubu) üst menüsüne, en üstte masaüstüne gider. GeriDugmesi,
   Backspace, Alt+Sol, Alt+Yukarı ve farenin geri tuşu onu çağırır (ağaçta da, iki görünümde de). Geçmiş tutulmaz.
   Adres verilirse breadcrumb adı olan menü gruplarından kurulur (kök masaüstü) ve ağaçla iki yönlü eşlenir. *)

interface

uses
  Winapi.Messages,
  System.Classes,
  System.SysUtils,
  System.Generics.Collections,
  Vcl.Controls,
  Vcl.Menus,
  Vcl.ImgList,
  cxTL,
  cxButtons,
  dxBreadcrumbEdit,
  rad.commands,
  rad.desktop.core,
  rad.desktop.view;

type
  TRadDeskMenuTree = class(TComponent)
  private
    FTree: TcxTreeList;
    FMenu: TMenu;
    FItems: TList<TMenuItem>;
    FExpanded: TList<string>;
    FFilter: string;
    FFilled: Boolean;
    FPending: TMenuItem;
    FOldDblClick: TNotifyEvent;
    FOldKeyDown: TKeyEvent;
    FOldDragMode: TDragMode;
    FOldBeginDrag: TcxTreeListNodeChangingEvent;
    FOldStartDrag: TStartDragEvent;
    FOldDragOver: TDragOverEvent;
    FOldDragDrop: TDragDropEvent;
    FOldMoveTo: TcxTreeListMoveToEvent;
    FDesktop: TRADDesktopView;
    FDesktopCaption: string;
    FDeskNodes: TDictionary<TcxTreeListNode, string>;
    FPendingDesk: string;
    FPage: TRADDesktopView;
    FPendingPage: string;
    FOldFocused: TcxTreeListFocusedNodeChangedEvent;
    FFilling: Boolean;
    FAddress: TdxBreadcrumbEdit;
    FOldPathSelected: TNotifyEvent;
    FCrumbs: TDictionary<string, TdxBreadcrumbEditNode>;
    FSyncingAddress: Boolean;
    FBack: TcxButton;
    FSend: TMenuItem;
    FOldTreeProc: TWndMethod;
    function DeskCaption: string;
    procedure TreeWndProc(var Message: TMessage);
    function TryLocation(ANode: TcxTreeListNode; out AKey: string): Boolean;
    function FocusLocation(const AKey: string): Boolean;
    procedure UpdateButtons;
    procedure BindButton(var AField: TcxButton; AValue: TcxButton);
    procedure SetBack(AValue: TcxButton);
    procedure BackClick(Sender: TObject);
    procedure SetSend(AValue: TMenuItem);
    procedure SendClick(Sender: TObject);
    procedure PageSend(Sender: TObject; AItem: TRadDeskItem);
    procedure SetAddress(AValue: TdxBreadcrumbEdit);
    procedure FillAddress;
    procedure AddCrumbs(ACrumb: TdxBreadcrumbEditNode; ANode: TcxTreeListNode);
    procedure SyncAddress;
    procedure AddressSelected(Sender: TObject);
    procedure SetPage(AValue: TRADDesktopView);
    function PagesOn: Boolean;
    procedure SyncPage(AForce: Boolean);
    procedure ShowMenuPage(ANode: TcxTreeListNode; const AKey: string);
    procedure ShowDesk(ADesk: Boolean);
    procedure PageOpen(Sender: TObject; AItem: TRadDeskItem);
    procedure FocusPending;
    procedure TreeFocusedChanged(Sender: TcxCustomTreeList; APrevFocusedNode, AFocusedNode: TcxTreeListNode);
    procedure SetDesktop(AValue: TRADDesktopView);
    procedure DesktopChanged(Sender: TObject);
    procedure QueueRefresh;
    procedure RefreshDesktop;
    procedure AddDesktop;
    procedure AddDeskItems(AParent: TcxTreeListNode; AGroup: TRadDeskGroup);
    function AddDeskNode(AParent: TcxTreeListNode; const ACaption, AItemId: string): TcxTreeListNode;
    procedure DropDeskNode(ANode: TcxTreeListNode);
    function DeskItemOf(ANode: TcxTreeListNode): TRadDeskItem;
    procedure RunDesk(const AItemId: string);
    class function ScreenOrder(ALayout: TRadDeskLayout): TArray<TRadDeskGroup>; static;
    procedure Track(AItem: TMenuItem);
    procedure UntrackAll;
    procedure AddItems(AParent: TcxTreeListNode; AMenuItem: TMenuItem);
    function Nodes: TArray<TcxTreeListNode>;
    procedure SaveExpanded;
    procedure RestoreExpanded;
    procedure ShowAll;
    procedure ApplyView;
    procedure FocusKey(const AKey: string);
    function ApplyFilter(AParent: TcxTreeListNode; const APath: string): Boolean;
    procedure Activate(ANode: TcxTreeListNode);
    procedure RunPending;
    procedure TreeDblClick(Sender: TObject);
    procedure TreeKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure TreeBeginDrag(Sender: TcxCustomTreeList; ANode: TcxTreeListNode; var Allow: Boolean);
    procedure TreeStartDrag(Sender: TObject; var DragObject: TDragObject);
    function DropId(Source: TObject): string;
    function IsDeskTarget(X, Y: Integer): Boolean;
    procedure TreeDragOver(Sender, Source: TObject; X, Y: Integer; State: TDragState; var Accept: Boolean);
    procedure TreeDragDrop(Sender, Source: TObject; X, Y: Integer);
    procedure TreeMoveTo(Sender: TcxCustomTreeList; AttachNode: TcxTreeListNode;
      AttachMode: TcxTreeListNodeAttachMode; ANodes: TList; var IsCopy, Done: Boolean);
    class function KeyOf(ANode: TcxTreeListNode): string; static;
  protected
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// <summary>Ağacı tek sütunlu, başlıksız, salt okunur gezinme ağacına çevirir ve tıklama/Enter'ı bağlar.
    /// Ağacın önceki OnClick/OnKeyDown olayları zincirde kalır. Doldurmaz: ardından Doldur çağrılır.</summary>
    procedure Bagla(ATree: TcxTreeList; AMenu: TMenu; AImages: TCustomImageList);
    /// <summary>Olayları geri verir ve ağacı boşaltır.</summary>
    procedure Coz;
    /// <summary>Menüyü baştan aktarır. Görünmeyen öğe ve alt öğesi kalmayan grup atlanır; açık gruplar
    /// ve etkin süzme korunur. Giriş, yetki ve menü değişikliğinden sonra çağrılır.</summary>
    procedure Doldur;
    /// <summary>Eşleşmeyen yaprakları gizler, eşleşenin gruplarını açar; boş metin süzmeyi kaldırır
    /// ve süzmeden önceki açık/kapalı durumunu geri getirir.</summary>
    procedure Suz(const AText: string);
    /// <summary>Düğümün menü öğesini hemen çalıştırır. Grup, pasif ya da silinmiş öğede False.</summary>
    function Calistir(ANode: TcxTreeListNode): Boolean;
    /// <summary>Sürüklenebilen düğüm: adı olan, etkin bir komut öğesi. Grup sürüklenmez.</summary>
    function CanDrag(ANode: TcxTreeListNode): Boolean;
    /// <summary>Sürükleme nesnesi: düğümün öğesini taşır; sürüklenemezse nil. VCL serbest bırakır.</summary>
    function DragObjectOf(ANode: TcxTreeListNode): TRADCommandDragObject;
    /// <summary>Düğümün menü öğesi; yoksa nil.</summary>
    function ItemOf(ANode: TcxTreeListNode): TMenuItem;
    property Tree: TcxTreeList read FTree;
    property Menu: TMenu read FMenu;
    /// <summary>Etkin süzme, katlanmış haliyle; süzme yoksa boş.</summary>
    property Filter: string read FFilter;
    /// <summary>Kullanıcının masaüstü: verilince ilk kök düğüm olarak ağaçta görünür ve değiştikçe ağaç
    /// yeniden kurulur. Ağaçtan çalıştırma görünümün ExecuteItem'ıdır (yetki ve OnExecute dahil).</summary>
    property Masaustu: TRADDesktopView read FDesktop write SetDesktop;
    /// <summary>Masaüstü düğümünün başlığı; boşsa Application.Title. Değiştirdikten sonra Doldur çağırın.</summary>
    property MasaustuBasligi: string read FDesktopCaption write FDesktopCaption;
    /// <summary>Menü sayfalarının görünümü (store'a eklenmez). Grup seçilince onun sayfası, masaüstü düğümü
    /// seçilince masaüstü görünür; ağaç Masaustu ile Sayfa'nın Visible'ını değiştirir (Parent'ları ne olursa olsun).</summary>
    property Sayfa: TRADDesktopView read FPage write SetPage;
    /// <summary>Gösterilen yerin üst menüsüne, en üstte masaüstüne gider. Masaüstündeyse ya da gidemezse False.</summary>
    function Geri: Boolean;
    /// <summary>Geri gidilecek bir üst yer var mı (gösterilen yer masaüstü değil).</summary>
    function GeriVar: Boolean;
    /// <summary>Adres çubuğu: ağaç onun düğümlerini Doldur'da kurar ve OnPathSelected'ı zincirler.</summary>
    property Adres: TdxBreadcrumbEdit read FAddress write SetAddress;
    /// <summary>Geri düğmesi: OnClick'ini ve Enabled'ını ağaç yönetir.</summary>
    property GeriDugmesi: TcxButton read FBack write SetBack;
    /// <summary>Odaktaki komutu masaüstüne kısayol olarak koyar (ilk boş hücreye). Zaten oradaysa onu seçer
    /// ve False döner; grup, kilitli ya da Commands'sız masaüstünde de False.</summary>
    function MasaustuneGonder: Boolean;
    function MasaustuneGonderVar: Boolean;
    /// <summary>Ağacın sağ tık menüsündeki "Masaüstüne gönder" öğesi: OnClick'ini ve Enabled'ını ağaç yönetir.
    /// Sayfa görünümünün kısayol menüsünde aynı seçenek kendiliğinden çıkar.</summary>
    property GonderOgesi: TMenuItem read FSend write SetSend;
  end;

implementation

uses
  Winapi.Windows,
  System.Generics.Defaults,
  Vcl.Forms,
  rad.desktop.commands,
  rad.search.match;

const
  CKeySeparator = #31;

{ TRadDeskMenuTree }

constructor TRadDeskMenuTree.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FItems := TList<TMenuItem>.Create;
  FExpanded := TList<string>.Create;
  FDeskNodes := TDictionary<TcxTreeListNode, string>.Create;
  FCrumbs := TDictionary<string, TdxBreadcrumbEditNode>.Create;
end;

destructor TRadDeskMenuTree.Destroy;
begin
  TThread.RemoveQueuedEvents(RunPending);
  TThread.RemoveQueuedEvents(RefreshDesktop);
  TThread.RemoveQueuedEvents(FocusPending);
  SetBack(nil);
  SetSend(nil);
  SetAddress(nil);
  SetPage(nil);
  SetDesktop(nil);
  Coz;
  FreeAndNil(FCrumbs);
  FreeAndNil(FDeskNodes);
  FreeAndNil(FExpanded);
  FreeAndNil(FItems);
  inherited Destroy;
end;

procedure TRadDeskMenuTree.Bagla(ATree: TcxTreeList; AMenu: TMenu; AImages: TCustomImageList);
begin
  if not Assigned(ATree) then
    raise EArgumentNilException.Create('ATree');
  if not Assigned(AMenu) then
    raise EArgumentNilException.Create('AMenu');
  Coz;
  FTree := ATree;
  FMenu := AMenu;
  FTree.FreeNotification(Self);
  FMenu.FreeNotification(Self);
  FTree.Images := AImages;
  if FTree.ColumnCount = 0 then
    FTree.CreateColumn;
  FTree.OptionsView.Headers := False;
  FTree.OptionsView.ColumnAutoWidth := True;
  FTree.OptionsView.Indicator := False;
  FTree.OptionsData.Editing := False;
  FTree.OptionsData.Deleting := False;
  FTree.OptionsSelection.CellSelect := False;
  //FTree.OptionsBehavior.HotTrack := True;
  // Grup tek tıklamayla açılıp kapanır; çift tıklama ikinci kez çevirmesin.
  FTree.OptionsBehavior.ExpandOnDblClick := False;
  // Ağaç menünün sırasını gösterir: kullanıcı başlıktan sıralayamaz (sıralama Doldur'da da temizlenir).
  FTree.OptionsBehavior.Sorting := False;
  FOldDblClick := FTree.OnDblClick;
  FOldKeyDown := FTree.OnKeyDown;
  FTree.OnDblClick := TreeDblClick;
  FTree.OnKeyDown := TreeKeyDown;
  // Komut düğümü masaüstüne ya da ağacın masaüstü dalına sürüklenir; düğümler ağaç içinde yer değiştirmez.
  FOldDragMode := FTree.DragMode;
  FOldBeginDrag := FTree.OnBeginDragNode;
  FOldStartDrag := FTree.OnStartDrag;
  FOldDragOver := FTree.OnDragOver;
  FOldDragDrop := FTree.OnDragDrop;
  FOldMoveTo := FTree.OnMoveTo;
  FTree.DragMode := dmAutomatic;
  FTree.OnBeginDragNode := TreeBeginDrag;
  FTree.OnStartDrag := TreeStartDrag;
  FTree.OnDragOver := TreeDragOver;
  FTree.OnDragDrop := TreeDragDrop;
  FTree.OnMoveTo := TreeMoveTo;
  FOldFocused := FTree.OnFocusedNodeChanged;
  FTree.OnFocusedNodeChanged := TreeFocusedChanged;
  // Farenin yan tuşları WM_APPCOMMAND olarak gelir; VCL'de olayı yok.
  FOldTreeProc := FTree.WindowProc;
  FTree.WindowProc := TreeWndProc;
end;

procedure TRadDeskMenuTree.Coz;
begin
  FPending := nil;
  FPendingDesk := '';
  FDeskNodes.Clear;
  UntrackAll;
  if Assigned(FTree) then
  begin
    FTree.RemoveFreeNotification(Self);
    if not (csDestroying in FTree.ComponentState) then
    begin
      FTree.OnDblClick := FOldDblClick;
      FTree.OnKeyDown := FOldKeyDown;
      FTree.DragMode := FOldDragMode;
      FTree.OnBeginDragNode := FOldBeginDrag;
      FTree.OnStartDrag := FOldStartDrag;
      FTree.OnDragOver := FOldDragOver;
      FTree.OnDragDrop := FOldDragDrop;
      FTree.OnMoveTo := FOldMoveTo;
      FTree.OnFocusedNodeChanged := FOldFocused;
      // Bizden sonra kanca takan olduysa zinciri kırmamak için dokunulmaz.
      if TMethod(FTree.WindowProc).Data = Self then
        FTree.WindowProc := FOldTreeProc;
      FTree.Clear;
    end;
  end;
  if Assigned(FMenu) then
    FMenu.RemoveFreeNotification(Self);
  FTree := nil;
  FMenu := nil;
  FOldDblClick := nil;
  FOldKeyDown := nil;
  FOldBeginDrag := nil;
  FOldStartDrag := nil;
  FOldDragOver := nil;
  FOldDragDrop := nil;
  FOldMoveTo := nil;
  FOldFocused := nil;
  FOldTreeProc := nil;
  FFilled := False;
  FFilter := '';
  FExpanded.Clear;
  FCrumbs.Clear;
  UpdateButtons;
end;

procedure TRadDeskMenuTree.Notification(AComponent: TComponent; Operation: TOperation);
var
  LNodes: TArray<TcxTreeListNode>;
  I: Integer;
begin
  inherited Notification(AComponent, Operation);
  if (Operation <> opRemove) or not Assigned(FItems) then
    Exit;
  if AComponent = FTree then
  begin
    FTree := nil;
    Coz;
  end
  else if AComponent = FMenu then
    Coz
  else if AComponent = FDesktop then
  begin
    // Görünüm yok ediliyor: alanları serbest, dinleyicisinden çıkmaya çalışılmaz.
    FDesktop := nil;
    QueueRefresh;
  end
  else if AComponent = FPage then
    FPage := nil
  else if AComponent = FAddress then
  begin
    FAddress := nil;
    FCrumbs.Clear;
  end
  else if AComponent = FBack then
    FBack := nil
  else if AComponent = FSend then
    FSend := nil
  else if (AComponent is TMenuItem) and Assigned(FItems) and (FItems.Remove(TMenuItem(AComponent)) >= 0) then
  begin
    if FPending = AComponent then
      FPending := nil;
    if Assigned(FTree) and not (csDestroying in FTree.ComponentState) then
    begin
      // Sondan başa: grubu silmek çocuklarını da siler, önceki düğümler etkilenmez.
      LNodes := Nodes;
      for I := High(LNodes) downto 0 do
        if LNodes[I].Data = AComponent then
          LNodes[I].Delete;
    end;
  end;
end;

procedure TRadDeskMenuTree.Track(AItem: TMenuItem);
begin
  if FItems.IndexOf(AItem) < 0 then
  begin
    FItems.Add(AItem);
    AItem.FreeNotification(Self);
  end;
end;

procedure TRadDeskMenuTree.UntrackAll;
var
  LItem: TMenuItem;
begin
  for LItem in FItems do
    LItem.RemoveFreeNotification(Self);
  FItems.Clear;
end;

function TRadDeskMenuTree.Nodes: TArray<TcxTreeListNode>;
var
  LList: TList<TcxTreeListNode>;
  LNode: TcxTreeListNode;
begin
  LList := TList<TcxTreeListNode>.Create;
  try
    if Assigned(FTree) then
    begin
      LNode := FTree.Root.getFirstChild;
      while Assigned(LNode) do
      begin
        LList.Add(LNode);
        LNode := LNode.GetNext;
      end;
    end;
    Result := LList.ToArray;
  finally
    LList.Free;
  end;
end;

procedure TRadDeskMenuTree.AddItems(AParent: TcxTreeListNode; AMenuItem: TMenuItem);
var
  LItem: TMenuItem;
  LNode: TcxTreeListNode;
  I: Integer;
begin
  for I := 0 to AMenuItem.Count - 1 do
  begin
    LItem := AMenuItem.Items[I];
    if not TRadCommandSource.IsShown(LItem) then
      Continue;
    if (LItem.Count = 0) and not TRadCommandSource.IsCommand(LItem) then
      Continue;
    LNode := AParent.AddChild;
    LNode.Texts[0] := StripHotkey(LItem.Caption);
    LNode.ImageIndex := LItem.ImageIndex;
    LNode.SelectedIndex := LItem.ImageIndex;
    LNode.Enabled := LItem.Enabled;
    LNode.Data := LItem;
    Track(LItem);
    if LItem.Count > 0 then
    begin
      AddItems(LNode, LItem);
      // Bütün çocukları gizli ya da yetkisiz grup boş klasör olarak görünmez.
      if LNode.Count = 0 then
        LNode.Delete;
    end;
  end;
end;

class function TRadDeskMenuTree.KeyOf(ANode: TcxTreeListNode): string;
begin
  Result := '';
  while Assigned(ANode) and Assigned(ANode.Parent) do
  begin
    Result := ANode.Texts[0] + CKeySeparator + Result;
    ANode := ANode.Parent;
  end;
end;

procedure TRadDeskMenuTree.SaveExpanded;
var
  LNode: TcxTreeListNode;
begin
  FExpanded.Clear;
  for LNode in Nodes do
    if LNode.HasChildren and LNode.Expanded then
      FExpanded.Add(KeyOf(LNode));
end;

procedure TRadDeskMenuTree.RestoreExpanded;
var
  LNode: TcxTreeListNode;
begin
  for LNode in Nodes do
    if LNode.HasChildren then
      LNode.Expanded := FExpanded.Contains(KeyOf(LNode));
end;

procedure TRadDeskMenuTree.ShowAll;
var
  LNode: TcxTreeListNode;
begin
  for LNode in Nodes do
    LNode.Visible := True;
end;

function TRadDeskMenuTree.ApplyFilter(AParent: TcxTreeListNode; const APath: string): Boolean;
var
  LNode: TcxTreeListNode;
  LShow: Boolean;
begin
  Result := False;
  LNode := AParent.getFirstChild;
  while Assigned(LNode) do
  begin
    if LNode.HasChildren then
      // Grup adı yolda sayılır: 'kasa' yazınca Kasa grubunun bütün yaprakları kalır.
      LShow := ApplyFilter(LNode, Trim(APath + ' ' + LNode.Texts[0]))
    else
      LShow := TRadSearchMatch.Score(FFilter, TRadSearchMatch.Key(LNode.Texts[0], APath)) > TRadSearchMatch.ScoreNone;
    LNode.Visible := LShow;
    Result := Result or LShow;
    LNode := LNode.getNextSibling;
  end;
end;

procedure TRadDeskMenuTree.Doldur;
var
  LFocus: string;
begin
  if not Assigned(FTree) or not Assigned(FMenu) then
    Exit;
  if FFilled and (FFilter = '') then
    SaveExpanded;
  // Her komut çalışınca Sık Kullanılanlar değişir ve ağaç yeniden kurulur; seçili satır yerinde kalsın.
  LFocus := KeyOf(FTree.FocusedNode);
  FTree.BeginUpdate;
  FFilling := True; // düğümler silinip eklenirken odak olayı sayfayı defalarca kurmasın
  try
    FPending := nil;
    FPendingDesk := '';
    FDeskNodes.Clear;
    // DFM'deki sütun SortOrder'ı (ERPPlus'ta soAscending'di) düğümleri alfabetik dizip menü sırasını bozuyordu.
    FTree.ClearSorting;
    FTree.Clear;
    UntrackAll;
    AddDesktop;
    AddItems(FTree.Root, FMenu.Items);
    ApplyView;
    FocusKey(LFocus);
  finally
    FFilling := False;
    FTree.EndUpdate;
  end;
  FFilled := True;
  SyncPage(True);
  FillAddress;
  UpdateButtons;
end;

procedure TRadDeskMenuTree.ApplyView;
begin
  if FFilter <> '' then
  begin
    ApplyFilter(FTree.Root, '');
    FTree.FullExpand;
  end
  else if FFilled then
    RestoreExpanded;
  // İlk kurulumda hepsi kapalı: yeni düğüm kapalı doğar.
end;

procedure TRadDeskMenuTree.FocusKey(const AKey: string);
var
  LNode: TcxTreeListNode;
begin
  if AKey = '' then
    Exit;
  for LNode in Nodes do
    if KeyOf(LNode) = AKey then
    begin
      LNode.Focused := True;
      Exit;
    end;
end;

procedure TRadDeskMenuTree.Suz(const AText: string);
var
  LFilter: string;
begin
  LFilter := TRadSearchMatch.Fold(Trim(AText));
  if (LFilter = FFilter) or not Assigned(FTree) then
    Exit;
  if FFilter = '' then
    SaveExpanded;
  FFilter := LFilter;
  FTree.BeginUpdate;
  try
    if FFilter = '' then
    begin
      ShowAll;
      RestoreExpanded;
    end
    else
    begin
      ApplyFilter(FTree.Root, '');
      FTree.FullExpand;
    end;
  finally
    FTree.EndUpdate;
  end;
end;

function TRadDeskMenuTree.CanDrag(ANode: TcxTreeListNode): Boolean;
var
  LItem: TMenuItem;
begin
  LItem := ItemOf(ANode);
  Result := Assigned(LItem) and (LItem.Name <> '') and LItem.Enabled and TRadCommandSource.IsCommand(LItem);
end;

function TRadDeskMenuTree.DragObjectOf(ANode: TcxTreeListNode): TRADCommandDragObject;
begin
  if CanDrag(ANode) then
    Result := TRADCommandDragObject.Create(FTree, ItemOf(ANode))
  else
    Result := nil;
end;

procedure TRadDeskMenuTree.TreeBeginDrag(Sender: TcxCustomTreeList; ANode: TcxTreeListNode; var Allow: Boolean);
begin
  Allow := CanDrag(ANode);
  if Allow and Assigned(FOldBeginDrag) then
    FOldBeginDrag(Sender, ANode, Allow);
end;

function TRadDeskMenuTree.DropId(Source: TObject): string;
begin
  Result := '';
  if (Source is TRADCommandDragObject) and Assigned(FDesktop) and not FDesktop.Locked then
    Result := TRADCommandDragObject(Source).IdIn(FDesktop.Commands);
end;

function TRadDeskMenuTree.IsDeskTarget(X, Y: Integer): Boolean;
var
  LNode: TcxTreeListNode;
begin
  LNode := FTree.GetNodeAt(X, Y);
  Result := Assigned(LNode) and FDeskNodes.ContainsKey(LNode);
end;

procedure TRadDeskMenuTree.TreeDragOver(Sender, Source: TObject; X, Y: Integer; State: TDragState;
  var Accept: Boolean);
begin
  Accept := (DropId(Source) <> '') and IsDeskTarget(X, Y);
  if not Accept and Assigned(FOldDragOver) then
  begin
    Accept := True;
    FOldDragOver(Sender, Source, X, Y, State, Accept);
  end;
end;

procedure TRadDeskMenuTree.TreeDragDrop(Sender, Source: TObject; X, Y: Integer);
begin
  if (DropId(Source) <> '') and IsDeskTarget(X, Y) then
    FDesktop.PlaceShortcuts(TRADCommandDragObject(Source).IdsIn(FDesktop.Commands))
  else if Assigned(FOldDragDrop) then
    FOldDragDrop(Sender, Source, X, Y);
end;

// Ağaç menüyü gösterir: bırakma sonrası cxTreeList'in düğüm taşıması hep iptal.
procedure TRadDeskMenuTree.TreeMoveTo(Sender: TcxCustomTreeList; AttachNode: TcxTreeListNode;
  AttachMode: TcxTreeListNodeAttachMode; ANodes: TList; var IsCopy, Done: Boolean);
begin
  if Assigned(FOldMoveTo) then
    FOldMoveTo(Sender, AttachNode, AttachMode, ANodes, IsCopy, Done);
  Done := True;
end;

procedure TRadDeskMenuTree.TreeStartDrag(Sender: TObject; var DragObject: TDragObject);
begin
  if Assigned(FOldStartDrag) then
    FOldStartDrag(Sender, DragObject);
  if not Assigned(DragObject) and Assigned(FTree) then
    DragObject := DragObjectOf(FTree.DragNode);
end;

function TRadDeskMenuTree.ItemOf(ANode: TcxTreeListNode): TMenuItem;
begin
  Result := nil;
  if Assigned(ANode) and Assigned(ANode.Data) and FItems.Contains(TMenuItem(ANode.Data)) then
    Result := TMenuItem(ANode.Data);
end;

function TRadDeskMenuTree.Calistir(ANode: TcxTreeListNode): Boolean;
var
  LItem: TMenuItem;
  LDesk: TRadDeskItem;
begin
  LDesk := DeskItemOf(ANode);
  if Assigned(LDesk) then
    Exit(ANode.Enabled and FDesktop.ExecuteItem(LDesk));
  LItem := ItemOf(ANode);
  Result := Assigned(LItem) and LItem.Enabled and TRadCommandSource.IsCommand(LItem);
  if Result then
    LItem.Click;
end;

procedure TRadDeskMenuTree.Activate(ANode: TcxTreeListNode);
var
  LRun: TThreadMethod;
begin
  if not Assigned(ANode) then
    Exit;
  if ANode.HasChildren then
  begin
    ANode.Expanded := not ANode.Expanded;
    Exit;
  end;
  FPending := ItemOf(ANode);
  FPendingDesk := '';
  if not Assigned(FPending) then
  begin
    if not Assigned(DeskItemOf(ANode)) then
      Exit;
    FPendingDesk := FDeskNodes[ANode];
  end;
  // Fare/klavye işlenişi bittikten sonra çalışır; açılan form odağı ağaca geri kaptırmaz.
  LRun := RunPending;
  TThread.ForceQueue(nil, LRun);
end;

procedure TRadDeskMenuTree.RunPending;
var
  LItem: TMenuItem;
  LNode: TcxTreeListNode;
begin
  LItem := FPending;
  FPending := nil;
  if FPendingDesk <> '' then
    RunDesk(FPendingDesk);
  if not Assigned(LItem) then
    Exit;
  for LNode in Nodes do
    if LNode.Data = LItem then
    begin
      Calistir(LNode);
      Exit;
    end;
end;

procedure TRadDeskMenuTree.RunDesk(const AItemId: string);
var
  LNode: TcxTreeListNode;
  LId: string;
begin
  FPendingDesk := '';
  for LNode in Nodes do
    if FDeskNodes.TryGetValue(LNode, LId) and (LId = AItemId) then
    begin
      Calistir(LNode);
      Exit;
    end;
end;

procedure TRadDeskMenuTree.SetDesktop(AValue: TRADDesktopView);
begin
  if AValue = FDesktop then
    Exit;
  if Assigned(FDesktop) then
  begin
    FDesktop.RemoveLayoutListener(DesktopChanged);
    FDesktop.RemoveFreeNotification(Self);
    FDesktop.OnBack := nil;
  end;
  FDesktop := AValue;
  if Assigned(FDesktop) then
  begin
    FDesktop.FreeNotification(Self);
    FDesktop.AddLayoutListener(DesktopChanged);
    FDesktop.OnBack := BackClick;
  end;
  if FFilled and not (csDestroying in ComponentState) then
    Doldur;
end;

procedure TRadDeskMenuTree.SetPage(AValue: TRADDesktopView);
begin
  if AValue = FPage then
    Exit;
  if Assigned(FPage) then
  begin
    FPage.OnOpenPage := nil;
    FPage.OnBack := nil;
    FPage.OnSendToDesktop := nil;
    FPage.RemoveFreeNotification(Self);
  end;
  FPage := AValue;
  if Assigned(FPage) then
  begin
    FPage.FreeNotification(Self);
    FPage.OnOpenPage := PageOpen;
    FPage.OnBack := BackClick;
    FPage.OnSendToDesktop := PageSend;
  end;
  if FFilled and not (csDestroying in ComponentState) then
    SyncPage(True);
end;

function TRadDeskMenuTree.PagesOn: Boolean;
begin
  Result := Assigned(FPage) and (not Assigned(FDesktop) or FDesktop.Layout.Settings.MenuPages);
end;

procedure TRadDeskMenuTree.SyncPage(AForce: Boolean);
var
  LNode, LLeaf: TcxTreeListNode;
  LKey: string;
begin
  if not Assigned(FPage) or not Assigned(FTree) or FFilling then
    Exit;
  LNode := FTree.FocusedNode;
  LLeaf := nil;
  // Yaprak kendi grubunun sayfasını açar; kökteki yaprağın grubu yok, masaüstü görünür.
  if Assigned(ItemOf(LNode)) and not LNode.HasChildren then
  begin
    LLeaf := LNode;
    LNode := LNode.Parent;
  end;
  LKey := '';
  if PagesOn and Assigned(ItemOf(LNode)) then
    LKey := ItemOf(LNode).Name; // kalıcı anahtar: adı olmayan grubun sayfası yok
  if LKey = '' then
  begin
    ShowDesk(True);
    Exit;
  end;
  if AForce or (FPage.PageKey <> LKey) then
    ShowMenuPage(LNode, LKey);
  if Assigned(LLeaf) and Assigned(FPage.Commands) then
    FPage.SelectItems([FPage.Commands.IdOf(ItemOf(LLeaf))]);
  ShowDesk(False);
end;

procedure TRadDeskMenuTree.ShowMenuPage(ANode: TcxTreeListNode; const AKey: string);
var
  LPage: TRadDeskLayout;
  LChild: TcxTreeListNode;
  LItem: TMenuItem;

  procedure AddTile(AKind: TRadDeskItemKind; const ATarget, ACaption: string);
  var
    LGroup: TRadDeskGroup;
    LTile: TRadDeskItem;
  begin
    if ATarget = '' then
      Exit;
    // Kimlikler hedeften: kullanıcının taşıdığı ya da sildiği döşeme bir dahaki sefere tanınır.
    LGroup := TRadDeskGroup.Create('', 'page:' + ATarget);
    LGroup.Style := gsIcon;
    LTile := TRadDeskItem.Create(AKind, ATarget, ATarget);
    LTile.Caption := ACaption;
    LGroup.Items.Add(LTile);
    LPage.Groups.Add(LGroup);
  end;

begin
  LPage := TRadDeskLayout.Create;
  try
    if Assigned(FDesktop) then
      LPage.Settings := FDesktop.Layout.Settings;
    LChild := ANode.getFirstChild;
    while Assigned(LChild) do
    begin
      LItem := ItemOf(LChild);
      if Assigned(LItem) and LChild.HasChildren then
        AddTile(dkPage, LItem.Name, LChild.Texts[0])
      else if Assigned(LItem) and Assigned(FPage.Commands) then
        AddTile(dkShortcut, FPage.Commands.IdOf(LItem), '');
      LChild := LChild.getNextSibling;
    end;
    FPage.ShowPage(AKey, LPage);
  finally
    LPage.Free;
  end;
end;

procedure TRadDeskMenuTree.ShowDesk(ADesk: Boolean);
var
  LHadFocus: Boolean;
  LShown: TRADDesktopView;
begin
  // Parent'a bakılmaz: ayrı panele konan sayfa masaüstünü sessizce örtüyordu (ERPPlus, 2026-12-06).
  if not Assigned(FDesktop) then
    Exit;
  LHadFocus := FDesktop.Focused or FPage.Focused;
  FDesktop.Visible := ADesk;
  FPage.Visible := not ADesk;
  // Görünümden Backspace ile gidilince odak gizlenen görünümde kalmasın: ikinci basış da çalışsın.
  if ADesk then
    LShown := FDesktop
  else
    LShown := FPage;
  if LHadFocus and LShown.CanFocus then
    LShown.SetFocus;
end;

procedure TRadDeskMenuTree.PageOpen(Sender: TObject; AItem: TRadDeskItem);
var
  LRun: TThreadMethod;
begin
  // Sıraya alınır: sayfa yeniden kurulunca döşeme serbest kalır, görünümün fare işleyişi henüz bitmedi.
  FPendingPage := AItem.Target;
  TThread.RemoveQueuedEvents(FocusPending);
  LRun := FocusPending;
  TThread.ForceQueue(nil, LRun);
end;

procedure TRadDeskMenuTree.FocusPending;
var
  LKey: string;
begin
  LKey := FPendingPage;
  FPendingPage := '';
  if LKey <> '' then
    FocusLocation(LKey);
end;

procedure TRadDeskMenuTree.TreeFocusedChanged(Sender: TcxCustomTreeList; APrevFocusedNode,
  AFocusedNode: TcxTreeListNode);
begin
  if Assigned(FOldFocused) then
    FOldFocused(Sender, APrevFocusedNode, AFocusedNode);
  SyncPage(False);
  if FFilling then
    Exit;
  SyncAddress;
  UpdateButtons;
end;

function TRadDeskMenuTree.DeskCaption: string;
begin
  Result := FDesktopCaption;
  if Result = '' then
    Result := Application.Title;
end;

function TRadDeskMenuTree.TryLocation(ANode: TcxTreeListNode; out AKey: string): Boolean;
var
  LItem: TMenuItem;
begin
  AKey := '';
  // Yaprak kendi grubunun yeridir; masaüstü düğümleri ve kökteki yaprak masaüstüdür ('').
  if Assigned(ItemOf(ANode)) and not ANode.HasChildren then
    ANode := ANode.Parent;
  LItem := ItemOf(ANode);
  if Assigned(LItem) then
    AKey := LItem.Name; // adı olmayan grup geri dönülecek bir yer değildir
  Result := (AKey <> '') or (not Assigned(LItem) and Assigned(FTree) and
    FDeskNodes.ContainsKey(FTree.Root.getFirstChild));
end;

function TRadDeskMenuTree.FocusLocation(const AKey: string): Boolean;
var
  LNode, LFound: TcxTreeListNode;
begin
  LFound := nil;
  if not Assigned(FTree) then
    Exit(False);
  if AKey = '' then
  begin
    LNode := FTree.Root.getFirstChild;
    if FDeskNodes.ContainsKey(LNode) then
      LFound := LNode;
  end
  else
    for LNode in Nodes do
      if Assigned(ItemOf(LNode)) and (ItemOf(LNode).Name = AKey) then
      begin
        LFound := LNode;
        Break;
      end;
  Result := Assigned(LFound) and LFound.Visible;
  if Result then
  begin
    LFound.MakeVisible;
    LFound.Focused := True;
  end;
end;

function TRadDeskMenuTree.Geri: Boolean;
var
  LNode: TcxTreeListNode;
  LKey: string;
begin
  if not Assigned(FTree) or not TryLocation(FTree.FocusedNode, LKey) or (LKey = '') then
    Exit(False);
  LNode := FTree.FocusedNode;
  if not LNode.HasChildren then
    LNode := LNode.Parent; // yaprak: yeri kendi grubu
  repeat
    LNode := LNode.Parent;
  until (LNode = nil) or (LNode = FTree.Root) or (Assigned(ItemOf(LNode)) and (ItemOf(LNode).Name <> ''));
  if (LNode = nil) or (LNode = FTree.Root) then
    Result := FocusLocation('')
  else
    Result := FocusLocation(ItemOf(LNode).Name);
end;

procedure TRadDeskMenuTree.TreeWndProc(var Message: TMessage);
const
  CBrowserBackward = 1;
begin
  // LParamHi, not HiWord(LParam): the mouse sets bit 15, LParam goes negative and HiWord's DWORD fails {$R+}.
  if (Message.Msg = WM_APPCOMMAND) and ((Message.LParamHi and not $F000) = CBrowserBackward) then
  begin
    Geri;
    Message.Result := 1;
    Exit;
  end;
  FOldTreeProc(Message);
end;

function TRadDeskMenuTree.GeriVar: Boolean;
var
  LKey: string;
begin
  Result := Assigned(FTree) and TryLocation(FTree.FocusedNode, LKey) and (LKey <> '');
end;

procedure TRadDeskMenuTree.UpdateButtons;
begin
  if Assigned(FBack) then
    FBack.Enabled := GeriVar;
  if Assigned(FSend) then
    FSend.Enabled := MasaustuneGonderVar;
end;

function TRadDeskMenuTree.MasaustuneGonderVar: Boolean;
begin
  Result := Assigned(FTree) and Assigned(FDesktop) and not FDesktop.Locked and Assigned(FDesktop.Commands) and
    CanDrag(FTree.FocusedNode);
end;

function TRadDeskMenuTree.MasaustuneGonder: Boolean;
begin
  Result := MasaustuneGonderVar and FDesktop.PlaceShortcut(FDesktop.Commands.IdOf(ItemOf(FTree.FocusedNode)));
end;

procedure TRadDeskMenuTree.SetSend(AValue: TMenuItem);
begin
  if AValue = FSend then
    Exit;
  if Assigned(FSend) then
  begin
    FSend.OnClick := nil;
    FSend.RemoveFreeNotification(Self);
  end;
  FSend := AValue;
  if Assigned(FSend) then
  begin
    FSend.FreeNotification(Self);
    FSend.OnClick := SendClick;
  end;
  UpdateButtons;
end;

procedure TRadDeskMenuTree.SendClick(Sender: TObject);
begin
  MasaustuneGonder;
end;

// Sayfadaki kısayolun "Masaüstüne gönder"i: seçimin parçasıysa seçilen kısayolların hepsi gider.
procedure TRadDeskMenuTree.PageSend(Sender: TObject; AItem: TRadDeskItem);
begin
  if Assigned(FDesktop) and Assigned(FPage) then
    FDesktop.PlaceShortcuts(FPage.SendTargets(AItem));
end;

procedure TRadDeskMenuTree.BindButton(var AField: TcxButton; AValue: TcxButton);
begin
  if AValue = AField then
    Exit;
  if Assigned(AField) then
  begin
    AField.OnClick := nil;
    AField.RemoveFreeNotification(Self);
  end;
  AField := AValue;
  if Assigned(AField) then
  begin
    AField.FreeNotification(Self);
    AField.OnClick := BackClick;
  end;
  UpdateButtons;
end;

procedure TRadDeskMenuTree.SetBack(AValue: TcxButton);
begin
  BindButton(FBack, AValue);
end;

// Geri düğmesi ve görünümlerin OnBack'i.
procedure TRadDeskMenuTree.BackClick(Sender: TObject);
begin
  Geri;
end;

procedure TRadDeskMenuTree.SetAddress(AValue: TdxBreadcrumbEdit);
begin
  if AValue = FAddress then
    Exit;
  if Assigned(FAddress) then
  begin
    FAddress.OnPathSelected := FOldPathSelected;
    FAddress.RemoveFreeNotification(Self);
  end;
  FCrumbs.Clear;
  FAddress := AValue;
  FOldPathSelected := nil;
  if Assigned(FAddress) then
  begin
    FAddress.FreeNotification(Self);
    FOldPathSelected := FAddress.OnPathSelected;
    FAddress.OnPathSelected := AddressSelected;
  end;
  if FFilled and not (csDestroying in ComponentState) then
    FillAddress;
end;

procedure TRadDeskMenuTree.FillAddress;
begin
  if not Assigned(FAddress) or not Assigned(FTree) then
    Exit;
  FCrumbs.Clear;
  FSyncingAddress := True;
  FAddress.BeginUpdate;
  try
    // Seçili düğüm silinmeden önce köke alınır: silinmiş düğüm seçili kalmasın.
    FAddress.Selected := FAddress.Root;
    FAddress.Root.DeleteChildren;
    FAddress.Root.Name := DeskCaption;
    AddCrumbs(FAddress.Root, FTree.Root);
  finally
    FAddress.EndUpdate;
    FSyncingAddress := False;
  end;
  SyncAddress;
end;

procedure TRadDeskMenuTree.AddCrumbs(ACrumb: TdxBreadcrumbEditNode; ANode: TcxTreeListNode);
var
  LNode: TcxTreeListNode;
  LItem: TMenuItem;
  LChild: TdxBreadcrumbEditNode;
begin
  // Yalnız adı olan gruplar: ad yolun parçasıdır (ters bölü içermez), başlık görünen addır.
  LNode := ANode.getFirstChild;
  while Assigned(LNode) do
  begin
    LItem := ItemOf(LNode);
    if Assigned(LItem) and LNode.HasChildren and (LItem.Name <> '') then
    begin
      LChild := ACrumb.AddChild(LItem.Name, LNode.Texts[0], LItem.ImageIndex);
      FCrumbs.AddOrSetValue(LItem.Name, LChild);
      AddCrumbs(LChild, LNode);
    end;
    LNode := LNode.getNextSibling;
  end;
end;

procedure TRadDeskMenuTree.SyncAddress;
var
  LKey: string;
  LCrumb: TdxBreadcrumbEditNode;
begin
  if not Assigned(FAddress) or not Assigned(FTree) or not TryLocation(FTree.FocusedNode, LKey) then
    Exit;
  if LKey = '' then
    LCrumb := FAddress.Root
  else if not FCrumbs.TryGetValue(LKey, LCrumb) then
    Exit;
  // Kodla seçmek de OnPathSelected'ı tetikler; ağaca geri dönmesin.
  FSyncingAddress := True;
  try
    FAddress.Selected := LCrumb;
  finally
    FSyncingAddress := False;
  end;
end;

procedure TRadDeskMenuTree.AddressSelected(Sender: TObject);
var
  LCrumb: TdxBreadcrumbEditNode;
begin
  if Assigned(FOldPathSelected) then
    FOldPathSelected(Sender);
  if FSyncingAddress or not Assigned(FAddress) then
    Exit;
  LCrumb := FAddress.Selected;
  if LCrumb = FAddress.Root then
    FocusLocation('')
  else if Assigned(LCrumb) then
    FocusLocation(LCrumb.Name);
end;

procedure TRadDeskMenuTree.DesktopChanged(Sender: TObject);
begin
  QueueRefresh;
end;

procedure TRadDeskMenuTree.QueueRefresh;
var
  LRun: TThreadMethod;
begin
  if not FFilled or (csDestroying in ComponentState) then
    Exit;
  // Sıraya alınır: masaüstüne bırakma anında ağaç sürüklemenin kaynağıdır, düğümleri silinmemeli.
  TThread.RemoveQueuedEvents(RefreshDesktop);
  LRun := RefreshDesktop;
  TThread.ForceQueue(nil, LRun);
end;

procedure TRadDeskMenuTree.RefreshDesktop;
begin
  if FFilled then
    Doldur;
end;

class function TRadDeskMenuTree.ScreenOrder(ALayout: TRadDeskLayout): TArray<TRadDeskGroup>;
begin
  Result := ALayout.Groups.ToArray;
  TArray.Sort<TRadDeskGroup>(Result, TComparer<TRadDeskGroup>.Construct(
    function(const A, B: TRadDeskGroup): Integer
    begin
      Result := A.Row - B.Row;
      if Result = 0 then
        Result := A.Col - B.Col;
    end));
end;

function TRadDeskMenuTree.AddDeskNode(AParent: TcxTreeListNode; const ACaption, AItemId: string): TcxTreeListNode;
begin
  Result := AParent.AddChild;
  Result.Texts[0] := ACaption;
  FDeskNodes.Add(Result, AItemId);
end;

procedure TRadDeskMenuTree.DropDeskNode(ANode: TcxTreeListNode);
begin
  FDeskNodes.Remove(ANode);
  ANode.Delete;
end;

procedure TRadDeskMenuTree.AddDesktop;
var
  LRoot, LNode: TcxTreeListNode;
  LGroup: TRadDeskGroup;
begin
  if not Assigned(FDesktop) then
    Exit;
  LRoot := AddDeskNode(FTree.Root, DeskCaption, '');
  for LGroup in ScreenOrder(FDesktop.Layout) do
    if LGroup.Style = gsIcon then
      AddDeskItems(LRoot, LGroup)
    else
    begin
      LNode := AddDeskNode(LRoot, LGroup.Title, '');
      AddDeskItems(LNode, LGroup);
      if LNode.Count = 0 then
        DropDeskNode(LNode);
    end;
  // Boş masaüstünün kökü de kalır: ağaçtan masaüstüne sürüklemenin bırakma yeri odur.
end;

procedure TRadDeskMenuTree.AddDeskItems(AParent: TcxTreeListNode; AGroup: TRadDeskGroup);
var
  LItem: TRadDeskItem;
  LInfo: TRadDeskCommandInfo;
  LNode: TcxTreeListNode;
begin
  for LItem in AGroup.Items do
  begin
    // Widget ağaçta anlamsız; eksik ya da yetkisiz kısayol çalıştırılamaz.
    if (LItem.Kind = dkWidget) or (FDesktop.ResolveItem(LItem, LInfo) <> crOk) then
      Continue;
    LNode := AddDeskNode(AParent, LInfo.Caption, LItem.Id);
    LNode.Enabled := LInfo.Enabled;
    // Dosya ve pano simgesi ağacın listesinde yok; kısayolun simgesi menününkiyle aynı sıradadır.
    if LItem.Kind = dkShortcut then
    begin
      LNode.ImageIndex := LInfo.ImageIndex;
      LNode.SelectedIndex := LInfo.ImageIndex;
    end;
  end;
end;

function TRadDeskMenuTree.DeskItemOf(ANode: TcxTreeListNode): TRadDeskItem;
var
  LId: string;
  LGroup: TRadDeskGroup;
  LIndex: Integer;
begin
  Result := nil;
  if not Assigned(FDesktop) or not Assigned(ANode) or not FDeskNodes.TryGetValue(ANode, LId) or (LId = '') then
    Exit;
  LGroup := FDesktop.Layout.GroupOfItem(LId, LIndex);
  if Assigned(LGroup) then
    Result := LGroup.Items[LIndex];
end;

procedure TRadDeskMenuTree.TreeDblClick(Sender: TObject);
begin
  if Assigned(FOldDblClick) then
    FOldDblClick(Sender);
  // Genişletme düğmesine tıklama ağacın kendi işidir; iki kez çevrilmesin.
  if Assigned(FTree) and FTree.HitTest.HitAtNode and not FTree.HitTest.HitAtButton then
    Activate(FTree.HitTest.HitNode);
end;

procedure TRadDeskMenuTree.TreeKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if Assigned(FOldKeyDown) then
    FOldKeyDown(Sender, Key, Shift);
  if (Key = VK_RETURN) and (Shift = []) and Assigned(FTree) and Assigned(FTree.FocusedNode) then
  begin
    Activate(FTree.FocusedNode);
    Key := 0;
  end
  else if ((Shift = [ssAlt]) and ((Key = VK_LEFT) or (Key = VK_UP))) or ((Shift = []) and (Key = VK_BACK)) then
  begin
    Geri;
    Key := 0;
  end;
end;

end.
