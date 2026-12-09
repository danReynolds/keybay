/*
 * Native constant-time C99 cryptographic boundary for Keybay.
 *
 * Composes two zero-dependency upstream C libraries:
 *   - pq-code-package/mlkem-native v2.1.0 (CBMC-verified FIPS 203 ML-KEM-768 + FIPS 202)
 *   - LoupVaillant/Monocypher 4.0.3 (XChaCha20-Poly1305, ChaCha20-Poly1305,
 *     X25519, Argon2id, crypto_wipe, crypto_verify32)
 * plus a constant-time FIPS 180-4 SHA-256 / RFC 2104 HMAC / RFC 5869 HKDF
 * and the draft-connolly-cfrg-xwing-kem X-Wing hybrid combiner.
 *
 * Every public entry point validates pointer nullability, length bounds, and
 * non-overlapping output ranges before touching memory, and wipes all
 * sensitive stack and heap working buffers via crypto_wipe before returning.
 */

#include "keybay_crypto.h"

#include <stdlib.h>
#include <string.h>

#include "third_party/monocypher/monocypher.h"

/* Single-CU portable C90 ML-KEM-768 + FIPS 202 (SHA3-256 / SHAKE256). */
#define MLK_CONFIG_FILE "mlkem_config.h"
#include "third_party/mlkem-native/mlkem_native.h"
enum { KB_MLK_ERR_INVALID_PK = MLK_ERR_INVALID_PK };
#include "third_party/mlkem-native/mlkem_native.c"

/*
 * Note: mlkem_native.c #undefs internal macros at the end of its single-CU
 * file, while the static symbols keybay_mlk_keypair_derand,
 * keybay_mlk_enc_derand, keybay_mlk_dec, keybay_mlk_shake256, and
 * keybay_mlk_sha3_256 remain in scope in this translation unit.
 */

#define KEYBAY_MAX_BUFFER_BYTES ((size_t)(64u * 1024u * 1024u))
#define KEYBAY_MAX_ARGON_MEMORY_KIB 262144u /* 256 MiB */
#define KEYBAY_MAX_ARGON_ITERATIONS 10u
#define KEYBAY_MAX_ARGON_PARALLELISM 4u

typedef struct {
  const uint8_t *ptr;
  size_t len;
} kb_in_range;

typedef struct {
  uint8_t *ptr;
  size_t len;
} kb_out_range;

static int kb_ranges_overlap(
    const void *a_ptr, size_t a_len, const void *b_ptr, size_t b_len) {
  uintptr_t a_start, b_start, a_end, b_end;
  if (a_len == 0 || b_len == 0) {
    return 0;
  }
  a_start = (uintptr_t)a_ptr;
  b_start = (uintptr_t)b_ptr;
  if (a_len > (size_t)(UINTPTR_MAX - a_start) ||
      b_len > (size_t)(UINTPTR_MAX - b_start)) {
    return 1;
  }
  a_end = a_start + a_len;
  b_end = b_start + b_len;
  return (a_start < b_end) && (b_start < a_end);
}

static int kb_any_overlap(
    const kb_in_range *inputs,
    size_t n_in,
    const kb_out_range *outputs,
    size_t n_out) {
  size_t i, j;
  for (i = 0; i < n_out; i++) {
    for (j = 0; j < n_in; j++) {
      if (kb_ranges_overlap(
              outputs[i].ptr, outputs[i].len, inputs[j].ptr, inputs[j].len)) {
        return 1;
      }
    }
    for (j = i + 1; j < n_out; j++) {
      if (kb_ranges_overlap(
              outputs[i].ptr, outputs[i].len, outputs[j].ptr, outputs[j].len)) {
        return 1;
      }
    }
  }
  return 0;
}

static int kb_valid_buf(const void *ptr, size_t len) {
  if (len > KEYBAY_MAX_BUFFER_BYTES) {
    return 0;
  }
  if (len > 0 && ptr == NULL) {
    return 0;
  }
  return 1;
}

/* ========================================================================== */
/* FIPS 180-4 SHA-256, RFC 2104 HMAC-SHA256, RFC 5869 HKDF-SHA256             */
/* ========================================================================== */

typedef struct {
  uint32_t state[8];
  uint64_t total_len;
  uint8_t buf[64];
  size_t buf_len;
} kb_sha256_ctx;

