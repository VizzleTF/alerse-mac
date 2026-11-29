#!/usr/bin/env bash
# Resumes an Alerse macOS build after build.sh stopped past patching.
set -eux
SDK=/Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk
ROOT=$(cd "$(dirname "$0")" && pwd)
SRC=$ROOT/ungoogled-chromium-macos/build/src
SHIMS=$(mktemp -d)
ln -s /opt/homebrew/bin/python3.13 $SHIMS/python3
export PATH=$SHIMS:/opt/homebrew/bin:$PATH SDKROOT=$SDK
cd $SRC
if ! grep -q selected_macos_sdk out/Default/args.gn; then
  mkdir -p out/Default/sdk
  ln -sfn $SDK out/Default/sdk/selected_macos_sdk
  echo 'mac_sdk_path = "//out/Default/sdk/selected_macos_sdk"' >> out/Default/args.gn
fi
[ -x third_party/rust-toolchain/bin/bindgen ] || ./tools/rust/build_bindgen.py --skip-test
# Alerse's translation library (build.py builds it), which chrome/BUILD.gn bundles
mkdir -p third_party/alerse_translate_kit
cp "$ROOT/translate_kit_build/alerse_translate_kit.dylib" third_party/alerse_translate_kit/
./out/Default/gn gen out/Default --fail-on-unused-args
ninja -C out/Default -j ${NINJA_JOBS:-10} chrome chromedriver
echo BUILD_DONE
