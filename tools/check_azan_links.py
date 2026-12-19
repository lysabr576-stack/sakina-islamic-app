import re, sys, urllib.request
src = open('lib/services/azan_service.dart', encoding='utf-8').read()
base = re.search(r"_archive90Base =\s*'([^']+)'", src).group(1)
files = re.findall(r"^\s+'([^'$/]+\.mp3)',$", src, re.M)
urls = [base + f for f in files]
urls += [u for u in re.findall(r"'(https://archive\.org/download/[^'$]+\.(?:mp3|MP3|ogg))'", src)]
bad = 0
for u in dict.fromkeys(urls):
    try:
        req = urllib.request.Request(u, headers={'Range': 'bytes=0-15', 'User-Agent': 'Mozilla/5.0'})
        r = urllib.request.urlopen(req, timeout=30)
        head = r.read(16)
        ok = head[:3] == b'ID3' or (len(head) > 1 and head[0] == 0xFF and head[1] & 0xE0 == 0xE0) or head[:4] == b'OggS'
        print(('OK  ' if ok else 'BAD '), r.status, u.rsplit('/', 1)[-1], head[:4])
        bad += 0 if ok else 1
    except Exception as e:
        print('FAIL', u.rsplit('/', 1)[-1], e)
        bad += 1
print(f'total={len(set(urls))} bad={bad}')
sys.exit(1 if bad else 0)
