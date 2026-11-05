object RadDeskAppearanceForm: TRadDeskAppearanceForm
  Left = 0
  Top = 0
  BorderStyle = bsDialog
  Caption = 'Masa'#252'st'#252' g'#246'r'#252'n'#252'm'#252
  ClientHeight = 404
  ClientWidth = 452
  Color = clWindow
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poOwnerFormCenter
  TextHeight = 15
  object lblSize: TcxLabel
    Left = 20
    Top = 22
    Caption = 'Kutucuk boyutu'
    Transparent = True
  end
  object cbSize: TcxComboBox
    Left = 150
    Top = 20
    Properties.DropDownListStyle = lsFixedList
    Properties.Items.Strings = (
      'K'#252#231#252'k'
      'Orta'
      'B'#252'y'#252'k'
      #199'ok b'#252'y'#252'k')
    Properties.OnChange = SettingChanged
    TabOrder = 0
    Width = 282
  end
  object lblTheme: TcxLabel
    Left = 20
    Top = 62
    Caption = 'Tema'
    Transparent = True
  end
  object cbTheme: TcxComboBox
    Left = 150
    Top = 60
    Properties.DropDownListStyle = lsFixedList
    Properties.Items.Strings = (
      'Program'#305'n temas'#305' (varsay'#305'lan)'
      'Koyu'
      'A'#231#305'k'
      #214'zel')
    Properties.OnChange = SettingChanged
    TabOrder = 1
    Width = 196
  end
  object btnPalette: TcxButton
    Left = 352
    Top = 59
    Width = 80
    Height = 25
    Hint = 'Renkleri d'#252'zenle'
    Caption = 'Renkler...'
    ParentShowHint = False
    ShowHint = True
    Enabled = False
    TabOrder = 11
    OnClick = btnPaletteClick
  end
  object lblBack: TcxLabel
    Left = 20
    Top = 112
    Caption = 'Arka plan'
    Transparent = True
  end
  object cbBack: TcxComboBox
    Left = 150
    Top = 110
    Properties.DropDownListStyle = lsFixedList
    Properties.Items.Strings = (
      'Tema'
      'D'#252'z renk'
      'Renk ge'#231'i'#351'i'
      'Resim')
    Properties.OnChange = SettingChanged
    TabOrder = 2
    Width = 282
  end
  object lblColor1: TcxLabel
    Left = 20
    Top = 152
    Caption = 'Renk'
    Transparent = True
  end
  object cbColor1: TdxColorEdit
    Left = 150
    Top = 150
    Properties.ColorSet = csCustom
    Properties.OnChange = SettingChanged
    Properties.OnGetCustomColorSet = SkinColorSet
    TabOrder = 3
    Width = 242
  end
  object btnMore1: TcxButton
    Left = 398
    Top = 149
    Width = 34
    Height = 25
    Hint = 'Di'#287'er renkler...'
    Caption = '...'
    ParentShowHint = False
    ShowHint = True
    TabOrder = 4
    OnClick = btnMoreClick
  end
  object lblColor2: TcxLabel
    Left = 20
    Top = 192
    Caption = 'Alt renk'
    Transparent = True
  end
  object cbColor2: TdxColorEdit
    Left = 150
    Top = 190
    Properties.ColorSet = csCustom
    Properties.OnChange = SettingChanged
    Properties.OnGetCustomColorSet = SkinColorSet
    TabOrder = 5
    Width = 242
  end
  object btnMore2: TcxButton
    Left = 398
    Top = 189
    Width = 34
    Height = 25
    Hint = 'Di'#287'er renkler...'
    Caption = '...'
    ParentShowHint = False
    ShowHint = True
    TabOrder = 6
    OnClick = btnMoreClick
  end
  object lblPicture: TcxLabel
    Left = 20
    Top = 242
    Caption = 'Resim'
    Transparent = True
  end
  object edtPicture: TcxButtonEdit
    Left = 150
    Top = 240
    Properties.Buttons = <
      item
        Default = True
        Kind = bkEllipsis
      end>
    Properties.OnButtonClick = edtPictureButtonClick
    TabOrder = 7
    TextHint = 'jpg, png, webp, svg...'
    OnExit = SettingChanged
    Width = 282
  end
  object lblMode: TcxLabel
    Left = 20
    Top = 282
    Caption = 'Yerle'#351'im'
    Transparent = True
  end
  object cbMode: TcxComboBox
    Left = 150
    Top = 280
    Properties.DropDownListStyle = lsFixedList
    Properties.Items.Strings = (
      'Doldur'
      'S'#305#287'd'#305'r'
      'Uzat'
      'Ortala'
      'D'#246#351'e')
    Properties.OnChange = SettingChanged
    TabOrder = 8
    Width = 282
  end
  object lblDim: TcxLabel
    Left = 20
    Top = 324
    Caption = 'Karartma'
    Transparent = True
  end
  object tbDim: TcxTrackBar
    Left = 144
    Top = 318
    Properties.Frequency = 10
    Properties.Max = 80
    Properties.OnChange = SettingChanged
    TabOrder = 9
    Transparent = True
    Height = 32
    Width = 294
  end
  object pnlButtons: TPanel
    Left = 0
    Top = 356
    Width = 452
    Height = 48
    Align = alBottom
    BevelOuter = bvNone
    ParentColor = True
    TabOrder = 10
    object btnOk: TcxButton
      Left = 236
      Top = 8
      Width = 96
      Height = 32
      Caption = 'Tamam'
      Default = True
      ModalResult = 1
      TabOrder = 0
    end
    object btnCancel: TcxButton
      Left = 338
      Top = 8
      Width = 96
      Height = 32
      Cancel = True
      Caption = 'Vazge'#231
      ModalResult = 2
      TabOrder = 1
    end
  end
  object dlgPicture: TOpenDialog
    Options = [ofHideReadOnly, ofFileMustExist, ofEnableSizing]
    Left = 24
    Top = 360
  end
end