static const uint32_t kb_sha256_k[64] = {
    0x428a2f98u, 0x71374491u, 0xb5c0fbcfu, 0xe9b5dba5u,
    0x3956c25bu, 0x59f111f1u, 0x923f82a4u, 0xab1c5ed5u,
    0xd807aa98u, 0x12835b01u, 0x243185beu, 0x550c7dc3u,
    0x72be5d74u, 0x80deb1feu, 0x9bdc06a7u, 0xc19bf174u,
    0xe49b69c1u, 0xefbe4786u, 0x0fc19dc6u, 0x240ca1ccu,
    0x2de92c6fu, 0x4a7484aau, 0x5cb0a9dcu, 0x76f988dau,
    0x983e5152u, 0xa831c66du, 0xb00327c8u, 0xbf597fc7u,
    0xc6e00bf3u, 0xd5a79147u, 0x06ca6351u, 0x14292967u,
    0x27b70a85u, 0x2e1b2138u, 0x4d2c6dfcu, 0x53380d13u,
    0x650a7354u, 0x766a0abbu, 0x81c2c92eu, 0x92722c85u,
    0xa2bfe8a1u, 0xa81a664bu, 0xc24b8b70u, 0xc76c51a3u,
    0xd192e819u, 0xd6990624u, 0xf40e3585u, 0x106aa070u,
    0x19a4c116u, 0x1e376c08u, 0x2748774cu, 0x34b0bcb5u,
    0x391c0cb3u, 0x4ed8aa4au, 0x5b9cca4fu, 0x682e6ff3u,
    0x748f82eeu, 0x78a5636fu, 0x84c87814u, 0x8cc70208u,
    0x90befffau, 0xa4506cebu, 0xbef9a3f7u, 0xc67178f2u,
};

static uint32_t kb_rotr32(uint32_t x, unsigned int n) {
  return (x >> n) | (x << (32u - n));
}

static uint32_t kb_load_be32(const uint8_t p[4]) {
  return ((uint32_t)p[0] << 24) | ((uint32_t)p[1] << 16) |
         ((uint32_t)p[2] << 8) | (uint32_t)p[3];
}

static void kb_store_be32(uint8_t p[4], uint32_t v) {
  p[0] = (uint8_t)(v >> 24);
  p[1] = (uint8_t)(v >> 16);
  p[2] = (uint8_t)(v >> 8);
  p[3] = (uint8_t)v;
}

static void kb_sha256_compress(uint32_t state[8], const uint8_t block[64]) {
  uint32_t w[64];
  uint32_t a, b, c, d, e, f, g, h;
  int i;

  for (i = 0; i < 16; i++) {
    w[i] = kb_load_be32(block + (size_t)(i * 4));
  }
  for (i = 16; i < 64; i++) {
    uint32_t s0 = kb_rotr32(w[i - 15], 7) ^ kb_rotr32(w[i - 15], 18) ^
                  (w[i - 15] >> 3);
    uint32_t s1 = kb_rotr32(w[i - 2], 17) ^ kb_rotr32(w[i - 2], 19) ^
                  (w[i - 2] >> 10);
    w[i] = w[i - 16] + s0 + w[i - 7] + s1;
  }

  a = state[0];
  b = state[1];
  c = state[2];
  d = state[3];
  e = state[4];
  f = state[5];
  g = state[6];
  h = state[7];

  for (i = 0; i < 64; i++) {
    uint32_t S1 = kb_rotr32(e, 6) ^ kb_rotr32(e, 11) ^ kb_rotr32(e, 25);
    uint32_t ch = (e & f) ^ ((~e) & g);
    uint32_t temp1 = h + S1 + ch + kb_sha256_k[i] + w[i];
    uint32_t S0 = kb_rotr32(a, 2) ^ kb_rotr32(a, 13) ^ kb_rotr32(a, 22);
    uint32_t maj = (a & b) ^ (a & c) ^ (b & c);
    uint32_t temp2 = S0 + maj;

    h = g;
    g = f;
    f = e;
    e = d + temp1;
    d = c;
    c = b;
    b = a;
    a = temp1 + temp2;
  }

  state[0] += a;
  state[1] += b;
  state[2] += c;
  state[3] += d;
  state[4] += e;
  state[5] += f;
  state[6] += g;
  state[7] += h;

  crypto_wipe(w, sizeof(w));
}

static void kb_sha256_init(kb_sha256_ctx *ctx) {
  ctx->state[0] = 0x6a09e667u;
  ctx->state[1] = 0xbb67ae85u;
  ctx->state[2] = 0x3c6ef372u;
  ctx->state[3] = 0xa54ff53au;
  ctx->state[4] = 0x510e527fu;
  ctx->state[5] = 0x9b05688cu;
  ctx->state[6] = 0x1f83d9abu;
  ctx->state[7] = 0x5be0cd19u;
  ctx->total_len = 0;
  ctx->buf_len = 0;
}

