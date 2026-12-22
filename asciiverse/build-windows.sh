#!/bin/sh
# Cross-builds Open Adventure for Windows with MinGW-w64, run inside
# debian:bookworm:
#   docker run --rm -v "$PWD":/src -w /src debian:bookworm sh asciiverse/build-windows.sh
# x64 with Debian's MinGW-w64. ARM64 (HOST=aarch64-w64-mingw32) with
# llvm-mingw, mounted at /llvm-mingw by the release workflow:
#   docker run ... -e HOST=aarch64-w64-mingw32 -v <llvm-mingw>:/llvm-mingw:ro ...
# Line editing comes from WinEditLine (BSD-3-Clause), an EditLine API for
# the Windows console, linked statically from MSYS2's mingw64 (x64) or
# clangarm64 (ARM64) package (pinned by sha256 below). Leaves ./advent.exe.
set -eu
HOST=${HOST:-x86_64-w64-mingw32}
case "$HOST" in
  aarch64-*)
    REPO=clangarm64
    WEL=mingw-w64-clang-aarch64-wineditline-2.208-1-any.pkg.tar.zst
    WEL_SHA256=5c3716e113766072758855f9a2f74f18165dce036e949e8a0e04c2766125fa5a
    PKGS=
    export PATH="/llvm-mingw/bin:$PATH" ;;
  *)
    REPO=mingw64
    WEL=mingw-w64-x86_64-wineditline-2.208-1-any.pkg.tar.zst
    WEL_SHA256=dfe7fab66632eececc73d84053eae2be8dd2146ecefe0fc2133277706084d7ea
    PKGS=gcc-mingw-w64-x86-64 ;;
esac
apt-get update -qq >/dev/null
apt-get install -y -qq --no-install-recommends $PKGS make \
  python3-yaml curl ca-certificates zstd >/dev/null
tmp=$(mktemp -d)
curl -fsSL "https://mirror.msys2.org/mingw/$REPO/$WEL" -o "$tmp/$WEL"
echo "$WEL_SHA256  $tmp/$WEL" | sha256sum -c -
tar --zstd -xf "$tmp/$WEL" -C "$tmp"
make clean >/dev/null 2>&1 || true
make CC=$HOST-gcc INC="-I$tmp/$REPO/include" \
  LIBS="$tmp/$REPO/lib/libedit.a" LDFLAGS=-static advent
mv advent advent.exe 2>/dev/null || true
$HOST-strip advent.exe
