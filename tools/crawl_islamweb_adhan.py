#!/usr/bin/env python3
"""يجمع كل أذانات islamweb.net (كل الصفحات) مع أرقام ملفاتها وعناوينها العربية.

يعمل داخل GitHub Actions (فيه إنترنت كامل). الناتج: tools/azan_catalog.json
ويُطبع في سجل التشغيل أيضاً.
"""
import html
import json
import re
import sys
import urllib.request

UA = {"User-Agent": "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 Chrome/120 Safari/537.36"}
BASES = {
    "en": "https://www.islamweb.net/en/adhan?page={}",
    "ar2": "https://www.islamweb.net/ar/index.php?page=adhan&pageno={}",
    "ar3": "https://www.islamweb.net/ar/adhan/?page={}",
    "ar4": "https://www.islamweb.net/ar/audio/adhan?page={}",
    "id": "https://www.islamweb.net/id/adhan?page={}",
}


def fetch(url):
    req = urllib.request.Request(url, headers=UA)
    with urllib.request.urlopen(req, timeout=40) as r:
        return r.read().decode("utf-8", "replace")


def clean(t):
    t = re.sub(r"<script.*?</script>|<style.*?</style>", " ", t, flags=re.S)
    t = re.sub(r"<[^>]+>", "\n", t)
    t = html.unescape(t)
    return [ln.strip() for ln in t.splitlines() if ln.strip()]


def parse(page_html):
    out = {}
    for m in re.finditer(r"audioid=(\d+)", page_html):
        aid = int(m.group(1))
        before = page_html[max(0, m.start() - 1200): m.start()]
        before = re.sub(r"<[^>]*$", "", before)  # احذف وسماً مقطوعاً
        after = page_html[m.end(): m.end() + 1200]
        after = re.sub(r"^[^<]*>", "", after, count=1)
        b = [l for l in clean(before) if len(l) > 1]
        a = [l for l in clean(after) if len(l) > 1]
        out.setdefault(aid, {"before": b[-2:], "after": a[:2]})
    return out


def check_audio(aid):
    url = f"https://audio.islamweb.net/audio/downloadmp3.php?audioid={aid}"
    req = urllib.request.Request(url, headers={**UA, "Range": "bytes=0-15"})
    try:
        with urllib.request.urlopen(req, timeout=40) as r:
            head = r.read(16)
            return {
                "status": r.status,
                "ctype": r.headers.get("Content-Type", ""),
                "len": r.headers.get("Content-Range") or r.headers.get("Content-Length") or "",
                "magic": head[:4].hex(),
            }
    except Exception as e:  # noqa: BLE001
        return {"error": str(e)[:80]}


def crawl(lang):
    found = {}
    for n in range(1, 16):
        url = BASES[lang].format(n)
        try:
            page = fetch(url)
        except Exception as e:  # noqa: BLE001
            print(f"[{lang}] page {n}: {e}", file=sys.stderr)
            break
        items = parse(page)
        new = {k: v for k, v in items.items() if k not in found}
        print(f"[{lang}] page {n}: {len(items)} items, {len(new)} new")
        if not new:
            break
        found.update(new)
    return found


def main():
    results = {}
    for lang in BASES:
        results[lang] = crawl(lang)
    en = results["en"]
    ids = sorted(set().union(*[set(v) for v in results.values()]))
    rows = []
    for i in ids:
        row = {"id": i}
        for lang, found in results.items():
            if i in found:
                row[lang] = found[i]
        row["check"] = check_audio(i)
        rows.append(row)
    with open("tools/azan_catalog.json", "w", encoding="utf-8") as f:
        json.dump(rows, f, ensure_ascii=False, indent=1)
    ok = sum(1 for r in rows if r["check"].get("status") in (200, 206))
    print(f"TOTAL UNIQUE: {len(rows)}  AUDIO OK: {ok}")
    for r in rows:
        en_t = r.get("en", {})
        print(
            r["id"],
            "|", " / ".join(en_t.get("before", [])[-1:] + en_t.get("after", [])[:1]),
            "|", r["check"],
        )
    # عينة HTML خام لأول عنصر لفهم البنية
    page = fetch(BASES["en"].format(1))
    k = page.find("audioid=")
    print("RAW SAMPLE:", page[max(0, k - 600): k + 300].replace("\n", " "))


if __name__ == "__main__":
    main()
