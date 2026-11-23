"""Measure what TEBelgeHttp (RESTRequest4D) really puts on the wire, against a local listener.

faz4-provider.md Section 9.1 / 13.1-1: one Content-Type header or two, SOAPAction quoting, body bytes
unchanged, HTTP 500 arriving as a response, refused connection and read timeout arriving as Status 0.
Usage: python -I ebelge_http_probe.py <RunEBelgeHttpProbe.exe>. Exit code 0 only when every case passes.
No request leaves 127.0.0.1.
"""
import os
import socket
import subprocess
import sys
import threading

BODY = '<?xml version="1.0" encoding="UTF-8"?><e>Ğüşıöç & İ</e>'.encode('utf-8')
REPLY = '<?xml version="1.0" encoding="utf-8"?><s:Envelope xmlns:s="http://schemas.xmlsoap.org/soap/envelope/"><s:Body><r>ç</r></s:Body></s:Envelope>'.encode('utf-8')
FAILURES = []


def check(name, condition, detail=''):
    print(('OK   ' if condition else 'FAIL ') + name + (('  ' + detail) if detail else ''))
    if not condition:
        FAILURES.append(name)


def read_request(conn):
    data = b''
    while b'\r\n\r\n' not in data:
        chunk = conn.recv(65536)
        if not chunk:
            break
        data += chunk
    head, _, rest = data.partition(b'\r\n\r\n')
    lines = head.decode('latin-1').split('\r\n')
    headers = [tuple(x.split(':', 1)) for x in lines[1:] if ':' in x]
    headers = [(k.strip(), v.strip()) for k, v in headers]
    length = next((int(v) for k, v in headers if k.lower() == 'content-length'), None)
    chunked = any(k.lower() == 'transfer-encoding' and 'chunked' in v.lower() for k, v in headers)
    body = rest
    if length is not None:
        while len(body) < length:
            body += conn.recv(65536)
    elif chunked:
        while not body.endswith(b'0\r\n\r\n'):
            body += conn.recv(65536)
        out, buf = b'', body
        while True:
            size_line, _, buf = buf.partition(b'\r\n')
            size = int(size_line, 16)
            if size == 0:
                break
            out, buf = out + buf[:size], buf[size + 2:]
        body = out
    return lines[0], headers, body, chunked


def serve_once(sock, status, reply, captured, silent=False):
    try:
        conn, _ = sock.accept()
    except OSError:
        return
    try:
        captured.append(read_request(conn))
        if silent:
            conn.recv(1)  # hold the connection open until the client gives up
            return
        reason = {200: 'OK', 500: 'Internal Server Error'}[status]
        conn.sendall(f'HTTP/1.1 {status} {reason}\r\nContent-Type: text/xml; charset=utf-8\r\n'
                     f'Content-Length: {len(reply)}\r\nConnection: close\r\n\r\n'.encode('ascii') + reply)
    except OSError:
        pass
    finally:
        conn.close()


def run_probe(exe, url, action, connect_ms, response_ms):
    out = subprocess.run([exe, url, action, str(connect_ms), str(response_ms)], capture_output=True,
                         timeout=60).stdout.decode('utf-8', 'replace')
    return dict(line.split('=', 1) for line in out.splitlines() if '=' in line)


def listener():
    sock = socket.socket()
    sock.bind(('127.0.0.1', 0))
    sock.listen(1)
    sock.settimeout(30)
    return sock, sock.getsockname()[1]


def case_post(exe, action, status):
    sock, port = listener()
    captured = []
    thread = threading.Thread(target=serve_once, args=(sock, status, REPLY, captured))
    thread.start()
    result = run_probe(exe, f'http://127.0.0.1:{port}/EFaturaEDM.svc', action, 5000, 5000)
    thread.join(10)
    sock.close()
    return result, captured[0] if captured else None


def main(exe):
    if not os.path.isfile(exe):
        print('HTTP PROBE: FAIL missing ' + exe)
        return 1
    result, req = case_post(exe, 'LoginRequest', 200)
    check('request captured', req is not None)
    if req:
        start, headers, body, chunked = req
        print('  request line:', start)
        for k, v in headers:
            print(f'  header: {k}: {v}')
        ctypes = [v for k, v in headers if k.lower() == 'content-type']
        check('POST to the given path', start.startswith('POST /EFaturaEDM.svc '), start)
        check('exactly one Content-Type header', len(ctypes) == 1, repr(ctypes))
        check('Content-Type is text/xml; charset=utf-8',
              len(ctypes) == 1 and ctypes[0].lower().replace(' ', '') == 'text/xml;charset=utf-8', repr(ctypes))
        actions = [v for k, v in headers if k.lower() == 'soapaction']
        check('SOAPAction is "LoginRequest"', actions == ['"LoginRequest"'], repr(actions))
        check('body bytes unchanged', body == BODY, f'{len(body)} vs {len(BODY)} bytes, chunked={chunked}')
    check('status 200', result.get('STATUS') == '200', result.get('STATUS', ''))
    check('response bytes unchanged', bytes.fromhex(result.get('BODYHEX', '')) == REPLY)

    result, req = case_post(exe, '-', 200)   # '-': the probe sends an empty action
    actions = [v for k, v in req[1] if k.lower() == 'soapaction'] if req else None
    check('empty action goes as ""', actions == ['""'], repr(actions))

    result, req = case_post(exe, 'SendInvoiceRequest', 500)
    check('HTTP 500 arrives as a response', result.get('STATUS') == '500' and result.get('ERROR', 'x') == '',
          repr(result.get('STATUS')) + ' ' + result.get('ERROR', ''))
    check('HTTP 500 body kept', bytes.fromhex(result.get('BODYHEX', '')) == REPLY)

    sock, port = listener()
    sock.close()  # nothing listens here now
    result = run_probe(exe, f'http://127.0.0.1:{port}/x', 'LoginRequest', 3000, 3000)
    check('refused connection is Status 0 with an error', result.get('STATUS') == '0' and result.get('ERROR', '') != '',
          result.get('ERROR', ''))

    sock, port = listener()
    captured = []
    thread = threading.Thread(target=serve_once, args=(sock, 200, REPLY, captured, True))
    thread.start()
    result = run_probe(exe, f'http://127.0.0.1:{port}/x', 'LoginRequest', 3000, 1500)
    sock.close()
    thread.join(10)
    elapsed = int(result.get('ELAPSED', '0') or 0)
    check('read timeout is Status 0 with an error', result.get('STATUS') == '0' and result.get('ERROR', '') != '',
          result.get('ERROR', ''))
    check('read timeout honours ResponseTimeout (1500 ms)', 1000 <= elapsed <= 5000, f'{elapsed} ms')

    print('HTTP PROBE: ' + ('PASS' if not FAILURES else 'FAIL ' + ', '.join(FAILURES)))
    return 1 if FAILURES else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1]))
