module frame_buffer #(
  parameter int    WIDTH     = 8,
  parameter int    DEPTH     = 76800,
  parameter int    ADDR_W    = 17,         // 2^17 = 131072 >= 76800
  parameter        INIT_FILE = ""
) (
  input  logic              clk_a,
  input  logic              we_a,
  input  logic [ADDR_W-1:0] addr_a,
  input  logic [WIDTH-1:0]  din_a,

  input  logic              clk_b,
  input  logic [ADDR_W-1:0] addr_b,
  output logic [WIDTH-1:0]  dout_b
);

  logic [WIDTH-1:0] mem [0:DEPTH-1];

  /* verilator lint_off WIDTH */
  initial if (INIT_FILE != "") $readmemh(INIT_FILE, mem);
  /* verilator lint_on WIDTH */

  always_ff @(posedge clk_a) begin
    if (we_a)
      mem[addr_a] <= din_a;
  end

  always_ff @(posedge clk_b) begin
    dout_b <= mem[addr_b];
  end

endmodule
