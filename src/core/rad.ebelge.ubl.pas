unit rad.ebelge.ubl;

{ UBL-TR 1.2.1 common parts, the narrow writer and reader, code lists and rounding.
  Spec: docs/specs/e-belge/faz1-ubl-model.md. One unit on purpose: same layer, same
  dependency (xmlrtl for the reader), and CreditNote reuses every part here. }

interface

uses
  System.SysUtils, System.Classes, System.Generics.Collections,
  Xml.xmldom;

type
  /// <summary>Programmer or input error in the UBL layer.</summary>
  EUblError = class(Exception);

  TUblSeverity = (usError, usWarning);

  /// <summary>One local validation finding; Path is the model path, not an XML path.</summary>
  TUblIssue = record
    Severity: TUblSeverity;
    Path: string;
    Message: string;
    class function Error(const APath, AMessage: string): TUblIssue; static;
    class function Warning(const APath, AMessage: string): TUblIssue; static;
  end;

  /// <summary>Optional amount: Assigned separates zero from absent.</summary>
  TUblOptAmount = record
    Value: Currency;
    Assigned: Boolean;
    class operator Initialize(out ADest: TUblOptAmount);
    class operator Implicit(AValue: Currency): TUblOptAmount;
    class function Empty: TUblOptAmount; static;
  end;

  /// <summary>Optional number (rate, percent, quantity): Assigned separates zero from absent.</summary>
  TUblOptNumber = record
    Value: Double;
    Assigned: Boolean;
    class operator Initialize(out ADest: TUblOptNumber);
    class operator Implicit(AValue: Double): TUblOptNumber;
    class function Empty: TUblOptNumber; static;
  end;

  /// <summary>An identifier with its schemeID attribute.</summary>
  TUblId = record
    Value: string;
    SchemeID: string;
    class function Make(const AValue, ASchemeID: string): TUblId; static;
  end;

  /// <summary>Rounding and number text shared by the writer, the fluent helpers and Validate.</summary>
  TUblMath = class abstract
  public
    /// <summary>Round to 8 decimals, then half away from zero to 2 decimals.</summary>
    class function Round2(AValue: Double): Currency; static;
    class function CurrencyText(AValue: Currency): string; static;
    class function NumberText(AValue: Double): string; static;
    class function HasMoreDecimals(AValue: Currency; ADecimals: Integer): Boolean; static;
    class function DateText(AValue: TDate): string; static;
  end;

  /// <summary>Known code lists, copied from the GİB schematron (UBL-TR_Codelist.xml).</summary>
  TUblCodes = class abstract
  public const
    ProfileIDs = ',TICARIFATURA,TEMELFATURA,YOLCUBERABERFATURA,IHRACAT,OZELFATURA,KAMU,HKS,ENERJI,' +
      'ILAC_TIBBICIHAZ,YATIRIMTESVIK,IDIS,EARSIVFATURA,';
    InvoiceTypes = ',SATIS,IADE,TEVKIFAT,TEVKIFATIADE,ISTISNA,OZELMATRAH,IHRACKAYITLI,SGK,KOMISYONCU,' +
      'HKSSATIS,HKSKOMISYONCU,KONAKLAMAVERGISI,SARJ,SARJANLIK,TEKNOLOJIDESTEK,YTBSATIS,YTBIADE,' +
      'YTBISTISNA,YTBTEVKIFAT,YTBTEVKIFATIADE,';
    TaxTypes = ',0003,0015,0061,0071,0073,0074,0075,0076,0077,1047,1048,4080,4081,9015,9021,9077,' +
      '8001,8002,8004,8005,8006,8007,8008,9040,0011,4071,4171,0021,0022,9944,0059,';
    WithholdingTaxTypes = ',601,602,603,604,605,606,607,608,609,610,611,612,613,614,615,616,617,618,' +
      '619,620,621,622,623,624,625,626,627,801,802,803,804,805,806,807,808,809,810,811,812,813,814,' +
      '815,816,817,818,819,820,821,822,823,824,825,';
    PartySchemes = ',TCKN,VKN,HIZMETNO,MUSTERINO,TESISATNO,TELEFONNO,DISTRIBUTORNO,TICARETSICILNO,' +
      'TAPDKNO,BAYINO,ABONENO,SAYACNO,EPDKNO,SUBENO,PASAPORTNO,ARACIKURUMETIKET,ARACIKURUMVKN,' +
      'CIFTCINO,IMALATCINO,DOSYANO,HASTANO,MERSISNO,URETICINO,GTB_REFNO,GTB_GCB_TESCILNO,' +
      'GTB_FIILI_IHRACAT_TARIHI,ARACKIMLIKNO,PLAKA,SEVKIYATNO,';
    Currencies = ',AED,AFN,ALL,AMD,ANG,AOA,ARS,AUD,AWG,AZN,BAM,BBD,BDT,BGN,BHD,BIF,BMD,BND,BOB,BOV,' +
      'BRL,BSD,BTN,BWP,BYN,BZD,CAD,CDF,CHE,CHF,CHW,CLF,CLP,CNY,COP,COU,CRC,CUC,CUP,CVE,CZK,DJF,DKK,' +
      'DOP,DZD,EEK,EGP,ERN,ETB,EUR,FJD,FKP,GBP,GEL,GHS,GIP,GMD,GNF,GTQ,GWP,GYD,HKD,HNL,HRK,HTG,HUF,' +
      'IDR,ILS,INR,IQD,IRR,ISK,JMD,JOD,JPY,KES,KGS,KHR,KMF,KPW,KRW,KWD,KYD,KZT,LAK,LBP,LKR,LRD,LSL,' +
      'LTL,LVL,LYD,MAD,MDL,MGA,MKD,MMK,MNT,MOP,MRU,MUR,MVR,MWK,MXN,MXV,MYR,MZN,NAD,NGN,NIO,NOK,NPR,' +
      'NZD,OMR,PAB,PEN,PGK,PHP,PKR,PLN,PYG,QAR,RON,RSD,RUB,RWF,SAR,SBD,SCR,SDG,SEK,SGD,SHP,SLE,SLL,' +
      'SOS,SRD,SSP,STD,STN,SVC,SYP,SZL,THB,TJS,TMT,TND,TOP,TRY,TTD,TWD,TZS,UAH,UGX,USD,USN,USS,UYI,' +
      'UYU,UYW,UZS,VEF,VND,VUV,WST,XAD,XAF,XAG,XAU,XBA,XBB,XBC,XBD,XCD,XCG,XDR,XFU,XOF,XPD,XPF,XPT,' +
      'XSU,XTS,XUA,XXX,VED,VES,YER,ZAR,ZMK,ZMW,ZWG,ZWL,';
    /// <summary>UN/ECE Rec 20 units the schematron accepts (schematron UnitCodeList, e-Fatura Paketi 24.08.2026).</summary>
    UnitCodes =
      ',05,06,08,10,11,13,14,15,16,17,18,19,1A,1B,1C,1D,1E,1F,1G,1H,1I,1J,1K,1L,1M,1X,20,21,22,23,24,25,26,' +
      '27,28,29,2A,2B,2C,2G,2H,2I,2J,2K,2L,2M,2N,2P,2Q,2R,2U,2V,2W,2X,2Y,2Z,30,31,32,33,34,35,36,37,38,3B,' +
      '3C,3E,3G,3H,3I,40,41,43,44,45,46,47,48,4A,4B,4C,4E,4G,4H,4K,4L,4M,4N,4O,4P,4Q,4R,4T,4U,4W,4X,53,54,' +
      '56,57,58,59,5A,5B,5C,5E,5F,5G,5H,5I,5J,5K,5P,5Q,60,61,62,63,64,66,69,71,72,73,74,76,77,78,80,81,84,' +
      '85,87,89,90,91,92,93,94,95,96,97,98,A1,A10,A11,A12,A13,A14,A15,A16,A17,A18,A19,A2,A20,A21,A22,A23,' +
      'A24,A25,A26,A27,A28,A29,A3,A30,A31,A32,A33,A34,A35,A36,A37,A38,A39,A4,A40,A41,A42,A43,A44,A45,A47,' +
      'A48,A49,A5,A50,A51,A52,A53,A54,A55,A56,A57,A58,A59,A6,A60,A61,A62,A63,A64,A65,A66,A67,A68,A69,A7,' +
      'A70,A71,A73,A74,A75,A76,A77,A78,A79,A8,A80,A81,A82,A83,A84,A85,A86,A87,A88,A89,A9,A90,A91,A93,A94,' +
      'A95,A96,A97,A98,A99,AA,AB,ACR,ACT,AD,AE,AH,AI,AJ,AK,AL,AM,AMH,AMP,AMVT,ANN,AP,AO,APZ,AQ,AR,ARE,AS,' +
      'ASM,ASU,ATM,ATT,AV,AW,AWG,AY,AYR,AZ,B0,B1,B10,B11,B12,B13,B14,B15,B16,B17,B18,B19,B2,B20,B21,B22,' +
      'B23,B24,B25,B26,B27,B28,B29,B3,B30,B31,B32,B33,B34,B35,B36,B37,B38,B39,B4,B40,B41,B42,B43,B44,B45,' +
      'B46,B47,B48,B49,B5,B50,B51,B52,B53,B54,B55,B56,B57,B58,B59,B6,B60,B61,B62,B63,B64,B65,B66,B67,B68,' +
      'B69,B7,B70,B71,B72,B73,B74,B75,B76,B77,B78,B79,B8,B80,B81,B82,B83,B84,B85,B86,B87,B88,B89,B9,B90,' +
      'B91,B92,B93,B94,B95,B96,B97,B98,B99,BAR,BAS,BB,BD,BE,BFT,BG,BH,BHP,BIL,BJ,BK,BL,BLD,BLL,BO,BP,BPM,' +
      'BQL,BR,BT,BTU,BUA,BUI,BW,BX,BZ,C0,C1,C10,C11,C12,C13,C14,C15,C16,C17,C18,C19,C2,C20,C21,C22,C23,C24,' +
      'C25,C26,C27,C28,C29,C3,C30,C31,C32,C33,C34,C35,C36,C37,C38,C39,C4,C40,C41,C42,C43,C44,C45,C46,C47,' +
      'C48,C49,C5,C50,C51,C52,C53,C54,C55,C56,C57,C58,C59,C6,C60,C61,C62,C63,C64,C65,C66,C67,C68,C69,C7,' +
      'C70,C71,C72,C73,C74,C75,C76,C77,C78,C79,C8,C80,C81,C82,C83,C84,C85,C86,C87,C88,C89,C9,C90,C91,C92,' +
      'C93,C94,C95,C96,C97,C98,C99,CA,CCT,CDL,CEL,CEN,CG,CGM,CH,CJ,CK,CKG,CL,CLF,CLT,CMK,CMQ,CMT,CNP,CNT,' +
      'CO,COU,CPR,CQ,CR,CS,CT,CTG,CTM,CTN,CU,CUR,CV,CWA,CWI,CY,CZ,D03,D04,D1,D10,D11,D12,D13,D14,D15,D16,' +
      'D17,D18,D19,D2,D20,D21,D22,D23,D24,D25,D26,D27,D28,D29,D30,D31,D32,D33,D34,D35,D36,D37,D38,D39,D40,' +
      'D41,D42,D43,D44,D45,D46,D47,D48,D49,D5,D50,D51,D52,D53,D54,D55,D56,D57,D58,D59,D6,D60,D61,D62,D63,' +
      'D64,D65,D66,D67,D68,D69,D7,D70,D71,D72,D73,D74,D75,D76,D77,D78,D79,D8,D80,D81,D82,D83,D85,D86,D87,' +
      'D88,D89,D9,D90,D91,D92,D93,D94,D95,D96,D97,D98,D99,DAA,DAD,DAY,DB,DBM,DBW,DC,DD,DE,DEC,DG,DI,DJ,DLT,' +
      'DMA,DMK,DMO,DMQ,DMT,DN,DPC,DPR,DPT,DQ,DR,DRA,DRI,DRL,DRM,DS,DT,DTN,DU,DWT,DX,DY,DZN,DZP,E01,E07,E08,' +
      'E09,E10,E11,E12,E14,E15,E16,E17,E18,E19,E2,E20,E21,E22,E23,E25,E27,E28,E3,E30,E31,E32,E33,E34,E35,' +
      'E36,E37,E38,E39,E4,E40,E41,E42,E43,E44,E45,E46,E47,E48,E49,E5,E50,E51,E52,E53,E54,E55,E56,E57,E58,' +
      'E59,E60,E61,E62,E63,E64,E65,E66,E67,E68,E69,E70,E71,E72,E73,E74,E75,E76,E77,E78,E79,E80,E81,E82,E83,' +
      'E84,E85,E86,E87,E88,E89,E90,E91,E92,E93,E94,E95,E96,E97,E98,E99,EA,EB,EC,EP,EQ,EV,F01,F02,F03,F04,' +
      'F05,F06,F07,F08,F1,F10,F11,F12,F13,F14,F15,F16,F17,F18,F19,F20,F21,F22,F23,F24,F25,F26,F27,F28,F29,' +
      'F30,F31,F32,F33,F34,F35,F36,F37,F38,F39,F40,F41,F42,F43,F44,F45,F46,F47,F48,F49,F50,F51,F52,F53,F54,' +
      'F55,F56,F57,F58,F59,F60,F61,F62,F63,F64,F65,F66,F67,F68,F69,F70,F71,F72,F73,F74,F75,F76,F77,F78,F79,' +
      'F80,F81,F82,F83,F84,F85,F86,F87,F88,F89,F9,F90,F91,F92,F93,F94,F95,F96,F97,F98,F99,FAH,FAR,FB,FBM,' +
      'FC,FD,FE,FF,FG,FH,FIT,FL,FM,FNU,FOT,FP,FR,FS,FTK,FTQ,G01,G04,G05,G06,G08,G09,G10,G11,G12,G13,G14,' +
      'G15,G16,G17,G18,G19,G2,G20,G21,G23,G24,G25,G26,G27,G28,G29,G3,G30,G31,G32,G33,G34,G35,G36,G37,G38,' +
      'G39,G40,G41,G42,G43,G44,G45,G46,G47,G48,G49,G50,G51,G52,G53,G54,G55,G56,G57,G58,G59,G60,G61,G62,G63,' +
      'G64,G65,G66,G67,G68,G69,G7,G70,G71,G72,G73,G74,G75,G76,G77,G78,G79,G80,G81,G82,G83,G84,G85,G86,G87,' +
      'G88,G89,G90,G91,G92,G93,G94,G95,G96,G97,G98,G99,GB,GBQ,GC,GD,GDW,GE,GF,GFI,GGR,GH,GIA,GIC,GII,GIP,' +
      'GJ,GK,GL,GLD,GLI,GLL,GM,GMS,GN,GO,GP,GQ,GRM,GRN,GRO,GRT,GT,GV,GW,GWH,GY,GZ,H03,H04,H05,H06,H07,H08,' +
      'H09,H1,H10,H11,H12,H13,H14,H15,H16,H18,H19,H2,H20,H21,H22,H23,H24,H25,H26,H27,H28,H29,H30,H31,H32,' +
      'H33,H34,H35,H36,H37,H38,H39,H40,H41,H42,H43,H44,H45,H46,H47,H48,H49,H50,H51,H52,H53,H54,H55,H56,H57,' +
      'H58,H59,H60,H61,H62,H63,H64,H65,H66,H67,H68,H69,H70,H71,H72,H73,H74,H75,H76,H77,H78,H79,H80,H81,H82,' +
      'H83,H84,H85,H87,H88,H89,H90,H91,H92,H93,H94,H95,H96,H98,H99,HA,HAD,HAGR,HAR,HBA,HBX,HC,HD,HDW,HE,' +
      'HEA,HF,HGM,HH,HI,HIU,HJ,HK,HKM,HL,HLT,HM,HMO,HMQ,HMT,HN,HO,HP,HPA,HS,HT,HTZ,HUR,HWE,HY,IA,IC,IE,IF,' +
      'II,IL,IM,INH,INK,INQ,IP,ISD,IT,IU,IUG,IV,J10,J12,J13,J14,J15,J16,J17,J18,J19,J2,J20,J21,J22,J23,J24,' +
      'J25,J26,J27,J28,J29,J30,J31,J32,J33,J34,J35,J36,J38,J39,J40,J41,J42,J43,J44,J45,J46,J47,J48,J49,J50,' +
      'J51,J52,J53,J54,J55,J56,J57,J58,J59,J60,J61,J62,J63,J64,J65,J66,J67,J68,J69,J70,J71,J72,J73,J74,J75,' +
      'J76,J78,J79,J81,J82,J83,J84,J85,J87,J89,J90,J91,J92,J93,J94,J95,J96,J97,J98,J99,JB,JE,JG,JK,JM,JNT,' +
      'JO,JOU,JPS,JR,JWL,K1,K10,K11,K12,K13,K14,K15,K16,K17,K18,K19,K2,K20,K21,K22,K23,K24,K25,K26,K27,K28,' +
      'K3,K30,K31,K32,K33,K34,K35,K36,K37,K38,K39,K40,K41,K42,K43,K45,K46,K47,K48,K49,K5,K50,K51,K52,K53,' +
      'K54,K55,K58,K59,K6,K60,K61,K62,K63,K64,K65,K66,K67,K68,K69,K70,K71,K73,K74,K75,K76,K77,K78,K79,K80,' +
      'K81,K82,K83,K84,K85,K86,K87,K88,K89,K90,K91,K92,K93,K94,K95,K96,K97,K98,K99,KA,KAT,KB,KBA,KCC,KD,' +
      'KDW,KEL,KF,KFO,KG,KGM,KGS,KH6,KHO,KHY,KHZ,KI,KIC,KIP,KJ,KJO,KL,KLK,KLX,KMA,KMH,KMK,KMQ,KMT,KNI,KNM,' +
      'KNS,KNT,KO,KOH,KPA,KPH,KPO,KPP,KPR,KR,KS,KSD,KSH,KT,KTM,KTN,KUR,KVA,KVR,KVT,KW,KWH,KWN,KWO,KWS,KWT,' +
      'KWY,KX,L10,L11,L12,L13,L14,L15,L16,L17,L18,L19,L2,L20,L21,L23,L24,L25,L26,L27,L28,L29,L30,L31,L32,' +
      'L33,L34,L35,L36,L37,L38,L39,L40,L41,L42,L43,L44,L45,L46,L47,L48,L49,L50,L51,L52,L53,L54,L55,L56,L57,' +
      'L58,L59,L60,L61,L62,L63,L64,L65,L66,L67,L68,L69,L70,L71,L72,L73,L74,L75,L76,L77,L78,L79,L80,L81,L82,' +
      'L83,L84,L85,L86,L87,L88,L89,L90,L91,L92,L93,L94,L95,L96,L98,L99,LA,LAC,LBR,LBT,LC,LD,LE,LEF,LF,LH,' +
      'LI,LJ,LK,LM,LN,LO,LP,LPA,LR,LS,LTN,LTR,LUB,LUM,LUX,LX,LY,M0,M1,M10,M11,M12,M13,M14,M15,M16,M17,M18,' +
      'M19,M20,M21,M22,M23,M24,M25,M26,M27,M29,M30,M31,M32,M33,M34,M35,M36,M37,M38,M39,M4,M40,M41,M42,M43,' +
      'M44,M45,M46,M47,M48,M49,M5,M50,M51,M52,M53,M55,M56,M57,M58,M59,M60,M61,M62,M63,M64,M65,M66,M67,M68,' +
      'M69,M7,M70,M71,M72,M73,M74,M75,M76,M77,M78,M79,M80,M81,M82,M83,M84,M85,M86,M87,M88,M89,M9,M90,M91,' +
      'M92,M93,M94,M95,M96,M97,M98,M99,MA,MAH,MAL,MAM,MAR,MAW,MBE,MBF,MBR,MC,MCU,MD,MF,MGM,MHZ,MIK,MIL,MIN,' +
      'MIO,MIU,MK,MKD,MKM,MKW,MLD,MLT,MMK,MMQ,MMT,MND,MNJ,MON,MPA,MQ,MQD,MQH,MQM,MQS,MQW,MRD,MRM,MRW,MSK,' +
      'MT,MTK,MTQ,MTR,MTS,MTZ,MV,MVA,MWH,N1,N10,N11,N12,N13,N14,N15,N16,N17,N18,N19,N2,N20,N21,N22,N23,N24,' +
      'N25,N26,N27,N28,N29,N3,N30,N31,N32,N33,N34,N35,N36,N37,N38,N39,N40,N41,N42,N43,N44,N45,N46,N47,N48,' +
      'N49,N50,N51,N52,N53,N54,N55,N56,N57,N58,N59,N60,N61,N62,N63,N64,N65,N66,N67,N68,N69,N70,N71,N72,N73,' +
      'N74,N75,N76,N77,N78,N79,N80,N81,N82,N83,N84,N85,N86,N87,N88,N89,N90,N91,N92,N93,N94,N95,N96,N97,N98,' +
      'N99,NA,NAR,NB,NBB,NC,NCL,NCR,ND,NE,NEW,NF,NG,NH,NI,NIL,NIU,NJ,NL,NM3,NMI,NMP,NN,NPL,NPR,NPT,NQ,NR,' +
      'NRL,NT,NTT,NTU,NU,NV,NX,NY,OA,ODE,ODG,ODK,ODM,OHM,OMV,ON,ONZ,OP,OPM,OT,OTB,OZ,OZA,OZI,P0,P1,P10,P11,' +
      'P12,P13,P14,P15,P16,P17,P18,P19,P2,P20,P21,P22,P23,P24,P25,P26,P27,P28,P29,P3,P30,P31,P32,P33,P34,' +
      'P35,P36,P37,P38,P39,P4,P40,P41,P42,P43,P44,P45,P46,P47,P48,P49,P5,P50,P51,P52,P53,P54,P55,P56,P57,' +
      'P58,P59,P6,P60,P61,P62,P63,P64,P65,P66,P67,P68,P69,P7,P70,P71,P72,P73,P74,P75,P76,P77,P78,P79,P8,' +
      'P80,P81,P82,P83,P84,P85,P86,P87,P88,P89,P9,P90,P91,P92,P93,P94,P95,P96,P97,P98,P99,PA,PAL,PB,PD,PE,' +
      'PF,PFL,PG,PGL,PI,PK,PL,PLA,PM,PN,PO,PQ,PR,PS,PT,PTD,PTI,PTL,PTN,PU,PV,PW,PY,PZ,Q10,Q11,Q12,Q13,Q14,' +
      'Q15,Q16,Q17,Q18,Q19,Q20,Q21,Q22,Q23,Q24,Q25,Q26,Q27,Q28,Q29,Q3,Q30,Q31,Q32,Q33,Q34,Q35,Q36,Q37,Q38,' +
      'Q39,Q40,Q41,Q42,QA,QAN,QB,QD,QH,QK,QR,QT,QTD,QTI,QTL,QTR,R1,R4,R9,RA,RD,RG,RH,RK,RL,RM,RN,RO,ROM,RP,' +
      'RPM,RPS,RS,RT,RU,S3,S4,S5,S6,S7,S8,SA,SAN,SCO,SCR,SD,SE,SEC,SET,SG,SHT,SIE,SK,SL,SM3,SMI,SN,SO,SP,' +
      'SQ,SQR,SR,SS,SST,ST,STC,STI,STK,STL,STN,STW,SV,SW,SX,SYR,T0,T1,T3,T4,T5,T6,T7,T8,TA,TAH,TAN,TC,TD,' +
      'TE,TF,TI,TIC,TIP,TJ,TK,TKM,TL,TMS,TN,TNE,TP,TPI,TPR,TQ,TQD,TR,TRL,TS,TSD,TSH,TST,TT,TTS,TU,TV,TW,' +
      'TWH,TY,U1,U2,UA,UB,UC,UD,UE,UF,UH,UM,VA,VI,VLT,VP,VQ,VS,W2,W4,WA,WB,WCD,WE,WEB,WEE,WG,WH,WHR,WI,WM,' +
      'WR,WSD,WTT,WW,X1,YDK,YDQ,YL,YRD,YT,Z1,Z11,Z2,Z3,Z4,Z5,Z6,Z8,Z9,ZP,ZZ,';
    /// <summary>True when ACode is a member of AList (comma-delimited, schematron style).</summary>
    class function Contains(const AList, ACode: string): Boolean; static;
  end;

  TUblProfile = class abstract
  public const
    TemelFatura = 'TEMELFATURA';
    TicariFatura = 'TICARIFATURA';
    EArsivFatura = 'EARSIVFATURA';
    Ihracat = 'IHRACAT';
    YolcuBeraberFatura = 'YOLCUBERABERFATURA';
    OzelFatura = 'OZELFATURA';
    Kamu = 'KAMU';
    Hks = 'HKS';
    Enerji = 'ENERJI';
    IlacTibbiCihaz = 'ILAC_TIBBICIHAZ';
    YatirimTesvik = 'YATIRIMTESVIK';
    Idis = 'IDIS';
  end;

  TUblInvoiceType = class abstract
  public const
    Satis = 'SATIS';
    Iade = 'IADE';
    Tevkifat = 'TEVKIFAT';
    TevkifatIade = 'TEVKIFATIADE';
    Istisna = 'ISTISNA';
    OzelMatrah = 'OZELMATRAH';
    IhracKayitli = 'IHRACKAYITLI';
    Sgk = 'SGK';
    Komisyoncu = 'KOMISYONCU';
    HksSatis = 'HKSSATIS';
    HksKomisyoncu = 'HKSKOMISYONCU';
    KonaklamaVergisi = 'KONAKLAMAVERGISI';
    Sarj = 'SARJ';
    SarjAnlik = 'SARJANLIK';
    TeknolojiDestek = 'TEKNOLOJIDESTEK';
    YtbSatis = 'YTBSATIS';
    YtbIade = 'YTBIADE';
    YtbIstisna = 'YTBISTISNA';
    YtbTevkifat = 'YTBTEVKIFAT';
    YtbTevkifatIade = 'YTBTEVKIFATIADE';
  end;

  TUblTaxType = class abstract
  public const
    Kdv = '0015';
  end;

  TUblScheme = class abstract
  public const
    Vkn = 'VKN';
    Tckn = 'TCKN';
    VknTckn = 'VKN_TCKN';
    MersisNo = 'MERSISNO';
    TicaretSicilNo = 'TICARETSICILNO';
    Plaka = 'PLAKA';
  end;

  /// <summary>Narrow UBL writer: fixed prefixes, XSD order is the caller's job, empty parts vanish.</summary>
  TUblWriter = class
  private type
    TFrame = record
      StartPos: Integer;
      Name: string;
      Optional: Boolean;
      HasData: Boolean;
    end;
  private
    FText: TStringBuilder;
    FFrames: TArray<TFrame>;
    FCount: Integer;
    FCurrency: string;
    FKeepNext: Boolean;
    procedure Push(const AName: string; AOptional: Boolean);
    procedure MarkData;
    procedure WriteLeaf(const AName, AValue: string; const AAttrs: array of string; AHasData: Boolean);
    class function Escape(const AValue: string): string; static;
  public
    constructor Create(const ACurrency: string);
    destructor Destroy; override;
    procedure BeginDocument(const ARoot, ANamespace: string); overload;
    /// <summary>Root with only the given prefix-URI pairs and no default namespace (a SOAP envelope).</summary>
    procedure BeginDocument(const ARoot: string; const ANamespaces: array of string); overload;
    function EndDocument: UTF8String;
    /// <summary>Container that is always written.</summary>
    procedure Open(const AName: string); overload;
    /// <summary>Container that is always written, with name-value attribute pairs; empty values are dropped.</summary>
    procedure Open(const AName: string; const AAttrs: array of string); overload;
    /// <summary>Container that is dropped with its content when nothing in it carries data.</summary>
    procedure OpenOpt(const AName: string);
    /// <summary>The next container is written even without data: an item the caller put in a list.</summary>
    procedure KeepNext;
    procedure Close;
    /// <summary>True when something with data was written into the open container.</summary>
    function HasData: Boolean;
    procedure Leaf(const AName, AValue: string); overload;
    procedure Leaf(const AName, AValue, AAttr, AAttrValue: string); overload;
    procedure LeafAttrs(const AName, AValue: string; const AAttrs: array of string);
    procedure LeafReq(const AName, AValue: string); overload;
    procedure LeafReq(const AName, AValue, AAttr, AAttrValue: string); overload;
    procedure Amount(const AName: string; AValue: Currency);
    procedure OptAmount(const AName: string; const AValue: TUblOptAmount);
    /// <summary>Amount kept as Double (unit price), written with currencyID.</summary>
    procedure AmountNumber(const AName: string; AValue: Double);
    procedure Number(const AName: string; AValue: Double; const AUnitCode: string = '');
    procedure OptNumber(const AName: string; const AValue: TUblOptNumber; const AUnitCode: string = '');
    procedure Int(const AName: string; AValue: Integer);
    procedure Date(const AName: string; AValue: TDate);
    procedure DateReq(const AName: string; AValue: TDate);
    procedure Bool(const AName: string; AValue: Boolean);
  end;

  /// <summary>Narrow UBL reader: iterates one element's children; names are resolved by namespace URI.</summary>
  TUblReader = record
  private
    FDoc: IDOMDocument;
    FParent: IDOMNode;
    FCurrent: IDOMNode;
    FName: string;
    FPath: string;
    FLog: TStrings;
    FStarted: Boolean;
    FCurrency: string;
    function Clean: string;
    procedure Warn(const AReason: string);
    procedure CheckCurrency;
    class function CanonicalName(const ANode: IDOMNode): string; static;
    class function DocumentCurrency(const ARoot: IDOMNode): string; static;
    class function NodeText(const ANode: IDOMNode): string; static;
    class procedure Load(const ADoc: IDOMDocument; const AXml: TBytes); static;
  public
    /// <summary>Parses AXml; raises EUblError when it is not well formed or the root differs.</summary>
    class function Open(const AXml: TBytes; const ARoot, ANamespace: string; ALog: TStrings): TUblReader;
      overload; static;
    class function Open(const AXml: UTF8String; const ARoot, ANamespace: string; ALog: TStrings): TUblReader;
      overload; static;
    function Next: Boolean;
    function Name: string;
    function Text: string;
    function Attr(const AName: string): string;
    function AsCurrency: Currency;
    function AsOptAmount: TUblOptAmount;
    function AsDouble: Double;
    function AsOptNumber: TUblOptNumber;
    function AsInteger: Integer;
    function AsDate: TDate;
    function AsBoolean: Boolean;
    function Children: TUblReader;
    function ChildText(const AName: string): string;
    procedure Unknown;
  end;

  TUblPart = class;
  TUblPartClass = class of TUblPart;

  /// <summary>Base of every UBL part: lazy children, list helpers, required-field checks.</summary>
  TUblPart = class abstract
  protected
    class function Lazy<T: TUblPart, constructor>(var AField: T): T; static;
    class procedure WriteList<T: TUblPart>(AWriter: TUblWriter; const AName: string;
      AList: TObjectList<T>); static;
    class procedure ReadItem<T: TUblPart, constructor>(AList: TObjectList<T>; AReader: TUblReader); static;
    class procedure WriteIds(AWriter: TUblWriter; const AName: string; AList: TList<TUblId>); static;
    class procedure WriteTexts(AWriter: TUblWriter; const AName: string; AList: TList<string>); static;
    class procedure WriteWrapped(AWriter: TUblWriter; const AWrapper, AName, AValue: string); static;
    /// <summary>One list item of a text list kept in a wrapper; written even when empty.</summary>
    class procedure WriteItem(AWriter: TUblWriter; const AWrapper, AName, AValue: string); static;
    class procedure Require(AIssues: TList<TUblIssue>; const AValue, APath: string); static;
    class procedure RequirePart(AIssues: TList<TUblIssue>; APart: TUblPart; const APath: string); static;
    /// <summary>Checks an optional part only when it carries data, by the writer's own rule.</summary>
    class procedure CheckOptional(AIssues: TList<TUblIssue>; APart: TUblPart; const APath: string); static;
    class procedure CheckList<T: TUblPart>(AIssues: TList<TUblIssue>; AList: TObjectList<T>;
      const APath: string); static;
  public
    constructor Create; virtual;
    procedure ToUbl(AWriter: TUblWriter; const AName: string); virtual; abstract;
    procedure FromUbl(AReader: TUblReader); virtual; abstract;
    /// <summary>True when ToUbl would write anything that carries data.</summary>
    function HasData: Boolean;
    /// <summary>Adds an error for every XSD-required field left empty under APath.</summary>
    procedure CheckRequired(AIssues: TList<TUblIssue>; const APath: string); virtual;
  end;

  TUblParty = class;

  TUblAddress = class(TUblPart)
  private
    FID, FRoom, FStreetName, FBlockName, FBuildingName, FBuildingNumber: string;
    FCitySubdivisionName, FCityName, FPostalZone, FRegion, FDistrict, FCountry, FCountryCode: string;
    procedure ReadCountry(AReader: TUblReader);
  public
    procedure ToUbl(AWriter: TUblWriter; const AName: string); override;
    procedure FromUbl(AReader: TUblReader); override;
    procedure CheckRequired(AIssues: TList<TUblIssue>; const APath: string); override;
    property ID: string read FID write FID;
    property Room: string read FRoom write FRoom;
    property StreetName: string read FStreetName write FStreetName;
    property BlockName: string read FBlockName write FBlockName;
    property BuildingName: string read FBuildingName write FBuildingName;
    property BuildingNumber: string read FBuildingNumber write FBuildingNumber;
    property CitySubdivisionName: string read FCitySubdivisionName write FCitySubdivisionName;
    property CityName: string read FCityName write FCityName;
    property PostalZone: string read FPostalZone write FPostalZone;
    property Region: string read FRegion write FRegion;
    property District: string read FDistrict write FDistrict;
    /// <summary>cac:Country/cbc:Name</summary>
    property Country: string read FCountry write FCountry;
    /// <summary>cac:Country/cbc:IdentificationCode ('TR'); optional.</summary>
    property CountryCode: string read FCountryCode write FCountryCode;
  end;

  TUblContact = class(TUblPart)
  private
    FTelephone, FTelefax, FElectronicMail, FNote: string;
  public
    procedure ToUbl(AWriter: TUblWriter; const AName: string); override;
    procedure FromUbl(AReader: TUblReader); override;
    property Telephone: string read FTelephone write FTelephone;
    property Telefax: string read FTelefax write FTelefax;
    property ElectronicMail: string read FElectronicMail write FElectronicMail;
    property Note: string read FNote write FNote;
  end;

  TUblFinancialAccount = class(TUblPart)
  private
    FID, FCurrencyCode, FPaymentNote, FFinancialInstitutionBranch, FFinancialInstitution: string;
    procedure ReadBranch(AReader: TUblReader);
  public
    procedure ToUbl(AWriter: TUblWriter; const AName: string); override;
    procedure FromUbl(AReader: TUblReader); override;
    procedure CheckRequired(AIssues: TList<TUblIssue>; const APath: string); override;
    property ID: string read FID write FID;
    property CurrencyCode: string read FCurrencyCode write FCurrencyCode;
    property PaymentNote: string read FPaymentNote write FPaymentNote;
    /// <summary>cac:FinancialInstitutionBranch/cbc:Name</summary>
    property FinancialInstitutionBranch: string read FFinancialInstitutionBranch write FFinancialInstitutionBranch;
    /// <summary>cac:FinancialInstitutionBranch/cac:FinancialInstitution/cbc:Name</summary>
    property FinancialInstitution: string read FFinancialInstitution write FFinancialInstitution;
  end;

  TUblAttachment = class(TUblPart)
  private
    FEmbeddedDocumentBinaryObject, FMimeCode, FEncodingCode, FCharacterSetCode, FFilename: string;
  public
    procedure ToUbl(AWriter: TUblWriter; const AName: string); override;
    procedure FromUbl(AReader: TUblReader); override;
    /// <summary>Base64 text, kept as is.</summary>
    property EmbeddedDocumentBinaryObject: string read FEmbeddedDocumentBinaryObject
      write FEmbeddedDocumentBinaryObject;
    property MimeCode: string read FMimeCode write FMimeCode;
    property EncodingCode: string read FEncodingCode write FEncodingCode;
    property CharacterSetCode: string read FCharacterSetCode write FCharacterSetCode;
    property Filename: string read FFilename write FFilename;
  end;

  TUblDocumentReference = class(TUblPart)
  private
    FID, FIDSchemeID, FDocumentTypeCode, FDocumentType: string;
    FIssueDate: TDate;
    FDocumentDescription: TList<string>;
    FAttachment: TUblAttachment;
    FIssuerParty: TUblParty;
    function GetAttachment: TUblAttachment;
    function GetIssuerParty: TUblParty;
  public
    constructor Create; override;
    destructor Destroy; override;
    procedure ToUbl(AWriter: TUblWriter; const AName: string); override;
    procedure FromUbl(AReader: TUblReader); override;
    procedure CheckRequired(AIssues: TList<TUblIssue>; const APath: string); override;
    property ID: string read FID write FID;
    property IDSchemeID: string read FIDSchemeID write FIDSchemeID;
    property IssueDate: TDate read FIssueDate write FIssueDate;
    property DocumentTypeCode: string read FDocumentTypeCode write FDocumentTypeCode;
    property DocumentType: string read FDocumentType write FDocumentType;
    property DocumentDescription: TList<string> read FDocumentDescription;
    property Attachment: TUblAttachment read GetAttachment;
    property IssuerParty: TUblParty read GetIssuerParty;
  end;

  /// <summary>cac:BillingReference: the invoice referred to and, optionally, another document (an e-Arsiv
  /// invoice a return refers to; seen in real incoming invoices).</summary>
  TUblBillingReference = class(TUblPart)
  private
    FInvoiceDocumentReference, FAdditionalDocumentReference: TUblDocumentReference;
    function GetInvoiceDocumentReference: TUblDocumentReference;
    function GetAdditionalDocumentReference: TUblDocumentReference;
  public
    destructor Destroy; override;
    procedure ToUbl(AWriter: TUblWriter; const AName: string); override;
    procedure FromUbl(AReader: TUblReader); override;
    procedure CheckRequired(AIssues: TList<TUblIssue>; const APath: string); override;
    property InvoiceDocumentReference: TUblDocumentReference read GetInvoiceDocumentReference;
    property AdditionalDocumentReference: TUblDocumentReference read GetAdditionalDocumentReference;
  end;

  TUblPeriod = class(TUblPart)
  private
    FStartDate, FEndDate: TDate;
    FStartTime, FEndTime: string;
  public
    procedure ToUbl(AWriter: TUblWriter; const AName: string); override;
    procedure FromUbl(AReader: TUblReader); override;
    property StartDate: TDate read FStartDate write FStartDate;
    property StartTime: string read FStartTime write FStartTime;
    property EndDate: TDate read FEndDate write FEndDate;
    property EndTime: string read FEndTime write FEndTime;
  end;

  TUblExchangeRate = class(TUblPart)
  private
    FSourceCurrencyCode, FTargetCurrencyCode: string;
    FCalculationRate: Double;
  public
    procedure ToUbl(AWriter: TUblWriter; const AName: string); override;
    procedure FromUbl(AReader: TUblReader); override;
    procedure CheckRequired(AIssues: TList<TUblIssue>; const APath: string); override;
    property SourceCurrencyCode: string read FSourceCurrencyCode write FSourceCurrencyCode;
    property TargetCurrencyCode: string read FTargetCurrencyCode write FTargetCurrencyCode;
    property CalculationRate: Double read FCalculationRate write FCalculationRate;
  end;

  TUblAllowanceCharge = class(TUblPart)
  private
    FChargeIndicator: Boolean;
    FAllowanceChargeReason: string;
    FMultiplierFactorNumeric: TUblOptNumber;
    FSequenceNumeric: TUblOptNumber;
    FAmount: Currency;
    FBaseAmount: TUblOptAmount;
  public
    procedure ToUbl(AWriter: TUblWriter; const AName: string); override;
    procedure FromUbl(AReader: TUblReader); override;
    property ChargeIndicator: Boolean read FChargeIndicator write FChargeIndicator;
    property AllowanceChargeReason: string read FAllowanceChargeReason write FAllowanceChargeReason;
    property MultiplierFactorNumeric: TUblOptNumber read FMultiplierFactorNumeric write FMultiplierFactorNumeric;
    /// <summary>Order of this allowance or charge in the calculation.</summary>
    property SequenceNumeric: TUblOptNumber read FSequenceNumeric write FSequenceNumeric;
    property Amount: Currency read FAmount write FAmount;
    property BaseAmount: TUblOptAmount read FBaseAmount write FBaseAmount;
  end;

  TUblTaxSubtotal = class(TUblPart)
  private
    FTaxableAmount: TUblOptAmount;
    FTaxAmount: Currency;
    FCalculationSequenceNumeric: TUblOptNumber;
    FPercent: TUblOptNumber;
    FPerUnitAmount: TUblOptAmount;
    FTaxExemptionReasonCode, FTaxExemptionReason, FTaxSchemeName, FTaxTypeCode: string;
    procedure ReadCategory(AReader: TUblReader);
    procedure ReadScheme(AReader: TUblReader);
  public
    procedure ToUbl(AWriter: TUblWriter; const AName: string); override;
    procedure FromUbl(AReader: TUblReader); override;
    property TaxableAmount: TUblOptAmount read FTaxableAmount write FTaxableAmount;
    property TaxAmount: Currency read FTaxAmount write FTaxAmount;
    property CalculationSequenceNumeric: TUblOptNumber read FCalculationSequenceNumeric
      write FCalculationSequenceNumeric;
    property Percent: TUblOptNumber read FPercent write FPercent;
    property PerUnitAmount: TUblOptAmount read FPerUnitAmount write FPerUnitAmount;
    property TaxExemptionReasonCode: string read FTaxExemptionReasonCode write FTaxExemptionReasonCode;
    property TaxExemptionReason: string read FTaxExemptionReason write FTaxExemptionReason;
    /// <summary>cac:TaxCategory/cac:TaxScheme/cbc:Name</summary>
    property TaxSchemeName: string read FTaxSchemeName write FTaxSchemeName;
    /// <summary>cac:TaxCategory/cac:TaxScheme/cbc:TaxTypeCode</summary>
    property TaxTypeCode: string read FTaxTypeCode write FTaxTypeCode;
  end;

  TUblTaxTotal = class(TUblPart)
  private
    FTaxAmount: Currency;
    FTaxSubtotal: TObjectList<TUblTaxSubtotal>;
  public
    constructor Create; override;
    destructor Destroy; override;
    procedure ToUbl(AWriter: TUblWriter; const AName: string); override;
    procedure FromUbl(AReader: TUblReader); override;
    procedure CheckRequired(AIssues: TList<TUblIssue>; const APath: string); override;
    property TaxAmount: Currency read FTaxAmount write FTaxAmount;
    property TaxSubtotal: TObjectList<TUblTaxSubtotal> read FTaxSubtotal;
  end;

  /// <summary>LegalMonetaryTotal; always written, a zero total is legitimate.</summary>
  TUblMonetaryTotal = class(TUblPart)
  private
    FLineExtensionAmount, FTaxExclusiveAmount, FTaxInclusiveAmount, FPayableAmount: Currency;
    FAllowanceTotalAmount, FChargeTotalAmount, FPayableRoundingAmount: TUblOptAmount;
  public
    procedure ToUbl(AWriter: TUblWriter; const AName: string); override;
    procedure FromUbl(AReader: TUblReader); override;
    property LineExtensionAmount: Currency read FLineExtensionAmount write FLineExtensionAmount;
    property TaxExclusiveAmount: Currency read FTaxExclusiveAmount write FTaxExclusiveAmount;
    property TaxInclusiveAmount: Currency read FTaxInclusiveAmount write FTaxInclusiveAmount;
    property AllowanceTotalAmount: TUblOptAmount read FAllowanceTotalAmount write FAllowanceTotalAmount;
    property ChargeTotalAmount: TUblOptAmount read FChargeTotalAmount write FChargeTotalAmount;
    /// <summary>Added to the calculated payable amount (CalculateTotals and Validate count it).</summary>
    property PayableRoundingAmount: TUblOptAmount read FPayableRoundingAmount write FPayableRoundingAmount;
    property PayableAmount: Currency read FPayableAmount write FPayableAmount;
  end;

  TUblPaymentMeans = class(TUblPart)
  private
    FPaymentMeansCode: string;
    FPaymentDueDate: TDate;
    FPayeeFinancialAccount: TUblFinancialAccount;
    function GetPayeeFinancialAccount: TUblFinancialAccount;
  public
    destructor Destroy; override;
    procedure ToUbl(AWriter: TUblWriter; const AName: string); override;
    procedure FromUbl(AReader: TUblReader); override;
    procedure CheckRequired(AIssues: TList<TUblIssue>; const APath: string); override;
    property PaymentMeansCode: string read FPaymentMeansCode write FPaymentMeansCode;
    /// <summary>Due date of this payment means; 0 when absent.</summary>
    property PaymentDueDate: TDate read FPaymentDueDate write FPaymentDueDate;
    property PayeeFinancialAccount: TUblFinancialAccount read GetPayeeFinancialAccount;
  end;

  TUblPaymentTerms = class(TUblPart)
  private
    FNote: string;
    FPaymentDueDate: TDate;
  public
    procedure ToUbl(AWriter: TUblWriter; const AName: string); override;
    procedure FromUbl(AReader: TUblReader); override;
    property Note: string read FNote write FNote;
    property PaymentDueDate: TDate read FPaymentDueDate write FPaymentDueDate;
  end;

  TUblSignature = class(TUblPart)
  private
    FID, FIDSchemeID, FExternalReferenceURI: string;
    FSignatoryParty: TUblParty;
    function GetSignatoryParty: TUblParty;
    procedure ReadAttachment(AReader: TUblReader);
  public
    destructor Destroy; override;
    procedure ToUbl(AWriter: TUblWriter; const AName: string); override;
    procedure FromUbl(AReader: TUblReader); override;
    procedure CheckRequired(AIssues: TList<TUblIssue>; const APath: string); override;
    property ID: string read FID write FID;
    property IDSchemeID: string read FIDSchemeID write FIDSchemeID;
    property SignatoryParty: TUblParty read GetSignatoryParty;
    /// <summary>cac:DigitalSignatureAttachment/cac:ExternalReference/cbc:URI</summary>
    property ExternalReferenceURI: string read FExternalReferenceURI write FExternalReferenceURI;
  end;

  TUblPerson = class(TUblPart)
  private
    FFirstName, FFamilyName, FTitle, FMiddleName, FNationalityID: string;
    FFinancialAccount: TUblFinancialAccount;
    FIdentityDocumentReference: TUblDocumentReference;
    function GetFinancialAccount: TUblFinancialAccount;
    function GetIdentityDocumentReference: TUblDocumentReference;
  public
    destructor Destroy; override;
    procedure ToUbl(AWriter: TUblWriter; const AName: string); override;
    procedure FromUbl(AReader: TUblReader); override;
    procedure CheckRequired(AIssues: TList<TUblIssue>; const APath: string); override;
    property FirstName: string read FFirstName write FFirstName;
    property FamilyName: string read FFamilyName write FFamilyName;
    property Title: string read FTitle write FTitle;
    property MiddleName: string read FMiddleName write FMiddleName;
    property NationalityID: string read FNationalityID write FNationalityID;
    property FinancialAccount: TUblFinancialAccount read GetFinancialAccount;
    property IdentityDocumentReference: TUblDocumentReference read GetIdentityDocumentReference;
  end;

  TUblCorporateRegistrationScheme = class(TUblPart)
  private
    FID, FName: string;
    FJurisdictionRegionAddress: TObjectList<TUblAddress>;
  public
    constructor Create; override;
    destructor Destroy; override;
    procedure ToUbl(AWriter: TUblWriter; const AName: string); override;
    procedure FromUbl(AReader: TUblReader); override;
    property ID: string read FID write FID;
    property Name: string read FName write FName;
    property JurisdictionRegionAddress: TObjectList<TUblAddress> read FJurisdictionRegionAddress;
  end;

  TUblPartyLegalEntity = class(TUblPart)
  private
    FRegistrationName, FCompanyID: string;
    FCorporateRegistrationScheme: TUblCorporateRegistrationScheme;
    FHeadOfficeParty: TUblParty;
    function GetCorporateRegistrationScheme: TUblCorporateRegistrationScheme;
    function GetHeadOfficeParty: TUblParty;
  public
    destructor Destroy; override;
    procedure ToUbl(AWriter: TUblWriter; const AName: string); override;
    procedure FromUbl(AReader: TUblReader); override;
    property RegistrationName: string read FRegistrationName write FRegistrationName;
    property CompanyID: string read FCompanyID write FCompanyID;
    property CorporateRegistrationScheme: TUblCorporateRegistrationScheme read GetCorporateRegistrationScheme;
    property HeadOfficeParty: TUblParty read GetHeadOfficeParty;
  end;

  TUblParty = class(TUblPart)
  private
    FWebsiteURI, FPartyName, FPartyTaxScheme: string;
    FPartyIdentification: TList<TUblId>;
    FPostalAddress: TUblAddress;
    FPartyLegalEntity: TObjectList<TUblPartyLegalEntity>;
    FContact: TUblContact;
    FPerson: TUblPerson;
    FAgentParty: TUblParty;
    function GetPostalAddress: TUblAddress;
    function GetContact: TUblContact;
    function GetPerson: TUblPerson;
    function GetAgentParty: TUblParty;
    procedure ReadIdentification(AReader: TUblReader);
    procedure ReadTaxScheme(AReader: TUblReader);
    function ReadGroup(AReader: TUblReader): Boolean;
  public
    constructor Create; override;
    destructor Destroy; override;
    procedure ToUbl(AWriter: TUblWriter; const AName: string); override;
    procedure FromUbl(AReader: TUblReader); override;
    procedure CheckRequired(AIssues: TList<TUblIssue>; const APath: string); override;
    function Id(const ASchemeID, AValue: string): TUblParty;
    function Vkn(const AValue: string): TUblParty;
    function Tckn(const AValue: string): TUblParty;
    function Name(const AValue: string): TUblParty;
    function TaxOffice(const AValue: string): TUblParty;
    function Address(const AStreet, ACitySubdivision, ACity, ACountry: string;
      const APostalZone: string = ''): TUblParty;
    function PersonName(const AFirstName, AFamilyName: string): TUblParty;
    function Phone(const AValue: string): TUblParty;
    function Email(const AValue: string): TUblParty;
    property WebsiteURI: string read FWebsiteURI write FWebsiteURI;
    property PartyIdentification: TList<TUblId> read FPartyIdentification;
    /// <summary>cac:PartyName/cbc:Name</summary>
    property PartyName: string read FPartyName write FPartyName;
    property PostalAddress: TUblAddress read GetPostalAddress;
    /// <summary>cac:PartyTaxScheme/cac:TaxScheme/cbc:Name (tax office)</summary>
    property PartyTaxScheme: string read FPartyTaxScheme write FPartyTaxScheme;
    property PartyLegalEntity: TObjectList<TUblPartyLegalEntity> read FPartyLegalEntity;
    property Contact: TUblContact read GetContact;
    property Person: TUblPerson read GetPerson;
    property AgentParty: TUblParty read GetAgentParty;
  end;

  TUblPackage = class(TUblPart)
  private
    FID, FPackagingTypeCode: string;
    FQuantity: TUblOptNumber;
  public
    procedure ToUbl(AWriter: TUblWriter; const AName: string); override;
    procedure FromUbl(AReader: TUblReader); override;
    property ID: string read FID write FID;
    property Quantity: TUblOptNumber read FQuantity write FQuantity;
    property PackagingTypeCode: string read FPackagingTypeCode write FPackagingTypeCode;
  end;

  TUblTransportHandlingUnit = class(TUblPart)
  private
    FActualPackage: TObjectList<TUblPackage>;
  public
    constructor Create; override;
    destructor Destroy; override;
    procedure ToUbl(AWriter: TUblWriter; const AName: string); override;
    procedure FromUbl(AReader: TUblReader); override;
    property ActualPackage: TObjectList<TUblPackage> read FActualPackage;
  end;

  TUblShipment = class(TUblPart)
  private
    FID, FGrossWeightMeasureUnitCode, FNetWeightMeasureUnitCode: string;
    FGrossWeightMeasure, FNetWeightMeasure, FTotalTransportHandlingUnitQuantity: TUblOptNumber;
    FInsuranceValueAmount, FDeclaredForCarriageValueAmount: TUblOptAmount;
    FGoodsItem, FShipmentStage: TList<string>;
    FTransportHandlingUnit: TObjectList<TUblTransportHandlingUnit>;
    function ReadMeasure(AReader: TUblReader): Boolean;
  public
    constructor Create; override;
    destructor Destroy; override;
    procedure ToUbl(AWriter: TUblWriter; const AName: string); override;
    procedure FromUbl(AReader: TUblReader); override;
    procedure CheckRequired(AIssues: TList<TUblIssue>; const APath: string); override;
    property ID: string read FID write FID;
    property GrossWeightMeasure: TUblOptNumber read FGrossWeightMeasure write FGrossWeightMeasure;
    property GrossWeightMeasureUnitCode: string read FGrossWeightMeasureUnitCode write FGrossWeightMeasureUnitCode;
    property NetWeightMeasure: TUblOptNumber read FNetWeightMeasure write FNetWeightMeasure;
    property NetWeightMeasureUnitCode: string read FNetWeightMeasureUnitCode write FNetWeightMeasureUnitCode;
    property TotalTransportHandlingUnitQuantity: TUblOptNumber read FTotalTransportHandlingUnitQuantity
      write FTotalTransportHandlingUnitQuantity;
    property InsuranceValueAmount: TUblOptAmount read FInsuranceValueAmount write FInsuranceValueAmount;
    property DeclaredForCarriageValueAmount: TUblOptAmount read FDeclaredForCarriageValueAmount
      write FDeclaredForCarriageValueAmount;
    /// <summary>cac:GoodsItem/cbc:RequiredCustomsID (GTİP)</summary>
    property GoodsItem: TList<string> read FGoodsItem;
    /// <summary>cac:ShipmentStage/cbc:TransportModeCode</summary>
    property ShipmentStage: TList<string> read FShipmentStage;
    property TransportHandlingUnit: TObjectList<TUblTransportHandlingUnit> read FTransportHandlingUnit;
  end;

  TUblDelivery = class(TUblPart)
  private
    FDeliveryAddress: TUblAddress;
    FCarrierParty: TUblParty;
    FDeliveryTerms: TList<TUblId>;
    FShipment: TUblShipment;
    function GetDeliveryAddress: TUblAddress;
    function GetCarrierParty: TUblParty;
    function GetShipment: TUblShipment;
  public
    constructor Create; override;
    destructor Destroy; override;
    procedure ToUbl(AWriter: TUblWriter; const AName: string); override;
    procedure FromUbl(AReader: TUblReader); override;
    procedure CheckRequired(AIssues: TList<TUblIssue>; const APath: string); override;
    property DeliveryAddress: TUblAddress read GetDeliveryAddress;
    property CarrierParty: TUblParty read GetCarrierParty;
    /// <summary>cac:DeliveryTerms/cbc:ID[@schemeID]</summary>
    property DeliveryTerms: TList<TUblId> read FDeliveryTerms;
    property Shipment: TUblShipment read GetShipment;
  end;

  TUblItemInstance = class(TUblPart)
  private
    FProductTraceID, FSerialID: string;
  public
    procedure ToUbl(AWriter: TUblWriter; const AName: string); override;
    procedure FromUbl(AReader: TUblReader); override;
    property ProductTraceID: string read FProductTraceID write FProductTraceID;
    property SerialID: string read FSerialID write FSerialID;
  end;

  TUblItem = class(TUblPart)
  private
    FDescription, FName, FBrandName, FModelName: string;
    FBuyersItemIdentification, FSellersItemIdentification: string;
    FAdditionalItemIdentification: TList<TUblId>;
    FCommodityClassification: TList<string>;
    FItemInstance: TObjectList<TUblItemInstance>;
    procedure ReadIdentification(AReader: TUblReader);
  public
    constructor Create; override;
    destructor Destroy; override;
    procedure ToUbl(AWriter: TUblWriter; const AName: string); override;
    procedure FromUbl(AReader: TUblReader); override;
    procedure CheckRequired(AIssues: TList<TUblIssue>; const APath: string); override;
    property Description: string read FDescription write FDescription;
    property Name: string read FName write FName;
    property BrandName: string read FBrandName write FBrandName;
    property ModelName: string read FModelName write FModelName;
    /// <summary>cac:BuyersItemIdentification/cbc:ID</summary>
    property BuyersItemIdentification: string read FBuyersItemIdentification write FBuyersItemIdentification;
    /// <summary>cac:SellersItemIdentification/cbc:ID (stock code)</summary>
    property SellersItemIdentification: string read FSellersItemIdentification write FSellersItemIdentification;
    property AdditionalItemIdentification: TList<TUblId> read FAdditionalItemIdentification;
    /// <summary>cac:CommodityClassification/cbc:ItemClassificationCode</summary>
    property CommodityClassification: TList<string> read FCommodityClassification;
    property ItemInstance: TObjectList<TUblItemInstance> read FItemInstance;
  end;

  TUblOrderReference = class(TUblPart)
  private
    FID, FSalesOrderID, FOrderTypeCode: string;
    FIssueDate: TDate;
  public
    procedure ToUbl(AWriter: TUblWriter; const AName: string); override;
    procedure FromUbl(AReader: TUblReader); override;
    procedure CheckRequired(AIssues: TList<TUblIssue>; const APath: string); override;
    property ID: string read FID write FID;
    property SalesOrderID: string read FSalesOrderID write FSalesOrderID;
    property IssueDate: TDate read FIssueDate write FIssueDate;
    property OrderTypeCode: string read FOrderTypeCode write FOrderTypeCode;
  end;

