object RadDeskPaletteForm: TRadDeskPaletteForm
  Left = 0
  Top = 0
  BorderIcons = [biSystemMenu]
  Caption = 'Masa'#252'st'#252' renkleri'
  ClientHeight = 600
  ClientWidth = 420
  Color = clWindow
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poOwnerFormCenter
  TextHeight = 15
  object vgColors: TcxVerticalGrid
    AlignWithMargins = True
    Left = 12
    Top = 12
    Width = 396
    Height = 528
    Margins.Left = 12
    Margins.Top = 12
    Margins.Right = 12
    Margins.Bottom = 0
    Align = alClient
    OptionsView.RowHeaderWidth = 170
    OptionsBehavior.AlwaysShowEditor = True
    TabOrder = 0
    OnEditValueChanged = vgColorsEditValueChanged
    Version = 1
  end
  object pnlButtons: TPanel
    Left = 0
    Top = 540
    Width = 420
    Height = 60
    Align = alBottom
    BevelOuter = bvNone
    ParentColor = True
    TabOrder = 1
    DesignSize = (
      420
      60)
    object btnFromTheme: TcxButton
      Left = 12
      Top = 14
      Width = 120
      Height = 32
      Caption = 'Temadan ba'#351'lat'
      TabOrder = 0
      OnClick = btnFromThemeClick
    end
    object btnOk: TcxButton
      Left = 210
      Top = 14
      Width = 96
      Height = 32
      Anchors = [akTop, akRight]
      Caption = 'Tamam'
      Default = True
      ModalResult = 1
      TabOrder = 1
    end
    object btnCancel: TcxButton
      Left = 312
      Top = 14
      Width = 96
      Height = 32
      Anchors = [akTop, akRight]
      Cancel = True
      Caption = 'Vazge'#231
      ModalResult = 2
      TabOrder = 2
    end
  end
end
