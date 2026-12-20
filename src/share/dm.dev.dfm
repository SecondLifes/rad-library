object dm_dev: Tdm_dev
  OnCreate = DataModuleCreate
  OnDestroy = DataModuleDestroy
  Height = 557
  Width = 720
  object SkinController: TdxSkinController
    NativeStyle = False
    SkinName = 'TheBezier'
    SkinPaletteName = 'Blackberry Shake'
    Left = 544
    Top = 16
  end
  object cxLookAndFeelController: TcxLookAndFeelController
    NativeStyle = False
    SkinName = 'TheBezier'
    Left = 640
    Top = 8
  end
  object dxLayoutFeel: TdxLayoutLookAndFeelList
    Left = 480
    Top = 24
    object dxLayoutSkin: TdxLayoutSkinLookAndFeel
      PixelsPerInch = 96
    end
  end
  object EditRepository: TcxEditRepository
    Left = 528
    Top = 104
    PixelsPerInch = 96
    object Stil_Password: TcxEditRepositoryTextItem
      Properties.PasswordChar = '*'
      Properties.ShowPasswordRevealButton = True
    end
    object Stil_tel: TcxEditRepositoryMaskItem
      Properties.EditMask = '!\(999\)999-9999;1;_'
    end
    object erTarih: TcxEditRepositoryDateItem
      Properties.DisplayFormat = 'dd.mm.yyyy'
      Properties.EditFormat = 'dd.mm.yyyy'
      Properties.ShowTime = False
    end
    object erSaat: TcxEditRepositoryTimeItem
      Properties.TimeFormat = tfHourMin
    end
    object erTarihSaat: TcxEditRepositoryDateItem
      Properties.DisplayFormat = 'dd.mm.yyyy hh:nn'
      Properties.EditFormat = 'dd.mm.yyyy hh:nn'
      Properties.Kind = ckDateTime
    end
    object erYuzde: TcxEditRepositoryCurrencyItem
      Properties.DecimalPlaces = 4
      Properties.DisplayFormat = '0.####'
      Properties.EditFormat = '0.####'
    end
    object erYuzde100: TcxEditRepositoryCurrencyItem
      Properties.DecimalPlaces = 4
      Properties.DisplayFormat = '0.####'
      Properties.EditFormat = '0.####'
      Properties.MaxValue = 100.000000000000000000
    end
  end
  object StyleRepository: TcxStyleRepository
    Left = 648
    Top = 112
    PixelsPerInch = 96
    object stilDefault: TcxStyle
    end
    object stilDanger: TcxStyle
      AssignedValues = [svColor]
      ColorType = NamedColor
      ColorValue = 1
    end
    object stilPrimary: TcxStyle
      AssignedValues = [svColor]
      ColorType = NamedColor
      ColorValue = 2
    end
    object stilQuestion: TcxStyle
      AssignedValues = [svColor]
      ColorType = NamedColor
      ColorValue = 3
    end
    object stilSuccess: TcxStyle
      AssignedValues = [svColor]
      ColorType = NamedColor
      ColorValue = 4
    end
    object stilWarning: TcxStyle
      AssignedValues = [svColor]
      ColorType = NamedColor
      ColorValue = 5
    end
  end
  object DefaultEditStyle: TcxDefaultEditStyleController
    Left = 608
    Top = 192
    PixelsPerInch = 96
  end
end
