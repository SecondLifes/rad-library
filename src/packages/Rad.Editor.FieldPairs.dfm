object RadFieldPairsEditorForm: TRadFieldPairsEditorForm
  Left = 0
  Top = 0
  BorderIcons = [biSystemMenu]
  Caption = 'Alan e'#351'leme'
  ClientHeight = 320
  ClientWidth = 460
  Color = clBtnFace
  Position = poScreenCenter
  TextHeight = 15
  object Grid: TcxGrid
    Left = 0
    Top = 0
    Width = 460
    Height = 279
    Align = alClient
    TabOrder = 0
    object GridView: TcxGridTableView
      Navigator.Buttons.CustomButtons = <>
      Navigator.Visible = True
      DataController.Summary.DefaultGroupSummaryItems = <>
      DataController.Summary.FooterSummaryItems = <>
      DataController.Summary.SummaryGroups = <>
      OptionsData.Appending = True
      OptionsView.GroupByBox = False
      OptionsView.NewItemRow = True
      object colTarget: TcxGridColumn
        Caption = 'Hedef alan (kay'#305't)'
        PropertiesClassName = 'TcxComboBoxProperties'
        Properties.DropDownRows = 20
        Width = 210
      end
      object colSource: TcxGridColumn
        Caption = 'Kaynak alan (lookup)'
        PropertiesClassName = 'TcxComboBoxProperties'
        Properties.DropDownRows = 20
        Width = 210
      end
    end
    object GridLevel: TcxGridLevel
      GridView = GridView
    end
  end
  object pnlButtons: TPanel
    Left = 0
    Top = 279
    Width = 460
    Height = 41
    Align = alBottom
    BevelOuter = bvNone
    TabOrder = 1
    object btnOk: TcxButton
      Left = 284
      Top = 8
      Width = 80
      Height = 25
      Anchors = [akTop, akRight]
      Caption = 'Tamam'
      Default = True
      ModalResult = 1
      TabOrder = 0
    end
    object btnCancel: TcxButton
      Left = 370
      Top = 8
      Width = 80
      Height = 25
      Anchors = [akTop, akRight]
      Cancel = True
      Caption = 'Vazge'#231
      ModalResult = 2
      TabOrder = 1
    end
  end
end