static void kb_sha256_update(
    kb_sha256_ctx *ctx, const uint8_t *data, size_t len) {
  if (len == 0) {
    return;
  }
  ctx->total_len += (uint64_t)len;
  if (ctx->buf_len > 0) {
    size_t take = 64u - ctx->buf_len;
    if (take > len) {
      take = len;
    }
    memcpy(ctx->buf + ctx->buf_len, data, take);
    ctx->buf_len += take;
    data += take;
    len -= take;
    if (ctx->buf_len == 64u) {
      kb_sha256_compress(ctx->state, ctx->buf);
      ctx->buf_len = 0;
    }
  }
  while (len >= 64u) {
    kb_sha256_compress(ctx->state, data);
    data += 64u;
    len -= 64u;
  }
  if (len > 0) {
    memcpy(ctx->buf, data, len);
    ctx->buf_len = len;
  }
}

static void kb_sha256_final(kb_sha256_ctx *ctx, uint8_t out[32]) {
  uint64_t bits = ctx->total_len * 8u;
  int i;

  ctx->buf[ctx->buf_len++] = 0x80u;
  if (ctx->buf_len > 56u) {
    if (ctx->buf_len < 64u) {
      memset(ctx->buf + ctx->buf_len, 0, 64u - ctx->buf_len);
    }
    kb_sha256_compress(ctx->state, ctx->buf);
    ctx->buf_len = 0;
  }
  if (ctx->buf_len < 56u) {
    memset(ctx->buf + ctx->buf_len, 0, 56u - ctx->buf_len);
  }
  for (i = 0; i < 8; i++) {
    ctx->buf[56 + i] = (uint8_t)(bits >> (56 - i * 8));
  }
  kb_sha256_compress(ctx->state, ctx->buf);
  for (i = 0; i < 8; i++) {
    kb_store_be32(out + (size_t)(i * 4), ctx->state[i]);
  }
  crypto_wipe(ctx, sizeof(*ctx));
}

static void kb_hmac_sha256_internal(
    const uint8_t *key,
    size_t key_len,
    const uint8_t *data,
    size_t data_len,
    uint8_t out[32]) {
  uint8_t k_block[64];
  uint8_t pad[64];
  uint8_t inner_hash[32];
  kb_sha256_ctx ctx;
  size_t i;

  memset(k_block, 0, sizeof(k_block));
  if (key_len > 64u) {
    kb_sha256_init(&ctx);
    kb_sha256_update(&ctx, key, key_len);
    kb_sha256_final(&ctx, k_block);
  } else if (key_len > 0) {
    memcpy(k_block, key, key_len);
  }

  for (i = 0; i < 64u; i++) {
    pad[i] = (uint8_t)(k_block[i] ^ 0x36u);
  }
  kb_sha256_init(&ctx);
  kb_sha256_update(&ctx, pad, 64u);
  kb_sha256_update(&ctx, data, data_len);
  kb_sha256_final(&ctx, inner_hash);

  for (i = 0; i < 64u; i++) {
    pad[i] = (uint8_t)(k_block[i] ^ 0x5cu);
  }
  kb_sha256_init(&ctx);
  kb_sha256_update(&ctx, pad, 64u);
  kb_sha256_update(&ctx, inner_hash, 32u);
  kb_sha256_final(&ctx, out);

  crypto_wipe(k_block, sizeof(k_block));
  crypto_wipe(pad, sizeof(pad));
  crypto_wipe(inner_hash, sizeof(inner_hash));
}

/* ========================================================================== */
/* Public C-ABI Entry Points                                                  */
/* ========================================================================== */

KEYBAY_EXPORT int32_t keybay_sha256(
    const uint8_t *data, size_t data_len, uint8_t *out) {
  kb_sha256_ctx ctx;
  kb_in_range ins[1];
  kb_out_range outs[1];

  if (!kb_valid_buf(data, data_len) || out == NULL) {
    return KEYBAY_CRYPTO_INVALID_INPUT;
  }
  ins[0].ptr = data;
  ins[0].len = data_len;
  outs[0].ptr = out;
  outs[0].len = 32u;
  if (kb_any_overlap(ins, 1, outs, 1)) {
    return KEYBAY_CRYPTO_INVALID_INPUT;
  }

  kb_sha256_init(&ctx);
  kb_sha256_update(&ctx, data, data_len);
  kb_sha256_final(&ctx, out);
  return KEYBAY_CRYPTO_OK;
}

KEYBAY_EXPORT int32_t keybay_hmac_sha256(
    const uint8_t *key,
    size_t key_len,
    const uint8_t *data,
    size_t data_len,
    uint8_t *out) {
  kb_in_range ins[2];
  kb_out_range outs[1];

  if (!kb_valid_buf(key, key_len) || !kb_valid_buf(data, data_len) ||
      out == NULL) {
    return KEYBAY_CRYPTO_INVALID_INPUT;
  }
  ins[0].ptr = key;
  ins[0].len = key_len;
  ins[1].ptr = data;
  ins[1].len = data_len;
  outs[0].ptr = out;
  outs[0].len = 32u;
  if (kb_any_overlap(ins, 2, outs, 1)) {
    return KEYBAY_CRYPTO_INVALID_INPUT;
  }

  kb_hmac_sha256_internal(key, key_len, data, data_len, out);
  return KEYBAY_CRYPTO_OK;
}