const
  UblNsCac = 'urn:oasis:names:specification:ubl:schema:xsd:CommonAggregateComponents-2';
  UblNsCbc = 'urn:oasis:names:specification:ubl:schema:xsd:CommonBasicComponents-2';
  UblNsExt = 'urn:oasis:names:specification:ubl:schema:xsd:CommonExtensionComponents-2';

resourcestring
  SUblRequired = 'Zorunlu alan boş';
  SUblUnknownElement = 'Bilinmeyen eleman: %s';
  SUblBadValue = '%s: değer okunamadı (%s)';
  SUblCurrency = '%s: currencyID %s, belge para birimi %s; tutar belge para birimiyle okundu';
  SUblParse = 'UBL belgesi okunamadı: %s';
  SUblRoot = 'Kök eleman %s değil: %s';
  SUblControlChar = 'Metinde XML''e yazılamayan kontrol karakteri var (#%d)';
  SUblFrame = 'UBL yazıcısında kapatılacak eleman yok';

implementation

uses
  System.Math, System.Win.ComObj, Xml.omnixmldom;

{ TUblIssue }

class function TUblIssue.Error(const APath, AMessage: string): TUblIssue;
begin
  Result.Severity := usError;
  Result.Path := APath;
  Result.Message := AMessage;
end;

