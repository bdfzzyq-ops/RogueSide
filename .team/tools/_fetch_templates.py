import io, os, sys, urllib.request, zipfile

URL = ("https://ghfast.top/https://github.com/godotengine/godot/releases/download/"
       "4.7.2-stable/Godot_v4.7.2-stable_export_templates.tpz")
DST = r"C:\Users\bdfzz\AppData\Roaming\Godot\export_templates\4.7.2.stable"
WANT = ["windows_release_x86_64.exe", "windows_debug_x86_64.exe"]


class HttpFile(io.RawIOBase):
    def __init__(self, url):
        self.url = url
        req = urllib.request.Request(url, method="HEAD")
        with urllib.request.urlopen(req, timeout=60) as r:
            self.size = int(r.headers["Content-Length"])
        self.pos = 0

    def seekable(self): return True
    def readable(self): return True

    def seek(self, off, whence=0):
        if whence == 0: self.pos = off
        elif whence == 1: self.pos += off
        else: self.pos = self.size + off
        return self.pos

    def tell(self): return self.pos

    def readinto(self, b):
        data = self.read(len(b))
        b[:len(data)] = data
        return len(data)

    def read(self, n=-1):
        if n is None or n < 0:
            n = self.size - self.pos
        if n <= 0 or self.pos >= self.size:
            return b""
        end = min(self.pos + n - 1, self.size - 1)
        req = urllib.request.Request(self.url, headers={"Range": "bytes=%d-%d" % (self.pos, end)})
        for attempt in range(4):
            try:
                with urllib.request.urlopen(req, timeout=120) as r:
                    data = r.read()
                break
            except Exception as e:
                print("retry", attempt, e)
        self.pos += len(data)
        return data


os.makedirs(DST, exist_ok=True)
hf = io.BufferedReader(HttpFile(URL), buffer_size=1 << 20)
zf = zipfile.ZipFile(hf)
names = {os.path.basename(n): n for n in zf.namelist()}
print("zip entries:", len(names))
for w in WANT:
    if w not in names:
        print("MISSING", w); sys.exit(1)
    out = os.path.join(DST, w)
    with zf.open(names[w]) as src, open(out, "wb") as dst:
        total = 0
        while True:
            b = src.read(1 << 20)
            if not b: break
            dst.write(b); total += len(b)
    print("wrote", out, total)
with open(os.path.join(DST, "version.txt"), "w", encoding="utf-8") as f:
    f.write("4.7.2.stable\n")
print("done")
