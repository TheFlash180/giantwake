#!/usr/bin/env python3
"""tools/latest.py <installer> <version> <release notes>   what the game reads to learn of a new version. The words in bold at the
start of the first list in the notes become its short list."""
import hashlib, json, os, re, sys
f, v, notes = sys.argv[1:]; t = open(notes, encoding='utf-8').read()
first = re.search(r'(?:^- .*\n)+', t, re.M); n = [re.sub(r'[*:]', '', m).strip() for m in re.findall(r'^- \*\*(.+?)\*\*', first.group(0) if first else '', re.M)]
print(json.dumps({"version": v, "size": os.path.getsize(f), "sha256": hashlib.sha256(open(f, 'rb').read()).hexdigest(), "notes": n[:7]}, ensure_ascii=False))