class function TUblIssue.Warning(const APath, AMessage: string): TUblIssue;
begin
  Result.Severity := usWarning;
  Result.Path := APath;
  Result.Message := AMessage;
end;

{ TUblOptAmount }

class operator TUblOptAmount.Initialize(out ADest: TUblOptAmount);
begin
  ADest.Value := 0;
  ADest.Assigned := False;
end;

class operator TUblOptAmount.Implicit(AValue: Currency): TUblOptAmount;
begin
  Result.Value := AValue;
  Result.Assigned := True;
end;

class function TUblOptAmount.Empty: TUblOptAmount;
begin
  Result.Value := 0;
  Result.Assigned := False;
end;

{ TUblOptNumber }

class operator TUblOptNumber.Initialize(out ADest: TUblOptNumber);
begin
  ADest.Value := 0;
  ADest.Assigned := False;
end;

class operator TUblOptNumber.Implicit(AValue: Double): TUblOptNumber;
begin
  Result.Value := AValue;
  Result.Assigned := True;
end;

class function TUblOptNumber.Empty: TUblOptNumber;
begin
  Result.Value := 0;
  Result.Assigned := False;
end;

{ TUblId }

class function TUblId.Make(const AValue, ASchemeID: string): TUblId;
begin
  Result.Value := AValue;
  Result.SchemeID := ASchemeID;