KEYBAY_EXPORT int32_t keybay_hkdf_sha256(
    const uint8_t *ikm,
    size_t ikm_len,
    const uint8_t *salt,
    size_t salt_len,
    const uint8_t *info,
    size_t info_len,
    uint8_t *out,
    size_t out_len) {
  uint8_t zero_salt[32];
  uint8_t prk[32];
  uint8_t t[32];
  uint8_t k_pad[64];
  kb_in_range ins[3];
  kb_out_range outs[1];
  size_t n_blocks, block_idx, offset = 0;

  if (out_len == 0 || out_len > 255u * 32u || out == NULL ||
      !kb_valid_buf(ikm, ikm_len) || !kb_valid_buf(salt, salt_len) ||
      !kb_valid_buf(info, info_len)) {
    return KEYBAY_CRYPTO_INVALID_INPUT;
  }
  ins[0].ptr = ikm;
  ins[0].len = ikm_len;
  ins[1].ptr = salt;
  ins[1].len = salt_len;
  ins[2].ptr = info;
  ins[2].len = info_len;
  outs[0].ptr = out;
  outs[0].len = out_len;
  if (kb_any_overlap(ins, 3, outs, 1)) {
    return KEYBAY_CRYPTO_INVALID_INPUT;
  }

  /* RFC 5869 Extract */
  memset(zero_salt, 0, sizeof(zero_salt));
  if (salt_len == 0) {
    kb_hmac_sha256_internal(zero_salt, sizeof(zero_salt), ikm, ikm_len, prk);
  } else {
    kb_hmac_sha256_internal(salt, salt_len, ikm, ikm_len, prk);
  }

  /* RFC 5869 Expand */
  n_blocks = (out_len + 31u) / 32u;
  for (block_idx = 1; block_idx <= n_blocks; block_idx++) {
    uint8_t inner_hash[32];
    uint8_t ctr = (uint8_t)block_idx;
    kb_sha256_ctx ctx;
    size_t i, copy_len;

    memset(k_pad, 0, sizeof(k_pad));
    memcpy(k_pad, prk, 32u);
    for (i = 0; i < 64u; i++) {
      k_pad[i] ^= 0x36u;
    }
    kb_sha256_init(&ctx);
    kb_sha256_update(&ctx, k_pad, 64u);
    if (block_idx > 1) {
      kb_sha256_update(&ctx, t, 32u);
    }
    kb_sha256_update(&ctx, info, info_len);
    kb_sha256_update(&ctx, &ctr, 1u);
    kb_sha256_final(&ctx, inner_hash);

    memset(k_pad, 0, sizeof(k_pad));
    memcpy(k_pad, prk, 32u);
    for (i = 0; i < 64u; i++) {
      k_pad[i] ^= 0x5cu;
    }
    kb_sha256_init(&ctx);
    kb_sha256_update(&ctx, k_pad, 64u);
    kb_sha256_update(&ctx, inner_hash, 32u);
    kb_sha256_final(&ctx, t);
    crypto_wipe(inner_hash, sizeof(inner_hash));

    copy_len = out_len - offset;
    if (copy_len > 32u) {
      copy_len = 32u;
    }
    memcpy(out + offset, t, copy_len);
    offset += copy_len;
  }

  crypto_wipe(prk, sizeof(prk));
  crypto_wipe(t, sizeof(t));
  crypto_wipe(k_pad, sizeof(k_pad));
  return KEYBAY_CRYPTO_OK;
}

KEYBAY_EXPORT int32_t keybay_xchacha20poly1305_seal(
    const uint8_t *key,
    const uint8_t *nonce,
    const uint8_t *aad,
    size_t aad_len,
    const uint8_t *plaintext,
    size_t plaintext_len,
    uint8_t *out_ct,
    uint8_t *out_tag) {
  kb_in_range ins[4];
  kb_out_range outs[2];

  if (key == NULL || nonce == NULL || out_tag == NULL ||
      !kb_valid_buf(aad, aad_len) ||
      !kb_valid_buf(plaintext, plaintext_len) ||
      !kb_valid_buf(out_ct, plaintext_len)) {
    return KEYBAY_CRYPTO_INVALID_INPUT;
  }
  ins[0].ptr = key;
  ins[0].len = 32u;
  ins[1].ptr = nonce;
  ins[1].len = 24u;
  ins[2].ptr = aad;
  ins[2].len = aad_len;
  ins[3].ptr = plaintext;
  ins[3].len = plaintext_len;
  outs[0].ptr = out_ct;
  outs[0].len = plaintext_len;
  outs[1].ptr = out_tag;
  outs[1].len = 16u;
  if (kb_any_overlap(ins, 4, outs, 2)) {
    return KEYBAY_CRYPTO_INVALID_INPUT;
  }

  crypto_aead_lock(
      out_ct, out_tag, key, nonce, aad, aad_len, plaintext, plaintext_len);
  return KEYBAY_CRYPTO_OK;
}

