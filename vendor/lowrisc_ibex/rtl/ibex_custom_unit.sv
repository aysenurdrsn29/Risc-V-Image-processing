// Custom instruction unit (CUSTOM-0 opcode, 0001011, R-type: rd = op(rs1, rs2)).
// funct3 selects the operation:
//   000  POPCOUNT  rd = number of 1 bits in rs1
// New operations (DOT4, MACC, ...) are added here with a new funct3 value.
module ibex_custom_unit (
  input  logic [2:0]  funct3_i,
  input  logic [31:0] operand_a_i,
  input  logic [31:0] operand_b_i,
  output logic [31:0] result_o
);

  logic [5:0] popcount;
  logic       unused;

  assign unused = ^operand_b_i;   // rs2 is not used by POPCOUNT

  // add up the 32 bits (synthesis builds an adder tree)
  always_comb begin
    popcount = 6'd0;
    for (int i = 0; i < 32; i++) begin
      popcount = popcount + {5'd0, operand_a_i[i]};
    end
  end

  always_comb begin
    unique case (funct3_i)
      3'b000:  result_o = {26'd0, popcount};
      default: result_o = 32'd0;
    endcase
  end

endmodule