end;

{ TUblMath }

class function TUblMath.Round2(AValue: Double): Currency;
var
  LEighth, LCents: Double;
begin
  // Step 1 removes binary noise (1.005 is stored as 1.00499999...); step 2 is half away from zero.
  LEighth := Int(Abs(AValue) * 1E8 + 0.5);
  LCents := Int(LEighth / 1E6 + 0.5);
  Result := Sign(AValue) * LCents / 100;
end;

class function TUblMath.CurrencyText(AValue: Currency): string;
var
  LLen: Integer;
begin
  Result := CurrToStrF(AValue, ffFixed, 4, TFormatSettings.Invariant);
  LLen := Length(Result);
  while (LLen > 0) and (Result[LLen] = '0') and (Pos('.', Result) < LLen - 2) do
    Dec(LLen);
  SetLength(Result, LLen);
end;

class function TUblMath.NumberText(AValue: Double): string;
var
  LLen: Integer;
begin
  Result := FloatToStrF(AValue, ffFixed, 15, 8, TFormatSettings.Invariant);
  if Pos('.', Result) = 0 then
    Exit;
  LLen := Length(Result);
  while Result[LLen] = '0' do
    Dec(LLen);
  if Result[LLen] = '.' then
    Dec(LLen);
  SetLength(Result, LLen);
  if Result = '-0' then
    Result := '0';
end;

class function TUblMath.HasMoreDecimals(AValue: Currency; ADecimals: Integer): Boolean;
const
  CScale: array[0..4] of Int64 = (10000, 1000, 100, 10, 1);
var
  LRaw: Int64;
begin
  // Currency is an Int64 scaled by 10000; the remainder tells the decimals exactly.
  LRaw := PInt64(@AValue)^;
  Result := (LRaw mod CScale[EnsureRange(ADecimals, 0, 4)]) <> 0;
end;

class function TUblMath.DateText(AValue: TDate): string;
begin
  Result := FormatDateTime('yyyy"-"mm"-"dd', AValue);
end;

{ TUblCodes }

class function TUblCodes.Contains(const AList, ACode: string): Boolean;
begin
  Result := (ACode <> '') and (Pos(',' + ACode + ',', AList) > 0);
end;

{ TUblWriter }

constructor TUblWriter.Create(const ACurrency: string);
begin
  inherited Create;
  FCurrency := ACurrency;
  FText := TStringBuilder.Create;
end;

destructor TUblWriter.Destroy;
begin
  FText.Free;
  inherited;
end;

class function TUblWriter.Escape(const AValue: string): string;
var
  LBuilder: TStringBuilder;
  LChar: Char;
begin
  LBuilder := TStringBuilder.Create(Length(AValue) + 8);
  try
    for LChar in AValue do
      case LChar of
        '&': LBuilder.Append('&amp;');
        '<': LBuilder.Append('&lt;');
        '>': LBuilder.Append('&gt;');
        '"': LBuilder.Append('&quot;');
        #13: LBuilder.Append('&#13;');
        #9, #10: LBuilder.Append(LChar);
        #0..#8, #11, #12, #14..#31: raise EUblError.CreateResFmt(@SUblControlChar, [Ord(LChar)]);
      else
        LBuilder.Append(LChar);
      end;
    Result := LBuilder.ToString;
  finally
    LBuilder.Free;
  end;
end;

procedure TUblWriter.Push(const AName: string; AOptional: Boolean);
begin
  AOptional := AOptional and not FKeepNext;
  FKeepNext := False;
  if FCount = Length(FFrames) then
    SetLength(FFrames, FCount + 16);
  FFrames[FCount].StartPos := FText.Length;
  FFrames[FCount].Name := AName;
  FFrames[FCount].Optional := AOptional;
  FFrames[FCount].HasData := False;
  Inc(FCount);
  FText.Append('<').Append(AName).Append('>');
end;

procedure TUblWriter.MarkData;
begin
  if FCount > 0 then
    FFrames[FCount - 1].HasData := True;
end;

procedure TUblWriter.BeginDocument(const ARoot, ANamespace: string);
begin
  FText.Clear;
  FCount := 0;
  FText.Append('<?xml version="1.0" encoding="UTF-8"?>');
  Push(ARoot, False);
  FText.Length := FText.Length - 1;
  FText.Append(' xmlns="').Append(ANamespace).Append('"')
    .Append(' xmlns:cac="').Append(UblNsCac).Append('"')
    .Append(' xmlns:cbc="').Append(UblNsCbc).Append('"')
    .Append(' xmlns:ext="').Append(UblNsExt).Append('">');
end;

procedure TUblWriter.BeginDocument(const ARoot: string; const ANamespaces: array of string);
var
  LIndex: Integer;
begin
  FText.Clear;
  FCount := 0;
  FText.Append('<?xml version="1.0" encoding="UTF-8"?>');
  Push(ARoot, False);
  FText.Length := FText.Length - 1;
  LIndex := 0;
  while LIndex < High(ANamespaces) do
  begin
    FText.Append(' xmlns:').Append(ANamespaces[LIndex]).Append('="').Append(Escape(ANamespaces[LIndex + 1]))
      .Append('"');
    Inc(LIndex, 2);
  end;
  FText.Append('>');
end;

