object RadReportsDM: TRadReportsDM
  Height = 882
  Width = 1121
  object frxLocalization: TfrLocalizationController
    Language = 'Turkish'
    Left = 24
    Top = 16
  end
  object frxDesigner: TfrxDesigner
    DefaultScriptLanguage = 'PascalScript'
    DefaultFont.Charset = DEFAULT_CHARSET
    DefaultFont.Color = clBlack
    DefaultFont.Height = -13
    DefaultFont.Name = 'Arial'
    DefaultFont.Style = []
    DefaultLeftMargin = 10.000000000000000000
    DefaultRightMargin = 10.000000000000000000
    DefaultTopMargin = 10.000000000000000000
    DefaultBottomMargin = 10.000000000000000000
    DefaultPaperSize = 9
    DefaultOrientation = poPortrait
    GradientEnd = 11982554
    GradientStart = clWindow
    TemplatesExt = 'fr3'
    Restrictions = []
    RTLLanguage = False
    MemoParentFont = False
    Left = 200
    Top = 16
  end
  object frxBarCodeObject: TfrxBarCodeObject
    Left = 288
    Top = 16
  end
  object frxOLEObject: TfrxOLEObject
    Left = 376
    Top = 16
  end
  object frxRichObject: TfrxRichObject
    Left = 464
    Top = 16
  end
  object frxCrossObject: TfrxCrossObject
    Left = 552
    Top = 16
  end
  object frxGaugeObject: TfrxGaugeObject
    Left = 640
    Top = 16
  end
  object frxTableObject: TfrxReportTableObject
    Left = 24
    Top = 88
  end
  object frxMapObject: TfrxMapObject
    Left = 112
    Top = 88
  end
  object frxCellularTextObject: TfrxReportCellularTextObject
    Left = 200
    Top = 88
  end
  object frxZipCodeObject: TfrxZipCodeObject
    Left = 288
    Top = 88
  end
  object frxCheckBoxObject: TfrxCheckBoxObject
    Left = 376
    Top = 88
  end
  object frxGradientObject: TfrxGradientObject
    Left = 464
    Top = 88
  end
  object frxChartObject: TfrxChartObject
    Left = 552
    Top = 88
  end
  object frxHTMLObject: TfrxHTMLObject
    Left = 640
    Top = 88
  end
  object frxPDFObject: TfrxPDFObject
    Left = 24
    Top = 160
  end
  object frxGZip: TfrxGZipCompressor
    Left = 112
    Top = 160
  end
  object frxCrypt: TfrxCrypt
    Left = 200
    Top = 160
  end
  object fsPascal: TfsPascal
    Left = 288
    Top = 160
  end
  object fsClassesRTTI: TfsClassesRTTI
    Left = 376
    Top = 160
  end
  object fsGraphicsRTTI: TfsGraphicsRTTI
    Left = 464
    Top = 160
  end
  object fsDBRTTI: TfsDBRTTI
    Left = 552
    Top = 160
  end
  object fsChartRTTI: TfsChartRTTI
    Left = 640
    Top = 160
  end
  object frxPDFExport: TfrxPDFExport
    UseFileCache = True
    ShowProgress = True
    OverwritePrompt = False
    DataOnly = False
    InteractiveFormsFontSubset = 'A-Z,a-z,0-9,#43-#47 '
    OpenAfterExport = False
    PrintOptimized = False
    Outline = False
    Background = False
    Quality = 95
    Author = 'FastReport'
    Subject = 'FastReport PDF export'
    Creator = 'FastReport'
    ProtectionFlags = [ePrint, eModify, eCopy, eAnnot]
    HideToolbar = False
    HideMenubar = False
    HideWindowUI = False
    FitWindow = False
    CenterWindow = False
    PrintScaling = False
    PdfA = False
    PDFStandard = psNone
    PDFVersion = pv17
    PDFColorSpace = csDeviceRGB
    Left = 24
    Top = 232
  end
  object frxXLSXExport: TfrxXLSXExport
    UseFileCache = True
    ShowProgress = True
    OverwritePrompt = False
    DataOnly = False
    ChunkSize = 0
    OpenAfterExport = False
    PictureType = gpPNG
    Left = 112
    Top = 232
  end
  object frxDOCXExport: TfrxDOCXExport
    UseFileCache = True
    ShowProgress = True
    OverwritePrompt = False
    DataOnly = False
    OpenAfterExport = False
    PictureType = gpPNG
    ExportType = dxTable
    Left = 200
    Top = 232
  end
  object frxPPTXExport: TfrxPPTXExport
    UseFileCache = True
    ShowProgress = True
    OverwritePrompt = False
    DataOnly = False
    OpenAfterExport = False
    PictureType = gpPNG
    Left = 288
    Top = 232
  end
  object frxHTMLExport: TfrxHTMLExport
    UseFileCache = True
    ShowProgress = True
    OverwritePrompt = False
    DataOnly = False
    OpenAfterExport = False
    FixedWidth = True
    Background = False
    Centered = False
    EmptyLines = True
    Print = False
    PictureType = gpPNG
    Outline = False
    Left = 376
    Top = 232
  end
  object frxCSVExport: TfrxCSVExport
    UseFileCache = True
    ShowProgress = True
    OverwritePrompt = False
    DataOnly = False
    Separator = ';'
    OEMCodepage = False
    UTF8 = False
    OpenAfterExport = False
    NoSysSymbols = True
    ForcedQuotes = False
    Left = 464
    Top = 232
  end
  object frxRTFExport: TfrxRTFExport
    UseFileCache = True
    ShowProgress = True
    OverwritePrompt = False
    DataOnly = False
    PictureType = gpPNG
    OpenAfterExport = False
    Wysiwyg = True
    Creator = 'FastReport'
    SuppressPageHeadersFooters = False
    HeaderFooterMode = hfText
    AutoSize = False
    Left = 552
    Top = 232
  end
  object frxODSExport: TfrxODSExport
    UseFileCache = True
    ShowProgress = True
    OverwritePrompt = False
    CreationTime = 0.000000000000000000
    DataOnly = False
    PictureType = gpPNG
    OpenAfterExport = False
    Background = True
    Creator = 'FastReport'
    Language = 'en'
    SuppressPageHeadersFooters = False
    Left = 640
    Top = 232
  end
  object frxODTExport: TfrxODTExport
    UseFileCache = True
    ShowProgress = True
    OverwritePrompt = False
    CreationTime = 0.000000000000000000
    DataOnly = False
    PictureType = gpPNG
    OpenAfterExport = False
    Background = True
    Creator = 'FastReport'
    Language = 'en'
    SuppressPageHeadersFooters = False
    Left = 24
    Top = 304
  end
  object frxXMLExport: TfrxXMLExport
    UseFileCache = True
    ShowProgress = True
    OverwritePrompt = False
    DataOnly = False
    Background = True
    Creator = 'FastReport'
    EmptyLines = True
    SuppressPageHeadersFooters = False
    RowsCount = 0
    Split = ssNotSplit
    Left = 112
    Top = 304
  end
  object frxTextExport: TfrxSimpleTextExport
    UseFileCache = True
    ShowProgress = True
    OverwritePrompt = False
    DataOnly = False
    Frames = False
    EmptyLines = False
    OEMCodepage = False
    UTF8 = False
    OpenAfterExport = False
    DeleteEmptyColumns = True
    Left = 200
    Top = 304
  end
  object frxPNGExport: TfrxPNGExport
    UseFileCache = True
    ShowProgress = True
    OverwritePrompt = False
    DataOnly = False
    Left = 288
    Top = 304
  end
  object frxJPEGExport: TfrxJPEGExport
    UseFileCache = True
    ShowProgress = True
    OverwritePrompt = False
    DataOnly = False
    Left = 376
    Top = 304
  end
  object frxSVGExport: TfrxSVGExport
    UseFileCache = True
    ShowProgress = True
    OverwritePrompt = False
    DataOnly = False
    OpenAfterExport = False
    MultiPage = False
    Formatted = False
    PictureFormat = pfPNG
    UnifiedPictures = True
    Navigation = False
    EmbeddedPictures = True
    EmbeddedCSS = True
    Outline = False
    Left = 464
    Top = 304
  end
  object frxMailExport: TfrxMailExport
    UseFileCache = True
    ShowProgress = True
    OverwritePrompt = False
    DataOnly = False
    ShowExportDialog = True
    SmtpPort = 25
    UseIniFile = True
    TimeOut = 60
    ConfurmReading = False
    UseMAPI = SMTP
    MAPISendFlag = 0
    Left = 552
    Top = 304
  end
  object frxDropboxTransport: TfrxDropboxIOTransport
    UseIniFile = True
    ShowProgress = True
    ProxyPort = 80
    UseProxyServer = False
    Left = 40
    Top = 672
  end
  object frxOneDriveTransport: TfrxOneDriveIOTransport
    UseIniFile = True
    ShowProgress = True
    ProxyPort = 80
    UseProxyServer = False
    Left = 104
    Top = 672
  end
  object frxBoxComTransport: TfrxBoxComIOTransport
    UseIniFile = True
    ShowProgress = True
    ProxyPort = 80
    UseProxyServer = False
    Left = 192
    Top = 672
  end
  object frxGoogleDriveTransport: TfrxGoogleDriveIOTransport
    UseIniFile = True
    ShowProgress = True
    ProxyPort = 80
    UseProxyServer = False
    Left = 280
    Top = 672
  end
  object frxGMailTransport: TfrxGMailIOTransport
    UseIniFile = True
    ShowProgress = True
    ProxyPort = 80
    UseProxyServer = False
    Left = 368
    Top = 672
  end
  object frxYandexDiskTransport: TfrxYandexDiskIOTransport
    UseIniFile = True
    ShowProgress = True
    ProxyPort = 80
    UseProxyServer = False
    Left = 456
    Top = 672
  end
  object frxOutlookTransport: TfrxOutlookIOTransport
    UseIniFile = True
    ShowProgress = True
    ProxyPort = 80
    UseProxyServer = False
    Left = 544
    Top = 672
  end
  object frxNextCloudTransport: TfrxNextCloudIOTransport
    UseIniFile = True
    ShowProgress = True
    ProxyPort = 80
    UseProxyServer = False
    Left = 632
    Top = 672
  end
  object frxS3Transport: TfrxS3IOTransport
    UseIniFile = True
    ShowProgress = True
    ProxyPort = 80
    UseProxyServer = False
    BucketStyle = bsVirtualHosted
    Left = 720
    Top = 672
  end
  object frxFTPTransport: TfrxFTPIOTransport
    UseIniFile = True
    ShowProgress = True
    ProxyPort = 8080
    UserName = ''
    Password = ''
    Port = 21
    Passive = True
    ProxyType = fpcmNone
    Left = 792
    Top = 672
  end
end
