unit Rad.Editor.FieldPairs;

(* Design-time editor of a TRadFieldPairs property (rad.db): a grid of target/source rows whose combo
   boxes list the fields of the two datasets the owning component reports through IRadFieldPairsContext.
   Layout is in the DFM; only the field lists and the rows are filled here. No IDE units. *)

interface

uses
  System.Classes, Data.DB, Vcl.Controls, Vcl.Forms, Vcl.ExtCtrls, Vcl.StdCtrls,
  cxGraphics, cxControls, cxLookAndFeels, cxLookAndFeelPainters, cxStyles, cxCustomData, cxFilter,
  cxData, cxDataStorage, cxEdit, cxNavigator, cxDropDownEdit, cxGridCustomTableView, cxGridTableView,
  cxGridLevel, cxClasses, cxGridCustomView, cxGrid, cxButtons, Vcl.Menus,
  rad.db;

type
  TRadFieldPairsEditorForm = class(TForm)
    Grid: TcxGrid;
    GridView: TcxGridTableView;
    colTarget: TcxGridColumn;
    colSource: TcxGridColumn;
    GridLevel: TcxGridLevel;
    pnlButtons: TPanel;
    btnOk: TcxButton;
    btnCancel: TcxButton;
  private
    procedure ListFields(AColumn: TcxGridColumn; ADataSet: TDataSet);
  public
    /// <summary>Fills the field lists and the rows.</summary>
    procedure Prepare(ATarget, ASource: TDataSet; const AText: TRadFieldPairs);
    /// <summary>The rows as mapping text; empty rows are dropped.</summary>
    function PairsText: TRadFieldPairs;
    /// <summary>Shows the editor; False if the user cancelled.</summary>
    class function Execute(ATarget, ASource: TDataSet; var AText: TRadFieldPairs): Boolean; static;
    /// <summary>Asks the component that holds AInstance (walking GetOwner) for the two datasets.</summary>
    class procedure DataSetsOf(AInstance: TPersistent; const APropName: string;
      out ATarget, ASource: TDataSet); static;
  end;

implementation

uses
  System.SysUtils, System.Variants;

{$R *.dfm}

type
  TPersistentAccess = class(TPersistent);

class function TRadFieldPairsEditorForm.Execute(ATarget, ASource: TDataSet; var AText: TRadFieldPairs): Boolean;
var
  LForm: TRadFieldPairsEditorForm;
begin
  LForm := TRadFieldPairsEditorForm.Create(nil);
  try
    LForm.Prepare(ATarget, ASource, AText);
    Result := LForm.ShowModal = mrOk;
    if Result then
      AText := LForm.PairsText;
  finally
    LForm.Free;
  end;
end;

class procedure TRadFieldPairsEditorForm.DataSetsOf(AInstance: TPersistent; const APropName: string;
  out ATarget, ASource: TDataSet);
var
  LObj: TPersistent;
  LContext: IRadFieldPairsContext;
begin
  ATarget := nil;
  ASource := nil;
  LObj := AInstance;
  while LObj <> nil do
  begin
    if Supports(LObj, IRadFieldPairsContext, LContext) then
    begin
      LContext.FieldPairsDataSets(AInstance, APropName, ATarget, ASource);
      Exit;
    end;
    LObj := TPersistentAccess(LObj).GetOwner;
  end;
end;

{ A closed query without persistent fields has to ask the server for its field definitions; at design
  time there may be no connection. The column then stays free text. }
procedure TRadFieldPairsEditorForm.ListFields(AColumn: TcxGridColumn; ADataSet: TDataSet);
var
  LItems: TStrings;
begin
  LItems := TcxComboBoxProperties(AColumn.Properties).Items;
  LItems.Clear;
  if ADataSet = nil then
    Exit;
  try
    ADataSet.GetFieldNames(LItems);
  except
    on EDatabaseError do
      LItems.Clear;
  end;
end;

procedure TRadFieldPairsEditorForm.Prepare(ATarget, ASource: TDataSet; const AText: TRadFieldPairs);
var
  LPairs: TArray<TRadFieldPair>;
  i: Integer;
begin
  ListFields(colTarget, ATarget);
  ListFields(colSource, ASource);
  LPairs := TRadFieldPairList.Parse(AText);
  GridView.DataController.RecordCount := Length(LPairs);
  for i := 0 to High(LPairs) do
  begin
    GridView.DataController.Values[i, colTarget.Index] := LPairs[i].Target;
    GridView.DataController.Values[i, colSource.Index] := LPairs[i].Source;
  end;
end;

function TRadFieldPairsEditorForm.PairsText: TRadFieldPairs;
var
  LPairs: TArray<TRadFieldPair>;
  LPair: TRadFieldPair;
  i: Integer;
begin
  GridView.DataController.PostEditingData;
  LPairs := nil;
  for i := 0 to GridView.DataController.RecordCount - 1 do
  begin
    LPair.Target := Trim(VarToStr(GridView.DataController.Values[i, colTarget.Index]));
    LPair.Source := Trim(VarToStr(GridView.DataController.Values[i, colSource.Index]));
    if LPair.Source = '' then
      LPair.Source := LPair.Target;
    if LPair.Target <> '' then
      LPairs := LPairs + [LPair];
  end;
  Result := TRadFieldPairList.ToText(LPairs);
end;

end.
