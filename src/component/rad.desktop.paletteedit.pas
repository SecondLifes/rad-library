unit rad.desktop.paletteedit;

(* "Renkleri düzenle" dialog of the ERP desktop: one TdxColorEdit row per colour role of
   TRadDeskPalette, grouped like the role table, plus the box opacity. The grid is in the DFM; its rows
   come from the role table (one per runtime definition), so a new role needs no form change.
   Every edit is previewed live through the caller's callback. *)

interface

uses
  System.SysUtils,
  System.Classes,
  System.Variants,
  Vcl.Graphics,
  Vcl.Controls,
  Vcl.Forms,
  Vcl.ExtCtrls,
  dxCore,
  cxGraphics,
  cxControls,
  cxLookAndFeels,
  cxLookAndFeelPainters,
  cxStyles,
  cxEdit,
  cxInplaceContainer,
  cxVGrid,
  cxButtons,
  rad.desktop.paint,
  rad.desktop.palette;

type
  TRadDeskPaletteForm = class(TForm)
    vgColors: TcxVerticalGrid;
    pnlButtons: TPanel;
    btnFromTheme: TcxButton;
    btnOk: TcxButton;
    btnCancel: TcxButton;
    procedure vgColorsEditValueChanged(Sender: TObject; ARowProperties: TcxCustomEditorRowProperties);
    procedure btnFromThemeClick(Sender: TObject);
  private
    FPalette: TRadDeskPalette;
    FBase: TRadDeskTheme;
    FRows: array[TRadDeskPaletteRole] of TcxEditorRow;
    FOpacityRow: TcxEditorRow;
    FLoading: Boolean;
    FOnPreview: TProc<string>;
    procedure BuildRows;
    procedure ShowPalette;
    procedure SkinColorSet(Sender: TObject; var ASet: dxCore.TColors);
    procedure Preview;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// <summary>Shows AJson; an empty palette starts from ABase (the current look).</summary>
    procedure Load(const AJson: string; const ABase: TRadDeskTheme);
    /// <summary>Sets a role as an edit in the grid would (previews); for tests.</summary>
    procedure EditRole(ARole: TRadDeskPaletteRole; AColor: TColor);
    function Json: string;
    property Palette: TRadDeskPalette read FPalette;
    /// <summary>True with the edited palette JSON; APreview gets it after every change.</summary>
    class function Execute(const AJson: string; const ABase: TRadDeskTheme; const APreview: TProc<string>;
      out AResult: string): Boolean; static;
  end;

implementation

{$R *.dfm}

uses
  cxSpinEdit,
  dxColorEdit,
  dxColorGallery,
  rad.desktop.skin;

const
  COpacityCaption = 'Kutu opaklığı (0-255)';
  COpacityCategory = 'Kutu';
  CMaxOpacity = 255;
  COpacityTag = -1;

constructor TRadDeskPaletteForm.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FPalette := TRadDeskPalette.Create;
  BuildRows;
end;

destructor TRadDeskPaletteForm.Destroy;
begin
  FPalette.Free;
  inherited Destroy;
end;

class function TRadDeskPaletteForm.Execute(const AJson: string; const ABase: TRadDeskTheme;
  const APreview: TProc<string>; out AResult: string): Boolean;
var
  LForm: TRadDeskPaletteForm;
begin
  LForm := TRadDeskPaletteForm.Create(nil);
  try
    LForm.Load(AJson, ABase);
    LForm.FOnPreview := APreview;
    Result := LForm.ShowModal = mrOk;
    AResult := LForm.Json;
  finally
    LForm.Free;
  end;
end;

procedure TRadDeskPaletteForm.BuildRows;
var
  LRole: TRadDeskPaletteRole;
  LInfo: TRadDeskPaletteRoleInfo;
  LCategory, LBoxCategory: TcxCategoryRow;
  LLast: string;
  LProps: TdxColorEditProperties;
  LSpin: TcxSpinEditProperties;
begin
  LCategory := nil;
  LBoxCategory := nil;
  LLast := '';
  vgColors.BeginUpdate;
  try
    for LRole := Low(TRadDeskPaletteRole) to High(TRadDeskPaletteRole) do
    begin
      LInfo := TRadDeskPalette.Info(LRole);
      if LInfo.Category <> LLast then
      begin
        LCategory := vgColors.Add(TcxCategoryRow) as TcxCategoryRow;
        LCategory.Properties.Caption := LInfo.Category;
        LLast := LInfo.Category;
      end;
      FRows[LRole] := vgColors.AddChild(LCategory, TcxEditorRow) as TcxEditorRow;
      FRows[LRole].Tag := Ord(LRole);
      FRows[LRole].Properties.Caption := LInfo.Caption;
      FRows[LRole].Properties.DataBinding.ValueType := 'Integer';
      FRows[LRole].Properties.EditPropertiesClass := TdxColorEditProperties;
      LProps := FRows[LRole].Properties.EditProperties as TdxColorEditProperties;
      LProps.ColorSet := csCustom;
      LProps.OnGetCustomColorSet := SkinColorSet;
      if LInfo.Category = COpacityCategory then
        LBoxCategory := LCategory;
    end;
    // The one alpha the user sets: how solid the boxes are.
    FOpacityRow := vgColors.AddChild(LBoxCategory, TcxEditorRow) as TcxEditorRow;
    FOpacityRow.Tag := COpacityTag;
    FOpacityRow.Properties.Caption := COpacityCaption;
    FOpacityRow.Properties.DataBinding.ValueType := 'Integer';
    FOpacityRow.Properties.EditPropertiesClass := TcxSpinEditProperties;
    LSpin := FOpacityRow.Properties.EditProperties as TcxSpinEditProperties;
    LSpin.MinValue := 0;
    LSpin.MaxValue := CMaxOpacity;
  finally
    vgColors.EndUpdate;
  end;
end;

procedure TRadDeskPaletteForm.ShowPalette;
var
  LRole: TRadDeskPaletteRole;
begin
  FLoading := True;
  try
    for LRole := Low(TRadDeskPaletteRole) to High(TRadDeskPaletteRole) do
      if FPalette.Colors[LRole] = clDefault then
        FRows[LRole].Properties.Value := Null
      else
        FRows[LRole].Properties.Value := Integer(FPalette.Colors[LRole]);
    if FPalette.GroupOpacity < 0 then
      FOpacityRow.Properties.Value := Null
    else
      FOpacityRow.Properties.Value := FPalette.GroupOpacity;
  finally
    FLoading := False;
  end;
end;

procedure TRadDeskPaletteForm.Load(const AJson: string; const ABase: TRadDeskTheme);
begin
  FBase := ABase;
  FPalette.FromJson(AJson);
  if FPalette.IsEmpty then
    FPalette.LoadFromTheme(ABase);
  ShowPalette;
end;

function TRadDeskPaletteForm.Json: string;
begin
  Result := FPalette.ToJson;
end;

procedure TRadDeskPaletteForm.Preview;
begin
  if Assigned(FOnPreview) then
    FOnPreview(FPalette.ToJson);
end;

procedure TRadDeskPaletteForm.SkinColorSet(Sender: TObject; var ASet: dxCore.TColors);
begin
  TRadDeskSkin.FillGallery(ASet);
end;

procedure TRadDeskPaletteForm.vgColorsEditValueChanged(Sender: TObject;
  ARowProperties: TcxCustomEditorRowProperties);
var
  LRow: TcxCustomRow;
  LValue: Variant;
begin
  if FLoading then
    Exit;
  LRow := ARowProperties.Row;
  // Every row here is a TcxEditorRow; Value is protected on the custom ancestor.
  LValue := (ARowProperties as TcxEditorRowProperties).Value;
  if LRow.Tag = COpacityTag then
  begin
    if VarIsNull(LValue) or VarIsEmpty(LValue) then
      FPalette.GroupOpacity := -1
    else
      FPalette.GroupOpacity := LValue;
  end
  else if VarIsNull(LValue) or VarIsEmpty(LValue) then
    FPalette.Colors[TRadDeskPaletteRole(LRow.Tag)] := clDefault
  else
    FPalette.Colors[TRadDeskPaletteRole(LRow.Tag)] := TColor(Integer(LValue));
  Preview;
end;

procedure TRadDeskPaletteForm.EditRole(ARole: TRadDeskPaletteRole; AColor: TColor);
begin
  FRows[ARole].Properties.Value := Integer(AColor);
  vgColorsEditValueChanged(vgColors, FRows[ARole].Properties);
end;

procedure TRadDeskPaletteForm.btnFromThemeClick(Sender: TObject);
begin
  FPalette.LoadFromTheme(FBase);
  ShowPalette;
  Preview;
end;

end.