KEYBAY_EXPORT int32_t keybay_xchacha20poly1305_open(
    const uint8_t *key,
    const uint8_t *nonce,
    const uint8_t *aad,
    size_t aad_len,
    const uint8_t *ciphertext,
    size_t ciphertext_len,
    const uint8_t *tag,
    uint8_t *out_pt) {
  kb_in_range ins[5];
  kb_out_range outs[1];
  int rc;

  if (key == NULL || nonce == NULL || tag == NULL ||
      !kb_valid_buf(aad, aad_len) ||
      !kb_valid_buf(ciphertext, ciphertext_len) ||
      !kb_valid_buf(out_pt, ciphertext_len)) {
    return KEYBAY_CRYPTO_INVALID_INPUT;
  }
  ins[0].ptr = key;
  ins[0].len = 32u;
  ins[1].ptr = nonce;
  ins[1].len = 24u;
  ins[2].ptr = aad;
  ins[2].len = aad_len;
  ins[3].ptr = ciphertext;
  ins[3].len = ciphertext_len;
  ins[4].ptr = tag;
  ins[4].len = 16u;
  outs[0].ptr = out_pt;
  outs[0].len = ciphertext_len;
  if (kb_any_overlap(ins, 5, outs, 1)) {
    return KEYBAY_CRYPTO_INVALID_INPUT;
  }

  rc = crypto_aead_unlock(
      out_pt, tag, key, nonce, aad, aad_len, ciphertext, ciphertext_len);
  if (rc != 0) {
    if (ciphertext_len > 0) {
      crypto_wipe(out_pt, ciphertext_len);
    }
    return KEYBAY_CRYPTO_AUTH_FAILED;
  }
  return KEYBAY_CRYPTO_OK;
}

KEYBAY_EXPORT int32_t keybay_chacha20poly1305_seal(
    const uint8_t *key,
    const uint8_t *nonce,
    const uint8_t *aad,
    size_t aad_len,
    const uint8_t *plaintext,
    size_t plaintext_len,
    uint8_t *out_ct,
    uint8_t *out_tag) {
  crypto_aead_ctx ctx;
  kb_in_range ins[4];
  kb_out_range outs[2];

  if (key == NULL || nonce == NULL || out_tag == NULL ||
      !kb_valid_buf(aad, aad_len) ||
      !kb_valid_buf(plaintext, plaintext_len) ||
      !kb_valid_buf(out_ct, plaintext_len)) {
    return KEYBAY_CRYPTO_INVALID_INPUT;
  }
  ins[0].ptr = key;
  ins[0].len = 32u;
  ins[1].ptr = nonce;
  ins[1].len = 12u;
  ins[2].ptr = aad;
  ins[2].len = aad_len;
  ins[3].ptr = plaintext;
  ins[3].len = plaintext_len;
  outs[0].ptr = out_ct;
  outs[0].len = plaintext_len;
  outs[1].ptr = out_tag;
  outs[1].len = 16u;
  if (kb_any_overlap(ins, 4, outs, 2)) {
    return KEYBAY_CRYPTO_INVALID_INPUT;
  }

  crypto_aead_init_ietf(&ctx, key, nonce);
  crypto_aead_write(&ctx, out_ct, out_tag, aad, aad_len, plaintext, plaintext_len);
  crypto_wipe(&ctx, sizeof(ctx));
  return KEYBAY_CRYPTO_OK;
}

KEYBAY_EXPORT int32_t keybay_chacha20poly1305_open(
    const uint8_t *key,
    const uint8_t *nonce,
    const uint8_t *aad,
    size_t aad_len,
    const uint8_t *ciphertext,
    size_t ciphertext_len,
    const uint8_t *tag,
    uint8_t *out_pt) {
  crypto_aead_ctx ctx;
  kb_in_range ins[5];
  kb_out_range outs[1];
  int rc;

  if (key == NULL || nonce == NULL || tag == NULL ||
      !kb_valid_buf(aad, aad_len) ||
      !kb_valid_buf(ciphertext, ciphertext_len) ||
      !kb_valid_buf(out_pt, ciphertext_len)) {
    return KEYBAY_CRYPTO_INVALID_INPUT;
  }
  ins[0].ptr = key;
  ins[0].len = 32u;
  ins[1].ptr = nonce;
  ins[1].len = 12u;
  ins[2].ptr = aad;
  ins[2].len = aad_len;
  ins[3].ptr = ciphertext;
  ins[3].len = ciphertext_len;
  ins[4].ptr = tag;
  ins[4].len = 16u;
  outs[0].ptr = out_pt;
  outs[0].len = ciphertext_len;
  if (kb_any_overlap(ins, 5, outs, 1)) {
    return KEYBAY_CRYPTO_INVALID_INPUT;
  }

  crypto_aead_init_ietf(&ctx, key, nonce);
  rc = crypto_aead_read(
      &ctx, out_pt, tag, aad, aad_len, ciphertext, ciphertext_len);
  crypto_wipe(&ctx, sizeof(ctx));
  if (rc != 0) {
    if (ciphertext_len > 0) {
      crypto_wipe(out_pt, ciphertext_len);
    }
    return KEYBAY_CRYPTO_AUTH_FAILED;
  }
  return KEYBAY_CRYPTO_OK;
}

