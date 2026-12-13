// ZedBoard top level: Ibex demo system + OV5640 camera + VGA.
// New file next to your top_zedboard.sv (that one is not changed).
//   Camera  -> dvp_capture -> BRAM 1 (8 bit)  -> VGA (live image)
//                          -> BRAM 2 (32 bit) -> Ibex bus at 0x80100000 (frozen frame)
//   Camera control register for Ibex at 0x80005000 (freeze, frame_ready, init status, chip id)
//   UART on Pmod JA to the ESP32, 1 Mbaud (set BAUD_RATE below; the ESP32 must use the same)
module top_zedboard_cam #(
  parameter SRAMInitFile  = "",
  parameter CamInitFile   = "ov5640_init.mem",      // give an absolute path, like SRAMInitFile
  parameter int BAUD_RATE = 1_000_000
) (
  input  logic       IO_CLK,        // 100 MHz
  input  logic       BTN_C,          // reset
  input  logic [7:0] SW,
  output logic [7:0] LED,
  input  logic       UART_RX,
  output logic       UART_TX,

  input  logic       CAM_PCLK,
  input  logic       CAM_VSYNC,
  input  logic       CAM_HREF,
  input  logic [7:0] CAM_D,
  output logic       CAM_SIOC,
  inout  wire        CAM_SIOD,
  output logic       CAM_RESET,
  output logic       CAM_PWDN,

  output logic [3:0] VGA_R,
  output logic [3:0] VGA_G,
  output logic [3:0] VGA_B,
  output logic       VGA_HS,
  output logic       VGA_VS
);

  logic clk_sys, rst_sys_n;

  // camera <-> Ibex signals
  logic [14:0] frame_addr;
  logic [31:0] frame_rdata;
  logic        cam_freeze, cam_frame_ready, cam_init_done, cam_init_err;
  logic [15:0] cam_chip_id;
  logic [7:0]  gp_o;

  ibex_demo_system #(
    .GpiWidth     ( 8            ),
    .GpoWidth     ( 8            ),
    .PwmWidth     ( 1            ),
    .BaudRate     ( BAUD_RATE    ),
    .SRAMInitFile ( SRAMInitFile )
  ) u_ibex_demo_system (
    .clk_sys_i (clk_sys),
    .rst_sys_ni(rst_sys_n),
    .gp_i      (SW),
    .gp_o      (gp_o),
    .pwm_o     (),
    .uart_rx_i (UART_RX),
    .uart_tx_o (UART_TX),
    .spi_rx_i  (1'b0),
    .spi_tx_o  (),
    .spi_sck_o (),

    .frame_addr_o     (frame_addr),
    .frame_rdata_i    (frame_rdata),
    .cam_freeze_o     (cam_freeze),
    .cam_frame_ready_i(cam_frame_ready),
    .cam_init_done_i  (cam_init_done),
    .cam_init_err_i   (cam_init_err),
    .cam_chip_id_i    (cam_chip_id),

    .trst_ni(1'b1),
    .tms_i  (1'b0),
    .tck_i  (1'b0),
    .td_i   (1'b0),
    .td_o   ()
  );

  assign LED = gp_o;

  clkgen_xil7series clkgen (
    .IO_CLK,
    .IO_RST_N (~BTN_C),
    .clk_sys,
    .rst_sys_n
  );

  // ---------------- camera ----------------
  logic [1:0] prst_sync;
  logic       prst_n;
  always_ff @(posedge CAM_PCLK) prst_sync <= {prst_sync[0], rst_sys_n};
  assign prst_n = prst_sync[1];

  ov5640_init #(
    .CLK_PER_MS(50000),             // clk_sys is 50 MHz
    .INIT_FILE (CamInitFile)
  ) u_cam_init (
    .clk      (clk_sys),
    .rst_n    (rst_sys_n),
    .cam_pwdn (CAM_PWDN),
    .cam_rst_n(CAM_RESET),
    .sioc     (CAM_SIOC),
    .siod     (CAM_SIOD),
    .chip_id  (cam_chip_id),
    .init_done(cam_init_done),
    .init_err (cam_init_err)
  );

  logic        we1, we2, frame_tick;
  logic [16:0] addr1;
  logic [14:0] addr2;
  logic [7:0]  din1;
  logic [31:0] din2;

  dvp_capture u_cap (
    .pclk(CAM_PCLK), .rst_n(prst_n),
    .vsync(CAM_VSYNC), .href(CAM_HREF), .d(CAM_D),
    .freeze(cam_freeze), .frame_ready(cam_frame_ready), .frame_tick(frame_tick),
    .we1(we1), .addr1(addr1), .din1(din1),
    .we2(we2), .addr2(addr2), .din2(din2)
  );

  // BRAM 1: live image for the VGA
  logic [16:0] vga_addr;
  logic [7:0]  vga_data;

  frame_buffer #(.WIDTH(8), .DEPTH(76800), .ADDR_W(17)) u_fb_vga (
    .clk_a(CAM_PCLK), .we_a(we1), .addr_a(addr1), .din_a(din1),
    .clk_b(clk_sys),  .addr_b(vga_addr), .dout_b(vga_data)
  );

  // BRAM 2: frozen frame for Ibex
  frame_buffer #(.WIDTH(32), .DEPTH(19200), .ADDR_W(15)) u_fb_ibex (
    .clk_a(CAM_PCLK), .we_a(we2), .addr_a(addr2), .din_a(din2),
    .clk_b(clk_sys),  .addr_b(frame_addr), .dout_b(frame_rdata)
  );

  vga_frame #(.CLK_DIV(2)) u_vga (
    .clk(clk_sys), .rst_n(rst_sys_n),
    .fb_addr(vga_addr), .fb_data(vga_data),
    .vga_r(VGA_R), .vga_g(VGA_G), .vga_b(VGA_B),
    .vga_hs(VGA_HS), .vga_vs(VGA_VS)
  );

endmodule
