program DesktopDemo;

{ rad.desktop demo. DesktopDemo.exe --shot <folder> writes PNG snapshots and exits; any error goes to
  <folder>\error.txt instead of a dialog, so an unattended run can never hang. }

uses
  System.SysUtils,
  System.IOUtils,
  System.Classes,
  System.UITypes,
  Vcl.Forms,
  Vcl.ExtCtrls,
  Vcl.XPMan,
  rad.desktop.core in '..\..\..\core\rad.desktop.core.pas',
  rad.desktop.commands in '..\..\..\core\rad.desktop.commands.pas',
  rad.desktop.widgets in '..\..\..\core\rad.desktop.widgets.pas',
  rad.desktop.store in '..\..\..\core\rad.desktop.store.pas',
  rad.desktop.paint in '..\..\..\component\rad.desktop.paint.pas',
  rad.desktop.view in '..\..\..\component\rad.desktop.view.pas',
  rad.desktop.dialogs in '..\..\..\component\rad.desktop.dialogs.pas' {RadDeskMenus: TDataModule},
  rad.desktop.picker in '..\..\..\component\rad.desktop.picker.pas' {RadDeskPickerForm},
  rad.desktop.sources in '..\..\..\component\rad.desktop.sources.pas',
  rad.desktop.picture in '..\..\..\component\rad.desktop.picture.pas',
  rad.desktop.appearance in '..\..\..\component\rad.desktop.appearance.pas' {RadDeskAppearanceForm},
  rad.desktop.color in '..\..\..\component\rad.desktop.color.pas' {RadDeskColorForm},
  rad.desktop.palette in '..\..\..\component\rad.desktop.palette.pas',
  rad.desktop.paletteedit in '..\..\..\component\rad.desktop.paletteedit.pas' {RadDeskPaletteForm},
  rad.desktop in '..\..\..\component\rad.desktop.pas',
  DesktopDemoMain in 'DesktopDemoMain.pas' {DemoForm};

type
  // Every unhandled exception is logged with its address (map it with the -GD .map file).
  // -pick opens the shortcut picker modally for a few seconds, the state users report errors in.
  TDemoRun = class
  private
    FOpen, FClose: TTimer;
    FPickOnly: Boolean;
    procedure AppException(Sender: TObject; E: Exception);
    procedure OpenPicker(Sender: TObject);
    procedure ClosePicker(Sender: TObject);
  public
    constructor Create(APickOnly: Boolean);
  end;

constructor TDemoRun.Create(APickOnly: Boolean);
begin
  inherited Create;
  FPickOnly := APickOnly;
  Application.OnException := AppException;
  if APickOnly then
  begin
    FOpen := TTimer.Create(Application);
    FOpen.Interval := 800;
    FOpen.OnTimer := OpenPicker;
    FClose := TTimer.Create(Application);
    FClose.Enabled := False;
    FClose.Interval := 6000;
    FClose.OnTimer := ClosePicker;
  end;
end;

procedure TDemoRun.AppException(Sender: TObject; E: Exception);
begin
  TFile.AppendAllText(TPath.Combine(ExtractFilePath(ParamStr(0)), 'demo_errors.txt'),
    Format('%s: %s @ %p'#13#10, [E.ClassName, E.Message, ExceptAddr]));
  if not FPickOnly then
    Application.ShowException(E);
end;

procedure TDemoRun.OpenPicker(Sender: TObject);
var
  LIds: TArray<string>;
begin
  FOpen.Enabled := False;
  FClose.Enabled := True;
  TRadDeskPickerForm.Execute(TRadDesktop.Commands.All, LIds);
  Application.Terminate;
end;

procedure TDemoRun.ClosePicker(Sender: TObject);
begin
  FClose.Enabled := False;
  if Assigned(Screen.ActiveForm) and Screen.ActiveForm.Visible and (fsModal in Screen.ActiveForm.FormState) then
    Screen.ActiveForm.ModalResult := mrCancel;
end;

procedure RunShots(const AFolder: string);
begin
  ForceDirectories(AFolder);
  try
    Application.CreateForm(TDemoForm, DemoForm);
    DemoForm.Show;
    DemoForm.Shots(AFolder);
    DemoForm.Free;
  except
    on E: Exception do
      TFile.WriteAllText(TPath.Combine(AFolder, 'error.txt'), E.ClassName + ': ' + E.Message);
  end;
end;

begin
  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  if FindCmdLineSwitch('shot') then
  begin
    RunShots(ParamStr(ParamCount));
    Exit;
  end;
  ReportMemoryLeaksOnShutdown := not FindCmdLineSwitch('pick');
  TDemoRun.Create(FindCmdLineSwitch('pick'));
  Application.CreateForm(TDemoForm, DemoForm);
  Application.Run;
end.
