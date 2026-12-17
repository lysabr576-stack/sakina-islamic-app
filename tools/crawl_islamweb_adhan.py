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
    "ar": "https://www.islamweb.net/ar/adhan?page={}",
    "en": "https://www.islamweb.net/en/adhan?page={}",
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
        window = page_html[max(0, m.start() - 900): m.start()]
        lines = clean(window)
        title = lines[-1] if lines else ""
        # العناوين الطويلة جداً غالباً نص زائد
        out.setdefault(aid, title[:120])
    return out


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
    ar = crawl("ar")
    en = crawl("en")
    ids = sorted(set(ar) | set(en))
    rows = [{"id": i, "ar": ar.get(i, ""), "en": en.get(i, "")} for i in ids]
    with open("tools/azan_catalog.json", "w", encoding="utf-8") as f:
        json.dump(rows, f, ensure_ascii=False, indent=1)
    print(f"TOTAL UNIQUE: {len(rows)}")
    for r in rows:
        print(f"{r['id']}\t{r['ar']}\t{r['en']}")


if __name__ == "__main__":
    main()
