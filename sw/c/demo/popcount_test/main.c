// Tests the POPCOUNT custom instruction and measures the speed-up
// on a Hamming distance loop (256-bit descriptors, like ORB/BRIEF).
#include <stdint.h>

#include "custom_insn.h"
#include "demo_system.h"

#define NUM_DESC 64
#define WORDS    8     // 8 x 32 = 256 bits

static uint32_t desc_a[NUM_DESC][WORDS];
static uint32_t desc_b[NUM_DESC][WORDS];

static uint32_t popcount_sw(uint32_t x) {
  x = x - ((x >> 1) & 0x55555555u);
  x = (x & 0x33333333u) + ((x >> 2) & 0x33333333u);
  x = (x + (x >> 4)) & 0x0F0F0F0Fu;
  return (x * 0x01010101u) >> 24;
}

static uint32_t rng = 12345;
static uint32_t next_rand(void) {
  rng = rng * 1664525u + 1013904223u;
  return rng;
}

int main(void) {
  puts("popcount_test\n");

  // 1. correctness: hardware vs software on fixed and random values
  uint32_t errors = 0;
  uint32_t fixed[] = {0x00000000u, 0xFFFFFFFFu, 0x55555555u, 0x80000001u, 0x00000001u};
  for (int i = 0; i < 5; i++) {
    if (popcount_hw(fixed[i]) != popcount_sw(fixed[i])) errors++;
  }
  for (int i = 0; i < 1000; i++) {
    uint32_t v = next_rand();
    if (popcount_hw(v) != popcount_sw(v)) errors++;
  }
  puts("errors=");
  puthex(errors);
  puts("\n");

  // 2. speed: Hamming distance between all pairs of descriptors
  for (int i = 0; i < NUM_DESC; i++) {
    for (int w = 0; w < WORDS; w++) {
      desc_a[i][w] = next_rand();
      desc_b[i][w] = next_rand();
    }
  }

  uint32_t sum_sw = 0;
  reset_mcycle();
  for (int i = 0; i < NUM_DESC; i++)
    for (int j = 0; j < NUM_DESC; j++)
      for (int w = 0; w < WORDS; w++) sum_sw += popcount_sw(desc_a[i][w] ^ desc_b[j][w]);
  uint32_t cyc_sw = get_mcycle();

  uint32_t sum_hw = 0;
  reset_mcycle();
  for (int i = 0; i < NUM_DESC; i++)
    for (int j = 0; j < NUM_DESC; j++)
      for (int w = 0; w < WORDS; w++) sum_hw += popcount_hw(desc_a[i][w] ^ desc_b[j][w]);
  uint32_t cyc_hw = get_mcycle();

  puts("hamming sw: cycles=");
  puthex(cyc_sw);
  puts(" sum=");
  puthex(sum_sw);
  puts("\nhamming hw: cycles=");
  puthex(cyc_hw);
  puts(" sum=");
  puthex(sum_hw);
  puts(sum_sw == sum_hw ? "\nresult: MATCH\n" : "\nresult: MISMATCH\n");
  puts("done\n");

  while (1) {
  }
}
