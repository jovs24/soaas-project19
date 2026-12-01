"""Download the latest stable Flutter SDK for Windows from Google's official
release storage and extract it to Documents\\flutter (no admin rights needed).

    python scripts/setup/install_flutter.py
"""
import json
import os
import sys
import time
import urllib.request
import zipfile

BASE = "https://storage.googleapis.com/flutter_infra_release/releases/"
DOCS = os.path.join(os.path.expanduser("~"), "Documents")
TARGET = os.path.join(DOCS, "flutter")
ARCHIVE = os.path.join(DOCS, "flutter_sdk_download.zip")


def main():
    if os.path.exists(os.path.join(TARGET, "bin", "flutter.bat")):
        print(f"Flutter already installed at {TARGET}")
        return
    with urllib.request.urlopen(BASE + "releases_windows.json", timeout=60) as resp:
        data = json.load(resp)
    current = data["current_release"]["stable"]
    release = next(r for r in data["releases"] if r["hash"] == current)
    url = BASE + release["archive"]
    print(f"Flutter {release['version']} (stable), Dart {release.get('dart_sdk_version', '?')}")
    print(f"Source: {url}")

    start = time.time()
    with urllib.request.urlopen(url, timeout=120) as resp, open(ARCHIVE, "wb") as out:
        total = int(resp.headers.get("Content-Length", 0))
        done, last = 0, 0
        while True:
            chunk = resp.read(1 << 20)
            if not chunk:
                break
            out.write(chunk)
            done += len(chunk)
            if done - last > 50 << 20:
                last = done
                print(f"  downloaded {done >> 20} / {total >> 20} MB", flush=True)
    print(f"Download complete: {done >> 20} MB in {time.time() - start:.0f}s. Extracting...")
    with zipfile.ZipFile(ARCHIVE) as zf:
        zf.extractall(DOCS)
    os.remove(ARCHIVE)
    print(f"Installed to {TARGET}")


if __name__ == "__main__":
    sys.exit(main())
