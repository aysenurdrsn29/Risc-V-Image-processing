// Copyright lowRISC contributors.
// Licensed under the Apache License, Version 2.0, see LICENSE for details.
// SPDX-License-Identifier: Apache-2.0

// This is the top level that connects the demo system to the virtual devices.
module top_verilator (input logic clk_i, rst_ni);

  localparam ClockFrequency = 50_000_000;
  localparam BaudRate       = 115_200;

  logic uart_sys_rx, uart_sys_tx;

  // Instantiating the Ibex Demo System.
  ibex_demo_system #(
    .GpiWidth       ( 8                   ),
    .GpoWidth       ( 16                  ),
    .PwmWidth       ( 12                  ),
    .ClockFrequency ( ClockFrequency      ),
    .BaudRate       ( BaudRate            ),
    .RegFile        ( ibex_pkg::RegFileFF )
  ) u_ibex_demo_system (
    //Input
    .clk_sys_i (clk_i),
    .rst_sys_ni(rst_ni),
    .uart_rx_i (uart_sys_rx),

    //Output
    .uart_tx_o(uart_sys_tx),

    // tie off JTAG
    .trst_ni(1'b1),
    .tms_i  (1'b0),
    .tck_i  (1'b0),
    .td_i   (1'b0),
    .td_o   (    ),

    // Remaining IO
    .gp_i      (0),
    .gp_o      ( ),
    .pwm_o     ( ),
    .spi_rx_i  (0),
    .spi_tx_o  ( ),
    .spi_sck_o ( ),

    // CAMERA (simulation): a frame buffer filled from a file, and a fake camera status
    .frame_addr_o     (frame_addr),
    .frame_rdata_i    (frame_rdata),
    .cam_freeze_o     (cam_freeze),
    .cam_frame_ready_i(cam_frame_ready),
    .cam_init_done_i  (1'b1),
    .cam_init_err_i   (1'b0),
    .cam_chip_id_i    (16'h5640)
  );

  // CAMERA (simulation): test image, pixel i = i % 251
  logic [14:0] frame_addr;
  logic [31:0] frame_rdata;
  logic        cam_freeze, cam_frame_ready;

  frame_buffer #(
    .WIDTH(32), .DEPTH(19200), .ADDR_W(15),
    .INIT_FILE("dv/verilator/frame_test.mem")
  ) u_sim_frame (
    .clk_a(clk_i), .we_a(1'b0), .addr_a(15'd0), .din_a(32'd0),
    .clk_b(clk_i), .addr_b(frame_addr), .dout_b(frame_rdata)
  );

  // the fake camera answers a freeze a few clocks later
  logic [3:0] freeze_dly;
  always_ff @(posedge clk_i or negedge rst_ni) begin
    if (!rst_ni) freeze_dly <= '0;
    else         freeze_dly <= {freeze_dly[2:0], cam_freeze};
  end
  assign cam_frame_ready = freeze_dly[3];

  // Virtual UART
  uartdpi #(
    .BAUD(BaudRate),
    .FREQ(ClockFrequency)
  ) u_uartdpi (
    .clk_i,
    .rst_ni,
    .active (1'b1       ),
    .tx_o   (uart_sys_rx),
    .rx_i   (uart_sys_tx)
  );
endmodule
