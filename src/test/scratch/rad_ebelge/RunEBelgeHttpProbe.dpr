program RunEBelgeHttpProbe;

{ Posts one SOAP-shaped request through TEBelgeHttp (RESTRequest4D) and prints what came back.
  Driven by ebelge_http_probe.py, which listens on 127.0.0.1 and checks the raw bytes on the wire
  (faz4-provider.md Section 13.1, 1). Arguments: url soapaction connect-ms response-ms. }

{$APPTYPE CONSOLE}

uses
  System.SysUtils,
  rad.ebelge.core in '..\..\..\core\rad.ebelge.core.pas';

var
  LHttp: IEBelgeHttp;
  LRequest: TEBelgeHttpRequest;
  LResponse: TEBelgeHttpResponse;
  LIndex: Integer;
begin
  try
    LHttp := TEBelgeHttp.Create;
    LRequest.Url := ParamStr(1);
    LRequest.SoapAction := ParamStr(2);
    if LRequest.SoapAction = '-' then
      LRequest.SoapAction := '';   // ParamStr drops an empty quoted argument (measured)
    LRequest.ContentType := 'text/xml; charset=utf-8';
    // Non-ASCII on purpose: the bytes must arrive unchanged, not re-encoded.
    LRequest.Body := TEncoding.UTF8.GetBytes('<?xml version="1.0" encoding="UTF-8"?><e>Ğüşıöç & İ</e>');
    LRequest.ConnectTimeout := StrToInt(ParamStr(3));
    LRequest.ResponseTimeout := StrToInt(ParamStr(4));
    LResponse := LHttp.Post(LRequest);
    Writeln('STATUS=', LResponse.Status);
    Writeln('CONTENTTYPE=', LResponse.ContentType);
    Write('BODYHEX=');
    for LIndex := 0 to High(LResponse.Body) do
      Write(IntToHex(LResponse.Body[LIndex], 2));
    Writeln;
    Writeln('ERROR=', LResponse.Error);
    Writeln('ELAPSED=', LResponse.ElapsedMs);
  except
    on E: Exception do
    begin
      Writeln('EXCEPTION=', E.ClassName, ': ', E.Message);
      System.ExitCode := 2;
    end;
  end;
end.
