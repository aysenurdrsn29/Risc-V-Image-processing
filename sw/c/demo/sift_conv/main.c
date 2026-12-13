#include <stdint.h>
#include "demo_system.h"
#include "conv.h"
#include "gauss_taps.h"
#include "input_img.h"

static uint16_t tmp[IMG_W * IMG_H];
static uint8_t  dst[IMG_W * IMG_H];

static inline uint32_t read_mcycle(void) {
  uint32_t v;
  asm volatile("csrr %0, mcycle" : "=r"(v));
  return v;
}

static void put_dec(uint32_t v) {
  char buf[11];
  int i = 10;
  buf[i] = '\0';
  do {
    buf[--i] = (char)('0' + (v % 10));
    v /= 10;
  } while (v != 0);
  puts(&buf[i]);
}

static void put_hex32(uint32_t v) {
  static const char hx[] = "0123456789ABCDEF";
  char s[9];
  for (int i = 7; i >= 0; i--) {
    s[i] = hx[v & 0xF];
    v >>= 4;
  }
  s[8] = '\0';
  puts(s);
}

static void put_hex8(uint8_t v) {
  static const char hx[] = "0123456789abcdef";
  char s[3];
  s[0] = hx[v >> 4];
  s[1] = hx[v & 15];
  s[2] = '\0';
  puts(s);
}

static void dump_image(int level, const uint8_t *p) {
  puts("BEGIN level");
  put_dec((uint32_t)level);
  puts("\n");
  for (int y = 0; y < IMG_H; y++) {
    for (int x = 0; x < IMG_W; x++) put_hex8(p[y * IMG_W + x]);
    puts("\n");
  }
  puts("END level");
  put_dec((uint32_t)level);
  puts("\n");
}

static uint32_t fnv1a(const uint8_t *p, int n) {
  uint32_t h = 0x811C9DC5u;
  for (int i = 0; i < n; i++) {
    h ^= p[i];
    h *= 0x01000193u;
  }
  return h;
}

int main(void) {
  uint32_t pass = 0;

  puts("\n=== sift_conv: Gaussian pyramid on Ibex ===\n");
  puts("image ");
  put_dec(IMG_W);
  puts("x");
  put_dec(IMG_H);
  puts("\n");

  for (int k = 0; k < GAUSS_NUM_LEVELS; k++) {
    const Kernel1D *kern = &gauss_kernels[k];

    uint32_t c0 = read_mcycle();
    conv_rows(input_img, tmp, IMG_W, IMG_H, kern);
    uint32_t c1 = read_mcycle();
    conv_cols(tmp, dst, IMG_W, IMG_H, kern);
    uint32_t c2 = read_mcycle();

    uint32_t h = fnv1a(dst, IMG_W * IMG_H);
    int ok = (h == expected_fnv[k]);
    pass += (uint32_t)ok;

    puts("level ");
    put_dec((uint32_t)k);
    puts(" sigma_x1000=");
    put_dec((uint32_t)gauss_sigma_milli[k]);
    puts(" taps=");
    put_dec((uint32_t)(2 * kern->radius + 1));
    puts(" rows=");
    put_dec(c1 - c0);
    puts(" cols=");
    put_dec(c2 - c1);
    puts(" total=");
    put_dec(c2 - c0);
    puts(" fnv=0x");
    put_hex32(h);
    puts(ok ? " PASS\n" : " FAIL\n");

    dump_image(k, dst);
  }

  puts("result: ");
  put_dec(pass);
  puts("/");
  put_dec(GAUSS_NUM_LEVELS);
  puts(" PASS\ndone\n");

  while (1) {
    asm volatile("wfi");
  }
  return 0;
}