function TUblWriter.EndDocument: UTF8String;
begin
  while FCount > 0 do
    Close;
  Result := UTF8Encode(FText.ToString);
end;

procedure TUblWriter.Open(const AName: string);
begin
  Push(AName, False);
end;

procedure TUblWriter.Open(const AName: string; const AAttrs: array of string);
var
  LIndex: Integer;
begin
  Push(AName, False);
  FText.Length := FText.Length - 1;
  LIndex := 0;
  while LIndex < High(AAttrs) do
  begin
    if AAttrs[LIndex + 1] <> '' then
      FText.Append(' ').Append(AAttrs[LIndex]).Append('="').Append(Escape(AAttrs[LIndex + 1])).Append('"');
    Inc(LIndex, 2);
  end;
  FText.Append('>');
end;

procedure TUblWriter.OpenOpt(const AName: string);
begin
  Push(AName, True);
end;

procedure TUblWriter.KeepNext;
begin
  FKeepNext := True;
end;

procedure TUblWriter.Close;
var
  LFrame: TFrame;
begin
  if FCount = 0 then
    raise EUblError.CreateRes(@SUblFrame);
  Dec(FCount);
  LFrame := FFrames[FCount];
  if LFrame.Optional and not LFrame.HasData then
  begin
    FText.Length := LFrame.StartPos;
    Exit;
  end;
  FText.Append('</').Append(LFrame.Name).Append('>');
  if LFrame.HasData then
    MarkData;
end;

function TUblWriter.HasData: Boolean;
begin
  Result := (FCount > 0) and FFrames[FCount - 1].HasData;
end;

procedure TUblWriter.WriteLeaf(const AName, AValue: string; const AAttrs: array of string;
  AHasData: Boolean);
var
  LIndex: Integer;
begin
  FText.Append('<').Append(AName);
  LIndex := 0;
  while LIndex < High(AAttrs) do
  begin
    if AAttrs[LIndex + 1] <> '' then
      FText.Append(' ').Append(AAttrs[LIndex]).Append('="').Append(Escape(AAttrs[LIndex + 1])).Append('"');
    Inc(LIndex, 2);
  end;
  if AValue = '' then
    FText.Append('/>')
  else
    FText.Append('>').Append(Escape(AValue)).Append('</').Append(AName).Append('>');
  if AHasData then
    MarkData;
end;

procedure TUblWriter.Leaf(const AName, AValue: string);
begin
  if AValue <> '' then
    WriteLeaf(AName, AValue, [], True);
end;

procedure TUblWriter.Leaf(const AName, AValue, AAttr, AAttrValue: string);
begin
  LeafAttrs(AName, AValue, [AAttr, AAttrValue]);
end;

procedure TUblWriter.LeafAttrs(const AName, AValue: string; const AAttrs: array of string);
var
  LIndex: Integer;
  LHasData: Boolean;
begin
  LHasData := AValue <> '';
  LIndex := 1;
  while not LHasData and (LIndex <= High(AAttrs)) do
  begin
    LHasData := AAttrs[LIndex] <> '';
    Inc(LIndex, 2);
  end;
  if LHasData then
    WriteLeaf(AName, AValue, AAttrs, True);
end;

procedure TUblWriter.LeafReq(const AName, AValue: string);
begin
  WriteLeaf(AName, AValue, [], AValue <> '');
end;

procedure TUblWriter.LeafReq(const AName, AValue, AAttr, AAttrValue: string);
begin
  WriteLeaf(AName, AValue, [AAttr, AAttrValue], (AValue <> '') or (AAttrValue <> ''));
end;

procedure TUblWriter.Amount(const AName: string; AValue: Currency);
begin
  WriteLeaf(AName, TUblMath.CurrencyText(AValue), ['currencyID', FCurrency], AValue <> 0);
end;

procedure TUblWriter.OptAmount(const AName: string; const AValue: TUblOptAmount);
begin
  if AValue.Assigned then
    WriteLeaf(AName, TUblMath.CurrencyText(AValue.Value), ['currencyID', FCurrency], True);
end;

procedure TUblWriter.AmountNumber(const AName: string; AValue: Double);
begin
  WriteLeaf(AName, TUblMath.NumberText(AValue), ['currencyID', FCurrency], AValue <> 0);
end;

procedure TUblWriter.Number(const AName: string; AValue: Double; const AUnitCode: string);
begin
  WriteLeaf(AName, TUblMath.NumberText(AValue), ['unitCode', AUnitCode], AValue <> 0);
end;

procedure TUblWriter.OptNumber(const AName: string; const AValue: TUblOptNumber; const AUnitCode: string);
begin
  if AValue.Assigned then
    WriteLeaf(AName, TUblMath.NumberText(AValue.Value), ['unitCode', AUnitCode], True);
end;

procedure TUblWriter.Int(const AName: string; AValue: Integer);
begin
  WriteLeaf(AName, IntToStr(AValue), [], AValue <> 0);
end;

procedure TUblWriter.Date(const AName: string; AValue: TDate);
begin
  if AValue <> 0 then
    WriteLeaf(AName, TUblMath.DateText(AValue), [], True);
end;

procedure TUblWriter.DateReq(const AName: string; AValue: TDate);
begin
  if AValue <> 0 then
    WriteLeaf(AName, TUblMath.DateText(AValue), [], True)
  else
    WriteLeaf(AName, '', [], False);
end;

procedure TUblWriter.Bool(const AName: string; AValue: Boolean);
const
  CText: array[Boolean] of string = ('false', 'true');
begin
  WriteLeaf(AName, CText[AValue], [], False);
end;

{ TUblReader }

class function TUblReader.Open(const AXml: UTF8String; const ARoot, ANamespace: string;
  ALog: TStrings): TUblReader;
begin
  // BytesOf copies; a hard cast between UTF8String and TBytes reads the wrong length on Win64.
  Result := Open(BytesOf(RawByteString(AXml)), ARoot, ANamespace, ALog);
end;

class function TUblReader.Open(const AXml: TBytes; const ARoot, ANamespace: string;
  ALog: TStrings): TUblReader;
var
  LRoot: IDOMElement;
begin
  // A private OmniXML document: the global DefaultDOMVendor is never touched (ADR-6.1).
  Result.FDoc := GetDOM(sOmniXmlVendor).createDocument('', '', nil);
  (Result.FDoc as IDOMParseOptions).preserveWhiteSpace := True;
  Load(Result.FDoc, AXml);
  LRoot := Result.FDoc.documentElement;
  if (LRoot = nil) or (LRoot.localName <> ARoot) or (LRoot.namespaceURI <> ANamespace) then
    raise EUblError.CreateResFmt(@SUblRoot, [ARoot, CanonicalName(LRoot)]);
  Result.FParent := LRoot;
  Result.FCurrent := nil;
  Result.FName := '';
  Result.FPath := ARoot;
  Result.FLog := ALog;
  Result.FStarted := False;
  Result.FCurrency := DocumentCurrency(LRoot);
end;

class procedure TUblReader.Load(const ADoc: IDOMDocument; const AXml: TBytes);
var
  LStream: TBytesStream;
  LLoaded: Boolean;
begin
  LStream := TBytesStream.Create(AXml);
  try
    try
      LLoaded := (ADoc as IDOMPersist).loadFromStream(LStream);
    except
      // loadFromStream is safecall: what OmniXML raised (EEncodingError for bytes that are not UTF-8)
      // arrives as EOleException. An unreadable document is EUblError, as Open promises.
      on E: EOleException do
        raise EUblError.CreateResFmt(@SUblParse, [E.Message]);
    end;
  finally
    LStream.Free;
  end;
  if not LLoaded then
    raise EUblError.CreateResFmt(@SUblParse, [(ADoc as IDOMParseError).reason]);
end;

class function TUblReader.DocumentCurrency(const ARoot: IDOMNode): string;
var
  LChild: IDOMNode;
begin
  // Read up front: amounts are checked against it wherever they appear in the document.
  Result := '';
  LChild := ARoot.firstChild;
  while LChild <> nil do
  begin
    if (LChild.nodeType = ELEMENT_NODE) and (CanonicalName(LChild) = 'cbc:DocumentCurrencyCode') then
      Exit(Trim(NodeText(LChild)));
    LChild := LChild.nextSibling;
  end;
end;

class function TUblReader.CanonicalName(const ANode: IDOMNode): string;
var
  LUri: string;
begin
  if ANode = nil then
    Exit('');
  LUri := ANode.namespaceURI;
  if LUri = UblNsCbc then
    Result := 'cbc:' + ANode.localName
  else if LUri = UblNsCac then
    Result := 'cac:' + ANode.localName
  else if LUri = UblNsExt then
    Result := 'ext:' + ANode.localName
  else
    Result := '{' + LUri + '}' + ANode.localName;
end;

function TUblReader.Next: Boolean;
begin
  if FStarted then
    FCurrent := FCurrent.nextSibling
  else
    FCurrent := FParent.firstChild;
  FStarted := True;
  while (FCurrent <> nil) and (FCurrent.nodeType <> ELEMENT_NODE) do
    FCurrent := FCurrent.nextSibling;
  Result := FCurrent <> nil;
  if Result then
    FName := CanonicalName(FCurrent)
  else
    FName := '';
end;

function TUblReader.Name: string;
begin
  Result := FName;
end;

function TUblReader.Text: string;
begin
  Result := NodeText(FCurrent);
end;

class function TUblReader.NodeText(const ANode: IDOMNode): string;
var
  LChild: IDOMNode;
begin
  Result := '';
  LChild := ANode.firstChild;
  while LChild <> nil do
  begin
    if LChild.nodeType in [TEXT_NODE, CDATA_SECTION_NODE] then
      Result := Result + LChild.nodeValue;
    LChild := LChild.nextSibling;
  end;
end;

function TUblReader.Attr(const AName: string): string;
begin
  Result := (FCurrent as IDOMElement).getAttribute(AName);
end;

function TUblReader.Clean: string;
begin
  // decimalCheck allows surrounding blanks and a comma thousands separator.
  Result := StringReplace(Trim(Text), ',', '', [rfReplaceAll]);
end;

procedure TUblReader.Warn(const AReason: string);
begin
  if FLog <> nil then
    FLog.Add(Format(SUblBadValue, [FPath + '/' + FName, AReason]));
end;

procedure TUblReader.CheckCurrency;
var
  LCurrency: string;
begin
  // The model keeps one currency per document; another currencyID would be lost silently.
  LCurrency := Attr('currencyID');
  if (FLog <> nil) and (LCurrency <> '') and (FCurrency <> '') and (LCurrency <> FCurrency) then
    FLog.Add(Format(SUblCurrency, [FPath + '/' + FName, LCurrency, FCurrency]));
end;

function TUblReader.AsCurrency: Currency;
begin
  Result := AsOptAmount.Value;
end;

function TUblReader.AsOptAmount: TUblOptAmount;
var
  LText: string;
  LValue: Currency;
begin
  Result := TUblOptAmount.Empty;
  CheckCurrency;
  LText := Clean;
  if LText = '' then
    Exit;
  if TryStrToCurr(LText, LValue, TFormatSettings.Invariant) then
    Result := LValue
  else
    Warn(Text);
end;

function TUblReader.AsDouble: Double;
begin
  Result := AsOptNumber.Value;
end;

function TUblReader.AsOptNumber: TUblOptNumber;
var
  LText: string;
  LValue: Double;
begin
  Result := TUblOptNumber.Empty;
  CheckCurrency;
  LText := Clean;
  if LText = '' then
    Exit;
  if TryStrToFloat(LText, LValue, TFormatSettings.Invariant) then
    Result := LValue
  else
    Warn(Text);
end;

function TUblReader.AsInteger: Integer;
begin
  Result := Round(AsDouble);
end;

function TUblReader.AsDate: TDate;
var
  LText: string;
  LYear, LMonth, LDay: Integer;
  LDate: TDateTime;
begin
  Result := 0;
  LText := Trim(Text);
  if LText = '' then
    Exit;
  if (Length(LText) >= 10) and TryStrToInt(Copy(LText, 1, 4), LYear) and
    TryStrToInt(Copy(LText, 6, 2), LMonth) and TryStrToInt(Copy(LText, 9, 2), LDay) and
    TryEncodeDate(LYear, LMonth, LDay, LDate) then
    Result := LDate
  else
    Warn(LText);
end;

function TUblReader.AsBoolean: Boolean;
var
  LText: string;
begin
  LText := Trim(Text);
  Result := SameText(LText, 'true') or (LText = '1');
end;

function TUblReader.Children: TUblReader;
begin
  Result := Self;
  Result.FParent := FCurrent;
  Result.FCurrent := nil;
  Result.FName := '';
  Result.FPath := FPath + '/' + FName;
  Result.FStarted := False;
end;

function TUblReader.ChildText(const AName: string): string;
var
  LChild: TUblReader;
begin
  Result := '';
  LChild := Children;
  while LChild.Next do
    if LChild.Name = AName then
      Result := LChild.Text
    else
      LChild.Unknown;
end;

procedure TUblReader.Unknown;
begin
  if FLog <> nil then
    FLog.Add(Format(SUblUnknownElement, [FPath + '/' + FName]));
end;

{ TUblPart }

constructor TUblPart.Create;
begin
  inherited Create;
end;

class function TUblPart.Lazy<T>(var AField: T): T;
begin
  if AField = nil then
    AField := T.Create;
  Result := AField;
end;

class procedure TUblPart.WriteList<T>(AWriter: TUblWriter; const AName: string; AList: TObjectList<T>);
var
  LItem: T;
begin
  for LItem in AList do
  begin
    AWriter.KeepNext;
    LItem.ToUbl(AWriter, AName);
  end;
end;

class procedure TUblPart.ReadItem<T>(AList: TObjectList<T>; AReader: TUblReader);
var
  LItem: T;
begin
  LItem := T.Create;
  AList.Add(LItem);
  LItem.FromUbl(AReader.Children);
end;

class procedure TUblPart.WriteIds(AWriter: TUblWriter; const AName: string; AList: TList<TUblId>);
var
  LId: TUblId;
begin
  for LId in AList do
  begin
    AWriter.Open(AName);
    AWriter.LeafReq('cbc:ID', LId.Value, 'schemeID', LId.SchemeID);
    AWriter.Close;
  end;
end;

class procedure TUblPart.WriteTexts(AWriter: TUblWriter; const AName: string; AList: TList<string>);
var
  LText: string;
begin
  for LText in AList do
    AWriter.LeafReq(AName, LText);
end;

class procedure TUblPart.WriteWrapped(AWriter: TUblWriter; const AWrapper, AName, AValue: string);
begin
  AWriter.OpenOpt(AWrapper);
  AWriter.Leaf(AName, AValue);
  AWriter.Close;
end;

class procedure TUblPart.WriteItem(AWriter: TUblWriter; const AWrapper, AName, AValue: string);
begin
  AWriter.Open(AWrapper);
  AWriter.LeafReq(AName, AValue);
  AWriter.Close;
end;

class procedure TUblPart.Require(AIssues: TList<TUblIssue>; const AValue, APath: string);
begin
  if Trim(AValue) = '' then
    AIssues.Add(TUblIssue.Error(APath, SUblRequired));
end;

class procedure TUblPart.RequirePart(AIssues: TList<TUblIssue>; APart: TUblPart; const APath: string);
begin
  if APart = nil then
    AIssues.Add(TUblIssue.Error(APath, SUblRequired))
  else
    APart.CheckRequired(AIssues, APath);
end;

function TUblPart.HasData: Boolean;
var
  LWriter: TUblWriter;
begin
  // One rule for "carries data": the writer's. A part touched only for reading reports False.
  LWriter := TUblWriter.Create('');
  try
    LWriter.Open('probe');
    ToUbl(LWriter, 'part');
    Result := LWriter.HasData;
  finally
    LWriter.Free;
  end;
end;

class procedure TUblPart.CheckOptional(AIssues: TList<TUblIssue>; APart: TUblPart; const APath: string);
begin
  if (APart <> nil) and APart.HasData then
    APart.CheckRequired(AIssues, APath);
end;

class procedure TUblPart.CheckList<T>(AIssues: TList<TUblIssue>; AList: TObjectList<T>; const APath: string);
var
  LIndex: Integer;
begin
  for LIndex := 0 to AList.Count - 1 do
    AList[LIndex].CheckRequired(AIssues, Format('%s[%d]', [APath, LIndex]));
end;

procedure TUblPart.CheckRequired(AIssues: TList<TUblIssue>; const APath: string);
begin
  // Most parts have no required field of their own.
end;

{ TUblAddress }

