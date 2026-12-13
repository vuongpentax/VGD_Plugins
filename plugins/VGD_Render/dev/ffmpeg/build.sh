#!/usr/bin/env bash
# Dựng ffmpeg tối giản (LGPL) chỉ để ghép chuỗi ảnh PNG thành MP4 H.264, dùng bộ mã hóa của hệ điều hành:
#   win        -> ffmpeg.exe (x86_64), mã hóa h264_mf (Windows Media Foundation). Dựng chéo trên Linux bằng mingw-w64.
#   mac-arm64  -> ffmpeg (arm64), mã hóa h264_videotoolbox. Dựng trên macOS.
#   mac-x86_64 -> ffmpeg (x86_64), mã hóa h264_videotoolbox. Dựng trên macOS.
# Dùng: bash dev/ffmpeg/build.sh <win|mac-arm64|mac-x86_64> <thư mục ra>
# Bản Windows liên kết kiểu cửa sổ (-mwindows): chạy từ SketchUp không bật cửa sổ đen. Không có x264, không có thư viện ngoài (trừ zlib), không có mạng: giấy phép LGPL 2.1 trở lên.
set -euo pipefail

FFMPEG_VERSION=7.1.1
TARGET=${1:?thiếu đích: win | mac-arm64 | mac-x86_64}
OUT=$(mkdir -p "${2:?thiếu thư mục ra}" && cd "$2" && pwd)
WORK=$(mktemp -d)
cd "$WORK"
curl -fsSL -o ffmpeg.tar.xz "https://ffmpeg.org/releases/ffmpeg-${FFMPEG_VERSION}.tar.xz"
tar xf ffmpeg.tar.xz
mkdir build && cd build

COMMON=(
  --disable-everything --disable-autodetect --disable-network --disable-doc --disable-debug
  --disable-ffplay --disable-ffprobe --disable-avdevice --enable-small
  --enable-protocol=file,pipe
  --enable-demuxer=image2,image2pipe
  --enable-decoder=png,mjpeg
  --enable-parser=png,mjpeg
  --enable-muxer=mp4
  --enable-filter=scale,format,fps,null,pad,crop
  --enable-swscale --enable-swresample --enable-zlib
)

case "$TARGET" in
  win)
    ../ffmpeg-${FFMPEG_VERSION}/configure "${COMMON[@]}" \
      --enable-cross-compile --cross-prefix=x86_64-w64-mingw32- --arch=x86_64 --target-os=mingw32 \
      --enable-mediafoundation --enable-w32threads --enable-encoder=h264_mf \
      --enable-lto --extra-cflags=-Os --extra-ldflags="-static -mwindows"
    BIN=ffmpeg.exe
    ;;
  mac-arm64|mac-x86_64)
    ARCH=${TARGET#mac-}
    MIN=11.0
    [ "$ARCH" = x86_64 ] && MIN=10.15
    ../ffmpeg-${FFMPEG_VERSION}/configure "${COMMON[@]}" \
      --enable-cross-compile --arch="$ARCH" --target-os=darwin $([ "$ARCH" = x86_64 ] && echo --disable-x86asm) \
      --enable-videotoolbox --enable-encoder=h264_videotoolbox \
      --extra-cflags="-arch $ARCH -mmacosx-version-min=$MIN -Os" \
      --extra-ldflags="-arch $ARCH -mmacosx-version-min=$MIN"
    BIN=ffmpeg
    ;;
  *) echo "đích lạ: $TARGET" >&2; exit 2 ;;
esac

make -j"$(getconf _NPROCESSORS_ONLN)"
cp "$BIN" "$OUT/$BIN"
if [ "$TARGET" = win ]; then x86_64-w64-mingw32-strip "$OUT/$BIN" || true; else strip -x "$OUT/$BIN" || true; fi
ls -l "$OUT/$BIN"
