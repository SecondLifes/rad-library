unit rad.desktop.appearance;

(* "Görünüm" dialog of the ERP desktop. Genel: tile size, theme and background (theme, colour, gradient,
   picture). Renkler: the user's own palette, one TdxColorEdit row per colour role, started from any
   ready-made colours (the program's skin, dark, light, every linked DevExpress skin, saved templates)
   and saved as named templates. Every change is previewed live on the desktop; Vazgeç puts the old look
   back, Tamam saves it with the user's layout. Layout lives in the DFM; the colour rows and the preset
   list come from data (role table, linked skins, templates). *)

interface

uses
  System.SysUtils,
  System.Classes,
  System.Variants,
  System.Generics.Collections,
  Vcl.Graphics,
  Vcl.Controls,
  Vcl.Forms,
  Vcl.ExtCtrls,
  Vcl.Dialogs,
  dxCore,
  cxGraphics,
  cxControls,
  cxLookAndFeels,
  cxLookAndFeelPainters,
  cxStyles,
  cxContainer,
  cxEdit,
  cxTextEdit,
  cxMaskEdit,
  cxDropDownEdit,
  cxButtonEdit,
  cxLabel,
  cxTrackBar,
  cxButtons,
  cxPC,
  cxInplaceContainer,
  cxVGrid,
  dxColorEdit,
  cxFontNameComboBox,
  cxSpinEdit,
  cxCheckBox,
  rad.desktop.core,
  rad.desktop.theme;

type
  TRadDeskPresetKind = (pkProgram, pkDark, pkLight, pkTemplate);

  TRadDeskPreset = record
    Kind: TRadDeskPresetKind;
    Name: string;
    Caption: string;
  end;

  TRadDeskAppearanceForm = class(TForm)
    pcMain: TcxPageControl;
    tsGeneral: TcxTabSheet;
    tsColors: TcxTabSheet;
    lblSize: TcxLabel;
    cbSize: TcxComboBox;
    lblIconSize: TcxLabel;
    cbIconSize: TcxComboBox;
    lblTheme: TcxLabel;
    cbTheme: TcxComboBox;
    lblBack: TcxLabel;
    cbBack: TcxComboBox;
    lblColor1: TcxLabel;
    cbColor1: TdxColorEdit;
    btnMore1: TcxButton;
    lblColor2: TcxLabel;
    cbColor2: TdxColorEdit;
    btnMore2: TcxButton;
    lblPicture: TcxLabel;
    edtPicture: TcxButtonEdit;
    lblMode: TcxLabel;
    cbMode: TcxComboBox;
    lblDim: TcxLabel;
    tbDim: TcxTrackBar;
    lblFont: TcxLabel;
    cbFont: TcxFontNameComboBox;
    lblFontSize: TcxLabel;
    seFontSize: TcxSpinEdit;
    chkBold: TcxCheckBox;
    chkPlate: TcxCheckBox;
    chkSingleClick: TcxCheckBox;
    chkMenuPages: TcxCheckBox;
    pnlColorTools: TPanel;
    lblPreset: TcxLabel;
    cbPreset: TcxComboBox;
    btnApply: TcxButton;
    btnSaveTemplate: TcxButton;
    btnDeleteTemplate: TcxButton;
    vgColors: TcxVerticalGrid;
    pnlButtons: TPanel;
    btnOk: TcxButton;
    btnCancel: TcxButton;
    dlgPicture: TOpenDialog;
    procedure SettingChanged(Sender: TObject);
    procedure edtPictureButtonClick(Sender: TObject; AButtonIndex: Integer);
    procedure SkinColorSet(Sender: TObject; var ASet: dxCore.TColors);
    procedure btnMoreClick(Sender: TObject);
    procedure btnApplyClick(Sender: TObject);
    procedure btnSaveTemplateClick(Sender: TObject);
    procedure btnDeleteTemplateClick(Sender: TObject);
    procedure cbPresetChange(Sender: TObject);
    procedure vgColorsEditValueChanged(Sender: TObject; ARowProperties: TcxCustomEditorRowProperties);
  private
    FLoading: Boolean;
    FOnPreview: TProc<TRadDeskSettings>;
    FBase: TRadDeskTheme;
    FPalette: TRadDeskPalette;
    FRows: array[TRadDeskPaletteRole] of TcxEditorRow;
    FOpacityRow: TcxEditorRow;
    FTemplates: TList<TPair<string, TArray<Integer>>>;
    FPresets: TArray<TRadDeskPreset>;
    procedure BuildRows;
    procedure ShowPalette;
    procedure FillPresets(const ASelect: string);
    procedure LoadTemplates(const AJson: string);
    function TemplatesJson: string;
    function TemplateIndex(const AName: string): Integer;
    procedure SeedPalette;
    procedure MakeCustom;
    procedure EnableControls;
    procedure Preview;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// <summary>Fills the controls from ASettings without previewing.</summary>
    procedure Load(const ASettings: TRadDeskSettings);
    /// <summary>The settings the controls show now.</summary>
    function Read: TRadDeskSettings;
    /// <summary>Sets a colour as an edit in the grid would (makes the theme "Özel"); for tests.</summary>
    procedure EditRole(ARole: TRadDeskPaletteRole; AColor: TColor);
    /// <summary>Applies the ready-made colours captioned ACaption; False when there is no such entry.</summary>
    function ApplyPreset(const ACaption: string): Boolean;
    /// <summary>Saves the current palette as template AName (replacing one of the same name).</summary>
    procedure SaveTemplate(const AName: string);
    procedure DeleteTemplate(const AName: string);
    /// <summary>Captions of the ready-made colours, in list order.</summary>
    function PresetCaptions: TArray<string>;
    /// <summary>The theme a new custom palette starts from (the skin with the developer's palette).</summary>
    property Base: TRadDeskTheme read FBase write FBase;
    property Palette: TRadDeskPalette read FPalette;
    /// <summary>Shows the dialog; APreview is called on every change. True with the chosen settings.</summary>
    class function Execute(const ASettings: TRadDeskSettings; const ABase: TRadDeskTheme;
      const APreview: TProc<TRadDeskSettings>; out AResult: TRadDeskSettings): Boolean; static;
  end;

implementation

{$R *.dfm}

uses
  System.Math,
  System.UITypes,
  mormot.core.base,
  mormot.core.unicode,
  mormot.core.variants,
  dxColorDialog,
  dxColorGallery,
  dxMessageDialog,
  dxInputDialogs;

const
  CSizes: array[0..3] of Integer = (40, 48, 56, 64);
  CCustomItem = 3;
  COpacityCaption = 'Kutu opaklığı (0-255)';
  COpacityCategory = 'Kutu';
  COpacityTag = -1;
  CMaxOpacity = 255;
  CPresetCaptions: array[pkProgram..pkLight] of string = ('Programın teması', 'Koyu', 'Açık');
  CTemplatePrefix = 'Şablon: ';

class function TRadDeskAppearanceForm.Execute(const ASettings: TRadDeskSettings; const ABase: TRadDeskTheme;
  const APreview: TProc<TRadDeskSettings>; out AResult: TRadDeskSettings): Boolean;
var
  LForm: TRadDeskAppearanceForm;
begin
  LForm := TRadDeskAppearanceForm.Create(nil);
  try
    LForm.Base := ABase;
    LForm.Load(ASettings);
    LForm.FOnPreview := APreview;
    Result := LForm.ShowModal = mrOk;
    AResult := LForm.Read;
  finally
    LForm.Free;
  end;
end;

constructor TRadDeskAppearanceForm.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FPalette := TRadDeskPalette.Create;
  FTemplates := TList<TPair<string, TArray<Integer>>>.Create;
  FBase := TRadDeskSkin.Theme;
  BuildRows;
  pcMain.ActivePage := tsGeneral;
end;

destructor TRadDeskAppearanceForm.Destroy;
begin
  FTemplates.Free;
  FPalette.Free;
  inherited Destroy;
end;

{ --- general page --- }

procedure TRadDeskAppearanceForm.Load(const ASettings: TRadDeskSettings);
var
  I: Integer;
begin
  FLoading := True;
  try
    cbSize.ItemIndex := 1;
    for I := 0 to High(CSizes) do
      if ASettings.CellSize = CSizes[I] then
        cbSize.ItemIndex := I;
    // Item 0 is the view's own IconSize; the others are RAD_DESK_ICON_SIZES in order.
    cbIconSize.ItemIndex := 0;
    for I := 0 to High(RAD_DESK_ICON_SIZES) do
      if ASettings.IconSize = RAD_DESK_ICON_SIZES[I] then
        cbIconSize.ItemIndex := I + 1;
    // Item 0 is the default, which follows the program's skin; 2 is the old explicit "skin" value.
    if ASettings.Theme in [0, 1] then
      cbTheme.ItemIndex := ASettings.Theme + 1
    else if ASettings.Theme = RAD_DESK_THEME_CUSTOM then
      cbTheme.ItemIndex := CCustomItem
    else
      cbTheme.ItemIndex := 0;
    cbBack.ItemIndex := Ord(ASettings.BackKind);
    cbColor1.ColorValue := TRadDeskDraw.ToColor(ASettings.BackColor1);
    cbColor2.ColorValue := TRadDeskDraw.ToColor(ASettings.BackColor2);
    edtPicture.Text := ASettings.BackPicture;
    cbMode.ItemIndex := Ord(ASettings.PictureMode);
    tbDim.Position := ASettings.Dim;
    cbFont.FontName := ASettings.FontName;
    if ASettings.FontSize > 0 then
      seFontSize.Value := ASettings.FontSize
    else
      seFontSize.Value := RAD_DESK_FONT_DEFAULT;
    chkBold.Checked := ASettings.CaptionBold;
    chkPlate.Checked := ASettings.CaptionPlate;
    chkSingleClick.Checked := ASettings.SingleClick;
    chkMenuPages.Checked := ASettings.MenuPages;
    FPalette.FromJson(ASettings.Palette);
    LoadTemplates(ASettings.Templates);
    FillPresets('');
    ShowPalette;
  finally
    FLoading := False;
  end;
  EnableControls;
end;

function TRadDeskAppearanceForm.Read: TRadDeskSettings;
begin
  Result := TRadDeskSettings.Default;
  if cbSize.ItemIndex >= 0 then
    Result.CellSize := CSizes[cbSize.ItemIndex];
  if cbIconSize.ItemIndex > 0 then
    Result.IconSize := RAD_DESK_ICON_SIZES[cbIconSize.ItemIndex - 1];
  if cbTheme.ItemIndex = CCustomItem then
    Result.Theme := RAD_DESK_THEME_CUSTOM
  else
    Result.Theme := Max(0, cbTheme.ItemIndex) - 1;
  Result.BackKind := TRadDeskBackKind(Max(0, cbBack.ItemIndex));
  Result.BackColor1 := TRadDeskDraw.FromColor(cbColor1.ColorValue);
  Result.BackColor2 := TRadDeskDraw.FromColor(cbColor2.ColorValue);
  Result.BackPicture := Trim(edtPicture.Text);
  Result.PictureMode := TRadDeskPictureMode(Max(0, cbMode.ItemIndex));
  Result.Dim := tbDim.Position;
  Result.FontName := Trim(cbFont.FontName);
  // The default size is saved as 0, so a later change of the default reaches the user too.
  Result.FontSize := EnsureRange(Integer(seFontSize.Value), RAD_DESK_FONT_MIN, RAD_DESK_FONT_MAX);
  if Result.FontSize = RAD_DESK_FONT_DEFAULT then
    Result.FontSize := 0;
  Result.CaptionBold := chkBold.Checked;
  Result.CaptionPlate := chkPlate.Checked;
  Result.SingleClick := chkSingleClick.Checked;
  Result.MenuPages := chkMenuPages.Checked;
  // The palette is kept even when another theme is chosen: switching back to "Özel" finds it again.
  if not FPalette.IsEmpty then
    Result.Palette := FPalette.ToJson;
  Result.Templates := TemplatesJson;
end;

procedure TRadDeskAppearanceForm.EnableControls;
var
  LKind: TRadDeskBackKind;
begin
  LKind := TRadDeskBackKind(Max(0, cbBack.ItemIndex));
  cbColor1.Enabled := LKind in [bkColor, bkGradient, bkPicture];
  btnMore1.Enabled := cbColor1.Enabled;
  cbColor2.Enabled := LKind = bkGradient;
  btnMore2.Enabled := cbColor2.Enabled;
  edtPicture.Enabled := LKind = bkPicture;
  cbMode.Enabled := LKind = bkPicture;
  tbDim.Enabled := LKind = bkPicture;
  btnDeleteTemplate.Enabled := (cbPreset.ItemIndex >= 0) and (cbPreset.ItemIndex <= High(FPresets)) and
    (FPresets[cbPreset.ItemIndex].Kind = pkTemplate);
end;

procedure TRadDeskAppearanceForm.Preview;
begin
  if Assigned(FOnPreview) then
    FOnPreview(Read);
end;

procedure TRadDeskAppearanceForm.SettingChanged(Sender: TObject);
begin
  if FLoading then
    Exit;
  if (Sender = cbTheme) and (cbTheme.ItemIndex = CCustomItem) then
  begin
    SeedPalette;
    ShowPalette;
  end;
  EnableControls;
  Preview;
end;

procedure TRadDeskAppearanceForm.SkinColorSet(Sender: TObject; var ASet: dxCore.TColors);
begin
  TRadDeskSkin.FillGallery(ASet);
end;

procedure TRadDeskAppearanceForm.btnMoreClick(Sender: TObject);
var
  LEdit: TdxColorEdit;
  LColor: TColor;
begin
  if Sender = btnMore2 then
    LEdit := cbColor2
  else
    LEdit := cbColor1;
  LColor := LEdit.ColorValue;
  if TdxGlobalColorDialog.Execute(LColor, Handle) then
  begin
    LEdit.ColorValue := LColor;
    SettingChanged(LEdit);
  end;
end;

procedure TRadDeskAppearanceForm.edtPictureButtonClick(Sender: TObject; AButtonIndex: Integer);
begin
  dlgPicture.Filter := TRadDeskPicture.DialogFilter;
  dlgPicture.FileName := edtPicture.Text;
  if not dlgPicture.Execute(Handle) then
    Exit;
  edtPicture.Text := dlgPicture.FileName;
  SettingChanged(Sender);
end;

{ --- colours page --- }

procedure TRadDeskAppearanceForm.BuildRows;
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
        if LInfo.Category = COpacityCategory then
          LBoxCategory := LCategory;
      end;
      FRows[LRole] := vgColors.AddChild(LCategory, TcxEditorRow) as TcxEditorRow;
      FRows[LRole].Tag := Ord(LRole);
      FRows[LRole].Properties.Caption := LInfo.Caption;
      FRows[LRole].Properties.DataBinding.ValueType := 'Integer';
      FRows[LRole].Properties.EditPropertiesClass := TdxColorEditProperties;
      LProps := FRows[LRole].Properties.EditProperties as TdxColorEditProperties;
      LProps.ColorSet := csCustom;
      LProps.OnGetCustomColorSet := SkinColorSet;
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

procedure TRadDeskAppearanceForm.ShowPalette;
var
  LRole: TRadDeskPaletteRole;
  LWasLoading: Boolean;
begin
  LWasLoading := FLoading;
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
    FLoading := LWasLoading;
  end;
end;

// Choosing "Özel" the first time starts from the current look, so nothing jumps.
procedure TRadDeskAppearanceForm.SeedPalette;
begin
  if FPalette.IsEmpty then
    FPalette.LoadFromTheme(FBase);
end;

// Editing a colour means the user wants their own palette.
procedure TRadDeskAppearanceForm.MakeCustom;
var
  LWasLoading: Boolean;
begin
  if cbTheme.ItemIndex = CCustomItem then
    Exit;
  LWasLoading := FLoading;
  FLoading := True;
  try
    cbTheme.ItemIndex := CCustomItem;
  finally
    FLoading := LWasLoading;
  end;
end;

procedure TRadDeskAppearanceForm.vgColorsEditValueChanged(Sender: TObject;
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
  // The first edit on an empty palette keeps every other colour as it is now.
  SeedPalette;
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
  MakeCustom;
  Preview;
end;

procedure TRadDeskAppearanceForm.EditRole(ARole: TRadDeskPaletteRole; AColor: TColor);
begin
  FRows[ARole].Properties.Value := Integer(AColor);
  vgColorsEditValueChanged(vgColors, FRows[ARole].Properties);
end;

{ --- ready-made colours and templates --- }

// Compact on purpose (user's wish): {"Mor":[2132,45435,...,216]}, one value per colour role.
procedure TRadDeskAppearanceForm.LoadTemplates(const AJson: string);
var
  LDoc: TDocVariantData;
  LValues: PDocVariantData;
  LArray: TArray<Integer>;
  I, J: Integer;
begin
  FTemplates.Clear;
  if (Trim(AJson) = '') or not LDoc.InitJson(StringToUtf8(AJson), JSON_FAST) or (LDoc.Kind <> dvObject) then
    Exit;
  for I := 0 to LDoc.Count - 1 do
  begin
    LValues := _Safe(LDoc.Values[I]);
    if (LDoc.Names[I] = '') or (LValues^.Kind <> dvArray) then
      Continue;
    SetLength(LArray, LValues^.Count);
    for J := 0 to LValues^.Count - 1 do
      LArray[J] := LValues^.Values[J];
    FTemplates.Add(TPair<string, TArray<Integer>>.Create(Utf8ToString(LDoc.Names[I]), LArray));
  end;
end;

function TRadDeskAppearanceForm.TemplatesJson: string;
var
  LDoc: TDocVariantData;
  LPair: TPair<string, TArray<Integer>>;
  LText: string;
  LValue: Integer;
begin
  if FTemplates.Count = 0 then
    Exit('');
  LDoc.InitFast(dvObject);
  for LPair in FTemplates do
  begin
    // A fresh array per template: TDocVariant copies by reference in fast mode.
    LText := '';
    for LValue in LPair.Value do
      LText := LText + ',' + IntToStr(LValue);
    LDoc.AddValue(StringToUtf8(LPair.Key), _JsonFast(StringToUtf8('[' + Copy(LText, 2, MaxInt) + ']')));
  end;
  Result := Utf8ToString(LDoc.ToJson);
end;

function TRadDeskAppearanceForm.TemplateIndex(const AName: string): Integer;
var
  I: Integer;
begin
  for I := 0 to FTemplates.Count - 1 do
    if SameText(FTemplates[I].Key, AName) then
      Exit(I);
  Result := -1;
end;

// Ready-made colours: the program's look, dark, light, then the user's templates. No list of other skins
// (user decision 2026-11-15): the desktop follows the program's skin.
procedure TRadDeskAppearanceForm.FillPresets(const ASelect: string);
var
  LKind: TRadDeskPresetKind;
  LPreset: TRadDeskPreset;
  I: Integer;

  procedure Add(AKind: TRadDeskPresetKind; const AName, ACaption: string);
  begin
    LPreset.Kind := AKind;
    LPreset.Name := AName;
    LPreset.Caption := ACaption;
    FPresets := FPresets + [LPreset];
  end;

begin
  FPresets := nil;
  for LKind := pkProgram to pkLight do
    Add(LKind, '', CPresetCaptions[LKind]);
  for I := 0 to FTemplates.Count - 1 do
    Add(pkTemplate, FTemplates[I].Key, CTemplatePrefix + FTemplates[I].Key);
  cbPreset.Properties.Items.BeginUpdate;
  try
    cbPreset.Properties.Items.Clear;
    for LPreset in FPresets do
      cbPreset.Properties.Items.Add(LPreset.Caption);
  finally
    cbPreset.Properties.Items.EndUpdate;
  end;
  cbPreset.ItemIndex := Max(0, cbPreset.Properties.Items.IndexOf(ASelect));
end;

function TRadDeskAppearanceForm.PresetCaptions: TArray<string>;
var
  LPreset: TRadDeskPreset;
begin
  Result := nil;
  for LPreset in FPresets do
    Result := Result + [LPreset.Caption];
end;

function TRadDeskAppearanceForm.ApplyPreset(const ACaption: string): Boolean;
var
  LIndex: Integer;
begin
  LIndex := cbPreset.Properties.Items.IndexOf(ACaption);
  Result := LIndex >= 0;
  if not Result then
    Exit;
  cbPreset.ItemIndex := LIndex;
  case FPresets[LIndex].Kind of
    pkProgram: FPalette.LoadFromTheme(FBase);
    pkDark: FPalette.LoadFromTheme(TRadDeskTheme.Dark);
    pkLight: FPalette.LoadFromTheme(TRadDeskTheme.Light);
    pkTemplate: FPalette.FromValues(FTemplates[TemplateIndex(FPresets[LIndex].Name)].Value);
  end;
  ShowPalette;
  MakeCustom;
  EnableControls;
  Preview;
end;

procedure TRadDeskAppearanceForm.SaveTemplate(const AName: string);
var
  LIndex: Integer;
  LName: string;
begin
  LName := Trim(AName);
  if LName = '' then
    Exit;
  SeedPalette;
  LIndex := TemplateIndex(LName);
  if LIndex >= 0 then
    FTemplates[LIndex] := TPair<string, TArray<Integer>>.Create(FTemplates[LIndex].Key, FPalette.ToValues)
  else
    FTemplates.Add(TPair<string, TArray<Integer>>.Create(LName, FPalette.ToValues));
  FillPresets(CTemplatePrefix + FTemplates[TemplateIndex(LName)].Key);
  EnableControls;
  Preview;
end;

procedure TRadDeskAppearanceForm.DeleteTemplate(const AName: string);
var
  LIndex: Integer;
begin
  LIndex := TemplateIndex(AName);
  if LIndex < 0 then
    Exit;
  FTemplates.Delete(LIndex);
  FillPresets('');
  EnableControls;
  Preview;
end;

procedure TRadDeskAppearanceForm.cbPresetChange(Sender: TObject);
begin
  EnableControls;
end;

procedure TRadDeskAppearanceForm.btnApplyClick(Sender: TObject);
begin
  if cbPreset.ItemIndex >= 0 then
    ApplyPreset(cbPreset.Properties.Items[cbPreset.ItemIndex]);
end;

procedure TRadDeskAppearanceForm.btnSaveTemplateClick(Sender: TObject);
var
  LName: string;
begin
  LName := '';
  if (cbPreset.ItemIndex >= 0) and (FPresets[cbPreset.ItemIndex].Kind = pkTemplate) then
    LName := FPresets[cbPreset.ItemIndex].Name;
  if dxInputQuery('Şablon olarak kaydet', 'Şablon adı (aynı ad varsa üzerine yazılır):', LName) then
    SaveTemplate(LName);
end;

procedure TRadDeskAppearanceForm.btnDeleteTemplateClick(Sender: TObject);
var
  LName: string;
begin
  if (cbPreset.ItemIndex < 0) or (FPresets[cbPreset.ItemIndex].Kind <> pkTemplate) then
    Exit;
  LName := FPresets[cbPreset.ItemIndex].Name;
  if dxMessageDlg(Format('"%s" şablonu silinsin mi?', [LName]), mtConfirmation, [mbYes, mbNo], 0) = mrYes then
    DeleteTemplate(LName);
end;

end.