procedure TUblAddress.ToUbl(AWriter: TUblWriter; const AName: string);
begin
  AWriter.OpenOpt(AName);
  AWriter.Leaf('cbc:ID', FID);
  AWriter.Leaf('cbc:Room', FRoom);
  AWriter.Leaf('cbc:StreetName', FStreetName);
  AWriter.Leaf('cbc:BlockName', FBlockName);
  AWriter.Leaf('cbc:BuildingName', FBuildingName);
  AWriter.Leaf('cbc:BuildingNumber', FBuildingNumber);
  AWriter.LeafReq('cbc:CitySubdivisionName', FCitySubdivisionName);
  AWriter.LeafReq('cbc:CityName', FCityName);
  AWriter.Leaf('cbc:PostalZone', FPostalZone);
  AWriter.Leaf('cbc:Region', FRegion);
  AWriter.Leaf('cbc:District', FDistrict);
  AWriter.Open('cac:Country');
  AWriter.Leaf('cbc:IdentificationCode', FCountryCode);
  AWriter.LeafReq('cbc:Name', FCountry);
  AWriter.Close;
  AWriter.Close;
end;

procedure TUblAddress.ReadCountry(AReader: TUblReader);
begin
  while AReader.Next do
    if AReader.Name = 'cbc:IdentificationCode' then FCountryCode := AReader.Text
    else if AReader.Name = 'cbc:Name' then FCountry := AReader.Text
    else AReader.Unknown;
end;

procedure TUblAddress.FromUbl(AReader: TUblReader);
var
  LName: string;
begin
  while AReader.Next do
  begin
    LName := AReader.Name;
    if LName = 'cbc:ID' then FID := AReader.Text
    else if LName = 'cbc:Room' then FRoom := AReader.Text
    else if LName = 'cbc:StreetName' then FStreetName := AReader.Text
    else if LName = 'cbc:BlockName' then FBlockName := AReader.Text
    else if LName = 'cbc:BuildingName' then FBuildingName := AReader.Text
    else if LName = 'cbc:BuildingNumber' then FBuildingNumber := AReader.Text
    else if LName = 'cbc:CitySubdivisionName' then FCitySubdivisionName := AReader.Text
    else if LName = 'cbc:CityName' then FCityName := AReader.Text
    else if LName = 'cbc:PostalZone' then FPostalZone := AReader.Text
    else if LName = 'cbc:Region' then FRegion := AReader.Text
    else if LName = 'cbc:District' then FDistrict := AReader.Text
    else if LName = 'cac:Country' then ReadCountry(AReader.Children)
    else AReader.Unknown;
  end;
end;

procedure TUblAddress.CheckRequired(AIssues: TList<TUblIssue>; const APath: string);
begin
  Require(AIssues, FCitySubdivisionName, APath + '.CitySubdivisionName');
  Require(AIssues, FCityName, APath + '.CityName');
  Require(AIssues, FCountry, APath + '.Country');
end;

{ TUblContact }

procedure TUblContact.ToUbl(AWriter: TUblWriter; const AName: string);
begin
  AWriter.OpenOpt(AName);
  AWriter.Leaf('cbc:Telephone', FTelephone);
  AWriter.Leaf('cbc:Telefax', FTelefax);
  AWriter.Leaf('cbc:ElectronicMail', FElectronicMail);
  AWriter.Leaf('cbc:Note', FNote);
  AWriter.Close;
end;

procedure TUblContact.FromUbl(AReader: TUblReader);
begin
  while AReader.Next do
    if AReader.Name = 'cbc:Telephone' then FTelephone := AReader.Text
    else if AReader.Name = 'cbc:Telefax' then FTelefax := AReader.Text
    else if AReader.Name = 'cbc:ElectronicMail' then FElectronicMail := AReader.Text
    else if AReader.Name = 'cbc:Note' then FNote := AReader.Text
    else AReader.Unknown;
end;

{ TUblFinancialAccount }

procedure TUblFinancialAccount.ToUbl(AWriter: TUblWriter; const AName: string);
begin
  AWriter.OpenOpt(AName);
  AWriter.LeafReq('cbc:ID', FID);
  AWriter.Leaf('cbc:CurrencyCode', FCurrencyCode);
  AWriter.Leaf('cbc:PaymentNote', FPaymentNote);
  AWriter.OpenOpt('cac:FinancialInstitutionBranch');
  AWriter.Leaf('cbc:Name', FFinancialInstitutionBranch);
  WriteWrapped(AWriter, 'cac:FinancialInstitution', 'cbc:Name', FFinancialInstitution);
  AWriter.Close;
  AWriter.Close;
end;

procedure TUblFinancialAccount.ReadBranch(AReader: TUblReader);
begin
  while AReader.Next do
    if AReader.Name = 'cbc:Name' then FFinancialInstitutionBranch := AReader.Text
    else if AReader.Name = 'cac:FinancialInstitution' then FFinancialInstitution := AReader.ChildText('cbc:Name')
    else AReader.Unknown;
end;

procedure TUblFinancialAccount.FromUbl(AReader: TUblReader);
begin
  while AReader.Next do
    if AReader.Name = 'cbc:ID' then FID := AReader.Text
    else if AReader.Name = 'cbc:CurrencyCode' then FCurrencyCode := AReader.Text
    else if AReader.Name = 'cbc:PaymentNote' then FPaymentNote := AReader.Text
    else if AReader.Name = 'cac:FinancialInstitutionBranch' then ReadBranch(AReader.Children)
    else AReader.Unknown;
end;

procedure TUblFinancialAccount.CheckRequired(AIssues: TList<TUblIssue>; const APath: string);
begin
  Require(AIssues, FID, APath + '.ID');
end;

{ TUblAttachment }

procedure TUblAttachment.ToUbl(AWriter: TUblWriter; const AName: string);
begin
  AWriter.OpenOpt(AName);
  AWriter.LeafAttrs('cbc:EmbeddedDocumentBinaryObject', FEmbeddedDocumentBinaryObject,
    ['mimeCode', FMimeCode, 'encodingCode', FEncodingCode, 'characterSetCode', FCharacterSetCode,
     'filename', FFilename]);
  AWriter.Close;
end;

procedure TUblAttachment.FromUbl(AReader: TUblReader);
begin
  while AReader.Next do
    if AReader.Name = 'cbc:EmbeddedDocumentBinaryObject' then
    begin
      FEmbeddedDocumentBinaryObject := AReader.Text;
      FMimeCode := AReader.Attr('mimeCode');
      FEncodingCode := AReader.Attr('encodingCode');
      FCharacterSetCode := AReader.Attr('characterSetCode');
      FFilename := AReader.Attr('filename');
    end
    else
      AReader.Unknown;
end;

{ TUblDocumentReference }

constructor TUblDocumentReference.Create;
begin
  inherited;
  FDocumentDescription := TList<string>.Create;
end;

destructor TUblDocumentReference.Destroy;
begin
  FIssuerParty.Free;
  FAttachment.Free;
  FDocumentDescription.Free;
  inherited;
end;

function TUblDocumentReference.GetAttachment: TUblAttachment;
begin
  Result := Lazy<TUblAttachment>(FAttachment);
end;

function TUblDocumentReference.GetIssuerParty: TUblParty;
begin
  Result := Lazy<TUblParty>(FIssuerParty);
end;

procedure TUblDocumentReference.ToUbl(AWriter: TUblWriter; const AName: string);
begin
  AWriter.OpenOpt(AName);
  AWriter.LeafReq('cbc:ID', FID, 'schemeID', FIDSchemeID);
  AWriter.DateReq('cbc:IssueDate', FIssueDate);
  AWriter.Leaf('cbc:DocumentTypeCode', FDocumentTypeCode);
  AWriter.Leaf('cbc:DocumentType', FDocumentType);
  WriteTexts(AWriter, 'cbc:DocumentDescription', FDocumentDescription);
  if FAttachment <> nil then
    FAttachment.ToUbl(AWriter, 'cac:Attachment');
  if FIssuerParty <> nil then
    FIssuerParty.ToUbl(AWriter, 'cac:IssuerParty');
  AWriter.Close;
end;

procedure TUblDocumentReference.FromUbl(AReader: TUblReader);
var
  LName: string;
begin
  while AReader.Next do
  begin
    LName := AReader.Name;
    if LName = 'cbc:ID' then
    begin
      FID := AReader.Text;
      FIDSchemeID := AReader.Attr('schemeID');
    end
    else if LName = 'cbc:IssueDate' then FIssueDate := AReader.AsDate
    else if LName = 'cbc:DocumentTypeCode' then FDocumentTypeCode := AReader.Text
    else if LName = 'cbc:DocumentType' then FDocumentType := AReader.Text
    else if LName = 'cbc:DocumentDescription' then FDocumentDescription.Add(AReader.Text)
    else if LName = 'cac:Attachment' then Attachment.FromUbl(AReader.Children)
    else if LName = 'cac:IssuerParty' then IssuerParty.FromUbl(AReader.Children)
    else AReader.Unknown;
  end;
end;

procedure TUblDocumentReference.CheckRequired(AIssues: TList<TUblIssue>; const APath: string);
begin
  Require(AIssues, FID, APath + '.ID');
  if FIssueDate = 0 then
    AIssues.Add(TUblIssue.Error(APath + '.IssueDate', SUblRequired));
end;

{ TUblBillingReference }

destructor TUblBillingReference.Destroy;
begin
  FAdditionalDocumentReference.Free;
  FInvoiceDocumentReference.Free;
  inherited;
end;

function TUblBillingReference.GetInvoiceDocumentReference: TUblDocumentReference;
begin
  Result := Lazy<TUblDocumentReference>(FInvoiceDocumentReference);
end;

function TUblBillingReference.GetAdditionalDocumentReference: TUblDocumentReference;
begin
  Result := Lazy<TUblDocumentReference>(FAdditionalDocumentReference);
end;

procedure TUblBillingReference.ToUbl(AWriter: TUblWriter; const AName: string);
begin
  // The two references are written only with data: a lazy getter (a dump, a HasData check) must not add one.
  AWriter.Open(AName);
  if FInvoiceDocumentReference <> nil then
    FInvoiceDocumentReference.ToUbl(AWriter, 'cac:InvoiceDocumentReference');
  if FAdditionalDocumentReference <> nil then
    FAdditionalDocumentReference.ToUbl(AWriter, 'cac:AdditionalDocumentReference');
  AWriter.Close;
end;

procedure TUblBillingReference.FromUbl(AReader: TUblReader);
begin
  while AReader.Next do
    if AReader.Name = 'cac:InvoiceDocumentReference' then InvoiceDocumentReference.FromUbl(AReader.Children)
    else if AReader.Name = 'cac:AdditionalDocumentReference' then
      AdditionalDocumentReference.FromUbl(AReader.Children)
    else AReader.Unknown;
end;

procedure TUblBillingReference.CheckRequired(AIssues: TList<TUblIssue>; const APath: string);
begin
  CheckOptional(AIssues, FInvoiceDocumentReference, APath + '.InvoiceDocumentReference');
  CheckOptional(AIssues, FAdditionalDocumentReference, APath + '.AdditionalDocumentReference');
end;

{ TUblPeriod }

procedure TUblPeriod.ToUbl(AWriter: TUblWriter; const AName: string);
begin
  AWriter.OpenOpt(AName);
  AWriter.Date('cbc:StartDate', FStartDate);
  AWriter.Leaf('cbc:StartTime', FStartTime);
  AWriter.Date('cbc:EndDate', FEndDate);
  AWriter.Leaf('cbc:EndTime', FEndTime);
  AWriter.Close;
end;

procedure TUblPeriod.FromUbl(AReader: TUblReader);
begin
  while AReader.Next do
    if AReader.Name = 'cbc:StartDate' then FStartDate := AReader.AsDate
    else if AReader.Name = 'cbc:StartTime' then FStartTime := AReader.Text
    else if AReader.Name = 'cbc:EndDate' then FEndDate := AReader.AsDate
    else if AReader.Name = 'cbc:EndTime' then FEndTime := AReader.Text
    else AReader.Unknown;
end;

{ TUblExchangeRate }

procedure TUblExchangeRate.ToUbl(AWriter: TUblWriter; const AName: string);
begin
  AWriter.OpenOpt(AName);
  AWriter.LeafReq('cbc:SourceCurrencyCode', FSourceCurrencyCode);
  AWriter.LeafReq('cbc:TargetCurrencyCode', FTargetCurrencyCode);
  AWriter.Number('cbc:CalculationRate', FCalculationRate);
  AWriter.Close;
end;

procedure TUblExchangeRate.FromUbl(AReader: TUblReader);
begin
  while AReader.Next do
    if AReader.Name = 'cbc:SourceCurrencyCode' then FSourceCurrencyCode := AReader.Text
    else if AReader.Name = 'cbc:TargetCurrencyCode' then FTargetCurrencyCode := AReader.Text
    else if AReader.Name = 'cbc:CalculationRate' then FCalculationRate := AReader.AsDouble
    else AReader.Unknown;
end;

procedure TUblExchangeRate.CheckRequired(AIssues: TList<TUblIssue>; const APath: string);
begin
  Require(AIssues, FSourceCurrencyCode, APath + '.SourceCurrencyCode');
  Require(AIssues, FTargetCurrencyCode, APath + '.TargetCurrencyCode');
  if FCalculationRate <= 0 then
    AIssues.Add(TUblIssue.Error(APath + '.CalculationRate', SUblRequired));
end;

{ TUblAllowanceCharge }

procedure TUblAllowanceCharge.ToUbl(AWriter: TUblWriter; const AName: string);
begin
  AWriter.OpenOpt(AName);
  AWriter.Bool('cbc:ChargeIndicator', FChargeIndicator);
  AWriter.Leaf('cbc:AllowanceChargeReason', FAllowanceChargeReason);
  AWriter.OptNumber('cbc:MultiplierFactorNumeric', FMultiplierFactorNumeric);
  AWriter.OptNumber('cbc:SequenceNumeric', FSequenceNumeric);
  AWriter.Amount('cbc:Amount', FAmount);
  AWriter.OptAmount('cbc:BaseAmount', FBaseAmount);
  AWriter.Close;
end;

procedure TUblAllowanceCharge.FromUbl(AReader: TUblReader);
begin
  while AReader.Next do
    if AReader.Name = 'cbc:ChargeIndicator' then FChargeIndicator := AReader.AsBoolean
    else if AReader.Name = 'cbc:AllowanceChargeReason' then FAllowanceChargeReason := AReader.Text
    else if AReader.Name = 'cbc:MultiplierFactorNumeric' then FMultiplierFactorNumeric := AReader.AsOptNumber
    else if AReader.Name = 'cbc:SequenceNumeric' then FSequenceNumeric := AReader.AsOptNumber
    else if AReader.Name = 'cbc:Amount' then FAmount := AReader.AsCurrency
    else if AReader.Name = 'cbc:BaseAmount' then FBaseAmount := AReader.AsOptAmount
    else AReader.Unknown;
end;

{ TUblTaxSubtotal }

procedure TUblTaxSubtotal.ToUbl(AWriter: TUblWriter; const AName: string);
begin
  AWriter.OpenOpt(AName);
  AWriter.OptAmount('cbc:TaxableAmount', FTaxableAmount);
  AWriter.Amount('cbc:TaxAmount', FTaxAmount);
  AWriter.OptNumber('cbc:CalculationSequenceNumeric', FCalculationSequenceNumeric);
  AWriter.OptNumber('cbc:Percent', FPercent);
  AWriter.OptAmount('cbc:PerUnitAmount', FPerUnitAmount);
  AWriter.Open('cac:TaxCategory');
  AWriter.Leaf('cbc:TaxExemptionReasonCode', FTaxExemptionReasonCode);
  AWriter.Leaf('cbc:TaxExemptionReason', FTaxExemptionReason);
  AWriter.Open('cac:TaxScheme');
  AWriter.Leaf('cbc:Name', FTaxSchemeName);
  AWriter.Leaf('cbc:TaxTypeCode', FTaxTypeCode);
  AWriter.Close;
  AWriter.Close;
  AWriter.Close;
end;

procedure TUblTaxSubtotal.ReadScheme(AReader: TUblReader);
begin
  while AReader.Next do
    if AReader.Name = 'cbc:Name' then FTaxSchemeName := AReader.Text
    else if AReader.Name = 'cbc:TaxTypeCode' then FTaxTypeCode := AReader.Text
    else AReader.Unknown;
end;

