// Stand-alone camera test for the ZedBoard (no Ibex).
//   - powers up and configures the OV5640 (ov5640_init)
//   - shows the chip ID and status on the LEDs (select with SW1..SW0)
//   - shows the live camera image on the VGA monitor
// SW1 SW0 | LEDs
//   0   0 | chip_id[15:8]  (0x56 = 0101_0110 when the camera answers)
//   0   1 | chip_id[7:0]   (0x40 = 0100_0000)
//   1   0 | {pclk_alive, frame_tick, href_seen, 0, 0, 0, init_err, init_done}
//   1   1 | frame counter (counts camera frames)
// BTN_C = reset.
module cam_test_top #(
  parameter int    CLK_PER_MS = 100000,               // GCLK is 100 MHz
  parameter        INIT_FILE  = "ov5640_init.mem"
) (
  input  logic       GCLK,
  input  logic       BTN_C,
  input  logic [1:0] SW,
  output logic [7:0] LED,

  input  logic       CAM_PCLK,
  input  logic       CAM_VSYNC,
  input  logic       CAM_HREF,
  input  logic [7:0] CAM_D,
  output logic       CAM_SIOC,
  inout  wire        CAM_SIOD,
  output logic       CAM_RESET,      // active low reset of the camera
  output logic       CAM_PWDN,       // 1 = camera power down

  output logic [3:0] VGA_R,
  output logic [3:0] VGA_G,
  output logic [3:0] VGA_B,
  output logic       VGA_HS,
  output logic       VGA_VS
);

  // ---------------- resets ----------------
  logic [1:0] rst_sync;
  logic       rst_n;
  always_ff @(posedge GCLK) rst_sync <= {rst_sync[0], ~BTN_C};
  assign rst_n = rst_sync[1];

  logic [1:0] prst_sync;
  logic       prst_n;
  always_ff @(posedge CAM_PCLK) prst_sync <= {prst_sync[0], rst_n};
  assign prst_n = prst_sync[1];

  // ---------------- camera control ----------------
  logic [15:0] chip_id;
  logic        init_done, init_err;

  ov5640_init #(
    .CLK_PER_MS(CLK_PER_MS),
    .INIT_FILE (INIT_FILE)
  ) u_init (
    .clk      (GCLK),
    .rst_n    (rst_n),
    .cam_pwdn (CAM_PWDN),
    .cam_rst_n(CAM_RESET),
    .sioc     (CAM_SIOC),
    .siod     (CAM_SIOD),
    .chip_id  (chip_id),
    .init_done(init_done),
    .init_err (init_err)
  );

  // ---------------- capture ----------------
  logic        we1, we2;
  logic [16:0] addr1;
  logic [14:0] addr2;
  logic [7:0]  din1;
  logic [31:0] din2;
  logic        frame_ready, frame_tick;

  dvp_capture u_cap (
    .pclk(CAM_PCLK), .rst_n(prst_n),
    .vsync(CAM_VSYNC), .href(CAM_HREF), .d(CAM_D),
    .freeze(1'b0), .frame_ready(frame_ready), .frame_tick(frame_tick),
    .we1(we1), .addr1(addr1), .din1(din1),
    .we2(we2), .addr2(addr2), .din2(din2)      // BRAM 2 is not used in this test
  );

  // ---------------- frame buffer + VGA ----------------
  logic [16:0] vga_addr;
  logic [7:0]  vga_data;

  frame_buffer #(.WIDTH(8), .DEPTH(76800), .ADDR_W(17)) u_fb_vga (
    .clk_a(CAM_PCLK), .we_a(we1), .addr_a(addr1), .din_a(din1),
    .clk_b(GCLK),     .addr_b(vga_addr), .dout_b(vga_data)
  );

  vga_frame #(.CLK_DIV(4)) u_vga (
    .clk(GCLK), .rst_n(rst_n),
    .fb_addr(vga_addr), .fb_data(vga_data),
    .vga_r(VGA_R), .vga_g(VGA_G), .vga_b(VGA_B),
    .vga_hs(VGA_HS), .vga_vs(VGA_VS)
  );

  // ---------------- debug signals (camera clock) ----------------
  logic [23:0] pclk_cnt;
  logic        href_seen;
  logic [7:0]  frame_cnt;
  logic        tick_d;

  always_ff @(posedge CAM_PCLK) begin
    if (!prst_n) begin
      pclk_cnt  <= '0;
      href_seen <= 1'b0;
      frame_cnt <= '0;
      tick_d    <= 1'b0;
    end else begin
      pclk_cnt <= pclk_cnt + 24'd1;
      if (CAM_HREF) href_seen <= 1'b1;
      tick_d <= frame_tick;
      if (tick_d != frame_tick) frame_cnt <= frame_cnt + 8'd1;
    end
  end

  // LEDs only change slowly, so reading camera-clock signals here is fine
  always_comb begin
    case (SW)
      2'b00:   LED = chip_id[15:8];
      2'b01:   LED = chip_id[7:0];
      2'b10:   LED = {pclk_cnt[23], frame_tick, href_seen, 3'b000, init_err, init_done};
      default: LED = frame_cnt;
    endcase
  end

endmodule
