`timescale 1ns/1ps

// Whole camera test design: fake camera answers SCCB, then sends one 320x240 YUYV frame.
// Checks the chip ID on the LEDs and some pixels on the VGA output.
module tb_cam_test_top;

  logic       gclk = 0, btnc = 1;
  logic [1:0] sw = 2'b00;
  wire  [7:0] led;
  logic       pclk = 0, vsync = 0, href = 0;
  logic [7:0] d = 0;
  wire        sioc, siod, cam_reset, cam_pwdn;
  wire  [3:0] vga_r, vga_g, vga_b;
  wire        vga_hs, vga_vs;
  integer     errors = 0;

  pullup(siod);
  always #5  gclk = ~gclk;      // 100 MHz board clock
  always #21 pclk = ~pclk;      // ~24 MHz camera pixel clock

  cam_test_top #(.CLK_PER_MS(100), .INIT_FILE("mem/ov5640_init_test.mem")) dut (
    .GCLK(gclk), .BTN_C(btnc), .SW(sw), .LED(led),
    .CAM_PCLK(pclk), .CAM_VSYNC(vsync), .CAM_HREF(href), .CAM_D(d),
    .CAM_SIOC(sioc), .CAM_SIOD(siod), .CAM_RESET(cam_reset), .CAM_PWDN(cam_pwdn),
    .VGA_R(vga_r), .VGA_G(vga_g), .VGA_B(vga_b), .VGA_HS(vga_hs), .VGA_VS(vga_vs)
  );

  // ---------- fake camera: SCCB part (same model as tb_ov5640_init) ----------
  logic        cam_low = 0;
  integer      bit_n = 0, byte_n = 0;
  logic [7:0]  shift = 0, tx_byte = 0;
  logic [15:0] cam_addr = 0;
  logic        will_read = 0, reading = 0;

  assign siod = cam_low ? 1'b0 : 1'bz;

  always @(negedge siod) if (sioc === 1'b1) begin bit_n = 0; byte_n = 0; reading = 0; end

  always @(posedge sioc) begin
    if (!reading && bit_n < 8) shift = {shift[6:0], siod};
    bit_n = bit_n + 1;
  end

  always @(negedge sioc) begin
    if (bit_n == 8) begin
      if (!reading) begin
        cam_low = 1;
        if (byte_n == 0 && shift == 8'h79) will_read = 1;
        if (byte_n == 1) cam_addr[15:8] = shift;
        if (byte_n == 2) cam_addr[7:0]  = shift;
        byte_n = byte_n + 1;
      end else cam_low = 0;
    end else if (bit_n == 9) begin
      bit_n = 0; cam_low = 0;
      if (will_read) begin
        will_read = 0; reading = 1;
        tx_byte = (cam_addr == 16'h300A) ? 8'h56 : (cam_addr == 16'h300B) ? 8'h40 : 8'hFF;
        cam_low = ~tx_byte[7];
      end else if (reading) reading = 0;
    end else if (reading) cam_low = ~tx_byte[7 - bit_n];
  end

  // ---------- fake camera: DVP part ----------
  function automatic [7:0] pix(input integer x, input integer y);
    pix = 8'((x + 2 * y) & 8'hFF);
  endfunction

  task send_frame;
    integer x, y;
    begin
      @(negedge pclk) vsync = 1;
      repeat (8) @(negedge pclk);
      vsync = 0;
      repeat (8) @(negedge pclk);
      for (y = 0; y < 240; y++) begin
        for (x = 0; x < 640; x++) begin
          href = 1;
          d = (x % 2 == 0) ? pix(x / 2, y) : 8'h80;
          @(negedge pclk);
        end
        href = 0; d = 0;
        repeat (20) @(negedge pclk);
      end
    end
  endtask

  // check what the VGA shows at screen position (h, v): image pixel (h/2, v/2)
  task check_vga(input integer h, input integer v);
    begin
      @(posedge gclk);
      while (!(dut.u_vga.pix_en && dut.u_vga.hcnt == h && dut.u_vga.vcnt == v)) @(posedge gclk);
      @(posedge gclk); #1;
      if (vga_r !== pix(h / 2, v / 2) >> 4) begin
        errors++;
        $display("VGA (%0d,%0d): got %h expected %h", h, v, vga_r, pix(h / 2, v / 2) >> 4);
      end
    end
  endtask

  initial begin
    $timeformat(-6, 1, " us", 0);
    #200 btnc = 0;

    wait (dut.init_done || dut.init_err);
    #100;
    sw = 2'b00; #20; $display("%t: init_done=%b, LEDs chip_id hi = %h", $time, dut.init_done, led);
    if (led !== 8'h56) errors++;
    sw = 2'b01; #20; $display("%t: LEDs chip_id lo = %h", $time, led);
    if (led !== 8'h40) errors++;

    send_frame();
    $display("%t: one camera frame sent", $time);

    check_vga(0, 0);
    check_vga(200, 100);
    check_vga(639, 479);
    check_vga(321, 255);
    $display("%t: VGA pixels checked", $time);

    if (errors == 0) $display("PASS");
    else             $display("FAIL: %0d errors", errors);
    $finish;
  end

endmodule