procedure TUblTaxSubtotal.ReadCategory(AReader: TUblReader);
begin
  while AReader.Next do
    if AReader.Name = 'cbc:TaxExemptionReasonCode' then FTaxExemptionReasonCode := AReader.Text
    else if AReader.Name = 'cbc:TaxExemptionReason' then FTaxExemptionReason := AReader.Text
    else if AReader.Name = 'cac:TaxScheme' then ReadScheme(AReader.Children)
    else AReader.Unknown;
end;

procedure TUblTaxSubtotal.FromUbl(AReader: TUblReader);
var
  LName: string;
begin
  while AReader.Next do
  begin
    LName := AReader.Name;
    if LName = 'cbc:TaxableAmount' then FTaxableAmount := AReader.AsOptAmount
    else if LName = 'cbc:TaxAmount' then FTaxAmount := AReader.AsCurrency
    else if LName = 'cbc:CalculationSequenceNumeric' then FCalculationSequenceNumeric := AReader.AsOptNumber
    else if LName = 'cbc:Percent' then FPercent := AReader.AsOptNumber
    else if LName = 'cbc:PerUnitAmount' then FPerUnitAmount := AReader.AsOptAmount
    else if LName = 'cac:TaxCategory' then ReadCategory(AReader.Children)
    else AReader.Unknown;
  end;
end;

{ TUblTaxTotal }

constructor TUblTaxTotal.Create;
begin
  inherited;
  FTaxSubtotal := TObjectList<TUblTaxSubtotal>.Create;
end;

destructor TUblTaxTotal.Destroy;
begin
  FTaxSubtotal.Free;
  inherited;
end;

procedure TUblTaxTotal.ToUbl(AWriter: TUblWriter; const AName: string);
begin
  AWriter.OpenOpt(AName);
  AWriter.Amount('cbc:TaxAmount', FTaxAmount);
  WriteList<TUblTaxSubtotal>(AWriter, 'cac:TaxSubtotal', FTaxSubtotal);
  AWriter.Close;
end;

procedure TUblTaxTotal.FromUbl(AReader: TUblReader);
begin
  while AReader.Next do
    if AReader.Name = 'cbc:TaxAmount' then FTaxAmount := AReader.AsCurrency
    else if AReader.Name = 'cac:TaxSubtotal' then ReadItem<TUblTaxSubtotal>(FTaxSubtotal, AReader)
    else AReader.Unknown;
end;

procedure TUblTaxTotal.CheckRequired(AIssues: TList<TUblIssue>; const APath: string);
var
  LIndex: Integer;
begin
  if FTaxSubtotal.Count = 0 then
    AIssues.Add(TUblIssue.Error(APath + '.TaxSubtotal', SUblRequired));
  for LIndex := 0 to FTaxSubtotal.Count - 1 do
    if (FTaxSubtotal[LIndex].TaxTypeCode = '') and (FTaxSubtotal[LIndex].TaxSchemeName = '') then
      AIssues.Add(TUblIssue.Error(Format('%s.TaxSubtotal[%d].TaxTypeCode', [APath, LIndex]), SUblRequired));
end;

{ TUblMonetaryTotal }

procedure TUblMonetaryTotal.ToUbl(AWriter: TUblWriter; const AName: string);
begin
  AWriter.Open(AName);
  AWriter.Amount('cbc:LineExtensionAmount', FLineExtensionAmount);
  AWriter.Amount('cbc:TaxExclusiveAmount', FTaxExclusiveAmount);
  AWriter.Amount('cbc:TaxInclusiveAmount', FTaxInclusiveAmount);
  AWriter.OptAmount('cbc:AllowanceTotalAmount', FAllowanceTotalAmount);
  AWriter.OptAmount('cbc:ChargeTotalAmount', FChargeTotalAmount);
  AWriter.OptAmount('cbc:PayableRoundingAmount', FPayableRoundingAmount);
  AWriter.Amount('cbc:PayableAmount', FPayableAmount);
  AWriter.Close;
end;

procedure TUblMonetaryTotal.FromUbl(AReader: TUblReader);
var
  LName: string;
begin
  while AReader.Next do
  begin
    LName := AReader.Name;
    if LName = 'cbc:LineExtensionAmount' then FLineExtensionAmount := AReader.AsCurrency
    else if LName = 'cbc:TaxExclusiveAmount' then FTaxExclusiveAmount := AReader.AsCurrency
    else if LName = 'cbc:TaxInclusiveAmount' then FTaxInclusiveAmount := AReader.AsCurrency
    else if LName = 'cbc:AllowanceTotalAmount' then FAllowanceTotalAmount := AReader.AsOptAmount
    else if LName = 'cbc:ChargeTotalAmount' then FChargeTotalAmount := AReader.AsOptAmount
    else if LName = 'cbc:PayableRoundingAmount' then FPayableRoundingAmount := AReader.AsOptAmount
    else if LName = 'cbc:PayableAmount' then FPayableAmount := AReader.AsCurrency
    else AReader.Unknown;
  end;
end;

{ TUblPaymentMeans }

destructor TUblPaymentMeans.Destroy;
begin
  FPayeeFinancialAccount.Free;
  inherited;
end;

function TUblPaymentMeans.GetPayeeFinancialAccount: TUblFinancialAccount;
begin
  Result := Lazy<TUblFinancialAccount>(FPayeeFinancialAccount);
end;

procedure TUblPaymentMeans.ToUbl(AWriter: TUblWriter; const AName: string);
begin
  AWriter.OpenOpt(AName);
  AWriter.LeafReq('cbc:PaymentMeansCode', FPaymentMeansCode);
  AWriter.Date('cbc:PaymentDueDate', FPaymentDueDate);
  if FPayeeFinancialAccount <> nil then
    FPayeeFinancialAccount.ToUbl(AWriter, 'cac:PayeeFinancialAccount');
  AWriter.Close;
end;

procedure TUblPaymentMeans.FromUbl(AReader: TUblReader);
begin
  while AReader.Next do
    if AReader.Name = 'cbc:PaymentMeansCode' then FPaymentMeansCode := AReader.Text
    else if AReader.Name = 'cbc:PaymentDueDate' then FPaymentDueDate := AReader.AsDate
    else if AReader.Name = 'cac:PayeeFinancialAccount' then PayeeFinancialAccount.FromUbl(AReader.Children)
    else AReader.Unknown;
end;

procedure TUblPaymentMeans.CheckRequired(AIssues: TList<TUblIssue>; const APath: string);
begin
  Require(AIssues, FPaymentMeansCode, APath + '.PaymentMeansCode');
  CheckOptional(AIssues, FPayeeFinancialAccount, APath + '.PayeeFinancialAccount');
end;

{ TUblPaymentTerms }

procedure TUblPaymentTerms.ToUbl(AWriter: TUblWriter; const AName: string);
begin
  AWriter.OpenOpt(AName);
  AWriter.Leaf('cbc:Note', FNote);
  AWriter.Date('cbc:PaymentDueDate', FPaymentDueDate);
  AWriter.Close;
end;

procedure TUblPaymentTerms.FromUbl(AReader: TUblReader);
begin
  while AReader.Next do
    if AReader.Name = 'cbc:Note' then FNote := AReader.Text
    else if AReader.Name = 'cbc:PaymentDueDate' then FPaymentDueDate := AReader.AsDate
    else AReader.Unknown;
end;

{ TUblSignature }

destructor TUblSignature.Destroy;
begin
  FSignatoryParty.Free;
  inherited;
end;

function TUblSignature.GetSignatoryParty: TUblParty;
begin
  Result := Lazy<TUblParty>(FSignatoryParty);
end;

procedure TUblSignature.ToUbl(AWriter: TUblWriter; const AName: string);
begin
  AWriter.OpenOpt(AName);
  AWriter.LeafReq('cbc:ID', FID, 'schemeID', FIDSchemeID);
  if FSignatoryParty <> nil then
    FSignatoryParty.ToUbl(AWriter, 'cac:SignatoryParty');
  AWriter.Open('cac:DigitalSignatureAttachment');
  AWriter.Open('cac:ExternalReference');
  AWriter.LeafReq('cbc:URI', FExternalReferenceURI);
  AWriter.Close;
  AWriter.Close;
  AWriter.Close;
end;

procedure TUblSignature.ReadAttachment(AReader: TUblReader);
begin
  while AReader.Next do
    if AReader.Name = 'cac:ExternalReference' then FExternalReferenceURI := AReader.ChildText('cbc:URI')
    else AReader.Unknown;
end;

procedure TUblSignature.FromUbl(AReader: TUblReader);
begin
  while AReader.Next do
    if AReader.Name = 'cbc:ID' then
    begin
      FID := AReader.Text;
      FIDSchemeID := AReader.Attr('schemeID');
    end
    else if AReader.Name = 'cac:SignatoryParty' then SignatoryParty.FromUbl(AReader.Children)
    else if AReader.Name = 'cac:DigitalSignatureAttachment' then ReadAttachment(AReader.Children)
    else AReader.Unknown;
end;

procedure TUblSignature.CheckRequired(AIssues: TList<TUblIssue>; const APath: string);
begin
  Require(AIssues, FID, APath + '.ID');
  RequirePart(AIssues, FSignatoryParty, APath + '.SignatoryParty');
end;

{ TUblPerson }

destructor TUblPerson.Destroy;
begin
  FIdentityDocumentReference.Free;
  FFinancialAccount.Free;
  inherited;
end;

function TUblPerson.GetFinancialAccount: TUblFinancialAccount;
begin
  Result := Lazy<TUblFinancialAccount>(FFinancialAccount);
end;

function TUblPerson.GetIdentityDocumentReference: TUblDocumentReference;
begin
  Result := Lazy<TUblDocumentReference>(FIdentityDocumentReference);
end;

procedure TUblPerson.ToUbl(AWriter: TUblWriter; const AName: string);
begin
  AWriter.OpenOpt(AName);
  AWriter.LeafReq('cbc:FirstName', FFirstName);
  AWriter.LeafReq('cbc:FamilyName', FFamilyName);
  AWriter.Leaf('cbc:Title', FTitle);
  AWriter.Leaf('cbc:MiddleName', FMiddleName);
  AWriter.Leaf('cbc:NationalityID', FNationalityID);
  if FFinancialAccount <> nil then
    FFinancialAccount.ToUbl(AWriter, 'cac:FinancialAccount');
  if FIdentityDocumentReference <> nil then
    FIdentityDocumentReference.ToUbl(AWriter, 'cac:IdentityDocumentReference');
  AWriter.Close;
end;

procedure TUblPerson.FromUbl(AReader: TUblReader);
var
  LName: string;
begin
  while AReader.Next do
  begin
    LName := AReader.Name;
    if LName = 'cbc:FirstName' then FFirstName := AReader.Text
    else if LName = 'cbc:FamilyName' then FFamilyName := AReader.Text
    else if LName = 'cbc:Title' then FTitle := AReader.Text
    else if LName = 'cbc:MiddleName' then FMiddleName := AReader.Text
    else if LName = 'cbc:NationalityID' then FNationalityID := AReader.Text
    else if LName = 'cac:FinancialAccount' then FinancialAccount.FromUbl(AReader.Children)
    else if LName = 'cac:IdentityDocumentReference' then IdentityDocumentReference.FromUbl(AReader.Children)
    else AReader.Unknown;
  end;
end;

procedure TUblPerson.CheckRequired(AIssues: TList<TUblIssue>; const APath: string);
begin
  Require(AIssues, FFirstName, APath + '.FirstName');
  Require(AIssues, FFamilyName, APath + '.FamilyName');
end;

{ TUblCorporateRegistrationScheme }

constructor TUblCorporateRegistrationScheme.Create;
begin
  inherited;
  FJurisdictionRegionAddress := TObjectList<TUblAddress>.Create;
end;

destructor TUblCorporateRegistrationScheme.Destroy;
begin
  FJurisdictionRegionAddress.Free;
  inherited;
end;

procedure TUblCorporateRegistrationScheme.ToUbl(AWriter: TUblWriter; const AName: string);
begin
  AWriter.OpenOpt(AName);
  AWriter.Leaf('cbc:ID', FID);
  AWriter.Leaf('cbc:Name', FName);
  WriteList<TUblAddress>(AWriter, 'cac:JurisdictionRegionAddress', FJurisdictionRegionAddress);
  AWriter.Close;
end;

procedure TUblCorporateRegistrationScheme.FromUbl(AReader: TUblReader);
begin
  while AReader.Next do
    if AReader.Name = 'cbc:ID' then FID := AReader.Text
    else if AReader.Name = 'cbc:Name' then FName := AReader.Text
    else if AReader.Name = 'cac:JurisdictionRegionAddress' then
      ReadItem<TUblAddress>(FJurisdictionRegionAddress, AReader)
    else AReader.Unknown;
end;

{ TUblPartyLegalEntity }

destructor TUblPartyLegalEntity.Destroy;
begin
  FHeadOfficeParty.Free;
  FCorporateRegistrationScheme.Free;
  inherited;
end;

function TUblPartyLegalEntity.GetCorporateRegistrationScheme: TUblCorporateRegistrationScheme;
begin
  Result := Lazy<TUblCorporateRegistrationScheme>(FCorporateRegistrationScheme);
end;

function TUblPartyLegalEntity.GetHeadOfficeParty: TUblParty;
begin
  Result := Lazy<TUblParty>(FHeadOfficeParty);
end;

procedure TUblPartyLegalEntity.ToUbl(AWriter: TUblWriter; const AName: string);
begin
  AWriter.OpenOpt(AName);
  AWriter.Leaf('cbc:RegistrationName', FRegistrationName);
  AWriter.Leaf('cbc:CompanyID', FCompanyID);
  if FCorporateRegistrationScheme <> nil then
    FCorporateRegistrationScheme.ToUbl(AWriter, 'cac:CorporateRegistrationScheme');
  if FHeadOfficeParty <> nil then
    FHeadOfficeParty.ToUbl(AWriter, 'cac:HeadOfficeParty');
  AWriter.Close;
end;

procedure TUblPartyLegalEntity.FromUbl(AReader: TUblReader);
begin
  while AReader.Next do
    if AReader.Name = 'cbc:RegistrationName' then FRegistrationName := AReader.Text
    else if AReader.Name = 'cbc:CompanyID' then FCompanyID := AReader.Text
    else if AReader.Name = 'cac:CorporateRegistrationScheme' then
      CorporateRegistrationScheme.FromUbl(AReader.Children)
    else if AReader.Name = 'cac:HeadOfficeParty' then HeadOfficeParty.FromUbl(AReader.Children)
    else AReader.Unknown;
end;

{ TUblParty }

constructor TUblParty.Create;
begin
  inherited;
  FPartyIdentification := TList<TUblId>.Create;
  FPartyLegalEntity := TObjectList<TUblPartyLegalEntity>.Create;
end;

destructor TUblParty.Destroy;
begin
  FAgentParty.Free;
  FPerson.Free;
  FContact.Free;
  FPartyLegalEntity.Free;
  FPostalAddress.Free;
  FPartyIdentification.Free;
  inherited;
end;

function TUblParty.GetPostalAddress: TUblAddress;
begin
  Result := Lazy<TUblAddress>(FPostalAddress);
end;

function TUblParty.GetContact: TUblContact;
begin
  Result := Lazy<TUblContact>(FContact);
end;

function TUblParty.GetPerson: TUblPerson;
begin
  Result := Lazy<TUblPerson>(FPerson);
end;

function TUblParty.GetAgentParty: TUblParty;
begin
  Result := Lazy<TUblParty>(FAgentParty);
end;

procedure TUblParty.ToUbl(AWriter: TUblWriter; const AName: string);
begin
  AWriter.OpenOpt(AName);
  AWriter.Leaf('cbc:WebsiteURI', FWebsiteURI);
  WriteIds(AWriter, 'cac:PartyIdentification', FPartyIdentification);
  WriteWrapped(AWriter, 'cac:PartyName', 'cbc:Name', FPartyName);
  if FPostalAddress <> nil then
    FPostalAddress.ToUbl(AWriter, 'cac:PostalAddress');
  AWriter.OpenOpt('cac:PartyTaxScheme');
  WriteWrapped(AWriter, 'cac:TaxScheme', 'cbc:Name', FPartyTaxScheme);
  AWriter.Close;
  WriteList<TUblPartyLegalEntity>(AWriter, 'cac:PartyLegalEntity', FPartyLegalEntity);
  if FContact <> nil then
    FContact.ToUbl(AWriter, 'cac:Contact');
  if FPerson <> nil then
    FPerson.ToUbl(AWriter, 'cac:Person');
  if FAgentParty <> nil then
    FAgentParty.ToUbl(AWriter, 'cac:AgentParty');
  AWriter.Close;
