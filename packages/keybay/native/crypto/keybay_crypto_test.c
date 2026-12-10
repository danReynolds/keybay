#define _POSIX_C_SOURCE 200809L

#include "keybay_crypto.h"

#include <errno.h>
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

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

static uint64_t rng_state = 0x9e3779b97f4a7c15ULL;

static uint64_t rng_next(void) {
  uint64_t x = rng_state;
  x ^= x << 13;
  x ^= x >> 7;
  x ^= x << 17;
  rng_state = x;
  return x;
}

static void rng_fill(uint8_t *buf, size_t len) {
  for (size_t i = 0; i < len; i++) {
    buf[i] = (uint8_t)(rng_next() & 0xffu);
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

  /* NULL rejections. */
  if (keybay_xwing_public_key(NULL, pk) != KEYBAY_CRYPTO_INVALID_INPUT) {
    die("xwing_public_key NULL seed");
  }
  if (keybay_xwing_decaps(seed, NULL, ss_dec) != KEYBAY_CRYPTO_INVALID_INPUT) {
    die("xwing_decaps NULL ct");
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

  if (keybay_argon2id(pwd, sizeof(pwd) - 1, salt, 7, 64, 1, 1, out, 32) != KEYBAY_CRYPTO_INVALID_INPUT) {
    die("argon2id short salt not rejected");
  }
  if (keybay_argon2id(pwd, sizeof(pwd) - 1, salt, sizeof(salt), 64, 0, 1, out, 32) != KEYBAY_CRYPTO_INVALID_INPUT) {
    die("argon2id zero iterations not rejected");
  }
}

static void test_sha256_hmac_hkdf(void) {
  /* RFC 5869 Test Case 1 (SHA-256). */
  uint8_t ikm[22], salt[13], info[10], expected_okm[42], okm[42];
  uint8_t mac[32], digest[32];
  memset(ikm, 0x0b, sizeof(ikm));
  unhex("000102030405060708090a0b0c", salt, sizeof(salt));
  unhex("f0f1f2f3f4f5f6f7f8f9", info, sizeof(info));
  unhex("3cb25f25faacd57a90434f64d0362f2a2d2d0a90cf1a5a4c5db02d56ecc4c5bf"
        "34007208d5b887185865",
        expected_okm, sizeof(expected_okm));
  if (keybay_hkdf_sha256(ikm, sizeof(ikm), salt, sizeof(salt), info, sizeof(info), okm, sizeof(okm)) != KEYBAY_CRYPTO_OK) {
    die("hkdf RFC 5869 case 1");
  }
  assert_eq(okm, expected_okm, sizeof(expected_okm), "hkdf RFC 5869 mismatch");

  /* Bounds and overlap rejections. */
  if (keybay_hkdf_sha256(ikm, sizeof(ikm), salt, sizeof(salt), info, sizeof(info), okm, 0) != KEYBAY_CRYPTO_INVALID_INPUT) {
    die("hkdf zero out_len not rejected");
  }
  if (keybay_hkdf_sha256(ikm, sizeof(ikm), salt, sizeof(salt), info, sizeof(info), okm, 255 * 32 + 1) != KEYBAY_CRYPTO_INVALID_INPUT) {
    die("hkdf oversized out_len not rejected");
  }
  if (keybay_hmac_sha256(ikm, sizeof(ikm), info, sizeof(info), mac) != KEYBAY_CRYPTO_OK) {
    die("hmac_sha256");
  }
  if (keybay_hmac_sha256(NULL, 0, NULL, 0, mac) != KEYBAY_CRYPTO_OK) {
    die("hmac_sha256 empty");
  }
  if (keybay_sha256(NULL, 0, digest) != KEYBAY_CRYPTO_OK) {
    die("sha256 empty");
  }
  keybay_wipe(mac, sizeof(mac));
  for (size_t i = 0; i < sizeof(mac); i++) {
    if (mac[i] != 0) die("keybay_wipe did not zero buffer");
  }
  keybay_wipe(NULL, 0);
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
  uint8_t key[32], nonce24[24], nonce12[12], tag[16], ct[16], pt[16];
  const uint8_t msg[] = "top-secret-value";
  const uint8_t aad[] = "keybay:test";
  memset(key, 0x11, 32);
  memset(nonce24, 0x22, 24);
  memset(nonce12, 0x33, 12);
  if (keybay_xchacha20poly1305_seal(key, nonce24, aad, sizeof(aad) - 1, msg, 16, ct, tag) != KEYBAY_CRYPTO_OK) {
    die("xchacha seal");
  }
  if (keybay_xchacha20poly1305_open(key, nonce24, aad, sizeof(aad) - 1, ct, 16, tag, pt) != KEYBAY_CRYPTO_OK) {
    die("xchacha open");
  }
  assert_eq(pt, msg, 16, "xchacha round-trip mismatch");
  tag[0] ^= 1;
  memset(pt, 0xaa, 16);
  if (keybay_xchacha20poly1305_open(key, nonce24, aad, sizeof(aad) - 1, ct, 16, tag, pt) != KEYBAY_CRYPTO_AUTH_FAILED) {
    die("xchacha tampered tag not rejected");
  }
  for (int i = 0; i < 16; i++) {
    if (pt[i] != 0) die("xchacha failed open did not wipe plaintext");
  }
  if (keybay_xchacha20poly1305_seal(key, nonce24, NULL, 0, NULL, 0, NULL, tag) != KEYBAY_CRYPTO_OK) {
    die("xchacha empty seal");
  }
  if (keybay_xchacha20poly1305_open(key, nonce24, NULL, 0, NULL, 0, tag, NULL) != KEYBAY_CRYPTO_OK) {
    die("xchacha empty open");
  }

  /* ChaCha20-Poly1305 (12-byte IETF nonce) round-trip + wipe-on-fail + empty. */
  if (keybay_chacha20poly1305_seal(key, nonce12, aad, sizeof(aad) - 1, msg, 16, ct, tag) != KEYBAY_CRYPTO_OK) {
    die("chacha seal");
  }
  if (keybay_chacha20poly1305_open(key, nonce12, aad, sizeof(aad) - 1, ct, 16, tag, pt) != KEYBAY_CRYPTO_OK) {
    die("chacha open");
  }
  assert_eq(pt, msg, 16, "chacha round-trip mismatch");
  tag[15] ^= 0x80;
  memset(pt, 0xbb, 16);
  if (keybay_chacha20poly1305_open(key, nonce12, aad, sizeof(aad) - 1, ct, 16, tag, pt) != KEYBAY_CRYPTO_AUTH_FAILED) {
    die("chacha tampered tag not rejected");
  }
  for (int i = 0; i < 16; i++) {
    if (pt[i] != 0) die("chacha failed open did not wipe plaintext");
  }
  if (keybay_chacha20poly1305_seal(key, nonce12, NULL, 0, NULL, 0, NULL, tag) != KEYBAY_CRYPTO_OK) {
    die("chacha empty seal");
  }
  if (keybay_chacha20poly1305_open(key, nonce12, NULL, 0, NULL, 0, tag, NULL) != KEYBAY_CRYPTO_OK) {
    die("chacha empty open");
  }

  /* Overlap rejection. */
  uint8_t buf[64];
  memset(buf, 0x42, sizeof(buf));
  if (keybay_sha256(buf, 32, buf) != KEYBAY_CRYPTO_INVALID_INPUT) {
    die("sha256 overlap not rejected");
  }
  if (keybay_xchacha20poly1305_seal(key, nonce24, NULL, 0, buf, 16, buf, tag) != KEYBAY_CRYPTO_INVALID_INPUT) {
    die("xchacha overlap not rejected");
  }
  if (keybay_chacha20poly1305_seal(key, nonce12, NULL, 0, buf, 16, buf, tag) != KEYBAY_CRYPTO_INVALID_INPUT) {
    die("chacha overlap not rejected");
  }
}

static void test_posix_fstat(void) {
  int32_t type = -1, err = -1;
  uint32_t mode = 0, uid = 0;
  int64_t size = -1;
  uint64_t nlink = 0;

  /* NULL out-pointer rejection. */
  if (keybay_posix_fstat(0, NULL, &mode, &size, &uid, &nlink, &err) != KEYBAY_CRYPTO_INVALID_INPUT) {
    die("posix_fstat NULL out_type not rejected");
  }

  /* Invalid fd -> OPERATION_FAILED + EBADF and zeroed outputs. */
  type = 99;
  size = 99;
  if (keybay_posix_fstat(-1, &type, &mode, &size, &uid, &nlink, &err) != KEYBAY_CRYPTO_OPERATION_FAILED || err != EBADF) {
    die("posix_fstat invalid fd not EBADF");
  }
  if (type != 0 || mode != 0 || size != 0 || uid != 0 || nlink != 0) {
    die("posix_fstat did not zero outputs on error");
  }

  /* Directory descriptor. */
  int dir_fd = open(".", O_RDONLY | O_DIRECTORY);
  if (dir_fd < 0) die("open('.') failed");
  if (keybay_posix_fstat(dir_fd, &type, &mode, &size, &uid, &nlink, &err) != KEYBAY_CRYPTO_OK) {
    close(dir_fd);
    die("posix_fstat on directory failed");
  }
  close(dir_fd);
  if (type != 2 || err != 0 || nlink < 1) {
    die("posix_fstat directory metadata mismatch");
  }

  /* Regular file descriptor via mkstemp. */
  char tmpl[] = "/tmp/keybay-posix-fstat-XXXXXX";
  int file_fd = mkstemp(tmpl);
  if (file_fd < 0) die("mkstemp failed");
  unlink(tmpl);
  const uint8_t payload[] = "hello-keybay";
  if (write(file_fd, payload, sizeof(payload) - 1) != (ssize_t)(sizeof(payload) - 1)) {
    close(file_fd);
    die("write to temp file failed");
  }
  if (keybay_posix_fstat(file_fd, &type, &mode, &size, &uid, &nlink, &err) != KEYBAY_CRYPTO_OK) {
    close(file_fd);
    die("posix_fstat on regular file failed");
  }
  close(file_fd);
  if (type != 1 || size != (int64_t)(sizeof(payload) - 1) || uid != (uint32_t)geteuid() || nlink != 0) {
    die("posix_fstat unlinked regular file metadata mismatch");
  }
}

static void test_fuzz_corpus(unsigned long iterations) {
  for (unsigned long iter = 0; iter < iterations; iter++) {
    /* Randomized AEAD lengths (0..256), AAD lengths (0..128), and bitflips. */
    size_t pt_len = (size_t)(rng_next() % 257u);
    size_t aad_len = (size_t)(rng_next() % 129u);
    uint8_t key[32], nonce24[24], nonce12[12], tag[16];
    uint8_t *pt = pt_len ? (uint8_t *)malloc(pt_len) : NULL;
    uint8_t *ct = pt_len ? (uint8_t *)malloc(pt_len) : NULL;
    uint8_t *out = pt_len ? (uint8_t *)malloc(pt_len) : NULL;
    uint8_t *aad = aad_len ? (uint8_t *)malloc(aad_len) : NULL;
    if ((pt_len && (!pt || !ct || !out)) || (aad_len && !aad)) {
      die("fuzz malloc failed");
    }
    rng_fill(key, sizeof(key));
    rng_fill(nonce24, sizeof(nonce24));
    rng_fill(nonce12, sizeof(nonce12));
    if (pt_len) rng_fill(pt, pt_len);
    if (aad_len) rng_fill(aad, aad_len);

    if ((iter & 1u) == 0) {
      if (keybay_xchacha20poly1305_seal(key, nonce24, aad, aad_len, pt, pt_len, ct, tag) != KEYBAY_CRYPTO_OK) {
        die("fuzz xchacha seal");
      }
      if (keybay_xchacha20poly1305_open(key, nonce24, aad, aad_len, ct, pt_len, tag, out) != KEYBAY_CRYPTO_OK) {
        die("fuzz xchacha open");
      }
      if (pt_len) assert_eq(out, pt, pt_len, "fuzz xchacha round-trip");
      tag[iter % 16u] ^= (uint8_t)(1u << (iter % 8u));
      if (out) memset(out, 0x5a, pt_len);
      if (keybay_xchacha20poly1305_open(key, nonce24, aad, aad_len, ct, pt_len, tag, out) != KEYBAY_CRYPTO_AUTH_FAILED) {
        die("fuzz xchacha mutated tag accepted");
      }
      for (size_t i = 0; i < pt_len; i++) {
        if (out[i] != 0) die("fuzz xchacha failed open leaked byte");
      }
    } else {
      if (keybay_chacha20poly1305_seal(key, nonce12, aad, aad_len, pt, pt_len, ct, tag) != KEYBAY_CRYPTO_OK) {
        die("fuzz chacha seal");
      }
      if (keybay_chacha20poly1305_open(key, nonce12, aad, aad_len, ct, pt_len, tag, out) != KEYBAY_CRYPTO_OK) {
        die("fuzz chacha open");
      }
      if (pt_len) assert_eq(out, pt, pt_len, "fuzz chacha round-trip");
      tag[iter % 16u] ^= (uint8_t)(1u << (iter % 8u));
      if (out) memset(out, 0x5a, pt_len);
      if (keybay_chacha20poly1305_open(key, nonce12, aad, aad_len, ct, pt_len, tag, out) != KEYBAY_CRYPTO_AUTH_FAILED) {
        die("fuzz chacha mutated tag accepted");
      }
      for (size_t i = 0; i < pt_len; i++) {
        if (out[i] != 0) die("fuzz chacha failed open leaked byte");
      }
    }

    /* Randomized HKDF/HMAC/SHA-256. */
    size_t okm_len = 1u + (size_t)(rng_next() % 128u);
    uint8_t *okm = (uint8_t *)malloc(okm_len);
    if (!okm) die("fuzz okm malloc failed");
    if (keybay_hkdf_sha256(key, sizeof(key), nonce24, sizeof(nonce24), aad, aad_len, okm, okm_len) != KEYBAY_CRYPTO_OK) {
      die("fuzz hkdf");
    }
    keybay_wipe(okm, okm_len);
    free(okm);
    free(pt);
    free(ct);
    free(out);
    free(aad);

    /* Every 16th iteration: full X-Wing keygen/encaps/decaps + arbitrary mutated pk/ct. */
    if ((iter % 16u) == 0) {
      uint8_t seed[32], eseed[64], pk[KEYBAY_XWING_PK_BYTES], ct_xw[KEYBAY_XWING_CT_BYTES];
      uint8_t ss1[32], ss2[32], rand_pk[KEYBAY_XWING_PK_BYTES], rand_ct[KEYBAY_XWING_CT_BYTES];
      rng_fill(seed, sizeof(seed));
      rng_fill(eseed, sizeof(eseed));
      if (keybay_xwing_public_key(seed, pk) != KEYBAY_CRYPTO_OK) die("fuzz xwing pk");
      if (keybay_xwing_encaps_deterministic(pk, eseed, ct_xw, ss1) != KEYBAY_CRYPTO_OK) die("fuzz xwing encaps");
      if (keybay_xwing_decaps(seed, ct_xw, ss2) != KEYBAY_CRYPTO_OK) die("fuzz xwing decaps");
      assert_eq(ss1, ss2, 32, "fuzz xwing round-trip mismatch");

      /* Arbitrary random bytes fed to decaps and encaps must never UB or crash. */
      rng_fill(rand_pk, sizeof(rand_pk));
      rng_fill(rand_ct, sizeof(rand_ct));
      (void)keybay_xwing_encaps_deterministic(rand_pk, eseed, ct_xw, ss1);
      (void)keybay_xwing_decaps(seed, rand_ct, ss2);
    }
  }
}

int main(void) {
  unsigned long fuzz_iters = 200;
  const char *iters_env = getenv("KEYBAY_C_FUZZ_ITERATIONS");
  if (iters_env && *iters_env) {
    char *end = NULL;
    unsigned long parsed = strtoul(iters_env, &end, 10);
    if (!end || *end != '\0') die("invalid KEYBAY_C_FUZZ_ITERATIONS");
    fuzz_iters = parsed;
  }
  const char *seed_env = getenv("KEYBAY_C_FUZZ_SEED");
  if (seed_env && *seed_env) {
    char *end = NULL;
    unsigned long long parsed = strtoull(seed_env, &end, 10);
    if (!end || *end != '\0' || parsed == 0) die("invalid KEYBAY_C_FUZZ_SEED");
    rng_state = (uint64_t)parsed;
  }

  test_xwing_kat_and_rejections();
  test_argon2id_go_vector();
  test_sha256_hmac_hkdf();
  test_x25519_and_aead_and_overlap();
  test_posix_fstat();
  test_fuzz_corpus(fuzz_iters);

  printf("keybay_crypto C99 sanitizer tests passed (%lu fuzz iterations)!\n", fuzz_iters);
  return 0;
}
