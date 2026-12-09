#!/usr/bin/env bash
# Builds libkeybay_crypto (C99: mlkem-native v2.1.0 + Monocypher 4.0.3 + SHA-256)
# into the requested output directory for manual sibling-library CLI bundles.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
[[ $# == 1 ]] || { echo "usage: $0 OUTPUT_DIRECTORY" >&2; exit 2; }
output="$1"
mkdir -p "$output"
output="$(cd "$output" && pwd)"
crypto_dir="$PWD/packages/keybay/native/crypto"
stage="$(mktemp -d "${TMPDIR:-/tmp}/keybay-crypto-build.XXXXXX")"
trap 'rm -rf "$stage"' EXIT

cc_bin="${CC:-}"
if [[ -z "$cc_bin" ]]; then
  if [[ "$(uname -s)" == Darwin ]]; then
    cc_bin=clang
  else
    cc_bin=cc
  fi
fi

extra_cflags=(-fstack-protector-strong)
if [[ "$(uname -s)" == Linux ]]; then
  extra_cflags+=(-U_FORTIFY_SOURCE -D_FORTIFY_SOURCE=2)
fi

"$cc_bin" -std=c99 -O2 -fPIC "${extra_cflags[@]}" -fvisibility=hidden -ffunction-sections -fdata-sections \
  -Wall -Wextra -Werror "-I$crypto_dir" \
  -c "$crypto_dir/keybay_crypto.c" -o "$stage/keybay_crypto.o"
"$cc_bin" -std=c99 -O2 -fPIC "${extra_cflags[@]}" -fvisibility=hidden -ffunction-sections -fdata-sections \
  -Wall -Wextra -Werror "-I$crypto_dir" \
  -c "$crypto_dir/keybay_posix.c" -o "$stage/keybay_posix.o"
"$cc_bin" -std=c99 -O2 -fPIC "${extra_cflags[@]}" -fvisibility=hidden -ffunction-sections -fdata-sections \
  "-I$crypto_dir" \
  -c "$crypto_dir/third_party/monocypher/monocypher.c" -o "$stage/monocypher.o"

case "$(uname -s)" in
  Darwin)
    "$cc_bin" -dynamiclib -Wl,-dead_strip \
      -Wl,-exported_symbol,_keybay_* \
      -Wl,-headerpad_max_install_names \
      -Wl,-install_name,@rpath/libkeybay_crypto.dylib \
      "$stage/keybay_crypto.o" "$stage/keybay_posix.o" "$stage/monocypher.o" \
      -o "$output/libkeybay_crypto.dylib"
    ;;
  Linux)
    "$cc_bin" -shared -Wl,--gc-sections -Wl,-z,nodelete \
      -Wl,-z,relro,-z,now -Wl,-z,noexecstack \
      -Wl,-soname,libkeybay_crypto.so \
      "$stage/keybay_crypto.o" "$stage/keybay_posix.o" "$stage/monocypher.o" \
      -o "$output/libkeybay_crypto.so"
    ;;
  *)
    echo "Unsupported host OS for keybay_crypto build: $(uname -s)" >&2
    exit 69
    ;;
esac
