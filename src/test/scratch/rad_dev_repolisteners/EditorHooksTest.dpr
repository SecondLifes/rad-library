program EditorHooksTest;

{$APPTYPE CONSOLE}

(* RadCommitEditors / RadCancelEditors (rad.rtl) and TDev.CommitEdit / CancelEdit (Help.Dev).

   Before 2026-11-06 nothing assigned the two hooks, so TRadDataSetPost posted a record without the
   value still open in a cxGrid inplace editor. Measured here:
     - Help.Dev's initialization assigns both hooks;
     - CommitEdit writes an open inplace editor's text into the dataset field (record stays in edit);
     - CancelEdit closes the inplace editor and leaves the field as it was;
     - CommitEdit on a stand-alone DB editor writes its field;
     - TRadApp.Folders.App is the exe's folder (it returned '' before).
   ! Needs a visible window: DevExpress does not open an inplace editor in a hidden grid. *)

uses
  System.SysUtils, System.Classes, System.Variants, Vcl.Forms, Vcl.Controls,
  Data.DB, dxmdaset,
  cxEdit, cxTextEdit, cxDBEdit, cxGrid, cxGridLevel, cxGridCustomTableView, cxGridTableView,
  cxGridDBTableView,
  rad, rad.rtl,
  Help.Dev;

var
  GFailed: Integer = 0;

procedure Check(ACondition: Boolean; const AName: string; const ADetail: string = '');
begin
  if ACondition then
    Writeln('OK   ', AName)
  else
  begin
    Writeln('FAIL ', AName, ' ', ADetail);
    Inc(GFailed);
  end;
end;

type
  TRig = class
    Form: TForm;
    Data: TdxMemData;
    Source: TDataSource;
    Grid: TcxGrid;
    View: TcxGridDBTableView;
    Column: TcxGridDBColumn;
    Edit: TcxDBTextEdit;
    constructor Create;
    destructor Destroy; override;
    function OpenInplace(const AText: string): TcxCustomEdit;
  end;

constructor TRig.Create;
var
  LField: TStringField;
begin
  inherited Create;
  Form := TForm.CreateNew(nil);
  Form.SetBounds(100, 100, 600, 400);
  Data := TdxMemData.Create(Form);
  LField := TStringField.Create(Data);   // dxMemData takes persistent fields, not FieldDefs
  LField.FieldName := 'ad';
  LField.Size := 40;
  LField.DataSet := Data;
  Data.Open;
  Data.Append;   // AppendRecord would fill dxMemData's own RecId field first
  Data.FieldByName('ad').AsString := 'eski';
  Data.Post;
  Source := TDataSource.Create(Form);
  Source.DataSet := Data;
  Grid := TcxGrid.Create(Form);
  Grid.Parent := Form;
  Grid.SetBounds(0, 0, 580, 300);
  View := Grid.CreateView(TcxGridDBTableView) as TcxGridDBTableView;
  Grid.Levels.Add.GridView := View;
  View.DataController.DataSource := Source;
  Column := View.CreateColumn;
  Column.DataBinding.FieldName := 'ad';
  Edit := TcxDBTextEdit.Create(Form);
  Edit.Parent := Form;
  Edit.SetBounds(0, 320, 200, 24);
  Edit.DataBinding.DataSource := Source;
  Edit.DataBinding.DataField := 'ad';
  Form.Show;
  Application.ProcessMessages;
end;

destructor TRig.Destroy;
begin
  Form.Free;
  inherited Destroy;
end;

function TRig.OpenInplace(const AText: string): TcxCustomEdit;
begin
  Grid.SetFocus;
  View.DataController.FocusedRecordIndex := 0;
  View.Controller.FocusedColumn := Column;
  View.Controller.EditingController.ShowEdit(Column);
  Application.ProcessMessages;
  Result := View.Controller.EditingController.Edit;
  if Result is TcxCustomTextEdit then
  begin
    TcxCustomTextEdit(Result).EditingText := AText;
    TcxCustomTextEdit(Result).ModifiedAfterEnter := True;
  end;
end;

procedure Run;
var
  LRig: TRig;
  LEdit: TcxCustomEdit;
begin
  Check(Assigned(RadCommitEditors) and Assigned(RadCancelEditors), 'Help.Dev assigns both hooks');
  LRig := TRig.Create;
  try
    LEdit := LRig.OpenInplace('yeni');
    Check(Assigned(LEdit) and LEdit.IsInplace, 'an inplace editor is open');
    Check(LRig.Data.FieldByName('ad').AsString = 'eski', 'typing alone does not reach the field (red baseline)',
      LRig.Data.FieldByName('ad').AsString);
    TDev.CommitEdit(LEdit);
    Check(LRig.Data.FieldByName('ad').AsString = 'yeni', 'CommitEdit writes the inplace value',
      LRig.Data.FieldByName('ad').AsString);
    Check(LRig.Data.State in dsEditModes, 'the record is left for the Post to write');
    LRig.Data.Cancel;

    LEdit := LRig.OpenInplace('vazgec');
    TDev.CancelEdit(LEdit);
    Check(not LRig.View.Controller.IsEditing, 'CancelEdit closes the inplace editor');
    Check(LRig.Data.FieldByName('ad').AsString = 'eski', 'and does not write the value',
      LRig.Data.FieldByName('ad').AsString);
    if LRig.Data.State in dsEditModes then
      LRig.Data.Cancel;

    LRig.Edit.SetFocus;
    LRig.Data.Edit;
    LRig.Edit.EditingText := 'bagimsiz';
    LRig.Edit.ModifiedAfterEnter := True;
    Check(LRig.Data.FieldByName('ad').AsString = 'eski', 'stand-alone editor not yet written (red baseline)',
      LRig.Data.FieldByName('ad').AsString);
    TDev.CommitEdit(LRig.Edit);
    Check(LRig.Data.FieldByName('ad').AsString = 'bagimsiz', 'CommitEdit writes a stand-alone DB editor',
      LRig.Data.FieldByName('ad').AsString);
    LRig.Data.Cancel;
  finally
    LRig.Free;
  end;
  Check(TRadApp.Folders.App = ExtractFilePath(ParamStr(0)), 'TRadApp.Folders.App is the exe folder',
    TRadApp.Folders.App);
end;

begin
  Application.Initialize;
  try
    Run;
  except
    on E: Exception do
    begin
      Writeln('ERROR ', E.ClassName, ': ', E.Message);
      Inc(GFailed);
    end;
  end;
  if GFailed > 0 then
  begin
    Writeln(GFailed, ' failed');
    ExitCode := 1;
  end
  else
    Writeln('all passed');
end.
