object RadDeskPickerForm: TRadDeskPickerForm
  Left = 0
  Top = 0
  BorderIcons = [biSystemMenu]
  Caption = 'K'#305'sayol ekle'
  ClientHeight = 540
  ClientWidth = 580
  Color = clWindow
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poOwnerFormCenter
  TextHeight = 15
  object pnlTop: TPanel
    Left = 0
    Top = 0
    Width = 580
    Height = 52
    Align = alTop
    BevelOuter = bvNone
    Padding.Left = 14
    Padding.Top = 14
    Padding.Right = 14
    Padding.Bottom = 8
    ParentColor = True
    TabOrder = 0
    object edtSearch: TcxTextEdit
      Left = 14
      Top = 14
      Align = alClient
      Properties.OnChange = edtSearchChange
      TabOrder = 0
      TextHint = 'Komut ya da kategori ara...'
      OnKeyDown = edtSearchKeyDown
      Width = 552
    end
  end
  object tlCommands: TcxTreeList
    AlignWithMargins = True
    Left = 14
    Top = 52
    Width = 552
    Height = 432
    Margins.Left = 14
    Margins.Top = 0
    Margins.Right = 14
    Margins.Bottom = 0
    Align = alClient
    Bands = <
      item
      end>
    Navigator.Buttons.CustomButtons = <>
    OptionsCustomizing.BandCustomizing = False
    OptionsCustomizing.ColumnMoving = False
    OptionsData.Editing = False
    OptionsData.Deleting = False
    OptionsSelection.CellSelect = False
    OptionsView.CheckGroups = True
    OptionsView.ColumnAutoWidth = True
    ScrollbarAnnotations.CustomAnnotations = <>
    TabOrder = 1
    OnDblClick = tlCommandsDblClick
    OnNodeCheckChanged = tlCommandsNodeCheckChanged
    object colCaption: TcxTreeListColumn
      Caption.Text = 'Komut'
      Width = 340
      Position.ColIndex = 0
      Position.RowIndex = 0
      Position.BandIndex = 0
    end
    object colCategory: TcxTreeListColumn
      Caption.Text = 'Kategori'
      Width = 190
      Position.ColIndex = 1
      Position.RowIndex = 0
      Position.BandIndex = 0
    end
  end
  object pnlBottom: TPanel
    Left = 0
    Top = 484
    Width = 580
    Height = 56
    Align = alBottom
    BevelOuter = bvNone
    ParentColor = True
    TabOrder = 2
    DesignSize = (
      580
      56)
    object lblCount: TcxLabel
      Left = 14
      Top = 18
      Transparent = True
    end
    object btnOk: TcxButton
      Left = 370
      Top = 12
      Width = 96
      Height = 32
      Anchors = [akTop, akRight]
      Caption = 'Ekle'
      Default = True
      Enabled = False
      ModalResult = 1
      TabOrder = 0
    end
    object btnCancel: TcxButton
      Left = 472
      Top = 12
      Width = 96
      Height = 32
      Anchors = [akTop, akRight]
      Cancel = True
      Caption = 'Vazge'#231
      ModalResult = 2
      TabOrder = 1
    end
  end
end
