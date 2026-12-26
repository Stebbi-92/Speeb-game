#!/usr/bin/env python3
"""Writes a release's signed list: {"tag", "files": {name: sha256}} for the files given.
tools/release.sh then signs it with openssl (RSA, SHA-256), and the updater checks it with the public key in
scripts/updater.gd (RELEASE_KEY). Usage: sign_release.py <tag> <out.json> <file>..."""
import hashlib, json, os, sys


def sha(path):
	h = hashlib.sha256()
	with open(path, "rb") as f:
		for b in iter(lambda: f.read(1 << 20), b""):
			h.update(b)
	return h.hexdigest()


tag, out, files = sys.argv[1], sys.argv[2], sys.argv[3:]
listed = {os.path.basename(p): sha(p) for p in files}
with open(out, "w") as f:
	json.dump({"tag": tag, "files": listed}, f, indent=1, sort_keys=True)
print("signed list: %d files for %s" % (len(listed), tag))
