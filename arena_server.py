# 半联机对战的小服务器（只用 Python 自带的东西 + 一个 sqlite 文件）：python tools/arena_server.py [端口] [数据文件]
# 本机测试用；正式上线时照着这几个接口搬到云服务上就行（接口说明见 tasks/半联机对战.md）
#   POST /car  {uid, key, pw, code}  上传 / 更新我的车（每人只留最新一份）
#   POST /del  {uid, key}            删掉我的车
#   GET  /cars?pw=战力&uid=我        战力最接近的 10 辆车（不含自己）
import hashlib, json, re, sqlite3, sys, time
from http.server import BaseHTTPRequestHandler, HTTPServer
from urllib.parse import parse_qs, urlparse

PORT = int(sys.argv[1]) if len(sys.argv) > 1 else 8199
db = sqlite3.connect(sys.argv[2] if len(sys.argv) > 2 else ":memory:")
db.execute("CREATE TABLE IF NOT EXISTS cars(uid TEXT PRIMARY KEY, key TEXT, pw INT, code TEXT, at INT)")
db.execute("CREATE INDEX IF NOT EXISTS i_pw ON cars(pw)")


class H(BaseHTTPRequestHandler):
    def out(self, status, data):
        b = json.dumps(data).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(b)))
        self.send_header("Access-Control-Allow-Origin", "*")   # 网页版也能连
        self.send_header("Access-Control-Allow-Headers", "Content-Type")
        self.end_headers()
        self.wfile.write(b)

    def do_OPTIONS(self):
        self.out(200, {})

    def do_GET(self):
        u = urlparse(self.path)
        if u.path != "/cars":
            return self.out(404, {"err": "no"})
        q = parse_qs(u.query)
        try:
            pw = max(0, min(100000, int(q.get("pw", ["0"])[0])))
        except ValueError:
            return self.out(400, {"err": "pw"})
        me = q.get("uid", [""])[0]
        # 上下各找 10 个再挑最近的：只走索引，人多了也快
        up = db.execute("SELECT code,pw FROM cars WHERE pw>=? AND uid<>? ORDER BY pw LIMIT 10", (pw, me)).fetchall()
        dn = db.execute("SELECT code,pw FROM cars WHERE pw<? AND uid<>? ORDER BY pw DESC LIMIT 10", (pw, me)).fetchall()
        near = sorted(up + dn, key=lambda r: abs(r[1] - pw))[:10]
        self.out(200, {"cars": [r[0] for r in near]})

    def do_POST(self):
        try:
            n = int(self.headers.get("Content-Length", 0))
            if not 0 < n <= 6000:
                return self.out(413, {"err": "size"})
            d = json.loads(self.rfile.read(n))
            uid, key = d["uid"], d["key"]
            if not re.fullmatch(r"[0-9a-f]{16}", uid) or not re.fullmatch(r"[0-9a-f]{32}", key):
                raise ValueError
        except (ValueError, KeyError, TypeError):
            return self.out(400, {"err": "bad"})
        h = hashlib.sha256(key.encode()).hexdigest()   # 只存钥匙的指纹
        old = db.execute("SELECT key,at FROM cars WHERE uid=?", (uid,)).fetchone()
        if old and old[0] != h:
            return self.out(403, {"err": "key"})
        if self.path == "/del":
            db.execute("DELETE FROM cars WHERE uid=?", (uid,))
            db.commit()
            return self.out(200, {"ok": True})
        if self.path != "/car":
            return self.out(404, {"err": "no"})
        code, pw = d.get("code"), d.get("pw")
        if not isinstance(code, str) or not re.fullmatch(r"RS1\.[A-Za-z0-9+/]{8,3990}={0,2}", code) or not isinstance(pw, (int, float)) or not 0 <= pw <= 100000:
            return self.out(400, {"err": "bad"})
        if old and time.time() - old[1] < 10:
            return self.out(429, {"err": "slow"})
        db.execute("REPLACE INTO cars VALUES(?,?,?,?,?)", (uid, h, int(pw), code, int(time.time())))
        db.commit()
        self.out(200, {"ok": True})

    def log_message(self, *a):
        pass


if __name__ == "__main__":
    print("http://127.0.0.1:%d" % PORT, flush=True)
    HTTPServer(("127.0.0.1", PORT), H).serve_forever()
