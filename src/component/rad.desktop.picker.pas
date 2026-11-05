unit rad.desktop.picker;

(* "Kısayol ekle" dialog of the ERP desktop: searchable, checkable tree of every command the user may
   see, one node per category (checking a category checks all of it). DevExpress controls, so the
   dialog follows the application skin. Layout lives in the DFM; only the nodes are created in code. *)

interface

uses
  Winapi.Windows,
  System.SysUtils,
  System.Classes,
  Vcl.Controls,
  Vcl.Forms,
  Vcl.ExtCtrls,
  cxGraphics,
  cxControls,
  cxLookAndFeels,
  cxLookAndFeelPainters,
  cxCustomData,
  cxStyles,
  cxContainer,
  cxEdit,
  cxTextEdit,
  cxLabel,
  cxButtons,
  cxTL,
  cxInplaceContainer,
  dxScrollbarAnnotations,
  rad.desktop.commands;

type
  TRadDeskPickerForm = class(TForm)
    pnlTop: TPanel;
    edtSearch: TcxTextEdit;
    tlCommands: TcxTreeList;
    colCaption: TcxTreeListColumn;
    colCategory: TcxTreeListColumn;
    pnlBottom: TPanel;
    lblCount: TcxLabel;
    btnOk: TcxButton;
    btnCancel: TcxButton;
    procedure edtSearchChange(Sender: TObject);
    procedure edtSearchKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure tlCommandsNodeCheckChanged(Sender: TcxCustomTreeList; ANode: TcxTreeListNode;
      AState: TcxCheckBoxState);
    procedure tlCommandsDblClick(Sender: TObject);
  private
    FAll: TRadDeskCommandInfos;
    FChecked: TStringList;
    FFilling: Boolean;
    FShown: Integer;
    procedure UpdateCount;
    function CategoryNode(const ACategory: string): TcxTreeListNode;
    function FirstLeaf: TcxTreeListNode;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// <summary>Loads the rows; Execute calls it, a test or a snapshot may call it directly.</summary>
    procedure Load(const ACommands: TRadDeskCommandInfos);
    procedure Fill;
    /// <summary>Checks or unchecks the command AId as a click would; for tests.</summary>
    procedure CheckCommand(const AId: string; AChecked: Boolean);
    /// <summary>Ids of the checked commands, in command order.</summary>
    function CheckedIds: TArray<string>;
    /// <summary>True with the checked ids (in list order) when the user confirmed.</summary>
    class function Execute(const ACommands: TRadDeskCommandInfos; out AIds: TArray<string>): Boolean; static;
  end;

implementation

{$R *.dfm}

uses
  rad.desktop.core;

const
  COL_CAPTION = 0;
  COL_CATEGORY = 1;
  COtherCategory = 'Diğer';

constructor TRadDeskPickerForm.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FChecked := TStringList.Create;
  FChecked.Sorted := True;
  FChecked.Duplicates := dupIgnore;
end;

destructor TRadDeskPickerForm.Destroy;
begin
  FChecked.Free;
  inherited Destroy;
end;

class function TRadDeskPickerForm.Execute(const ACommands: TRadDeskCommandInfos; out AIds: TArray<string>): Boolean;
var
  LForm: TRadDeskPickerForm;
begin
  AIds := nil;
  LForm := TRadDeskPickerForm.Create(nil);
  try
    LForm.Load(ACommands);
    Result := LForm.ShowModal = mrOk;
    if Result then
      AIds := LForm.CheckedIds;
    Result := Result and (Length(AIds) > 0);
  finally
    LForm.Free;
  end;
end;

function TRadDeskPickerForm.CheckedIds: TArray<string>;
var
  LInfo: TRadDeskCommandInfo;
begin
  Result := nil;
  for LInfo in FAll do
    if FChecked.IndexOf(LInfo.Id) >= 0 then
      Result := Result + [LInfo.Id];
end;

procedure TRadDeskPickerForm.Load(const ACommands: TRadDeskCommandInfos);
begin
  FAll := ACommands;
  Fill;
end;

function TRadDeskPickerForm.CategoryNode(const ACategory: string): TcxTreeListNode;
var
  I: Integer;
  LCaption: string;
