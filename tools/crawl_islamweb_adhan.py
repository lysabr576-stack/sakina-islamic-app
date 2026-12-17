#!/usr/bin/env python3
"""Build an auditable Islamweb adhan catalog and inspect each audio-info page.

The crawler never invents media URLs: a playable_url is emitted only after a
candidate URL responds with an audio content type (or an audio file extension).
"""
import concurrent.futures
import html
import json
import re
import sys
import urllib.error
import urllib.request
from pathlib import Path

UA = "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 Chrome/120 Safari/537.36"
BASES = {
    "ar": "https://www.islamweb.net/ar/adhan?page={}",
    "en": "https://www.islamweb.net/en/adhan?page={}",
}
INFO = "https://audio.islamweb.net/audio/index.php?page=audioinfo&audioid={}"
OUT = Path("tools/azan_catalog.json")
DEBUG = Path("tools/azan_debug.txt")


def request(url, method="GET", headers=None, timeout=25):
    h = {"User-Agent": UA}
    if headers:
        h.update(headers)
    req = urllib.request.Request(url, headers=h, method=method)
    return urllib.request.urlopen(req, timeout=timeout)


def fetch(url):
    with request(url) as res:
        return res.read().decode("utf-8", "replace")


def clean_title(fragment):
    fragment = re.sub(r"<script.*?</script>|<style.*?</style>", " ", fragment, flags=re.S | re.I)
    fragment = re.sub(r"<[^>]+>", " ", fragment)
    return re.sub(r"\s+", " ", html.unescape(fragment)).strip()[:160]


def parse_listing(page):
    found = {}
    for m in re.finditer(r"audioid=(\d+)", page, re.I):
        aid = int(m.group(1))
        left = max(0, m.start() - 1200)
        right = min(len(page), m.end() + 300)
        title = clean_title(page[left:right])
        title = re.sub(r"https?://\S+", "", title).strip()
        found.setdefault(aid, title or f"Adhan {aid}")
    return found


def crawl_listings():
    catalog = {}
    for lang, template in BASES.items():
        for page_no in range(1, 21):
            url = template.format(page_no)
            try:
                source = fetch(url)
                items = parse_listing(source)
            except Exception as exc:
                print(f"[listing:{lang}:{page_no}] ERROR {exc}")
                break
            fresh = {k: v for k, v in items.items() if k not in catalog}
            print(f"[listing:{lang}:{page_no}] found={len(items)} new={len(fresh)}")
            for aid, title in items.items():
                if aid not in catalog or (catalog[aid].startswith("Adhan ") and title):
                    catalog[aid] = title
            if not fresh:
                break
    return catalog


URL_RE = re.compile(
    r"""(?:(?:https?:)?//)[^\s"'<>\\]+|(?:[A-Za-z0-9_./%?=&+-]+\.(?:mp3|m4a|ogg|aac|wav)(?:\?[^\s"'<>\\]*)?)""",
    re.I,
)


def candidates_from(source):
    source = html.unescape(source).replace(r"\/", "/").replace(r"\u0026", "&")
    found = set()
    for match in URL_RE.findall(source):
        value = match.rstrip("),;]}\\")
        if value.startswith("//"):
            value = "https:" + value
        if value.startswith("http://"):
            value = "https://" + value[7:]
        if value.startswith("https://") or re.search(r"\.(mp3|m4a|ogg|aac|wav)(?:\?|$)", value, re.I):
            found.add(value)
    # Keep strings near player configuration even when URLs are assembled dynamically.
    snippets = []
    for m in re.finditer(r"audio|player|stream|source|file|media|mp3|btplay|jwplayer", source, re.I):
        snippets.append(re.sub(r"\s+", " ", source[max(0, m.start()-180):m.start()+360])[:550])
        if len(snippets) >= 12:
            break
    return sorted(found), snippets


def validate(url):
    try:
        with request(url, "HEAD", timeout=15) as res:
            ctype = res.headers.get("Content-Type", "").lower()
            status = res.status
        if status < 400 and ("audio/" in ctype or re.search(r"\.(mp3|m4a|ogg|aac|wav)(?:\?|$)", url, re.I)):
            return {"url": url, "http_status": status, "content_type": ctype, "valid": True}
    except Exception:
        pass
    try:
        with request(url, "GET", {"Range": "bytes=0-1023"}, timeout=15) as res:
            ctype = res.headers.get("Content-Type", "").lower()
            status = res.status
            sample = res.read(1024)
        audio_type = "audio/" in ctype or (sample[:3] == b"ID3") or sample[:4] in (b"\xff\xfb\x90\x64", b"OggS", b"RIFF")
        if status < 400 and audio_type:
            return {"url": url, "http_status": status, "content_type": ctype, "valid": True}
        return {"url": url, "http_status": status, "content_type": ctype, "valid": False}
    except Exception as exc:
        return {"url": url, "valid": False, "error": str(exc)[:180]}


def inspect_one(item):
    aid = item["id"]
    info_url = INFO.format(aid)
    result = {**item, "info_url": info_url, "candidates": [], "validated_url": None, "status": "info_page_error"}
    try:
        source = fetch(info_url)
        result["info_page_status"] = "fetched"
        urls, snippets = candidates_from(source)
        result["candidates"] = [validate(u) for u in urls[:20]]
        good = next((c for c in result["candidates"] if c.get("valid")), None)
        result["validated_url"] = good["url"] if good else None
        result["status"] = "playable" if good else ("no_media_candidate" if not urls else "candidates_unverified")
        result["debug_snippets"] = snippets
    except Exception as exc:
        result["error"] = str(exc)[:250]
    return result


def main():
    OUT.parent.mkdir(parents=True, exist_ok=True)
    DEBUG.parent.mkdir(parents=True, exist_ok=True)
    catalog = crawl_listings()
    items = [{"id": aid, "title": title} for aid, title in sorted(catalog.items())]
    print(f"[catalog] total unique audio IDs: {len(items)}")
    results = []
    with concurrent.futures.ThreadPoolExecutor(max_workers=8) as pool:
        futures = [pool.submit(inspect_one, item) for item in items]
        for future in concurrent.futures.as_completed(futures):
            row = future.result()
            results.append(row)
            print(f"[audioid:{row['id']}] {row['status']} candidates={len(row['candidates'])}")
    results.sort(key=lambda x: x["id"])
    summary = {
        "source": "Islamweb adhan listing and audio-info pages",
        "count": len(results),
        "playable_count": sum(1 for x in results if x["validated_url"]),
        "items": results,
    }
    OUT.write_text(json.dumps(summary, ensure_ascii=False, indent=2), encoding="utf-8")
    with DEBUG.open("w", encoding="utf-8") as f:
        for row in results:
            f.write(f"\n===== audioid={row['id']} title={row['title']} status={row['status']} =====\n")
            f.write(f"INFO: {row['info_url']}\n")
            f.write(f"ERROR: {row.get('error', '')}\n")
            for candidate in row["candidates"]:
                f.write(json.dumps(candidate, ensure_ascii=False) + "\n")
            for snippet in row.get("debug_snippets", []):
                f.write("SNIPPET: " + snippet + "\n")
    print(f"[saved] {OUT} ({len(results)} entries)")
    print(f"[saved] {DEBUG}")
    print(f"[summary] playable={summary['playable_count']} / total={summary['count']}")
    if not results:
        sys.exit("No adhan IDs were discovered; inspect the listing access/logs.")


if __name__ == "__main__":
    main()
