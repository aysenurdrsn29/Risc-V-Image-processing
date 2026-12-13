`timescale 1ns/1ps

// Checks POPCOUNT in ibex_custom_unit against $countones:
// fixed values first, then 1000 random inputs.
module tb_custom_unit;

  logic [2:0]  funct3 = 3'b000;
  logic [31:0] a = 0, b = 0;
  wire  [31:0] result;
  integer      errors = 0;

  ibex_custom_unit dut (
    .funct3_i(funct3), .operand_a_i(a), .operand_b_i(b), .result_o(result)
  );

  task check(input logic [31:0] value);
    begin
      a = value;
      b = $random;          // rs2 must not change the result
      #1;
      if (result !== $countones(value)) begin
        errors++;
        $display("popcount(%h): got %0d expected %0d", value, result, $countones(value));
      end
    end
  endtask

  initial begin
    check(32'h00000000);    // 0
    check(32'hFFFFFFFF);    // 32
    check(32'h55555555);    // 16
    check(32'hAAAAAAAA);    // 16
    check(32'h80000001);    // 2
    check(32'h00000001);    // 1
    check(32'h80000000);    // 1
    repeat (1000) check($random);

    funct3 = 3'b001;        // unused funct3 must give 0
    a = 32'hFFFFFFFF; #1;
    if (result !== 0) begin errors++; $display("funct3=001 should give 0"); end

    if (errors == 0) $display("PASS: 1007 values + unused funct3");
    else             $display("FAIL: %0d errors", errors);
    $finish;
  end

endmodule