KEYBAY_EXPORT int32_t keybay_argon2id(
    const uint8_t *password,
    size_t password_len,
    const uint8_t *salt,
    size_t salt_len,
    uint32_t m_cost_kib,
    uint32_t t_cost,
    uint32_t p_cost,
    uint8_t *out,
    size_t out_len) {
  kb_in_range ins[2];
  kb_out_range outs[1];
  crypto_argon2_config config;
  crypto_argon2_inputs inputs;
  size_t work_bytes;
  void *work_area;

  if (password == NULL || salt == NULL || out == NULL ||
      password_len == 0 || password_len > 1024u ||
      salt_len < 8u || salt_len > 64u || out_len != 32u ||
      m_cost_kib == 0 || m_cost_kib > KEYBAY_MAX_ARGON_MEMORY_KIB ||
      t_cost == 0 || t_cost > KEYBAY_MAX_ARGON_ITERATIONS ||
      p_cost == 0 || p_cost > KEYBAY_MAX_ARGON_PARALLELISM ||
      m_cost_kib < 8u * p_cost) {
    return KEYBAY_CRYPTO_INVALID_INPUT;
  }
  ins[0].ptr = password;
  ins[0].len = password_len;
  ins[1].ptr = salt;
  ins[1].len = salt_len;
  outs[0].ptr = out;
  outs[0].len = out_len;
  if (kb_any_overlap(ins, 2, outs, 1)) {
    return KEYBAY_CRYPTO_INVALID_INPUT;
  }

  work_bytes = (size_t)m_cost_kib * 1024u;
  work_area = malloc(work_bytes);
  if (work_area == NULL) {
    return KEYBAY_CRYPTO_OPERATION_FAILED;
  }

  config.algorithm = CRYPTO_ARGON2_ID;
  config.nb_blocks = m_cost_kib;
  config.nb_passes = t_cost;
  config.nb_lanes = p_cost;

  inputs.pass = password;
  inputs.pass_size = (uint32_t)password_len;
  inputs.salt = salt;
  inputs.salt_size = (uint32_t)salt_len;

  crypto_argon2(
      out, (uint32_t)out_len, work_area, config, inputs, crypto_argon2_no_extras);
  crypto_wipe(work_area, work_bytes);
  free(work_area);
  return KEYBAY_CRYPTO_OK;
}

static int kb_is_all_zero32(const uint8_t x[32]) {
  static const uint8_t zero32[32] = {0};
  return crypto_verify32(x, zero32) == 0;
}

KEYBAY_EXPORT int32_t keybay_x25519_public_key(
    const uint8_t *private_key, uint8_t *out_public_key) {
  kb_in_range ins[1];
  kb_out_range outs[1];

  if (private_key == NULL || out_public_key == NULL) {
    return KEYBAY_CRYPTO_INVALID_INPUT;
  }
  ins[0].ptr = private_key;
  ins[0].len = 32u;
  outs[0].ptr = out_public_key;
  outs[0].len = 32u;
  if (kb_any_overlap(ins, 1, outs, 1)) {
    return KEYBAY_CRYPTO_INVALID_INPUT;
  }

  crypto_x25519_public_key(out_public_key, private_key);
  return KEYBAY_CRYPTO_OK;
}

KEYBAY_EXPORT int32_t keybay_x25519_shared_secret(
    const uint8_t *private_key,
    const uint8_t *public_key,
    uint8_t *out_shared) {
  uint8_t shared[32];
  kb_in_range ins[2];
  kb_out_range outs[1];

  if (private_key == NULL || public_key == NULL || out_shared == NULL) {
    return KEYBAY_CRYPTO_INVALID_INPUT;
  }
  ins[0].ptr = private_key;
  ins[0].len = 32u;
  ins[1].ptr = public_key;
  ins[1].len = 32u;
  outs[0].ptr = out_shared;
  outs[0].len = 32u;
  if (kb_any_overlap(ins, 2, outs, 1)) {
    return KEYBAY_CRYPTO_INVALID_INPUT;
  }

  crypto_x25519(shared, private_key, public_key);
  if (kb_is_all_zero32(shared)) {
    crypto_wipe(shared, sizeof(shared));
    crypto_wipe(out_shared, 32u);
    return KEYBAY_CRYPTO_AUTH_FAILED;
  }
  memcpy(out_shared, shared, 32u);
  crypto_wipe(shared, sizeof(shared));
  return KEYBAY_CRYPTO_OK;
}