end;

procedure TUblParty.ReadIdentification(AReader: TUblReader);
begin
  while AReader.Next do
    if AReader.Name = 'cbc:ID' then
      FPartyIdentification.Add(TUblId.Make(AReader.Text, AReader.Attr('schemeID')))
    else
      AReader.Unknown;
end;

procedure TUblParty.ReadTaxScheme(AReader: TUblReader);
begin
  while AReader.Next do
    if AReader.Name = 'cac:TaxScheme' then FPartyTaxScheme := AReader.ChildText('cbc:Name')
    else AReader.Unknown;
end;

function TUblParty.ReadGroup(AReader: TUblReader): Boolean;
var
  LName: string;
begin
  Result := True;
  LName := AReader.Name;
  if LName = 'cbc:WebsiteURI' then FWebsiteURI := AReader.Text
  else if LName = 'cac:PartyIdentification' then ReadIdentification(AReader.Children)
  else if LName = 'cac:PartyName' then FPartyName := AReader.ChildText('cbc:Name')
  else if LName = 'cac:PostalAddress' then PostalAddress.FromUbl(AReader.Children)
  else if LName = 'cac:PartyTaxScheme' then ReadTaxScheme(AReader.Children)
  else if LName = 'cac:PartyLegalEntity' then ReadItem<TUblPartyLegalEntity>(FPartyLegalEntity, AReader)
  else if LName = 'cac:Contact' then Contact.FromUbl(AReader.Children)
  else if LName = 'cac:Person' then Person.FromUbl(AReader.Children)
  else if LName = 'cac:AgentParty' then AgentParty.FromUbl(AReader.Children)
  else Result := False;
end;

procedure TUblParty.FromUbl(AReader: TUblReader);
begin
  while AReader.Next do
    if not ReadGroup(AReader) then
      AReader.Unknown;
end;

procedure TUblParty.CheckRequired(AIssues: TList<TUblIssue>; const APath: string);
begin
  if FPartyIdentification.Count = 0 then
    AIssues.Add(TUblIssue.Error(APath + '.PartyIdentification', SUblRequired));
  RequirePart(AIssues, FPostalAddress, APath + '.PostalAddress');
  CheckOptional(AIssues, FPerson, APath + '.Person');
end;

function TUblParty.Id(const ASchemeID, AValue: string): TUblParty;
begin
  FPartyIdentification.Add(TUblId.Make(AValue, ASchemeID));
  Result := Self;
end;

function TUblParty.Vkn(const AValue: string): TUblParty;
begin
  Result := Id(TUblScheme.Vkn, AValue);
end;

function TUblParty.Tckn(const AValue: string): TUblParty;
begin
  Result := Id(TUblScheme.Tckn, AValue);
end;

function TUblParty.Name(const AValue: string): TUblParty;
begin
  FPartyName := AValue;
  Result := Self;
end;

function TUblParty.TaxOffice(const AValue: string): TUblParty;
begin
  FPartyTaxScheme := AValue;
  Result := Self;
end;

function TUblParty.Address(const AStreet, ACitySubdivision, ACity, ACountry: string;
  const APostalZone: string): TUblParty;
begin
  PostalAddress.StreetName := AStreet;
  PostalAddress.CitySubdivisionName := ACitySubdivision;
  PostalAddress.CityName := ACity;
  PostalAddress.Country := ACountry;
  PostalAddress.PostalZone := APostalZone;
  Result := Self;
end;

function TUblParty.PersonName(const AFirstName, AFamilyName: string): TUblParty;
begin
  Person.FirstName := AFirstName;
  Person.FamilyName := AFamilyName;
  Result := Self;
end;

function TUblParty.Phone(const AValue: string): TUblParty;
begin
  Contact.Telephone := AValue;
  Result := Self;
end;

function TUblParty.Email(const AValue: string): TUblParty;
begin
  Contact.ElectronicMail := AValue;
  Result := Self;
end;

{ TUblPackage }

procedure TUblPackage.ToUbl(AWriter: TUblWriter; const AName: string);
begin
  AWriter.OpenOpt(AName);
  AWriter.Leaf('cbc:ID', FID);
  AWriter.OptNumber('cbc:Quantity', FQuantity);
  AWriter.Leaf('cbc:PackagingTypeCode', FPackagingTypeCode);
  AWriter.Close;
end;

procedure TUblPackage.FromUbl(AReader: TUblReader);
begin
  while AReader.Next do
    if AReader.Name = 'cbc:ID' then FID := AReader.Text
    else if AReader.Name = 'cbc:Quantity' then FQuantity := AReader.AsOptNumber
    else if AReader.Name = 'cbc:PackagingTypeCode' then FPackagingTypeCode := AReader.Text
    else AReader.Unknown;
end;

{ TUblTransportHandlingUnit }

constructor TUblTransportHandlingUnit.Create;
begin
  inherited;
  FActualPackage := TObjectList<TUblPackage>.Create;
end;

destructor TUblTransportHandlingUnit.Destroy;
begin
  FActualPackage.Free;
  inherited;
end;

procedure TUblTransportHandlingUnit.ToUbl(AWriter: TUblWriter; const AName: string);
begin
  AWriter.OpenOpt(AName);
  WriteList<TUblPackage>(AWriter, 'cac:ActualPackage', FActualPackage);
  AWriter.Close;
end;

procedure TUblTransportHandlingUnit.FromUbl(AReader: TUblReader);
begin
  while AReader.Next do
    if AReader.Name = 'cac:ActualPackage' then ReadItem<TUblPackage>(FActualPackage, AReader)
    else AReader.Unknown;
end;

{ TUblShipment }

constructor TUblShipment.Create;
begin
  inherited;
  FGoodsItem := TList<string>.Create;
  FShipmentStage := TList<string>.Create;
  FTransportHandlingUnit := TObjectList<TUblTransportHandlingUnit>.Create;
end;

destructor TUblShipment.Destroy;
begin
  FTransportHandlingUnit.Free;
  FShipmentStage.Free;
  FGoodsItem.Free;
  inherited;
end;

procedure TUblShipment.ToUbl(AWriter: TUblWriter; const AName: string);
var
  LText: string;
begin
  AWriter.OpenOpt(AName);
  AWriter.LeafReq('cbc:ID', FID);
  AWriter.OptNumber('cbc:GrossWeightMeasure', FGrossWeightMeasure, FGrossWeightMeasureUnitCode);
  AWriter.OptNumber('cbc:NetWeightMeasure', FNetWeightMeasure, FNetWeightMeasureUnitCode);
  AWriter.OptNumber('cbc:TotalTransportHandlingUnitQuantity', FTotalTransportHandlingUnitQuantity);
  AWriter.OptAmount('cbc:InsuranceValueAmount', FInsuranceValueAmount);
  AWriter.OptAmount('cbc:DeclaredForCarriageValueAmount', FDeclaredForCarriageValueAmount);
  for LText in FGoodsItem do
    WriteItem(AWriter, 'cac:GoodsItem', 'cbc:RequiredCustomsID', LText);
  for LText in FShipmentStage do
    WriteItem(AWriter, 'cac:ShipmentStage', 'cbc:TransportModeCode', LText);
  WriteList<TUblTransportHandlingUnit>(AWriter, 'cac:TransportHandlingUnit', FTransportHandlingUnit);
  AWriter.Close;
end;

function TUblShipment.ReadMeasure(AReader: TUblReader): Boolean;
var
  LName: string;
begin
  Result := True;
  LName := AReader.Name;
  if LName = 'cbc:GrossWeightMeasure' then
  begin
    FGrossWeightMeasure := AReader.AsOptNumber;
    FGrossWeightMeasureUnitCode := AReader.Attr('unitCode');
  end
  else if LName = 'cbc:NetWeightMeasure' then
  begin
    FNetWeightMeasure := AReader.AsOptNumber;
    FNetWeightMeasureUnitCode := AReader.Attr('unitCode');
  end
  else if LName = 'cbc:TotalTransportHandlingUnitQuantity' then
    FTotalTransportHandlingUnitQuantity := AReader.AsOptNumber
  else if LName = 'cbc:InsuranceValueAmount' then FInsuranceValueAmount := AReader.AsOptAmount
  else if LName = 'cbc:DeclaredForCarriageValueAmount' then FDeclaredForCarriageValueAmount := AReader.AsOptAmount
  else Result := False;
end;

procedure TUblShipment.FromUbl(AReader: TUblReader);
var
  LName: string;
begin
  while AReader.Next do
  begin
    LName := AReader.Name;
    if LName = 'cbc:ID' then FID := AReader.Text
    else if ReadMeasure(AReader) then Continue
    else if LName = 'cac:GoodsItem' then FGoodsItem.Add(AReader.ChildText('cbc:RequiredCustomsID'))
    else if LName = 'cac:ShipmentStage' then FShipmentStage.Add(AReader.ChildText('cbc:TransportModeCode'))
    else if LName = 'cac:TransportHandlingUnit' then
      ReadItem<TUblTransportHandlingUnit>(FTransportHandlingUnit, AReader)
    else AReader.Unknown;
  end;
end;

procedure TUblShipment.CheckRequired(AIssues: TList<TUblIssue>; const APath: string);
begin
  Require(AIssues, FID, APath + '.ID');
end;

{ TUblDelivery }

constructor TUblDelivery.Create;
begin
  inherited;
  FDeliveryTerms := TList<TUblId>.Create;
end;

destructor TUblDelivery.Destroy;
begin
  FShipment.Free;
  FDeliveryTerms.Free;
  FCarrierParty.Free;
  FDeliveryAddress.Free;
  inherited;
end;

function TUblDelivery.GetDeliveryAddress: TUblAddress;
begin
  Result := Lazy<TUblAddress>(FDeliveryAddress);
end;

function TUblDelivery.GetCarrierParty: TUblParty;
begin
  Result := Lazy<TUblParty>(FCarrierParty);
end;

function TUblDelivery.GetShipment: TUblShipment;
begin
  Result := Lazy<TUblShipment>(FShipment);
end;

procedure TUblDelivery.ToUbl(AWriter: TUblWriter; const AName: string);
begin
  AWriter.OpenOpt(AName);
  if FDeliveryAddress <> nil then
    FDeliveryAddress.ToUbl(AWriter, 'cac:DeliveryAddress');
  if FCarrierParty <> nil then
    FCarrierParty.ToUbl(AWriter, 'cac:CarrierParty');
  WriteIds(AWriter, 'cac:DeliveryTerms', FDeliveryTerms);
  if FShipment <> nil then
    FShipment.ToUbl(AWriter, 'cac:Shipment');
  AWriter.Close;
end;

procedure TUblDelivery.FromUbl(AReader: TUblReader);
var
  LTerms: TUblReader;
begin
  while AReader.Next do
    if AReader.Name = 'cac:DeliveryAddress' then DeliveryAddress.FromUbl(AReader.Children)
    else if AReader.Name = 'cac:CarrierParty' then CarrierParty.FromUbl(AReader.Children)
    else if AReader.Name = 'cac:DeliveryTerms' then
    begin
      LTerms := AReader.Children;
      while LTerms.Next do
        if LTerms.Name = 'cbc:ID' then FDeliveryTerms.Add(TUblId.Make(LTerms.Text, LTerms.Attr('schemeID')))
        else LTerms.Unknown;
    end
    else if AReader.Name = 'cac:Shipment' then Shipment.FromUbl(AReader.Children)
    else AReader.Unknown;
end;

procedure TUblDelivery.CheckRequired(AIssues: TList<TUblIssue>; const APath: string);
begin
  CheckOptional(AIssues, FShipment, APath + '.Shipment');
end;

{ TUblItemInstance }

procedure TUblItemInstance.ToUbl(AWriter: TUblWriter; const AName: string);
begin
  AWriter.OpenOpt(AName);
  AWriter.Leaf('cbc:ProductTraceID', FProductTraceID);
  AWriter.Leaf('cbc:SerialID', FSerialID);
  AWriter.Close;
end;

procedure TUblItemInstance.FromUbl(AReader: TUblReader);
begin
  while AReader.Next do
    if AReader.Name = 'cbc:ProductTraceID' then FProductTraceID := AReader.Text
    else if AReader.Name = 'cbc:SerialID' then FSerialID := AReader.Text
    else AReader.Unknown;
end;

{ TUblItem }

constructor TUblItem.Create;
begin
  inherited;
  FAdditionalItemIdentification := TList<TUblId>.Create;
  FCommodityClassification := TList<string>.Create;
  FItemInstance := TObjectList<TUblItemInstance>.Create;
end;

destructor TUblItem.Destroy;
begin
  FItemInstance.Free;
  FCommodityClassification.Free;
  FAdditionalItemIdentification.Free;
  inherited;
end;

procedure TUblItem.ToUbl(AWriter: TUblWriter; const AName: string);
var
  LText: string;
begin
  AWriter.OpenOpt(AName);
  AWriter.Leaf('cbc:Description', FDescription);
  AWriter.LeafReq('cbc:Name', FName);
  AWriter.Leaf('cbc:BrandName', FBrandName);
  AWriter.Leaf('cbc:ModelName', FModelName);
  WriteWrapped(AWriter, 'cac:BuyersItemIdentification', 'cbc:ID', FBuyersItemIdentification);
  WriteWrapped(AWriter, 'cac:SellersItemIdentification', 'cbc:ID', FSellersItemIdentification);
  WriteIds(AWriter, 'cac:AdditionalItemIdentification', FAdditionalItemIdentification);
  for LText in FCommodityClassification do
    WriteItem(AWriter, 'cac:CommodityClassification', 'cbc:ItemClassificationCode', LText);
  WriteList<TUblItemInstance>(AWriter, 'cac:ItemInstance', FItemInstance);
  AWriter.Close;
end;

procedure TUblItem.ReadIdentification(AReader: TUblReader);
begin
  while AReader.Next do
    if AReader.Name = 'cbc:ID' then
      FAdditionalItemIdentification.Add(TUblId.Make(AReader.Text, AReader.Attr('schemeID')))
    else
      AReader.Unknown;
end;

procedure TUblItem.FromUbl(AReader: TUblReader);
var
  LName: string;
begin
  while AReader.Next do
  begin
    LName := AReader.Name;
    if LName = 'cbc:Description' then FDescription := AReader.Text
    else if LName = 'cbc:Name' then FName := AReader.Text
    else if LName = 'cbc:BrandName' then FBrandName := AReader.Text
    else if LName = 'cbc:ModelName' then FModelName := AReader.Text
    else if LName = 'cac:BuyersItemIdentification' then FBuyersItemIdentification := AReader.ChildText('cbc:ID')
    else if LName = 'cac:SellersItemIdentification' then FSellersItemIdentification := AReader.ChildText('cbc:ID')
    else if LName = 'cac:AdditionalItemIdentification' then ReadIdentification(AReader.Children)
    else if LName = 'cac:CommodityClassification' then
      FCommodityClassification.Add(AReader.ChildText('cbc:ItemClassificationCode'))
    else if LName = 'cac:ItemInstance' then ReadItem<TUblItemInstance>(FItemInstance, AReader)
    else AReader.Unknown;
  end;
end;

procedure TUblItem.CheckRequired(AIssues: TList<TUblIssue>; const APath: string);
begin
  Require(AIssues, FName, APath + '.Name');
end;

{ TUblOrderReference }

procedure TUblOrderReference.ToUbl(AWriter: TUblWriter; const AName: string);
begin
  AWriter.OpenOpt(AName);
  AWriter.LeafReq('cbc:ID', FID);
  AWriter.Leaf('cbc:SalesOrderID', FSalesOrderID);
  AWriter.DateReq('cbc:IssueDate', FIssueDate);
  AWriter.Leaf('cbc:OrderTypeCode', FOrderTypeCode);
  AWriter.Close;
end;

procedure TUblOrderReference.FromUbl(AReader: TUblReader);
begin
  while AReader.Next do
    if AReader.Name = 'cbc:ID' then FID := AReader.Text
    else if AReader.Name = 'cbc:SalesOrderID' then FSalesOrderID := AReader.Text
    else if AReader.Name = 'cbc:IssueDate' then FIssueDate := AReader.AsDate
    else if AReader.Name = 'cbc:OrderTypeCode' then FOrderTypeCode := AReader.Text
    else AReader.Unknown;
end;

procedure TUblOrderReference.CheckRequired(AIssues: TList<TUblIssue>; const APath: string);
begin
  Require(AIssues, FID, APath + '.ID');
  if FIssueDate = 0 then
    AIssues.Add(TUblIssue.Error(APath + '.IssueDate', SUblRequired));
end;

end.
