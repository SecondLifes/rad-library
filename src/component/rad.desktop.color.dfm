object RadDeskColorForm: TRadDeskColorForm
  Left = 0
  Top = 0
  BorderStyle = bsDialog
  Caption = 'Grup rengi'
  ClientHeight = 300
  ClientWidth = 320
  Color = clWindow
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poMainFormCenter
  OnShow = FormShow
  TextHeight = 15
  object lblInfo: TcxLabel
    Left = 12
    Top = 10
    Caption = #304'lk s'#305'ra: program'#305'n tema renkleri'
    Transparent = True
  end
  object glColors: TdxColorGallery
    Left = 12
    Top = 34
    ColorSet = csCustom
    ItemShowHint = True
    TabOrder = 0
    OnChange = glColorsChange
    OnGetCustomColorSet = SkinColorSet
  end
  object pnlButtons: TPanel
    Left = 0
    Top = 252
    Width = 320
    Height = 48
    BevelOuter = bvNone
    ParentColor = True
    TabOrder = 1
    object btnAuto: TcxButton
      Left = 12
      Top = 8
      Width = 84
      Height = 30
      Caption = 'Otomatik'
      TabOrder = 0
      OnClick = btnAutoClick
    end
    object btnMore: TcxButton
      Left = 100
      Top = 8
      Width = 104
      Height = 30
      Caption = 'Di'#287'er renkler...'
      TabOrder = 1
      OnClick = btnMoreClick
    end
    object btnCancel: TcxButton
      Left = 208
      Top = 8
      Width = 84
      Height = 30
      Cancel = True
      Caption = 'Vazge'#231
      ModalResult = 2
      TabOrder = 2
    end
  end
end
