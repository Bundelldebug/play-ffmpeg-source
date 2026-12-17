# FFmpeg source for the Play video player

This repository holds the source code of the FFmpeg build inside **Play**, an Android video player by Book Project. It is published to meet the GNU Lesser General Public License 2.1 that FFmpeg is distributed under. The Play app's own code is not here.

## What is in the app

Play contains `lib/<abi>/libffmpegJNI.so` for `arm64-v8a`, `armeabi-v7a` and `x86_64`. Each one is:

- **FFmpeg 6.0** (branch `release/6.0`, commit `573f2b81ebd97da81def2ba762e81b0328547004`), unmodified, LGPL 2.1, built as static `libavcodec`, `libavutil` and `libswresample`.
  - Configured with `--disable-gpl --disable-nonfree` and only these decoders: `ac3 eac3 dca truehd mlp mp3 alac`.
- The JNI wrapper from **AndroidX Media3 1.11.1** `decoder_ffmpeg` (`jni/ffmpeg_jni.cc`, `jni/CMakeLists.txt`), Apache License 2.0.

## Where the source is

| What | Where |
|---|---|
| FFmpeg source, exactly as built | `ffmpeg-src.tar.gz` in this repository's [Releases](../../releases) |
| JNI wrapper and its CMake file | [`jni/`](jni) (copied from [androidx/media 1.11.1](https://github.com/androidx/media/tree/1.11.1/libraries/decoder_ffmpeg/src/main/jni)) |
| Build script | [`tools/build-ffmpeg.sh`](tools/build-ffmpeg.sh) |
| License texts | [`COPYING.LGPLv2.1`](COPYING.LGPLv2.1), [`jni/LICENSE-media3-apache-2.0`](jni/LICENSE-media3-apache-2.0) |

## Rebuilding or replacing the library

On Linux (or WSL) with `git`, `curl`, `unzip`, `make`, `cmake`, `ninja`, `nasm` and JDK 21:

```bash
tools/build-ffmpeg.sh <work dir> <out dir> <path to android.jar>
```

The script downloads Android NDK r26b, FFmpeg `release/6.0` and Media3 `1.11.1`, then writes `jni/<abi>/libffmpegJNI.so` to `<out dir>`. To use a modified FFmpeg, change the source in `<work dir>/media/libraries/decoder_ffmpeg/src/main/jni/ffmpeg` and run the script again. The result can replace `lib/<abi>/libffmpegJNI.so` in the APK, which then has to be signed again.

## Patents

The software license above is separate from patent licensing for the Dolby (AC-3, E-AC-3, TrueHD) and DTS formats.

## Contact

Questions about this source: open an issue in this repository.

---

# 플레이 동영상 플레이어에 들어 있는 FFmpeg 소스

Book Project의 안드로이드 동영상 플레이어 **플레이**에 들어 있는 FFmpeg의 소스입니다. FFmpeg의 라이선스(GNU LGPL 2.1)를 지키기 위해 공개합니다. 플레이 앱 자체의 코드는 여기에 없습니다.

- 앱 안의 `lib/<abi>/libffmpegJNI.so` = **FFmpeg 6.0**(수정 없음, LGPL 2.1, GPL·nonfree 끔, 디코더 `ac3 eac3 dca truehd mlp mp3 alac`만) + **AndroidX Media3 1.11.1**의 JNI 래퍼(Apache 2.0).
- FFmpeg 소스는 [Releases](../../releases)의 `ffmpeg-src.tar.gz`, JNI 래퍼는 [`jni/`](jni), 빌드 스크립트는 [`tools/build-ffmpeg.sh`](tools/build-ffmpeg.sh)에 있습니다.
- 바꾼 FFmpeg로 다시 빌드해 APK의 `libffmpegJNI.so`를 바꿔 넣을 수 있습니다(바꾼 APK는 다시 서명해야 함).
- Dolby·DTS 형식의 특허 사용 허락은 위 소프트웨어 라이선스와 별개입니다.

## Privacy policy / 개인정보처리방침

https://bundelldebug.github.io/play-ffmpeg-source/privacy.html