/* ========================================================================== */
/* X-Wing Hybrid KEM (ML-KEM-768 + X25519, draft-connolly-cfrg-xwing-kem)     */
/* ========================================================================== */

static const uint8_t kb_xwing_label[6] = {
    0x5cu, 0x2eu, 0x2fu, 0x2fu, 0x5eu, 0x5cu /* "\.//^\" */
};

static void kb_xwing_combiner(
    uint8_t out_ss[32],
    const uint8_t ss_m[32],
    const uint8_t ss_x[32],
    const uint8_t ct_x[32],
    const uint8_t pk_x[32]) {
  uint8_t buf[32u + 32u + 32u + 32u + 6u];
  memcpy(buf, ss_m, 32u);
  memcpy(buf + 32u, ss_x, 32u);
  memcpy(buf + 64u, ct_x, 32u);
  memcpy(buf + 96u, pk_x, 32u);
  memcpy(buf + 128u, kb_xwing_label, 6u);
  keybay_mlk_sha3_256(out_ss, buf, sizeof(buf));
  crypto_wipe(buf, sizeof(buf));
}

KEYBAY_EXPORT int32_t keybay_xwing_public_key(
    const uint8_t *seed, uint8_t *out_public_key) {
  uint8_t expanded[96];
  uint8_t sk_m[2400];
  kb_in_range ins[1];
  kb_out_range outs[1];
  int rc;

  if (seed == NULL || out_public_key == NULL) {
    return KEYBAY_CRYPTO_INVALID_INPUT;
  }
  ins[0].ptr = seed;
  ins[0].len = KEYBAY_XWING_SEED_BYTES;
  outs[0].ptr = out_public_key;
  outs[0].len = KEYBAY_XWING_PK_BYTES;
  if (kb_any_overlap(ins, 1, outs, 1)) {
    return KEYBAY_CRYPTO_INVALID_INPUT;
  }

  keybay_mlk_shake256(expanded, sizeof(expanded), seed, KEYBAY_XWING_SEED_BYTES);
  rc = keybay_mlk_keypair_derand(out_public_key, sk_m, expanded);
  crypto_wipe(sk_m, sizeof(sk_m));
  if (rc != 0) {
    crypto_wipe(expanded, sizeof(expanded));
    crypto_wipe(out_public_key, KEYBAY_XWING_PK_BYTES);
    return KEYBAY_CRYPTO_OPERATION_FAILED;
  }
  crypto_x25519_public_key(out_public_key + 1184u, expanded + 64u);
  crypto_wipe(expanded, sizeof(expanded));
  return KEYBAY_CRYPTO_OK;
}

KEYBAY_EXPORT int32_t keybay_xwing_encaps_deterministic(
    const uint8_t *public_key,
    const uint8_t *eseed,
    uint8_t *out_ct,
    uint8_t *out_ss) {
  uint8_t ss_m[32];
  uint8_t ss_x[32];
  uint8_t ct_x[32];
  kb_in_range ins[2];
  kb_out_range outs[2];
  int rc;

  if (public_key == NULL || eseed == NULL || out_ct == NULL || out_ss == NULL) {
    return KEYBAY_CRYPTO_INVALID_INPUT;
  }
  ins[0].ptr = public_key;
  ins[0].len = KEYBAY_XWING_PK_BYTES;
  ins[1].ptr = eseed;
  ins[1].len = KEYBAY_XWING_RAND_BYTES;
  outs[0].ptr = out_ct;
  outs[0].len = KEYBAY_XWING_CT_BYTES;
  outs[1].ptr = out_ss;
  outs[1].len = KEYBAY_XWING_SS_BYTES;
  if (kb_any_overlap(ins, 2, outs, 2)) {
    return KEYBAY_CRYPTO_INVALID_INPUT;
  }

  /* X25519 encapsulation + strict contributory check. */
  crypto_x25519_public_key(ct_x, eseed + 32u);
  crypto_x25519(ss_x, eseed + 32u, public_key + 1184u);
  if (kb_is_all_zero32(ss_x)) {
    crypto_wipe(ss_x, sizeof(ss_x));
    crypto_wipe(ct_x, sizeof(ct_x));
    crypto_wipe(out_ct, KEYBAY_XWING_CT_BYTES);
    crypto_wipe(out_ss, KEYBAY_XWING_SS_BYTES);
    return KEYBAY_CRYPTO_AUTH_FAILED;
  }

  /* ML-KEM-768 encapsulation (performs FIPS 203 Section 7.2 modulus check). */
  rc = keybay_mlk_enc_derand(out_ct, ss_m, public_key, eseed);
  if (rc != 0) {
    crypto_wipe(ss_m, sizeof(ss_m));
    crypto_wipe(ss_x, sizeof(ss_x));
    crypto_wipe(ct_x, sizeof(ct_x));
    crypto_wipe(out_ct, KEYBAY_XWING_CT_BYTES);
    crypto_wipe(out_ss, KEYBAY_XWING_SS_BYTES);
    return (rc == KB_MLK_ERR_INVALID_PK) ? KEYBAY_CRYPTO_AUTH_FAILED
                                         : KEYBAY_CRYPTO_OPERATION_FAILED;
  }

  memcpy(out_ct + 1088u, ct_x, 32u);
  kb_xwing_combiner(out_ss, ss_m, ss_x, ct_x, public_key + 1184u);

  crypto_wipe(ss_m, sizeof(ss_m));
  crypto_wipe(ss_x, sizeof(ss_x));
  crypto_wipe(ct_x, sizeof(ct_x));
  return KEYBAY_CRYPTO_OK;
}

