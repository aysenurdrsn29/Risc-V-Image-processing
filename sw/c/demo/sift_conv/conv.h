#ifndef CONV_H
#define CONV_H

#include <stdint.h>

/* 1171
 * Ayrılabilir (separable) 2B konvolüsyon: önce her satıra, sonra her sütuna
 * aynı 1B kernel uygulanır. 2B (2r+1)x(2r+1) kernel yerine piksel başına
 * 2(2r+1) çarpma.
 *
 * Sabit nokta: kernel katsayıları 2^CONV_SHIFT ile çarpılıp yuvarlanmış
 * tamsayılardır ve toplamları 2^CONV_SHIFT olmalıdır (Gauss için toplam 1).
 * Yatay geçişin sonucu kaydırılmadan uint16 ara tamponda tutulur, tek
 * yuvarlama en sonda yapılır.
 *
 * Kenarlar yansıtılır (reflect, kenar pikseli tekrar edilmez):
 *   ... 2 1 | 0 1 2 ... n-1 | n-2 n-3 ...    (NumPy np.pad mode="reflect")
 *
 * Kütüphane yok: malloc yok, float yok; tüm tamponları çağıran verir.
 */

#define CONV_SHIFT    8                 /* katsayılar Q8: 1.0 = 256 */
#define CONV_MAX_TAPS 41                /* σ = 6.4 için 2*ceil(3σ)+1 = 41 */

typedef struct {
    const int16_t *taps;                /* 2*radius+1 katsayı, toplam = 1 << CONV_SHIFT */
    int radius;
} Kernel1D;

/*
 * src : w*h uint8 giriş
 * tmp : w*h uint16 ara tampon (yatay geçiş sonucu, Q8)
 * dst : w*h uint8 çıkış (src ile aynı olabilir)
 * Koşul: radius < w ve radius < h (yansıtma tek katlı).
 */
void conv_separable(const uint8_t *src, uint16_t *tmp, uint8_t *dst,
                    int w, int h, const Kernel1D *k);

/* Ayrı ayrı geçişler: ölçüm ve donanımla karşılaştırma için dışarı açık */
void conv_rows(const uint8_t *src, uint16_t *tmp, int w, int h, const Kernel1D *k);
void conv_cols(const uint16_t *tmp, uint8_t *dst, int w, int h, const Kernel1D *k);

#endif
