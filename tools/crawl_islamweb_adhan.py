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
    """يطبع بنية عناصر القائمة كاملة لمعرفة الرابط الحقيقي لملف الصوت."""
    page = fetch(BASES["en"].format(1))
    items = page.split("</li>")
    shown = 0
    for chunk in items:
        if "audioid=" not in chunk:
            continue
        flat = re.sub(r"\s+", " ", chunk)
        print("=== LI CHUNK ===")
        print(flat[-3500:])
        shown += 1
        if shown >= 2:
            break
    print("=== ALL media-like URLs on page 1 ===")
    for m in sorted(set(re.findall(r"https?://[^\s\"'<>]+", page))):
        if re.search(r"\.(mp3|m4a|ogg|aac|wav)|audio|download|stream", m, re.I):
            print(m)
    print("=== inline scripts mentioning audio ===")
    for sc in re.findall(r"<script[^>]*>(.*?)</script>", page, flags=re.S):
        if re.search(r"btplay|audioid|\.mp3|jplayer|audio", sc, re.I):
            print(re.sub(r"\s+", " ", sc)[:1500])
            print("---")


if __name__ == "__main__":
    main()
