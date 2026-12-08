#include "keybay_crypto.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static void die(const char *msg) {
  fprintf(stderr, "FAIL: %s\n", msg);
  exit(1);
}

static size_t unhex(const char *hex, uint8_t *out, size_t max_out) {
  size_t len = strlen(hex);
  size_t i, n = 0;
  if (len % 2 != 0 || len / 2 > max_out) {
    die("invalid hex length");
  }
  for (i = 0; i < len; i += 2) {
    unsigned int byte = 0;
    if (sscanf(hex + i, "%2x", &byte) != 1) {
      die("invalid hex byte");
    }
    out[n++] = (uint8_t)byte;
  }
  return n;
}

static void assert_eq(const uint8_t *a, const uint8_t *b, size_t n, const char *msg) {
  if (memcmp(a, b, n) != 0) {
    die(msg);
  }
}

static void test_xwing_kat_and_rejections(void) {
  uint8_t seed[32], eseed[64], expected_ss[32];
  uint8_t pk[KEYBAY_XWING_PK_BYTES], ct[KEYBAY_XWING_CT_BYTES];
  uint8_t ss_enc[32], ss_dec[32], ss_bad[32];
  uint8_t bad_pk[KEYBAY_XWING_PK_BYTES], bad_ct[KEYBAY_XWING_CT_BYTES];

  unhex("7f9c2ba4e88f827d616045507605853ed73b8093f6efbc88eb1a6eacfa66ef26", seed, sizeof(seed));
  unhex("3cb1eea988004b93103cfb0aeefd2a686e01fa4a58e8a3639ca8a1e3f9ae57e2"
        "35b8cc873c23dc62b8d260169afa2f75ab916a58d974918835d25e6a435085b2",
        eseed, sizeof(eseed));
  unhex("d2df0522128f09dd8e2c92b1e905c793d8f57a54c3da25861f10bf4ca613e384",
        expected_ss, sizeof(expected_ss));

  if (keybay_xwing_public_key(seed, pk) != KEYBAY_CRYPTO_OK) {
    die("xwing_public_key");
  }
  if (keybay_xwing_encaps_deterministic(pk, eseed, ct, ss_enc) != KEYBAY_CRYPTO_OK) {
    die("xwing_encaps");
  }
  assert_eq(ss_enc, expected_ss, 32, "xwing KAT encaps ss mismatch");

  if (keybay_xwing_decaps(seed, ct, ss_dec) != KEYBAY_CRYPTO_OK) {
    die("xwing_decaps");
  }
  assert_eq(ss_dec, expected_ss, 32, "xwing KAT decaps ss mismatch");

  /* Tampered ML-KEM ciphertext -> implicit rejection (different ss). */
  memcpy(bad_ct, ct, sizeof(bad_ct));
  bad_ct[0] ^= 1;
  if (keybay_xwing_decaps(seed, bad_ct, ss_bad) != KEYBAY_CRYPTO_OK) {
    die("xwing tampered mlkem decaps");
  }
  if (memcmp(ss_bad, expected_ss, 32) == 0) {
    die("xwing tampered mlkem produced same ss");
  }

  /* Non-contributory X25519 ciphertext -> explicit AUTH_FAILED + zeroed out. */
  memcpy(bad_ct, ct, sizeof(bad_ct));
  memset(bad_ct + 1088, 0, 32);
  memset(ss_bad, 0xaa, 32);
  if (keybay_xwing_decaps(seed, bad_ct, ss_bad) != KEYBAY_CRYPTO_AUTH_FAILED) {
    die("xwing non-contrib ct not rejected");
  }
  for (int i = 0; i < 32; i++) {
    if (ss_bad[i] != 0) die("xwing non-contrib ss not wiped");
  }

  /* Non-contributory X25519 pk -> AUTH_FAILED. */
  memcpy(bad_pk, pk, sizeof(bad_pk));
  memset(bad_pk + 1184, 0, 32);
  if (keybay_xwing_encaps_deterministic(bad_pk, eseed, bad_ct, ss_bad) != KEYBAY_CRYPTO_AUTH_FAILED) {
    die("xwing non-contrib pk not rejected");
  }

  /* Malformed ML-KEM pk (coefficients >= 3329) -> AUTH_FAILED. */
  memcpy(bad_pk, pk, sizeof(bad_pk));
  memset(bad_pk, 0xff, 32);
  if (keybay_xwing_encaps_deterministic(bad_pk, eseed, bad_ct, ss_bad) != KEYBAY_CRYPTO_AUTH_FAILED) {
    die("xwing malformed mlkem pk not rejected");
  }
}

