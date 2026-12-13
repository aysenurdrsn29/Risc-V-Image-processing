// 640x480 @ 60 Hz VGA output of a 320x240 gray frame buffer (each pixel drawn 2x2).
// Runs on the system clock; a pixel enable every CLK_DIV clocks gives the 25 MHz pixel rate
// (CLK_DIV = 4 for 100 MHz, CLK_DIV = 2 for 50 MHz).
// The frame buffer read port must use the same clock (clk) and has 1 clock read latency.
module vga_frame #(
  parameter int CLK_DIV = 2
) (
  input  logic        clk,
  input  logic        rst_n,

  output logic [16:0] fb_addr,     // to frame buffer read port
  input  logic [7:0]  fb_data,     // from frame buffer read port

  output logic [3:0]  vga_r,
  output logic [3:0]  vga_g,
  output logic [3:0]  vga_b,
  output logic        vga_hs,
  output logic        vga_vs
);

  // 640x480 timing in pixels / lines
  localparam int H_VIS = 640, H_FP = 16, H_SYNC = 96, H_BP = 48;   // total 800
  localparam int V_VIS = 480, V_FP = 10, V_SYNC = 2,  V_BP = 33;   // total 525
  localparam int H_TOT = H_VIS + H_FP + H_SYNC + H_BP;
  localparam int V_TOT = V_VIS + V_FP + V_SYNC + V_BP;

  logic [$clog2(CLK_DIV)-1:0] div_cnt;
  logic       pix_en;
  logic [9:0] hcnt;
  logic [9:0] vcnt;
  logic       active, hs_now, vs_now;
  logic [8:0] x;            // 0..319
  logic [7:0] y;            // 0..239

  // pixel enable
  always_ff @(posedge clk) begin
    if (!rst_n) div_cnt <= '0;
    else        div_cnt <= (div_cnt == CLK_DIV - 1) ? '0 : div_cnt + 1'b1;
  end
  assign pix_en = (div_cnt == CLK_DIV - 1);

  // current pixel position and the frame buffer address for it
  assign active = (hcnt < H_VIS) && (vcnt < V_VIS);
  assign hs_now = ~((hcnt >= H_VIS + H_FP) && (hcnt < H_VIS + H_FP + H_SYNC));   // active low
  assign vs_now = ~((vcnt >= V_VIS + V_FP) && (vcnt < V_VIS + V_FP + V_SYNC));   // active low
  assign x = hcnt[9:1];
  assign y = vcnt[8:1];
  assign fb_addr = active ? ({9'd0, y} << 8) + ({9'd0, y} << 6) + {8'd0, x} : 17'd0;  // y*320 + x

  // The address of the current pixel was set right after the previous pixel enable,
  // so fb_data already holds its value here. Outputs and syncs are registered together.
  always_ff @(posedge clk) begin
    if (!rst_n) begin
      hcnt   <= '0;
      vcnt   <= '0;
      vga_hs <= 1'b1;
      vga_vs <= 1'b1;
      vga_r  <= '0;
      vga_g  <= '0;
      vga_b  <= '0;
    end else if (pix_en) begin
      vga_hs <= hs_now;
      vga_vs <= vs_now;
      vga_r  <= active ? fb_data[7:4] : 4'h0;
      vga_g  <= active ? fb_data[7:4] : 4'h0;
      vga_b  <= active ? fb_data[7:4] : 4'h0;

      if (hcnt == H_TOT - 1) begin
        hcnt <= '0;
        vcnt <= (vcnt == V_TOT - 1) ? '0 : vcnt + 10'd1;
      end else begin
        hcnt <= hcnt + 10'd1;
      end
    end
  end

endmodule
