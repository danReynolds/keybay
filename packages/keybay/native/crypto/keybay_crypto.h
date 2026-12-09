#ifndef KEYBAY_CRYPTO_H
#define KEYBAY_CRYPTO_H

#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

#if defined(__GNUC__) || defined(__clang__)
#define KEYBAY_EXPORT __attribute__((visibility("default")))
#else
#define KEYBAY_EXPORT
#endif

#define KEYBAY_CRYPTO_OK 0
#define KEYBAY_CRYPTO_INVALID_INPUT 1
#define KEYBAY_CRYPTO_AUTH_FAILED 2
#define KEYBAY_CRYPTO_OPERATION_FAILED 3

#define KEYBAY_XWING_SEED_BYTES 32
#define KEYBAY_XWING_PK_BYTES 1216
#define KEYBAY_XWING_CT_BYTES 1120
#define KEYBAY_XWING_RAND_BYTES 64
#define KEYBAY_XWING_SS_BYTES 32

KEYBAY_EXPORT int32_t keybay_sha256(
    const uint8_t *data,
    size_t data_len,
    uint8_t *out);

KEYBAY_EXPORT int32_t keybay_hmac_sha256(
    const uint8_t *key,
    size_t key_len,
    const uint8_t *data,
    size_t data_len,
    uint8_t *out);

KEYBAY_EXPORT int32_t keybay_hkdf_sha256(
    const uint8_t *ikm,
    size_t ikm_len,
    const uint8_t *salt,
    size_t salt_len,
    const uint8_t *info,
    size_t info_len,
    uint8_t *out,
    size_t out_len);

KEYBAY_EXPORT int32_t keybay_xchacha20poly1305_seal(
    const uint8_t *key,
    const uint8_t *nonce,
    const uint8_t *aad,
    size_t aad_len,
    const uint8_t *plaintext,
    size_t plaintext_len,
    uint8_t *out_ct,
    uint8_t *out_tag);

KEYBAY_EXPORT int32_t keybay_xchacha20poly1305_open(
    const uint8_t *key,
    const uint8_t *nonce,
    const uint8_t *aad,
    size_t aad_len,
    const uint8_t *ciphertext,
    size_t ciphertext_len,
    const uint8_t *tag,
    uint8_t *out_pt);

KEYBAY_EXPORT int32_t keybay_chacha20poly1305_seal(
    const uint8_t *key,
    const uint8_t *nonce,
    const uint8_t *aad,
    size_t aad_len,
    const uint8_t *plaintext,
    size_t plaintext_len,
    uint8_t *out_ct,
    uint8_t *out_tag);

KEYBAY_EXPORT int32_t keybay_chacha20poly1305_open(
    const uint8_t *key,
    const uint8_t *nonce,
    const uint8_t *aad,
    size_t aad_len,
    const uint8_t *ciphertext,
    size_t ciphertext_len,
    const uint8_t *tag,
    uint8_t *out_pt);

KEYBAY_EXPORT int32_t keybay_argon2id(
    const uint8_t *password,
    size_t password_len,
    const uint8_t *salt,
    size_t salt_len,
    uint32_t m_cost_kib,
    uint32_t t_cost,
    uint32_t p_cost,
    uint8_t *out,
    size_t out_len);

KEYBAY_EXPORT int32_t keybay_x25519_public_key(
    const uint8_t *private_key,
    uint8_t *out_public_key);

KEYBAY_EXPORT int32_t keybay_x25519_shared_secret(
    const uint8_t *private_key,
    const uint8_t *public_key,
    uint8_t *out_shared);

KEYBAY_EXPORT int32_t keybay_xwing_public_key(
    const uint8_t *seed,
    uint8_t *out_public_key);

KEYBAY_EXPORT int32_t keybay_xwing_encaps_deterministic(
    const uint8_t *public_key,
    const uint8_t *eseed,
    uint8_t *out_ct,
    uint8_t *out_ss);

KEYBAY_EXPORT int32_t keybay_xwing_decaps(
    const uint8_t *seed,
    const uint8_t *ciphertext,
    uint8_t *out_ss);

KEYBAY_EXPORT void keybay_wipe(void *ptr, size_t len);

/* Portable POSIX fstat(2) helper: out_type is 1=regular file, 2=dir, 0=other. */
KEYBAY_EXPORT int32_t keybay_posix_fstat(
    int32_t fd,
    int32_t *out_type,
    uint32_t *out_mode,
    int64_t *out_size,
    uint32_t *out_uid,
    uint64_t *out_nlink,
    int32_t *out_errno);

#ifdef __cplusplus
}
#endif

#endif /* KEYBAY_CRYPTO_H */
