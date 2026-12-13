#include <stdint.h>
#include "demo_system.h"

#define CPU_HZ 50000000u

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

static uint32_t fib(uint32_t n) {
  uint32_t a = 0, b = 1;
  for (uint32_t i = 0; i < n; i++) {
    uint32_t t = a + b;
    a = b;
    b = t;
  }
  return a;
}

static int is_prime(uint32_t n) {
  if (n < 2) {
    return 0;
  }
  for (uint32_t d = 2; d * d <= n; d++) {
    if (n % d == 0) {
      return 0;
    }
  }
  return 1;
}

static void wait_cycles(uint32_t n) {
  uint32_t start = read_mcycle();
  while ((uint32_t)(read_mcycle() - start) < n) {
  }
}

int main(void) {
  puts("\nHello from my first program on Ibex!\n");

  for (uint32_t i = 0; i < 20; i++) {
    puts("fib(");
    put_dec(i);
    puts(") = ");
    put_dec(fib(i));
    puts("\n");
  }

  uint32_t c0 = read_mcycle();
  uint32_t count = 0;
  for (uint32_t n = 0; n < 1000; n++) {
    count += is_prime(n);
  }
  uint32_t c1 = read_mcycle();

  puts("primes below 1000: ");
  put_dec(count);
  puts(" (");
  put_dec(c1 - c0);
  puts(" cycles)\n");

  uint32_t seconds = 0;
  while (1) {
    wait_cycles(CPU_HZ);
    seconds++;
    puts("uptime: ");
    put_dec(seconds);
    puts(" s\n");
  }
  return 0;
}