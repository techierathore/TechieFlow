#!/usr/bin/env python3
# tests/faults/cdp-proxy.py — a DevTools address in front of a headless Chromium that behaves as Sevak's Windows head
# did on 29 Nov 2026 (Sevak TF-062, case sv_062 in n30-render-cases.sh).
#
#   python3 cdp-proxy.py <listen port> <chromium devtools port>
#
# WHY. A headless Chromium takes a window size from ANY DevTools session, so on it the screen check's side session
# looked fine. On the app's web view the size set through Playwright's own session stayed in force and the side
# session's size and ratio were not taken, while the call still answered success. This proxy passes every message
# through, except Emulation.setDeviceMetricsOverride from a session other than the first one that sent it: that one is
# answered success and never reaches the browser. Python standard library only; text frames only (DevTools sends JSON).
import base64, hashlib, json, os, socket, struct, sys, threading, urllib.request

LISTEN, UPSTREAM = int(sys.argv[1]), int(sys.argv[2])
GUID = "258EAFA5-E914-47DA-95CA-C5AB0DC85B11"
owner = {}          # the session whose window size the page keeps (the first to send one)
lock = threading.Lock()


def read_exact(s, n):
    buf = b""
    while len(buf) < n:
        chunk = s.recv(n - len(buf))
        if not chunk:
            raise EOFError
        buf += chunk
    return buf


def read_frame(s):
    """One whole message (fragments joined): (opcode, payload)."""
    data, first_op = b"", None
    while True:
        b1, b2 = read_exact(s, 2)
        op, fin, masked, n = b1 & 0x0F, b1 & 0x80, b2 & 0x80, b2 & 0x7F
        if n == 126:
            n = struct.unpack(">H", read_exact(s, 2))[0]
        elif n == 127:
            n = struct.unpack(">Q", read_exact(s, 8))[0]
        mask = read_exact(s, 4) if masked else None
        payload = read_exact(s, n)
        if mask:
            payload = bytes(c ^ mask[i % 4] for i, c in enumerate(payload))
        if op >= 8:                     # control frames come whole, between fragments
            return op, payload
        first_op = first_op if first_op is not None else op
        data += payload
        if fin:
            return first_op, data


def send_frame(s, op, payload, mask):
    head = bytes([0x80 | op])
    n = len(payload)
    bit = 0x80 if mask else 0
    if n < 126:
        head += bytes([bit | n])
    elif n < 65536:
        head += bytes([bit | 126]) + struct.pack(">H", n)
    else:
        head += bytes([bit | 127]) + struct.pack(">Q", n)
    if mask:
        key = os.urandom(4)
        head += key
        payload = bytes(c ^ key[i % 4] for i, c in enumerate(payload))
    s.sendall(head + payload)


def pump(src, dst, src_is_client, client):
    try:
        while True:
            op, payload = read_frame(src)
            if op == 8:
                send_frame(dst, 8, payload, mask=src_is_client)
                return
            if op == 9:                 # ping: answer it ourselves
                send_frame(src, 10, payload, mask=not src_is_client)
                continue
            if op == 10:
                continue
            if src_is_client and op == 1:
                msg = json.loads(payload)
                if msg.get("method") == "Emulation.setDeviceMetricsOverride":
                    sid = msg.get("sessionId", "")
                    with lock:
                        keeper = owner.setdefault("sid", sid)
                    if sid != keeper:   # answered success, not taken: what the web view did
                        reply = {"id": msg["id"], "result": {}}
                        if sid:
                            reply["sessionId"] = sid
                        send_frame(client, 1, json.dumps(reply).encode(), mask=False)
                        continue
            send_frame(dst, op, payload, mask=src_is_client)
    except (EOFError, OSError, ValueError):
        pass
    finally:
        for x in (src, dst):
            try:
                x.close()
            except OSError:
                pass


def handle(conn):
    req = b""
    while b"\r\n\r\n" not in req:
        chunk = conn.recv(4096)
        if not chunk:
            conn.close()
            return
        req += chunk
    head = req.split(b"\r\n\r\n", 1)[0].decode("latin-1")
    path = head.split(" ")[1]
    headers = {l.split(":", 1)[0].strip().lower(): l.split(":", 1)[1].strip() for l in head.split("\r\n")[1:] if ":" in l}
    if headers.get("upgrade", "").lower() != "websocket":
        body = urllib.request.urlopen(f"http://127.0.0.1:{UPSTREAM}{path}", timeout=10).read()
        body = body.replace(f"127.0.0.1:{UPSTREAM}".encode(), f"127.0.0.1:{LISTEN}".encode()).replace(
            f"localhost:{UPSTREAM}".encode(), f"127.0.0.1:{LISTEN}".encode())
        conn.sendall(b"HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nContent-Length: %d\r\nConnection: close\r\n\r\n" % len(body) + body)
        conn.close()
        return
    up = socket.create_connection(("127.0.0.1", UPSTREAM))
    key = base64.b64encode(os.urandom(16)).decode()
    up.sendall((f"GET {path} HTTP/1.1\r\nHost: 127.0.0.1:{UPSTREAM}\r\nUpgrade: websocket\r\nConnection: Upgrade\r\n"
                f"Sec-WebSocket-Key: {key}\r\nSec-WebSocket-Version: 13\r\n\r\n").encode())
    resp = b""
    while b"\r\n\r\n" not in resp:
        resp += up.recv(4096)
    accept = base64.b64encode(hashlib.sha1((headers["sec-websocket-key"] + GUID).encode()).digest()).decode()
    conn.sendall(f"HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Accept: {accept}\r\n\r\n".encode())
    threading.Thread(target=pump, args=(conn, up, True, conn), daemon=True).start()
    threading.Thread(target=pump, args=(up, conn, False, conn), daemon=True).start()


srv = socket.socket()
srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
srv.bind(("127.0.0.1", LISTEN))
srv.listen(16)
while True:
    c, _ = srv.accept()
    threading.Thread(target=handle, args=(c,), daemon=True).start()
