object RadDeskAppearanceForm: TRadDeskAppearanceForm
  Left = 0
  Top = 0
  BorderStyle = bsDialog
  Caption = 'Masa'#252'st'#252' g'#246'r'#252'n'#252'm'#252
  ClientHeight = 392
  ClientWidth = 440
  Color = clWindow
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poOwnerFormCenter
  TextHeight = 15
  object lblSize: TLabel
    Left = 20
    Top = 23
    Width = 92
    Height = 15
    Caption = 'Kutucuk boyutu'
  end
  object lblTheme: TLabel
    Left = 20
    Top = 63
    Width = 30
    Height = 15
    Caption = 'Tema'
  end
  object lblBack: TLabel
    Left = 20
    Top = 111
    Width = 54
    Height = 15
    Caption = 'Arka plan'
  end
  object lblColor1: TLabel
    Left = 20
    Top = 151
    Width = 25
    Height = 15
    Caption = 'Renk'
  end
  object lblColor2: TLabel
    Left = 20
    Top = 191
    Width = 61
    Height = 15
    Caption = 'Alt renk'
  end
  object lblPicture: TLabel
    Left = 20
    Top = 239
    Width = 30
    Height = 15
    Caption = 'Resim'
  end
  object lblMode: TLabel
    Left = 20
    Top = 279
    Width = 54
    Height = 15
    Caption = 'Yerle'#351'im'
  end
  object lblDim: TLabel
    Left = 20
    Top = 319
    Width = 52
    Height = 15
    Caption = 'Karartma'
  end
  object cbSize: TComboBox
    Left = 140
    Top = 20
    Width = 280
    Height = 23
    Style = csDropDownList
    TabOrder = 0
    OnChange = SettingChanged
    Items.Strings = (
      'K'#252#231#252'k'
      'Orta'
      'B'#252'y'#252'k'
      #199'ok b'#252'y'#252'k')
  end
  object cbTheme: TComboBox
    Left = 140
    Top = 60
    Width = 280
    Height = 23
    Style = csDropDownList
    TabOrder = 1
    OnChange = SettingChanged
    Items.Strings = (
      'Uygulama varsay'#305'lan'#305
      'Koyu'
      'A'#231#305'k'
      'Program'#305'n temas'#305'na uy (DevExpress)')
  end
  object cbBack: TComboBox
    Left = 140
    Top = 108
    Width = 280
    Height = 23
    Style = csDropDownList
    TabOrder = 2
    OnChange = SettingChanged
    Items.Strings = (
      'Tema'
      'D'#252'z renk'
      'Renk ge'#231'i'#351'i'
      'Resim')
  end
  object cbColor1: TColorBox
    Left = 140
    Top = 148
    Width = 280
    Height = 22
    Style = [cbStandardColors, cbExtendedColors, cbCustomColor, cbPrettyNames]
    TabOrder = 3
    OnChange = SettingChanged
  end
  object cbColor2: TColorBox
    Left = 140
    Top = 188
    Width = 280
    Height = 22
    Style = [cbStandardColors, cbExtendedColors, cbCustomColor, cbPrettyNames]
    TabOrder = 4
    OnChange = SettingChanged
  end
  object edtPicture: TEdit
    Left = 140
    Top = 236
    Width = 244
    Height = 23
    TabOrder = 5
    TextHint = 'jpg, png, webp, svg...'
    OnExit = SettingChanged
  end
  object btnBrowse: TButton
    Left = 390
    Top = 235
    Width = 30
    Height = 25
    Caption = '...'
    TabOrder = 6
    OnClick = btnBrowseClick
  end
  object cbMode: TComboBox
    Left = 140
    Top = 276
    Width = 280
    Height = 23
    Style = csDropDownList
    TabOrder = 7
    OnChange = SettingChanged
    Items.Strings = (
      'Doldur'
      'S'#305#287'd'#305'r'
      'Uzat'
      'Ortala'
      'D'#246#351'e')
  end
  object tbDim: TTrackBar
    Left = 132
    Top = 312
    Width = 296
    Height = 32
    Max = 80
    Frequency = 10
    TabOrder = 8
    OnChange = SettingChanged
  end
  object pnlButtons: TPanel
    Left = 0
    Top = 348
    Width = 440
    Height = 44
    Align = alBottom
    BevelOuter = bvNone
    ParentColor = True
    TabOrder = 9
    object btnOk: TButton
      Left = 232
      Top = 6
      Width = 92
      Height = 30
      Caption = 'Tamam'
      Default = True
      ModalResult = 1
      TabOrder = 0
    end
    object btnCancel: TButton
      Left = 330
      Top = 6
      Width = 92
      Height = 30
      Cancel = True
      Caption = 'Vazge'#231
      ModalResult = 2
      TabOrder = 1
    end
  end
  object dlgPicture: TOpenDialog
    Options = [ofHideReadOnly, ofFileMustExist, ofEnableSizing]
    Left = 24
    Top = 340
  end
end
