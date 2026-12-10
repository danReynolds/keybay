#!/usr/bin/env bash
# Compiles and executes Keybay's C99 native crypto and POSIX fstat test/fuzz
# suite under AddressSanitizer and UndefinedBehaviorSanitizer.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

crypto_dir="$PWD/packages/keybay/native/crypto"
stage="$(mktemp -d "${TMPDIR:-/tmp}/keybay-c-sanitizers.XXXXXX")"
trap 'rm -rf "$stage"' EXIT

cc_bin="${CC:-}"
if [[ -z "$cc_bin" ]]; then
  if [[ "$(uname -s)" == Darwin ]]; then
    cc_bin=clang
  else
    cc_bin=cc
  fi
fi

san_flags=(-O1 -g -fno-omit-frame-pointer -fsanitize=address,undefined -fno-sanitize-recover=all)

"$cc_bin" -std=c99 "${san_flags[@]}" -Wall -Wextra -Werror "-I$crypto_dir" \
  -c "$crypto_dir/keybay_crypto.c" -o "$stage/keybay_crypto.o"
"$cc_bin" -std=c99 "${san_flags[@]}" -Wall -Wextra -Werror "-I$crypto_dir" \
  -c "$crypto_dir/keybay_posix.c" -o "$stage/keybay_posix.o"
"$cc_bin" -std=c99 "${san_flags[@]}" "-I$crypto_dir" \
  -c "$crypto_dir/third_party/monocypher/monocypher.c" -o "$stage/monocypher.o"
"$cc_bin" -std=c99 "${san_flags[@]}" -Wall -Wextra -Werror "-I$crypto_dir" \
  -c "$crypto_dir/keybay_crypto_test.c" -o "$stage/keybay_crypto_test.o"

"$cc_bin" "${san_flags[@]}" \
  "$stage/keybay_crypto.o" "$stage/keybay_posix.o" "$stage/monocypher.o" \
  "$stage/keybay_crypto_test.o" \
  -o "$stage/keybay_crypto_test"

# LeakSanitizer is unavailable on macOS ASan builds; keep leak checks active on Linux.
if [[ "$(uname -s)" == Darwin ]]; then
  ASAN_OPTIONS="${ASAN_OPTIONS:-detect_leaks=0:abort_on_error=1}" \
    UBSAN_OPTIONS="${UBSAN_OPTIONS:-print_stacktrace=1:halt_on_error=1}" \
    "$stage/keybay_crypto_test"
  # Also verify the macOS native CLI launcher compiles cleanly under ASan/UBSan + -Werror.
  "$cc_bin" -std=c99 "${san_flags[@]}" -Wall -Wextra -Werror \
    "$PWD/tool/cli_macos_launcher.c" -o "$stage/cli_macos_launcher"
else
  ASAN_OPTIONS="${ASAN_OPTIONS:-detect_leaks=1:abort_on_error=1}" \
    UBSAN_OPTIONS="${UBSAN_OPTIONS:-print_stacktrace=1:halt_on_error=1}" \
    "$stage/keybay_crypto_test"
fi