static void test_argon2id_go_vector(void) {
  const uint8_t pwd[] = "correct horse battery staple";
  uint8_t salt[16], expected[32], out[32];
  unhex("000102030405060708090a0b0c0d0e0f", salt, sizeof(salt));
  unhex("853b272a44db1421c02962669a55eb0994f3cab385ed1c4c79253eee19bab49e", expected, sizeof(expected));
  if (keybay_argon2id(pwd, sizeof(pwd) - 1, salt, sizeof(salt), 64 * 1024, 3, 4, out, 32) != KEYBAY_CRYPTO_OK) {
    die("argon2id");
  }
  assert_eq(out, expected, 32, "argon2id Go x/crypto Profile-1 vector mismatch");
}

static void test_x25519_and_aead_and_overlap(void) {
  uint8_t sk[32], expected_pk[32], pk[32], zero[32], ss[32];
  unhex("4612c550263fc8ad58375df3f557aac531d26850903e55a9f23f21d8534e8ac8", sk, 32);
  unhex("3948cfe0ad1ddb695d780e59077195da6c56506b027329794ab02bca80815c4d", expected_pk, 32);
  if (keybay_x25519_public_key(sk, pk) != KEYBAY_CRYPTO_OK) die("x25519_pk");
  assert_eq(pk, expected_pk, 32, "x25519 RFC 9180 pk mismatch");
  memset(zero, 0, sizeof(zero));
  if (keybay_x25519_shared_secret(sk, zero, ss) != KEYBAY_CRYPTO_AUTH_FAILED) {
    die("x25519 low-order not rejected");
  }

  /* XChaCha20-Poly1305 round-trip + wipe-on-fail + empty plaintext. */
  uint8_t key[32], nonce[24], tag[16], ct[16], pt[16];
  const uint8_t msg[] = "top-secret-value";
  const uint8_t aad[] = "keybay:test";
  memset(key, 0x11, 32);
  memset(nonce, 0x22, 24);
  if (keybay_xchacha20poly1305_seal(key, nonce, aad, sizeof(aad) - 1, msg, 16, ct, tag) != KEYBAY_CRYPTO_OK) {
    die("xchacha seal");
  }
  if (keybay_xchacha20poly1305_open(key, nonce, aad, sizeof(aad) - 1, ct, 16, tag, pt) != KEYBAY_CRYPTO_OK) {
    die("xchacha open");
  }
  assert_eq(pt, msg, 16, "xchacha round-trip mismatch");
  tag[0] ^= 1;
  memset(pt, 0xaa, 16);
  if (keybay_xchacha20poly1305_open(key, nonce, aad, sizeof(aad) - 1, ct, 16, tag, pt) != KEYBAY_CRYPTO_AUTH_FAILED) {
    die("xchacha tampered tag not rejected");
  }
  for (int i = 0; i < 16; i++) {
    if (pt[i] != 0) die("xchacha failed open did not wipe plaintext");
  }
  if (keybay_xchacha20poly1305_seal(key, nonce, NULL, 0, NULL, 0, NULL, tag) != KEYBAY_CRYPTO_OK) {
    die("xchacha empty seal");
  }
  if (keybay_xchacha20poly1305_open(key, nonce, NULL, 0, NULL, 0, tag, NULL) != KEYBAY_CRYPTO_OK) {
    die("xchacha empty open");
  }

  /* Overlap rejection. */
  uint8_t buf[64];
  memset(buf, 0x42, sizeof(buf));
  if (keybay_sha256(buf, 32, buf) != KEYBAY_CRYPTO_INVALID_INPUT) {
    die("sha256 overlap not rejected");
  }
  if (keybay_xchacha20poly1305_seal(key, nonce, NULL, 0, buf, 16, buf, tag) != KEYBAY_CRYPTO_INVALID_INPUT) {
    die("xchacha overlap not rejected");
  }
}

int main(void) {
  test_xwing_kat_and_rejections();
  test_argon2id_go_vector();
  test_x25519_and_aead_and_overlap();
  printf("keybay_crypto C99 tests passed!\n");
  return 0;
}
