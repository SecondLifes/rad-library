unit rad.desktop.appearance;

(* "Görünüm" dialog of the ERP desktop: tile size, theme and background (theme, colour, gradient,
   picture). Every change is previewed live on the desktop; Vazgeç puts the old look back, Tamam
   saves it with the user's layout. Layout lives in the DFM. *)

interface

uses
  System.SysUtils,
  System.Classes,
  Vcl.Graphics,
  Vcl.Controls,
  Vcl.Forms,
  Vcl.StdCtrls,
  Vcl.ExtCtrls,
  Vcl.ComCtrls,
  Vcl.Dialogs,
  rad.desktop.core;

type
  TRadDeskAppearanceForm = class(TForm)
    lblSize: TLabel;
    cbSize: TComboBox;
    lblTheme: TLabel;
    cbTheme: TComboBox;
    lblBack: TLabel;
    cbBack: TComboBox;
    lblColor1: TLabel;
    cbColor1: TColorBox;
    lblColor2: TLabel;
    cbColor2: TColorBox;
    lblPicture: TLabel;
    edtPicture: TEdit;
    btnBrowse: TButton;
    lblMode: TLabel;
    cbMode: TComboBox;
    lblDim: TLabel;
    tbDim: TTrackBar;
    pnlButtons: TPanel;
    btnOk: TButton;
    btnCancel: TButton;
    dlgPicture: TOpenDialog;
    procedure SettingChanged(Sender: TObject);
    procedure btnBrowseClick(Sender: TObject);
  private
    FLoading: Boolean;
    FOnPreview: TProc<TRadDeskSettings>;
    procedure Load(const ASettings: TRadDeskSettings);
    function Read: TRadDeskSettings;
    procedure EnableControls;
  public
    /// <summary>Shows the dialog; APreview is called on every change. True with the chosen settings.</summary>
    class function Execute(const ASettings: TRadDeskSettings; const APreview: TProc<TRadDeskSettings>;
      out AResult: TRadDeskSettings): Boolean; static;
  end;

implementation

{$R *.dfm}

uses
  System.Math,
  rad.desktop.paint,
  rad.desktop.picture;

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
    cbTheme.ItemIndex := ASettings.Theme + 1;
    cbBack.ItemIndex := Ord(ASettings.BackKind);
    cbColor1.Selected := TRadDeskDraw.ToColor(ASettings.BackColor1);
    cbColor2.Selected := TRadDeskDraw.ToColor(ASettings.BackColor2);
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
  Result.Theme := cbTheme.ItemIndex - 1;
  Result.BackKind := TRadDeskBackKind(Max(0, cbBack.ItemIndex));
  Result.BackColor1 := TRadDeskDraw.FromColor(cbColor1.Selected);
  Result.BackColor2 := TRadDeskDraw.FromColor(cbColor2.Selected);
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
  cbColor2.Enabled := LKind = bkGradient;
  edtPicture.Enabled := LKind = bkPicture;
  btnBrowse.Enabled := LKind = bkPicture;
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

procedure TRadDeskAppearanceForm.btnBrowseClick(Sender: TObject);
begin
  dlgPicture.Filter := TRadDeskPicture.DialogFilter;
  dlgPicture.FileName := edtPicture.Text;
  if not dlgPicture.Execute(Handle) then
    Exit;
  edtPicture.Text := dlgPicture.FileName;
  SettingChanged(Sender);
end;

end.
