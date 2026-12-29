#!/usr/bin/env python3
"""打包可直接分发的 Windows 端 zip：release/CanonLBP2900_WindowsBridge.zip

用法:
    python scripts/build_release_zip.py

内容:
    CanonLBP2900_WindowsBridge/
        INSTALL.cmd
        CHECK.cmd
        lbp2900_receiver.ps1
        lbp2900_start.vbs
        README.txt
        SumatraPDF-3.6.1-64.exe

SumatraPDF 优先使用 windows/ 目录下已有的 exe；没有则从官网下载官方绿色版 zip 并解压。
"""
import io
import os
import sys
import urllib.request
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WIN = os.path.join(ROOT, "windows")
OUT_DIR = os.path.join(ROOT, "release")
OUT_ZIP = os.path.join(OUT_DIR, "CanonLBP2900_WindowsBridge.zip")
EXE_NAME = "SumatraPDF-3.6.1-64.exe"
EXE_PATH = os.path.join(WIN, EXE_NAME)
SUMATRA_URL = "https://www.sumatrapdfreader.org/dl/rel/3.6.1/SumatraPDF-3.6.1-64.zip"
TEXT_FILES = ["INSTALL.cmd", "CHECK.cmd", "lbp2900_receiver.ps1", "lbp2900_start.vbs", "README.txt"]


def ensure_exe():
    if os.path.isfile(EXE_PATH) and os.path.getsize(EXE_PATH) > 10_000_000:
        return
    print("windows/ 下没有 SumatraPDF，正在从官网下载:", SUMATRA_URL)
    with urllib.request.urlopen(SUMATRA_URL, timeout=120) as r:
        blob = r.read()
    with zipfile.ZipFile(io.BytesIO(blob)) as z:
        names = [n for n in z.namelist() if n.lower().endswith(EXE_NAME.lower())]
        if not names:
            sys.exit("官方 zip 里找不到 " + EXE_NAME)
        with z.open(names[0]) as src, open(EXE_PATH, "wb") as dst:
            dst.write(src.read())
    print("已保存:", EXE_PATH)


def crlf(data: bytes) -> bytes:
    return data.replace(b"\r\n", b"\n").replace(b"\n", b"\r\n")


def main():
    ensure_exe()
    os.makedirs(OUT_DIR, exist_ok=True)
    prefix = "CanonLBP2900_WindowsBridge"
    with zipfile.ZipFile(OUT_ZIP, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
        for name in TEXT_FILES:
            path = os.path.join(WIN, name)
            raw = open(path, "rb").read()
            if name == "README.txt" and not raw.startswith(b"\xef\xbb\xbf"):
                raw = b"\xef\xbb\xbf" + raw
            z.writestr(prefix + "/" + name, crlf(raw))
        z.write(EXE_PATH, prefix + "/" + EXE_NAME)
    size = os.path.getsize(OUT_ZIP)
    print("已生成: %s (%.2f MB)" % (OUT_ZIP, size / 1024 / 1024))
    with zipfile.ZipFile(OUT_ZIP) as z:
        for info in z.infolist():
            print("  %10d  %s" % (info.file_size, info.filename))


if __name__ == "__main__":
    main()
