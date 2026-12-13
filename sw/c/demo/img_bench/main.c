// img_bench: baseline cycle measurements on Ibex (real test image)
#include <stdint.h>
#include "demo_system.h"
#include "test_img.h"

#define W  160
#define H  120
#define NQ 32
#define NR 64
#define DW 8

static uint8_t  blur[H * W];
static uint8_t  grad[H * W];
static uint32_t qdesc[NQ][DW];
static uint32_t rdesc[NR][DW];

static inline uint32_t read_mcycle(void) {
  uint32_t v;
  asm volatile("csrr %0, mcycle" : "=r"(v));
  return v;
}

static inline uint32_t read_minstret(void) {
  uint32_t v;
  asm volatile("csrr %0, minstret" : "=r"(v));
  return v;
}

static uint32_t rng_state = 0x12345678u;
static uint32_t rng(void) {
  rng_state ^= rng_state << 13;
  rng_state ^= rng_state >> 17;
  rng_state ^= rng_state << 5;
  return rng_state;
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

static void put_hex8(uint8_t v) {
  static const char hx[] = "0123456789abcdef";
  char s[3];
  s[0] = hx[v >> 4];
  s[1] = hx[v & 15];
  s[2] = '\0';
  puts(s);
}

static void dump_image(const char *name, const uint8_t *p) {
  puts("BEGIN ");
  puts(name);
  puts("\n");
  for (int y = 0; y < H; y++) {
    for (int x = 0; x < W; x++) put_hex8(p[y * W + x]);
    puts("\n");
  }
  puts("END ");
  puts(name);
  puts("\n");
}

static void make_descriptors(void) {
  for (int i = 0; i < NQ; i++)
    for (int j = 0; j < DW; j++) qdesc[i][j] = rng();
  for (int i = 0; i < NR; i++)
    for (int j = 0; j < DW; j++) rdesc[i][j] = rng();
}

static void gaussian3x3(const uint8_t *in, uint8_t *out) {
  for (int x = 0; x < W; x++) {
    out[x] = in[x];
    out[(H - 1) * W + x] = in[(H - 1) * W + x];
  }
  for (int y = 1; y < H - 1; y++) {
    const uint8_t *r0 = in + (y - 1) * W;
    const uint8_t *r1 = in + y * W;
    const uint8_t *r2 = in + (y + 1) * W;
    out[y * W] = r1[0];
    out[y * W + W - 1] = r1[W - 1];
    for (int x = 1; x < W - 1; x++) {
      uint32_t s = r0[x - 1] + 2 * r0[x] + r0[x + 1]
                 + 2 * r1[x - 1] + 4 * r1[x] + 2 * r1[x + 1]
                 + r2[x - 1] + 2 * r2[x] + r2[x + 1];
      out[y * W + x] = (uint8_t)(s >> 4);
    }
  }
}

static void sobel_mag(const uint8_t *in, uint8_t *out) {
  for (int x = 0; x < W; x++) {
    out[x] = 0;
    out[(H - 1) * W + x] = 0;
  }
  for (int y = 1; y < H - 1; y++) {
    const uint8_t *r0 = in + (y - 1) * W;
    const uint8_t *r1 = in + y * W;
    const uint8_t *r2 = in + (y + 1) * W;
    out[y * W] = 0;
    out[y * W + W - 1] = 0;
    for (int x = 1; x < W - 1; x++) {
      int gx = (r0[x + 1] + 2 * r1[x + 1] + r2[x + 1])
             - (r0[x - 1] + 2 * r1[x - 1] + r2[x - 1]);
      int gy = (r2[x - 1] + 2 * r2[x] + r2[x + 1])
             - (r0[x - 1] + 2 * r0[x] + r0[x + 1]);
      if (gx < 0) {
        gx = -gx;
      }
      if (gy < 0) {
        gy = -gy;
      }
      int m = gx + gy;
      if (m > 255) {
        m = 255;
      }
      out[y * W + x] = (uint8_t)m;
    }
  }
}

static inline uint32_t popcount32(uint32_t x) {
  x = x - ((x >> 1) & 0x55555555u);
  x = (x & 0x33333333u) + ((x >> 2) & 0x33333333u);
  x = (x + (x >> 4)) & 0x0F0F0F0Fu;
  return (x * 0x01010101u) >> 24;
}

static uint32_t hamming_match(void) {
  uint32_t total = 0;
  for (int q = 0; q < NQ; q++) {
    uint32_t best = 0xFFFFFFFFu;
    for (int r = 0; r < NR; r++) {
      uint32_t d = 0;
      for (int j = 0; j < DW; j++) {
        d += popcount32(qdesc[q][j] ^ rdesc[r][j]);
      }
      if (d < best) {
        best = d;
      }
    }
    total += best;
  }
  return total;
}

static uint32_t checksum(const uint8_t *p, int n) {
  uint32_t s = 0;
  for (int i = 0; i < n; i++) s = s * 31u + p[i];
  return s;
}

static void report(const char *name, uint32_t cyc, uint32_t ins) {
  puts(name);
  puts(" cycles=");
  put_dec(cyc);
  puts(" instr=");
  put_dec(ins);
  puts(" CPIx100=");
  put_dec(cyc * 100u / ins);
  puts("\n");
}

#define MEASURE(name, stmt)                              \
  do {                                                   \
    uint32_t c0 = read_mcycle(), i0 = read_minstret();   \
    stmt;                                                \
    uint32_t c1 = read_mcycle(), i1 = read_minstret();   \
    report(name, c1 - c0, i1 - i0);                      \
  } while (0)

int main(void) {
  uint32_t hd = 0;

  puts("\n=== img_bench: baseline Ibex (test image) ===\n");
  make_descriptors();

  MEASURE("gaussian3x3", gaussian3x3(test_img, blur));
  MEASURE("sobel_mag  ", sobel_mag(blur, grad));
  MEASURE("hamming    ", hd = hamming_match());

  puts("checksum blur=");
  put_dec(checksum(blur, W * H));
  puts(" grad=");
  put_dec(checksum(grad, W * H));
  puts(" hamming_total=");
  put_dec(hd);
  puts("\n");

  dump_image("blur", blur);
  dump_image("grad", grad);
  puts("done\n");

  while (1) {
    asm volatile("wfi");
  }
  return 0;
}
