object RadDeskMenus: TRadDeskMenus
  OnDestroy = DataModuleDestroy
  Height = 240
  Width = 320
  object pmDesktop: TPopupMenu
    Left = 40
    Top = 24
    object miNewGroup: TMenuItem
      Caption = 'Yeni grup...'
      OnClick = miNewGroupClick
    end
    object miNewFolder: TMenuItem
      Caption = 'Yeni klas'#246'r...'
      OnClick = miNewFolderClick
    end
    object miAddLoose: TMenuItem
      Caption = 'Masa'#252'st'#252'ne k'#305'sayol ekle...'
      OnClick = miAddLooseClick
    end
    object miAddFile: TMenuItem
      Caption = 'Masa'#252'st'#252'ne dosya ekle...'
      Hint = 'Excel, PDF, program...: '#231'ift t'#305'klay'#305'nca Windows a'#231'ar'
      OnClick = miAddFileClick
    end
    object miAddFrequent: TMenuItem
      Caption = 'S'#305'k kullan'#305'lanlar grubu ekle'
      Hint = 'En '#231'ok a'#231#305'lan komutlardan bir kutu'
      OnClick = miAddFrequentClick
    end
    object miDeskSep1: TMenuItem
      Caption = '-'
    end
    object miUndo: TMenuItem
      Caption = 'Geri al'
      ShortCut = 16474
      OnClick = miUndoClick
    end
    object miRedo: TMenuItem
      Caption = 'Yinele'
      ShortCut = 16473
      OnClick = miRedoClick
    end
    object miAlignIcons: TMenuItem
      Caption = 'Simgeleri hizala'
      object miAlignDown: TMenuItem
        Caption = 'Yukar'#305'dan a'#351'a'#287#305'ya'
        OnClick = miAlignClick
      end
      object miAlignRight: TMenuItem
        Tag = 1
        Caption = 'Soldan sa'#287'a'
        OnClick = miAlignClick
      end
      object miAlignSep: TMenuItem
        Caption = '-'
      end
      object miAlignSelDown: TMenuItem
        Tag = 2
        Caption = 'Se'#231'ilenleri yukar'#305'dan a'#351'a'#287#305'ya'
        OnClick = miAlignClick
      end
      object miAlignSelRight: TMenuItem
        Tag = 3
        Caption = 'Se'#231'ilenleri soldan sa'#287'a'
        OnClick = miAlignClick
      end
    end
    object miTheme: TMenuItem
      Caption = 'G'#246'r'#252'n'#252'm ve arka plan...'
      OnClick = miThemeClick
    end
    object miDeskSep2: TMenuItem
      Caption = '-'
    end
    object miReset: TMenuItem
      Caption = 'Varsay'#305'lana d'#246'n'
      OnClick = miResetClick
    end
    object miSaveBase: TMenuItem
      Caption = #350'irket varsay'#305'lan'#305' olarak kaydet'
      OnClick = miSaveBaseClick
    end
  end
  object pmGroup: TPopupMenu
    Left = 128
    Top = 24
    object miGroupAdd: TMenuItem
      Caption = 'K'#305'sayol ekle...'
      OnClick = miGroupAddClick
    end
    object miGroupFile: TMenuItem
      Caption = 'Dosya ekle...'
      Hint = 'Excel, PDF, program...: '#231'ift t'#305'klay'#305'nca Windows a'#231'ar'
      OnClick = miGroupFileClick
    end
    object miGroupWidget: TMenuItem
      Caption = 'Widget ekle'
    end
    object miGroupDashboard: TMenuItem
      Caption = 'Dashboard ekle...'
      OnClick = miGroupDashboardClick
    end
    object miGroupSep1: TMenuItem
      Caption = '-'
    end
    object miGroupRename: TMenuItem
      Caption = 'Yeniden adland'#305'r...'
      OnClick = miGroupRenameClick
    end
    object miGroupColor: TMenuItem
      Caption = 'Renk...'
      OnClick = miGroupColorClick
    end
    object miGroupStyle: TMenuItem
      Caption = 'Klas'#246're d'#246'n'#252#351't'#252'r'
      OnClick = miGroupStyleClick
    end
    object miGroupCollapse: TMenuItem
      Caption = 'Daralt'
      OnClick = miGroupCollapseClick
    end
    object miGroupSep2: TMenuItem
      Caption = '-'
    end
    object miGroupDelete: TMenuItem
      Caption = 'Grubu kald'#305'r'
      OnClick = miGroupDeleteClick
    end
  end
  object pmItem: TPopupMenu
    Left = 216
    Top = 24
    object miItemOpen: TMenuItem
      Caption = 'A'#231
      Default = True
      OnClick = miItemOpenClick
    end
    object miItemSendDesk: TMenuItem
      Caption = 'Masa'#252'st'#252'ne g'#246'nder'
      OnClick = miItemSendDeskClick
    end
    object miItemLocation: TMenuItem
      Caption = 'Dosyan'#305'n konumunu a'#231
      OnClick = miItemLocationClick
    end
    object miItemRename: TMenuItem
      Caption = 'Yeniden adland'#305'r...'
      OnClick = miItemRenameClick
    end
    object miItemSize: TMenuItem
      Caption = 'Boyut'
      object miSizeSmall: TMenuItem
        Caption = 'K'#252#231#252'k'
        RadioItem = True
        OnClick = miSizeClick
      end
      object miSizeWide: TMenuItem
        Tag = 1
        Caption = 'Geni'#351
        RadioItem = True
        OnClick = miSizeClick
      end
      object miSizeLarge: TMenuItem
        Tag = 2
        Caption = 'B'#252'y'#252'k'
        RadioItem = True
        OnClick = miSizeClick
      end
    end
    object miItemAlign: TMenuItem
      Caption = 'Se'#231'ilenleri hizala'
      object miItemAlignDown: TMenuItem
        Tag = 2
        Caption = 'Yukar'#305'dan a'#351'a'#287#305'ya'
        OnClick = miAlignClick
      end
      object miItemAlignRight: TMenuItem
        Tag = 3
        Caption = 'Soldan sa'#287'a'
        OnClick = miAlignClick
      end
    end
    object miItemSep1: TMenuItem
      Caption = '-'
    end
    object miItemRemove: TMenuItem
      Caption = 'Kald'#305'r'
      OnClick = miItemRemoveClick
    end
  end
  object odFiles: TFileOpenDialog
    FavoriteLinks = <>
    FileTypes = <
      item
        DisplayName = 'T'#252'm dosyalar'
        FileMask = '*.*'
      end>
    Options = [fdoAllowMultiSelect, fdoPathMustExist, fdoFileMustExist]
    Title = 'Masa'#252'st'#252'ne eklenecek dosyalar'
    Left = 40
    Top = 168
  end
end
