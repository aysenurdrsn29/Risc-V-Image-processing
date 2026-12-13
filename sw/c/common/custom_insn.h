// Custom instructions (CUSTOM-0 opcode 0x0B), see ibex_custom_unit.sv.
#ifndef CUSTOM_INSN_H_
#define CUSTOM_INSN_H_

#include <stdint.h>

// POPCOUNT: number of 1 bits in x.  .insn r opcode, funct3, funct7, rd, rs1, rs2
static inline uint32_t popcount_hw(uint32_t x) {
  uint32_t r;
  asm volatile(".insn r 0x0B, 0, 0, %0, %1, x0" : "=r"(r) : "r"(x));
  return r;
}

#endif  // CUSTOM_INSN_H_
