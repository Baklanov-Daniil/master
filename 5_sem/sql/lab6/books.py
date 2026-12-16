import re, time, pathlib, urllib.parse
import requests
from html.parser import HTMLParser

DST = pathlib.Path(r"C:\Users\sosat_polezno\Desktop\git\master\5_sem\sql\lab6\text"); DST.mkdir(parents=True, exist_ok=True)
BASE = "http://lib.ru"
SECTIONS = ["/RUSSLIT/", "/INOOLD/", "/SHAKESPEARE/", "/POEZIQ/"]
NEED, MIN_SIZE, PER_AUTHOR = 15, 150_000, 3

S = requests.Session()
S.headers["User-Agent"] = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) study project"

def decode_ru(raw):
    best, score_best = None, -1
    for enc in ("utf-8", "koi8-r", "cp1251"):
        try:
            t = raw.decode(enc)
        except UnicodeDecodeError:
            continue
        score = sum(t.lower().count(w) for w in (" что ", " не ", " и ", " он ", " она ", "ого ", "ся "))
        if score > score_best:
            best, score_best = t, score
    return best if best is not None else raw.decode("cp1251", errors="replace")

class Links(HTMLParser):
    def __init__(self):
        super().__init__(); self.items = []; self.href = None; self.buf = []
    def handle_starttag(self, tag, attrs):
        if tag == "a":
            self.href = dict(attrs).get("href"); self.buf = []
    def handle_data(self, d):
        if self.href is not None: self.buf.append(d)
    def handle_endtag(self, tag):
        if tag == "a" and self.href is not None:
            self.items.append((self.href, " ".join("".join(self.buf).split())))
            self.href = None

class Text(HTMLParser):
    BLOCK = {"p", "br", "div", "h1", "h2", "h3", "li", "tr", "pre"}
    SKIP = {"script", "style"}
    def __init__(self):
        super().__init__(); self.out = []; self.skip = 0
    def handle_starttag(self, t, a):
        if t in self.SKIP: self.skip += 1
        if t in self.BLOCK: self.out.append("\n")
    def handle_endtag(self, t):
        if t in self.SKIP and self.skip: self.skip -= 1
        if t in self.BLOCK: self.out.append("\n")
    def handle_data(self, d):
        if not self.skip: self.out.append(d)

def page(url):
    r = S.get(url, timeout=40); r.raise_for_status()
    return decode_ru(r.content)

def anchors(url):
    p = Links(); p.feed(page(url)); return p.items

def plain(html):
    p = Text(); p.feed(html)
    t = re.sub(r"[ \t]+", " ", "".join(p.out))
    return re.sub(r"\n{3,}", "\n\n", t).strip()

def authors(sec_url):
    sec_path = urllib.parse.urlparse(sec_url).path
    out = []
    for href, text in anchors(sec_url):
        u = urllib.parse.urljoin(sec_url, href)
        if not u.startswith(BASE): continue
        rest = urllib.parse.urlparse(u).path[len(sec_path):]
        if rest.endswith("index.shtml"): rest = rest[:-11]
        rest = rest.strip("/")
        if rest and "/" not in rest:
            out.append((sec_url + rest + "/", text or rest))
    return list(dict.fromkeys(out))

def works(author_url):
    out = []
    for href, text in anchors(author_url):
        u = urllib.parse.urljoin(author_url, href)
        low = u.lower()
        if not low.endswith(".txt"): continue
        if any(w in low for w in ("index", "with_images", "about", "info", "annot")): continue
        title = text if len(text) > 3 and not low.endswith(text.lower()) else u.rsplit("/", 1)[-1][:-4]
        out.append((u, title))
    return list(dict.fromkeys(out))

secs = []
for s in SECTIONS:
    try:
        if S.get(BASE + s, timeout=20).status_code == 200:
            secs.append(BASE + s); print("раздел доступен:", BASE + s)
    except requests.RequestException:
        pass

rows, taken = [], {}
for sec in secs:
    for a_url, a_name in authors(sec):
        if len(rows) >= NEED: break
        try:
            cand = works(a_url)
        except Exception:
            continue
        for w_url, title in cand:
            if len(rows) >= NEED: break
            if taken.get(a_url, 0) >= PER_AUTHOR: break
            try:
                data = plain(page(w_url)).encode("utf-8")
            except Exception:
                continue
            time.sleep(0.3)
            if len(data) < MIN_SIZE: continue
            fname = f"book{len(rows)+1:02d}.txt"
            (DST / fname).write_bytes(data)
            taken[a_url] = taken.get(a_url, 0) + 1
            rows.append((title, a_name, w_url, fname))
            print(f"{fname}  {len(data):>9,} байт  {a_name} — {title}")
    if len(rows) >= NEED: break

print(f"\nскачано {len(rows)} из {NEED}")
print("\n-- VALUES для 03_load.sql:")
for title, author, url, fname in rows:
    q = lambda s: s.replace("'", "''")
    print(f"    ('{q(title)}','{q(author)}','{url}','{fname}'),")