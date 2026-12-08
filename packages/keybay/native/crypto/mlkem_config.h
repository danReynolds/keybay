#ifndef KEYBAY_MLKEM_CONFIG_H
#define KEYBAY_MLKEM_CONFIG_H

/* Fixed FIPS 203 ML-KEM-768 parameter set for X-Wing. */
#define MLK_CONFIG_PARAMETER_SET 768

/* Private symbol namespace to avoid collisions in host processes. */
#define MLK_CONFIG_NAMESPACE_PREFIX keybay_mlk

/* Deterministic API only; Dart supplies OS CSPRNG coins. */
#define MLK_CONFIG_NO_RANDOMIZED_API

/* Keep mlkem-native's internal symbols hidden inside keybay_crypto. */
#define MLK_CONFIG_EXTERNAL_API_QUALIFIER static
#define MLK_CONFIG_INTERNAL_API_QUALIFIER static

#endif /* KEYBAY_MLKEM_CONFIG_H */
