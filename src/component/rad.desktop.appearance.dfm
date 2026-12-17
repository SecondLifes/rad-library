object RadDeskAppearanceForm: TRadDeskAppearanceForm
  Left = 0
  Top = 0
  BorderStyle = bsDialog
  Caption = 'Masa'#252'st'#252' g'#246'r'#252'n'#252'm'#252
  ClientHeight = 640
  ClientWidth = 480
  Color = clWindow
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poOwnerFormCenter
  TextHeight = 15
  object pcMain: TcxPageControl
    AlignWithMargins = True
    Left = 10
    Top = 10
    Width = 460
    Height = 524
    Margins.Left = 10
    Margins.Top = 10
    Margins.Right = 10
    Margins.Bottom = 8
    Align = alClient
    TabOrder = 0
    Properties.ActivePage = tsGeneral
    object tsGeneral: TcxTabSheet
      Caption = 'Genel'
      object lblSize: TcxLabel
        Left = 12
        Top = 18
        Caption = 'Kutucuk boyutu'
        Transparent = True
      end
      object cbSize: TcxComboBox
        Left = 142
        Top = 16
        Properties.DropDownListStyle = lsFixedList
        Properties.Items.Strings = (
          'K'#252#231#252'k'
          'Orta'
          'B'#252'y'#252'k'
          #199'ok b'#252'y'#252'k')
        Properties.OnChange = SettingChanged
        TabOrder = 0
        Width = 120
      end
      object lblIconSize: TcxLabel
        Left = 276
        Top = 18
        Caption = #304'kon'
        Transparent = True
      end
      object cbIconSize: TcxComboBox
        Left = 318
        Top = 16
        Hint = 'SVG ikonlar bu boyutta bozulmadan '#231'izilir; resim (bitmap) ikonlar kendi boyunda kal'#305'r'
        ParentShowHint = False
        Properties.DropDownListStyle = lsFixedList
        Properties.Items.Strings = (
          'Varsay'#305'lan'
          '16 '#215' 16'
          '24 '#215' 24'
          '32 '#215' 32'
          '48 '#215' 48')
        Properties.OnChange = SettingChanged
        ShowHint = True
        TabOrder = 1
        Width = 120
      end
      object lblTheme: TcxLabel
        Left = 12
        Top = 58
        Caption = 'Tema'
        Transparent = True
      end
      object cbTheme: TcxComboBox
        Left = 142
        Top = 56
        Properties.DropDownListStyle = lsFixedList
        Properties.Items.Strings = (
          'Program'#305'n temas'#305' (varsay'#305'lan)'
          'Koyu'
          'A'#231#305'k'
          #214'zel (Renkler sekmesi)')
        Properties.OnChange = SettingChanged
        TabOrder = 2
        Width = 296
      end
      object lblBack: TcxLabel
        Left = 12
        Top = 108
        Caption = 'Arka plan'
        Transparent = True
      end
      object cbBack: TcxComboBox
        Left = 142
        Top = 106
        Properties.DropDownListStyle = lsFixedList
        Properties.Items.Strings = (
          'Tema'
          'D'#252'z renk'
          'Renk ge'#231'i'#351'i'
          'Resim'
          'Tema (d'#252'z renk)')
        Properties.OnChange = SettingChanged
        TabOrder = 3
        Width = 296
      end
      object lblColor1: TcxLabel
        Left = 12
        Top = 148
        Caption = 'Renk'
        Transparent = True
      end
      object cbColor1: TdxColorEdit
        Left = 142
        Top = 146
        Properties.ColorSet = csCustom
        Properties.OnChange = SettingChanged
        Properties.OnGetCustomColorSet = SkinColorSet
        TabOrder = 4
        Width = 256
      end
      object btnMore1: TcxButton
        Left = 404
        Top = 145
        Width = 34
        Height = 25
        Hint = 'Di'#287'er renkler...'
        Caption = '...'
        ParentShowHint = False
        ShowHint = True
        TabOrder = 5
        OnClick = btnMoreClick
      end
      object lblColor2: TcxLabel
        Left = 12
        Top = 188
        Caption = 'Alt renk'
        Transparent = True
      end
      object cbColor2: TdxColorEdit
        Left = 142
        Top = 186
        Properties.ColorSet = csCustom
        Properties.OnChange = SettingChanged
        Properties.OnGetCustomColorSet = SkinColorSet
        TabOrder = 6
        Width = 256
      end
      object btnMore2: TcxButton
        Left = 404
        Top = 185
        Width = 34
        Height = 25
        Hint = 'Di'#287'er renkler...'
        Caption = '...'
        ParentShowHint = False
        ShowHint = True
        TabOrder = 7
        OnClick = btnMoreClick
      end
      object lblPicture: TcxLabel
        Left = 12
        Top = 238
        Caption = 'Resim'
        Transparent = True
      end
      object edtPicture: TcxButtonEdit
        Left = 142
        Top = 236
        Properties.Buttons = <
          item
            Default = True
            Kind = bkEllipsis
          end>
        Properties.OnButtonClick = edtPictureButtonClick
        TabOrder = 8
        TextHint = 'jpg, png, webp, svg...'
        OnExit = SettingChanged
        Width = 296
      end
      object lblMode: TcxLabel
        Left = 12
        Top = 278
        Caption = 'Yerle'#351'im'
        Transparent = True
      end
      object cbMode: TcxComboBox
        Left = 142
        Top = 276
        Properties.DropDownListStyle = lsFixedList
        Properties.Items.Strings = (
          'Doldur'
          'S'#305#287'd'#305'r'
          'Uzat'
          'Ortala'
          'D'#246#351'e')
        Properties.OnChange = SettingChanged
        TabOrder = 9
        Width = 296
      end
      object lblDim: TcxLabel
        Left = 12
        Top = 320
        Caption = 'Karartma'
        Transparent = True
      end
      object tbDim: TcxTrackBar
        Left = 136
        Top = 314
        Properties.Frequency = 10
        Properties.Max = 80
        Properties.OnChange = SettingChanged
        TabOrder = 10
        Transparent = True
        Height = 32
        Width = 308
      end
      object lblFont: TcxLabel
        Left = 12
        Top = 368
        Caption = 'Yaz'#305' tipi'
        Transparent = True
      end
      object cbFont: TcxFontNameComboBox
        Left = 142
        Top = 366
        Properties.FontPreview.Visible = False
        Properties.OnChange = SettingChanged
        TabOrder = 11
        Width = 296
      end
      object lblFontSize: TcxLabel
        Left = 12
        Top = 408
        Caption = 'Yaz'#305' boyutu'
        Transparent = True
      end
      object seFontSize: TcxSpinEdit
        Left = 142
        Top = 406
        Hint = 'K'#305'sayol yaz'#305's'#305'n'#305'n boyutu; masa'#252'st'#252'ndeki di'#287'er yaz'#305'lar onunla b'#252'y'#252'r'
        ParentShowHint = False
        Properties.MaxValue = 24.000000000000000000
        Properties.MinValue = 9.000000000000000000
        Properties.OnChange = SettingChanged
        ShowHint = True
        TabOrder = 12
        Value = 12
        Width = 80
      end
      object chkBold: TcxCheckBox
        Left = 236
        Top = 406
        Caption = 'Kal'#305'n'
        Properties.OnChange = SettingChanged
        TabOrder = 13
        Transparent = True
      end
      object chkPlate: TcxCheckBox
        Left = 142
        Top = 444
        Hint = 'Duvar ka'#287#305'd'#305'ndaki k'#305'sayol yaz'#305'lar'#305'n'#305'n arkas'#305'na yumu'#351'ak bir zemin'
        Caption = 'K'#305'sayol yaz'#305's'#305'na zemin'
        ParentShowHint = False
        Properties.OnChange = SettingChanged
        ShowHint = True
        TabOrder = 14
        Transparent = True
      end
      object chkSingleClick: TcxCheckBox
        Left = 142
        Top = 474
        Hint = 'Kapal'#305'yken k'#305'sayollar Windows masa'#252'st'#252'ndeki gibi '#231'ift t'#305'klamayla a'#231#305'l'#305'r'
        Caption = 'Tek t'#305'klamayla a'#231
        ParentShowHint = False
        Properties.OnChange = SettingChanged
        ShowHint = True
        TabOrder = 15
        Transparent = True
      end
      object chkMenuPages: TcxCheckBox
        Left = 300
        Top = 474
        Hint = 'A'#287'a'#231'ta men'#252' grubu se'#231'ilince alt'#305'ndakiler d'#246#351'eme olarak g'#246'r'#252'n'#252'r'
        Caption = 'Men'#252' sayfalar'#305
        ParentShowHint = False
        Properties.OnChange = SettingChanged
        ShowHint = True
        TabOrder = 16
        Transparent = True
      end
    end
    object tsColors: TcxTabSheet
      Caption = 'Renkler'
      object pnlColorTools: TPanel
        Left = 0
        Top = 0
        Width = 456
        Height = 80
        Align = alTop
        BevelOuter = bvNone
        ParentColor = True
        TabOrder = 0
        object lblPreset: TcxLabel
          Left = 10
          Top = 13
          Caption = 'Haz'#305'r renkler'
          Transparent = True
        end
        object cbPreset: TcxComboBox
          Left = 104
          Top = 11
          Properties.DropDownListStyle = lsFixedList
          Properties.DropDownRows = 20
          Properties.OnChange = cbPresetChange
          TabOrder = 0
          Width = 238
        end
        object btnApply: TcxButton
          Left = 348
          Top = 10
          Width = 96
          Height = 25
          Hint = 'Se'#231'ili renkleri palete al; birka'#231' d'#252'zeltmeyle kendi paletiniz olur'
          Caption = 'Uygula'
          ParentShowHint = False
          ShowHint = True
          TabOrder = 1
          OnClick = btnApplyClick
        end
        object btnSaveTemplate: TcxButton
          Left = 104
          Top = 44
          Width = 170
          Height = 25
          Caption = #350'ablon olarak kaydet...'
          TabOrder = 2
          OnClick = btnSaveTemplateClick
        end
        object btnDeleteTemplate: TcxButton
          Left = 280
          Top = 44
          Width = 164
          Height = 25
          Caption = #350'ablonu sil'
          Enabled = False
          TabOrder = 3
          OnClick = btnDeleteTemplateClick
        end
      end
      object vgColors: TcxVerticalGrid
        AlignWithMargins = True
        Left = 8
        Top = 80
        Width = 440
        Height = 380
        Margins.Left = 8
        Margins.Top = 0
        Margins.Right = 8
        Margins.Bottom = 8
        Align = alClient
        OptionsView.RowHeaderWidth = 170
        OptionsBehavior.AlwaysShowEditor = True
        TabOrder = 1
        OnEditValueChanged = vgColorsEditValueChanged
        Version = 1
      end
    end
  end
  object pnlButtons: TPanel
    Left = 0
    Top = 542
    Width = 480
    Height = 48
    Align = alBottom
    BevelOuter = bvNone
    ParentColor = True
    TabOrder = 1
    DesignSize = (
      480
      48)
    object btnOk: TcxButton
      Left = 270
      Top = 6
      Width = 96
      Height = 32
      Anchors = [akTop, akRight]
      Caption = 'Tamam'
      Default = True
      ModalResult = 1
      TabOrder = 0
    end
    object btnCancel: TcxButton
      Left = 372
      Top = 6
      Width = 96
      Height = 32
      Anchors = [akTop, akRight]
      Cancel = True
      Caption = 'Vazge'#231
      ModalResult = 2
      TabOrder = 1
    end
  end
  object dlgPicture: TOpenDialog
    Options = [ofHideReadOnly, ofFileMustExist, ofEnableSizing]
    Left = 24
    Top = 516
  end
end