KEYBAY_EXPORT int32_t keybay_xwing_decaps(
    const uint8_t *seed, const uint8_t *ciphertext, uint8_t *out_ss) {
  uint8_t expanded[96];
  uint8_t pk_m[1184];
  uint8_t sk_m[2400];
  uint8_t pk_x[32];
  uint8_t ss_m[32];
  uint8_t ss_x[32];
  kb_in_range ins[2];
  kb_out_range outs[1];
  int rc;

  if (seed == NULL || ciphertext == NULL || out_ss == NULL) {
    return KEYBAY_CRYPTO_INVALID_INPUT;
  }
  ins[0].ptr = seed;
  ins[0].len = KEYBAY_XWING_SEED_BYTES;
  ins[1].ptr = ciphertext;
  ins[1].len = KEYBAY_XWING_CT_BYTES;
  outs[0].ptr = out_ss;
  outs[0].len = KEYBAY_XWING_SS_BYTES;
  if (kb_any_overlap(ins, 2, outs, 1)) {
    return KEYBAY_CRYPTO_INVALID_INPUT;
  }

  keybay_mlk_shake256(expanded, sizeof(expanded), seed, KEYBAY_XWING_SEED_BYTES);

  /* X25519 decapsulation + explicit non-contributory rejection. */
  crypto_x25519_public_key(pk_x, expanded + 64u);
  crypto_x25519(ss_x, expanded + 64u, ciphertext + 1088u);
  if (kb_is_all_zero32(ss_x)) {
    crypto_wipe(expanded, sizeof(expanded));
    crypto_wipe(pk_x, sizeof(pk_x));
    crypto_wipe(ss_x, sizeof(ss_x));
    crypto_wipe(out_ss, KEYBAY_XWING_SS_BYTES);
    return KEYBAY_CRYPTO_AUTH_FAILED;
  }

  /* ML-KEM-768 decapsulation. */
  rc = keybay_mlk_keypair_derand(pk_m, sk_m, expanded);
  if (rc == 0) {
    rc = keybay_mlk_dec(ss_m, ciphertext, sk_m);
  }
  if (rc != 0) {
    crypto_wipe(expanded, sizeof(expanded));
    crypto_wipe(pk_m, sizeof(pk_m));
    crypto_wipe(sk_m, sizeof(sk_m));
    crypto_wipe(pk_x, sizeof(pk_x));
    crypto_wipe(ss_m, sizeof(ss_m));
    crypto_wipe(ss_x, sizeof(ss_x));
    crypto_wipe(out_ss, KEYBAY_XWING_SS_BYTES);
    return KEYBAY_CRYPTO_OPERATION_FAILED;
  }

  kb_xwing_combiner(out_ss, ss_m, ss_x, ciphertext + 1088u, pk_x);

  crypto_wipe(expanded, sizeof(expanded));
  crypto_wipe(pk_m, sizeof(pk_m));
  crypto_wipe(sk_m, sizeof(sk_m));
  crypto_wipe(pk_x, sizeof(pk_x));
  crypto_wipe(ss_m, sizeof(ss_m));
  crypto_wipe(ss_x, sizeof(ss_x));
  return KEYBAY_CRYPTO_OK;
}

void keybay_wipe(void *ptr, size_t len) {
  if (ptr == NULL || len == 0) {
    return;
  }
  crypto_wipe(ptr, len);
}
