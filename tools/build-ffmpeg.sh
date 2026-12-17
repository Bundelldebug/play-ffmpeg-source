#!/bin/bash
# Play 9.5 A1D3: builds the Media3 FFmpeg audio decoder (decoder_ffmpeg) without Gradle.
# Run on Linux (or WSL). Produces, in <out>:
#   media3-decoder-ffmpeg-<v>.jar         the module's Java classes
#   jni/<abi>/libffmpegJNI.so             FFmpeg (audio decoders only, LGPL build) + the JNI wrapper
#   ffmpeg-src.tar.gz                     the exact FFmpeg source used (LGPL: offered with the binaries)
# Usage: tools/build-ffmpeg.sh <work dir> <out dir> <android.jar>
set -euo pipefail
WORK="$1"; OUT="$2"; ANDROID_JAR="$3"
MEDIA3=1.11.1
NDK_VER=r26b
FFMPEG_BRANCH=release/6.0
API=31   # = minSdk
ABIS=(arm64-v8a armeabi-v7a x86_64)
# Audio codecs Android phones often lack. AAC, MP3, FLAC, Opus and Vorbis stay on the device's decoders.
DECODERS=(ac3 eac3 dca truehd mlp mp3 alac)  # Media3 sends MPEG layer 1/2/3 all to "mp3"

mkdir -p "$WORK" "$OUT"
cd "$WORK"
[ -d android-ndk-$NDK_VER ] || { curl -sSLo ndk.zip https://dl.google.com/android/repository/android-ndk-$NDK_VER-linux.zip; unzip -q ndk.zip; rm ndk.zip; }
NDK="$WORK/android-ndk-$NDK_VER"
TC="$NDK/toolchains/llvm/prebuilt/linux-x86_64/bin"
[ -d media ] || { git clone -q --depth=1 --branch=$MEDIA3 --filter=blob:none --sparse https://github.com/androidx/media.git; (cd media && git sparse-checkout set libraries/decoder_ffmpeg); }
MOD="$WORK/media/libraries/decoder_ffmpeg/src/main"
FF="$MOD/jni/ffmpeg"
[ -d "$FF" ] || git clone -q --branch=$FFMPEG_BRANCH --depth=1 https://git.ffmpeg.org/ffmpeg.git "$FF"

OPTS="--target-os=android --enable-static --disable-shared --disable-doc --disable-programs --disable-everything
  --disable-avdevice --disable-avformat --disable-swscale --disable-postproc --disable-avfilter --disable-symver
  --enable-swresample --disable-v4l2-m2m --disable-vulkan --disable-network --disable-gpl --disable-nonfree"
for d in "${DECODERS[@]}"; do OPTS="$OPTS --enable-decoder=$d"; done

for ABI in "${ABIS[@]}"; do
  case $ABI in
    arm64-v8a)   ARCH=aarch64; CPU=armv8-a; PFX=aarch64-linux-android$API-; EXTRA=() ;;
    armeabi-v7a) ARCH=arm; CPU=armv7-a; PFX=armv7a-linux-androideabi$API-; EXTRA=(--extra-cflags="-march=armv7-a -mfloat-abi=softfp" --extra-ldflags="-Wl,--fix-cortex-a8") ;;
    x86_64)      ARCH=x86_64; CPU=x86-64; PFX=x86_64-linux-android$API-; EXTRA=(--disable-asm) ;;
  esac
  if [ ! -f "$FF/android-libs/$ABI/libavcodec.a" ]; then
    (cd "$FF" && ./configure --libdir=android-libs/$ABI --arch=$ARCH --cpu=$CPU --cross-prefix="$TC/$PFX" \
        --nm="$TC/llvm-nm" --ar="$TC/llvm-ar" --ranlib="$TC/llvm-ranlib" --strip="$TC/llvm-strip" "${EXTRA[@]}" $OPTS >/dev/null \
      && make -j"$(nproc)" >/dev/null && make install-libs >/dev/null && make clean >/dev/null)
  fi
  B="$WORK/jni-build/$ABI"
  cmake -S "$MOD/jni" -B "$B" -G Ninja -DCMAKE_TOOLCHAIN_FILE="$NDK/build/cmake/android.toolchain.cmake" \
    -DANDROID_ABI=$ABI -DANDROID_PLATFORM=android-$API -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_SHARED_LINKER_FLAGS="-Wl,-z,max-page-size=16384" >/dev/null
  cmake --build "$B" >/dev/null
  mkdir -p "$OUT/jni/$ABI"
  "$TC/llvm-strip" --strip-unneeded -o "$OUT/jni/$ABI/libffmpegJNI.so" "$B/libffmpegJNI.so"
  echo "$ABI: $(stat -c %s "$OUT/jni/$ABI/libffmpegJNI.so") bytes"
done

# Java classes of the module, compiled against Media3 from <toolchain>\media3 (classes.jar of each aar)
CLS="$WORK/ffmpeg-classes"; rm -rf "$CLS" "$WORK/aars"; mkdir -p "$CLS" "$WORK/aars"
CP="$ANDROID_JAR"
for a in "$OUT"/../media3-*.aar; do n=$(basename "$a" .aar); mkdir -p "$WORK/aars/$n"; unzip -q -o "$a" classes.jar -d "$WORK/aars/$n"; CP="$CP:$WORK/aars/$n/classes.jar"; done
for j in "$OUT"/../*.jar; do CP="$CP:$j"; done
# compile-only annotations used by the module's sources
for dep in androidx/annotation/annotation-jvm/1.8.0/annotation-jvm-1.8.0.jar \
           org/checkerframework/checker-qual/3.43.0/checker-qual-3.43.0.jar \
           com/google/errorprone/error_prone_annotations/2.28.0/error_prone_annotations-2.28.0.jar; do
  f="$WORK/$(basename $dep)"
  [ -f "$f" ] || curl -sSfLo "$f" "https://dl.google.com/dl/android/maven2/$dep" 2>/dev/null || curl -sSfLo "$f" "https://repo1.maven.org/maven2/$dep"
  CP="$CP:$f"
done
javac --release 11 -nowarn -encoding UTF-8 -cp "$CP" -d "$CLS" $(find "$MOD/java" -name '*.java')
(cd "$CLS" && jar cf "$OUT/media3-decoder-ffmpeg-$MEDIA3.jar" .)
(cd "$MOD/jni" && git -C ffmpeg log -1 --format=%H > ffmpeg-commit.txt && tar czf "$OUT/ffmpeg-src.tar.gz" --exclude=android-libs --exclude=.git ffmpeg ffmpeg-commit.txt)
echo done
