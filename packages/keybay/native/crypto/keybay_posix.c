/*
 * Portable POSIX fstat(2) helper for Keybay's descriptor-relative file
 * boundary. Compiled into libkeybay_crypto so Dart never needs architecture-
 * specific struct stat layouts or Linux /proc/self/fd workarounds, and every
 * POSIX platform (macOS, iOS, Linux, Android) enforces st_uid and st_nlink.
 */
#if !defined(__APPLE__)
#define _POSIX_C_SOURCE 200809L
#define _FILE_OFFSET_BITS 64
#endif

#include <errno.h>
#include <stddef.h>
#include <stdint.h>
#include <sys/stat.h>

#include "keybay_crypto.h"

int32_t keybay_posix_fstat(
    int32_t fd,
    int32_t *out_type,
    uint32_t *out_mode,
    int64_t *out_size,
    uint32_t *out_uid,
    uint64_t *out_nlink,
    int32_t *out_errno) {
  struct stat st;
  if (out_type == NULL || out_mode == NULL || out_size == NULL ||
      out_uid == NULL || out_nlink == NULL || out_errno == NULL) {
    return KEYBAY_CRYPTO_INVALID_INPUT;
  }
  *out_type = 0;
  *out_mode = 0;
  *out_size = 0;
  *out_uid = 0;
  *out_nlink = 0;
  *out_errno = 0;
  if (fstat((int)fd, &st) != 0) {
    *out_errno = errno;
    return KEYBAY_CRYPTO_OPERATION_FAILED;
  }
  if (S_ISREG(st.st_mode)) {
    *out_type = 1;
  } else if (S_ISDIR(st.st_mode)) {
    *out_type = 2;
  } else {
    *out_type = 0;
  }
  *out_mode = (uint32_t)(st.st_mode & 07777u);
  *out_size = (int64_t)st.st_size;
  *out_uid = (uint32_t)st.st_uid;
  *out_nlink = (uint64_t)st.st_nlink;
  *out_errno = 0;
  return KEYBAY_CRYPTO_OK;
}
