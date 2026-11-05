unit rad.desktop.appearance;

(* "Görünüm" dialog of the ERP desktop: tile size, theme and background (theme, colour, gradient,
   picture). Every change is previewed live on the desktop; Vazgeç puts the old look back, Tamam
   saves it with the user's layout. DevExpress controls, so the dialog follows the application skin;
   the colour galleries show the skin's own colours first. Layout lives in the DFM. *)

interface

uses
  System.SysUtils,
  System.Classes,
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
  cxContainer,
  cxEdit,
  cxTextEdit,
  cxMaskEdit,
  cxDropDownEdit,
  cxButtonEdit,
  cxLabel,
  cxTrackBar,
  cxButtons,
  dxColorEdit,
  rad.desktop.core;

type
  TRadDeskAppearanceForm = class(TForm)
    lblSize: TcxLabel;
    cbSize: TcxComboBox;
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
    pnlButtons: TPanel;
    btnOk: TcxButton;
    btnCancel: TcxButton;
    dlgPicture: TOpenDialog;
    procedure SettingChanged(Sender: TObject);
    procedure edtPictureButtonClick(Sender: TObject; AButtonIndex: Integer);
    procedure SkinColorSet(Sender: TObject; var ASet: dxCore.TColors);
    procedure btnMoreClick(Sender: TObject);
  private
    FLoading: Boolean;
    FOnPreview: TProc<TRadDeskSettings>;
    function Read: TRadDeskSettings;
    procedure EnableControls;
  public
    /// <summary>Fills the controls from ASettings without previewing.</summary>
    procedure Load(const ASettings: TRadDeskSettings);
    /// <summary>Shows the dialog; APreview is called on every change. True with the chosen settings.</summary>
    class function Execute(const ASettings: TRadDeskSettings; const APreview: TProc<TRadDeskSettings>;
      out AResult: TRadDeskSettings): Boolean; static;
  end;

implementation

{$R *.dfm}

uses
  System.Math,
  dxColorDialog,
  rad.desktop.paint,
  rad.desktop.picture,
  rad.desktop.skin;

const
  CSizes: array[0..3] of Integer = (40, 48, 56, 64);

class function TRadDeskAppearanceForm.Execute(const ASettings: TRadDeskSettings;
  const APreview: TProc<TRadDeskSettings>; out AResult: TRadDeskSettings): Boolean;
var
  LForm: TRadDeskAppearanceForm;
begin
  LForm := TRadDeskAppearanceForm.Create(nil);
  try
    LForm.Load(ASettings);
    LForm.FOnPreview := APreview;
    Result := LForm.ShowModal = mrOk;
    AResult := LForm.Read;
  finally
    LForm.Free;
  end;
end;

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
    // Item 0 is the default, which follows the program's skin; 2 is the old explicit "skin" value.
    if ASettings.Theme in [0, 1] then
      cbTheme.ItemIndex := ASettings.Theme + 1
    else
      cbTheme.ItemIndex := 0;
    cbBack.ItemIndex := Ord(ASettings.BackKind);
    cbColor1.ColorValue := TRadDeskDraw.ToColor(ASettings.BackColor1);
    cbColor2.ColorValue := TRadDeskDraw.ToColor(ASettings.BackColor2);
    edtPicture.Text := ASettings.BackPicture;
    cbMode.ItemIndex := Ord(ASettings.PictureMode);
    tbDim.Position := ASettings.Dim;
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
  Result.Theme := Max(0, cbTheme.ItemIndex) - 1;
  Result.BackKind := TRadDeskBackKind(Max(0, cbBack.ItemIndex));
  Result.BackColor1 := TRadDeskDraw.FromColor(cbColor1.ColorValue);
  Result.BackColor2 := TRadDeskDraw.FromColor(cbColor2.ColorValue);
  Result.BackPicture := Trim(edtPicture.Text);
  Result.PictureMode := TRadDeskPictureMode(Max(0, cbMode.ItemIndex));
  Result.Dim := tbDim.Position;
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
end;

procedure TRadDeskAppearanceForm.SettingChanged(Sender: TObject);
begin
  if FLoading then
    Exit;
  EnableControls;
  if Assigned(FOnPreview) then
    FOnPreview(Read);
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

end.