begin
  LCaption := ACategory;
  if LCaption = '' then
    LCaption := COtherCategory;
  for I := 0 to tlCommands.Root.Count - 1 do
    if tlCommands.Root.Items[I].Texts[COL_CAPTION] = LCaption then
      Exit(tlCommands.Root.Items[I]);
  // Data nil marks a category; a command node carries its index + 1.
  Result := tlCommands.AddChild(tlCommands.Root);
  Result.Texts[COL_CAPTION] := LCaption;
  Result.CheckGroupType := ncgCheckGroup;
  Result.AllowGrayed := True;
end;

procedure TRadDeskPickerForm.Fill;
var
  I: Integer;
  LNode: TcxTreeListNode;
  LNeedle: string;
begin
  LNeedle := TRadDeskNav.Fold(System.SysUtils.Trim(edtSearch.Text));
  FFilling := True;
  FShown := 0;
  tlCommands.BeginUpdate;
  try
    tlCommands.Clear;
    tlCommands.Root.CheckGroupType := ncgCheckGroup;
    for I := 0 to High(FAll) do
    begin
      if (LNeedle <> '') and not TRadDeskNav.Fold(FAll[I].Caption + ' ' + FAll[I].Category).Contains(LNeedle) then
        Continue;
      LNode := tlCommands.AddChild(CategoryNode(FAll[I].Category), Pointer(I + 1));
      LNode.Texts[COL_CAPTION] := FAll[I].Caption;
      LNode.Texts[COL_CATEGORY] := FAll[I].Category;
      LNode.Checked := FChecked.IndexOf(FAll[I].Id) >= 0;
      Inc(FShown);
    end;
    tlCommands.FullExpand;
  finally
    tlCommands.EndUpdate;
    FFilling := False;
  end;
  UpdateCount;
end;

function TRadDeskPickerForm.FirstLeaf: TcxTreeListNode;
begin
  Result := tlCommands.Root.GetFirstChild;
  if Assigned(Result) then
    Result := Result.GetFirstChild;
end;

procedure TRadDeskPickerForm.UpdateCount;
begin
  lblCount.Caption := Format('%d seçili · %d komut', [FChecked.Count, FShown]);
  btnOk.Enabled := FChecked.Count > 0;
end;

procedure TRadDeskPickerForm.CheckCommand(const AId: string; AChecked: Boolean);
var
  LNode: TcxTreeListNode;
begin
  LNode := tlCommands.Root.GetFirstChild;
  while Assigned(LNode) do
  begin
    if Assigned(LNode.Data) and (FAll[Integer(LNode.Data) - 1].Id = AId) then
    begin
      LNode.Checked := AChecked;
      Exit;
    end;
    LNode := LNode.GetNext;
  end;
end;

procedure TRadDeskPickerForm.edtSearchChange(Sender: TObject);
begin
  Fill;
end;

procedure TRadDeskPickerForm.edtSearchKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
var
  LFirst: TcxTreeListNode;
begin
  LFirst := FirstLeaf;
  if (Key = VK_DOWN) and Assigned(LFirst) then
  begin
    tlCommands.SetFocus;
    LFirst.Focused := True;
    Key := 0;
  end;
end;

procedure TRadDeskPickerForm.tlCommandsNodeCheckChanged(Sender: TcxCustomTreeList; ANode: TcxTreeListNode;
  AState: TcxCheckBoxState);
var
  LId: string;
begin
  // A category node: the tree list raises the event again for each child.
  if FFilling or (ANode.Data = nil) then
    Exit;
  LId := FAll[Integer(ANode.Data) - 1].Id;
  if AState = cbsChecked then
    FChecked.Add(LId)
  else if FChecked.IndexOf(LId) >= 0 then
    FChecked.Delete(FChecked.IndexOf(LId));
  UpdateCount;
end;

procedure TRadDeskPickerForm.tlCommandsDblClick(Sender: TObject);
begin
  if Assigned(tlCommands.FocusedNode) and Assigned(tlCommands.FocusedNode.Data) then
    tlCommands.FocusedNode.Checked := not tlCommands.FocusedNode.Checked;
end;

end.
