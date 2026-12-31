"""Мінімальний WebSocket-клієнт на стандартній бібліотеці: досить для Gemini Live, і нічого не треба доставляти."""
import base64, json, os, socket, ssl, struct, threading
from urllib.parse import urlsplit

class Closed(Exception):
    def __init__(self, code=1006, why=""): super().__init__(code, why); self.code, self.why = code, why

class WS:
    def __init__(self, url, timeout=15):
        u = urlsplit(url); tls = u.scheme == "wss"; port = u.port or (443 if tls else 80)
        s = socket.create_connection((u.hostname, port), timeout)
        if tls: s = ssl.create_default_context().wrap_socket(s, server_hostname=u.hostname)
        self.s, self.lock = s, threading.Lock()
        key = base64.b64encode(os.urandom(16)).decode()
        s.sendall(f"GET {u.path}{'?' + u.query if u.query else ''} HTTP/1.1\r\nHost: {u.hostname}\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Key: {key}\r\nSec-WebSocket-Version: 13\r\n\r\n".encode())
        self.f = s.makefile("rb")
        status = self.f.readline().split()
        while self.f.readline() not in (b"\r\n", b""): pass
        if len(status) < 2 or status[1] != b"101": raise Closed(int(status[1]) if len(status) > 1 else 1006, "handshake")
        s.settimeout(None)

    def _frame(self, op, data):
        n, mask = len(data), os.urandom(4)
        head = bytes([0x80 | op]) + (bytes([0x80 | n]) if n < 126 else bytes([0x80 | 126]) + struct.pack(">H", n) if n < 65536 else bytes([0x80 | 127]) + struct.pack(">Q", n))
        k = int.from_bytes((mask * (n // 4 + 1))[:n], "big")
        body = (int.from_bytes(data, "big") ^ k).to_bytes(n, "big") if n else b""
        with self.lock: self.s.sendall(head + mask + body)

    def send(self, obj): self._frame(1, json.dumps(obj, ensure_ascii=False).encode())

    def _read(self, n):
        d = self.f.read(n)
        if len(d) < n: raise Closed()
        return d

    def recv(self):
        data = b""
        while True:
            a, b = self._read(2); op, n = a & 15, b & 127
            if n == 126: n = struct.unpack(">H", self._read(2))[0]
            elif n == 127: n = struct.unpack(">Q", self._read(8))[0]
            if n > 20_000_000: raise Closed(1009, "too big")
            mask = self._read(4) if b & 128 else None
            d = self._read(n)
            if mask: d = bytes(x ^ mask[i % 4] for i, x in enumerate(d))
            if op == 8: raise Closed(struct.unpack(">H", d[:2])[0] if len(d) > 1 else 1005, d[2:].decode(errors="replace"))
            if op == 9: self._frame(10, d); continue
            if op == 10: continue
            data += d
            if a & 128: return json.loads(data)

    def close(self):
        try: self._frame(8, struct.pack(">H", 1000))
        except OSError: pass
        try: self.s.close()
        except OSError: pass
