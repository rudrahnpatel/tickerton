#!/usr/bin/env python3
"""A stand-in for Google sign-in and Drive, strict about the parts that are easy to get wrong."""
import base64, hashlib, json, re, sys, urllib.parse as u
from http.server import BaseHTTPRequestHandler, HTTPServer

codes, access, refresh, files, wrong = {}, set(), set(), {}, []
n = [0]
def new(p): n[0] += 1; return f"{p}{n[0]}"

class H(BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def out(self, code, body=b"", kind="application/json", head=()):
        if isinstance(body, (dict, list)): body = json.dumps(body).encode()
        self.send_response(code); self.send_header("Content-Type", kind); self.send_header("Content-Length", str(len(body)))
        for k, v in head: self.send_header(k, v)
        self.end_headers(); self.wfile.write(body)
    def bad(self, why): wrong.append(why); self.out(400, {"error": why})
    def body(self): return self.rfile.read(int(self.headers.get("Content-Length", 0)))
    def go(self):
        url = u.urlparse(self.path); q = {k: v[0] for k, v in u.parse_qs(url.query).items()}; p = url.path; m = self.command
        if p == "/auth":
            for k in ("client_id", "redirect_uri", "state", "code_challenge", "scope"):
                if not q.get(k): return self.bad("auth without " + k)
            if q["code_challenge_method"] != "S256" or not re.fullmatch(r"http://127\.0\.0\.1:\d+", q["redirect_uri"]): return self.bad("auth method or address")
            c = new("4/code+"); codes[c] = q
            return self.out(302, head=[("Location", q["redirect_uri"] + "/?" + u.urlencode({"state": q["state"], "code": c, "scope": q["scope"]}))])
        if p == "/token":
            f = {k: v[0] for k, v in u.parse_qs(self.body().decode()).items()}
            if f.get("client_id") != "desk" or f.get("client_secret") != "shh": return self.bad("client")
            if f["grant_type"] == "authorization_code":
                q = codes.pop(f["code"], None)
                if not q: return self.bad("code")
                want = base64.urlsafe_b64encode(hashlib.sha256(f["code_verifier"].encode()).digest()).rstrip(b"=").decode()
                if want != q["code_challenge"] or f["redirect_uri"] != q["redirect_uri"] or not 43 <= len(f["code_verifier"]) <= 128: return self.bad("pkce")
                a, r = new("a"), new("r"); access.add(a); refresh.add(r)
                return self.out(200, {"access_token": a, "refresh_token": r, "expires_in": 3599, "scope": q["scope"], "token_type": "Bearer"})
            if f.get("refresh_token") not in refresh: return self.out(400, {"error": "invalid_grant"})
            a = new("a"); access.add(a); return self.out(200, {"access_token": a, "expires_in": 3599, "scope": "https://www.googleapis.com/auth/drive.appdata"})
        if p == "/revoke":
            t = u.parse_qs(self.body().decode())["token"][0]; refresh.discard(t); access.clear(); return self.out(200, {})
        if p.startswith("/test/"):
            w = p[6:]
            if w == "expire": access.clear()
            if w == "withdraw": access.clear(); refresh.clear()
            if w == "put": files.clear(); files["x"] = [self.body(), n[0] + 100]; n[0] += 101
            if w == "pass": a = new("a"); access.add(a); return self.out(200, {"pass": a, "files": len(files)})
            if w == "twice": files["y"] = [next(iter(files.values()))[0], new("")]
            return self.out(200, {"wrong": wrong, "files": len(files), "signed": len(refresh), "size": sum(len(f[0]) for f in files.values())})
        if self.headers.get("Authorization", "").removeprefix("Bearer ") not in access: return self.out(401, {"error": "token"})
        if p == "/drive/v3/about": return self.out(200, {"user": {"emailAddress": "player@example.com"}}) if q.get("fields") else self.bad("about needs fields")
        if p == "/drive/v3/files" and m == "GET":
            if q.get("spaces") != "appDataFolder" or q.get("q") != "name='tickerton.save'": return self.bad("list")
            return self.out(200, {"files": [{"id": k, "version": str(v[1])} for k, v in files.items()]})
        if p == "/upload/drive/v3/files" and m == "POST":
            b = self.body(); cut = re.search("boundary=(.+)", self.headers["Content-Type"])[1].encode(); parts = b.split(b"--" + cut)
            if len(parts) != 4 or parts[3] != b"--\r\n": return self.bad("multipart")
            meta = json.loads(parts[1].split(b"\r\n\r\n", 1)[1]); data = parts[2].split(b"\r\n\r\n", 1)[1][:-2]
            if meta != {"name": "tickerton.save", "parents": ["appDataFolder"]}: return self.bad("metadata")
            i = new("f"); files[i] = [data, new("")]; return self.out(200, {"id": i, "version": files[i][1]})
        k = p.split("/")[-1]
        if k not in files: return self.out(404, {})
        if m == "GET": return self.out(200, files[k][0], "application/octet-stream") if q.get("alt") == "media" else self.bad("alt")
        if m == "PATCH":
            if q.get("uploadType") != "media": return self.bad("patch")
            files[k] = [self.body(), new("")]; return self.out(200, {"id": k, "version": files[k][1]})
        if m == "DELETE": del files[k]; return self.out(204)
        self.bad(m + p)
    do_GET = do_POST = do_PATCH = do_DELETE = go

HTTPServer(("127.0.0.1", int(sys.argv[1])), H).serve_forever()
