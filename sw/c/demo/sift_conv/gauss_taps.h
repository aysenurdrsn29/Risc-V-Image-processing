/* Otomatik üretildi: tools/gen_gauss.py. Elle değiştirme. */
#ifndef GAUSS_TAPS_H
#define GAUSS_TAPS_H

#include "conv.h"

#define GAUSS_NUM_LEVELS 5

/* σ = 1.600: 9 katsayı, 3σ kuralıyla 11; uçtaki sıfırlar atıldı */
static const int16_t gauss_taps_0[9] = {3, 11, 29, 53, 64, 53, 29, 11, 3};
/* σ = 2.263: 13 katsayı, 3σ kuralıyla 15; uçtaki sıfırlar atıldı */
static const int16_t gauss_taps_1[13] = {1, 4, 9, 19, 31, 41, 46, 41, 31, 19, 9, 4, 1};
/* σ = 3.200: 19 katsayı, 3σ kuralıyla 21; uçtaki sıfırlar atıldı */
static const int16_t gauss_taps_2[19] = {1, 1, 3, 6, 9, 15, 21, 26, 30, 32, 30, 26, 21, 15, 9, 6, 3, 1, 1};
/* σ = 4.525: 25 katsayı, 3σ kuralıyla 29; uçtaki sıfırlar atıldı */
static const int16_t gauss_taps_3[25] = {1, 1, 2, 3, 5, 7, 9, 12, 15, 18, 21, 22, 24, 22, 21, 18, 15, 12, 9, 7, 5, 3, 2, 1, 1};
/* σ = 6.400: 35 katsayı, 3σ kuralıyla 41; uçtaki sıfırlar atıldı */
static const int16_t gauss_taps_4[35] = {1, 1, 1, 1, 2, 3, 4, 5, 6, 7, 9, 10, 12, 13, 14, 15, 16, 16, 16, 15, 14, 13, 12, 10, 9, 7, 6, 5, 4, 3, 2, 1, 1, 1, 1};

static const Kernel1D gauss_kernels[GAUSS_NUM_LEVELS] = {
    {gauss_taps_0, 4},
    {gauss_taps_1, 6},
    {gauss_taps_2, 9},
    {gauss_taps_3, 12},
    {gauss_taps_4, 17},
};

/* σ * 1000, yalnızca raporlama için */
static const int gauss_sigma_milli[GAUSS_NUM_LEVELS] = {1600, 2263, 3200, 4525, 6400};

#endif
