#include "conv.h"

/* Yansıtılmış indeks: -1 -> 1, n -> n-2. Sadece |taşma| < n için doğru. */
static inline int reflect(int i, int n)
{
    if (i < 0)  return -i;
    if (i >= n) return 2 * (n - 1) - i;
    return i;
}

void conv_rows(const uint8_t *src, uint16_t *tmp, int w, int h, const Kernel1D *k)
{
    const int r = k->radius;

    for (int y = 0; y < h; y++) {
        const uint8_t *s = src + y * w;
        uint16_t *t = tmp + y * w;

        for (int x = 0; x < w; x++) {
            int32_t acc = 0;
            for (int i = -r; i <= r; i++)
                acc += k->taps[i + r] * s[reflect(x + i, w)];
            /* en fazla 255 * 256 = 65280: uint16'ya sığar */
            t[x] = (uint16_t)acc;
        }
    }
}

void conv_cols(const uint16_t *tmp, uint8_t *dst, int w, int h, const Kernel1D *k)
{
    const int r = k->radius;
    const int32_t half = 1 << (2 * CONV_SHIFT - 1);   /* yuvarlama için 0.5 */

    for (int y = 0; y < h; y++) {
        uint8_t *d = dst + y * w;

        for (int x = 0; x < w; x++) {
            int32_t acc = 0;
            for (int i = -r; i <= r; i++)
                acc += k->taps[i + r] * tmp[reflect(y + i, h) * w + x];
            /* acc Q16: en fazla 65280 * 256 < 2^24 */
            acc = (acc + half) >> (2 * CONV_SHIFT);
            d[x] = (uint8_t)(acc < 0 ? 0 : acc > 255 ? 255 : acc);
        }
    }
}

void conv_separable(const uint8_t *src, uint16_t *tmp, uint8_t *dst,
                    int w, int h, const Kernel1D *k)
{
    conv_rows(src, tmp, w, h, k);
    conv_cols(tmp, dst, w, h, k);
}
