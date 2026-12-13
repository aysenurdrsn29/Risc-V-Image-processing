`timescale 1ns/1ps

module tb_ov5640_init;

  logic        clk = 0;
  logic        rst_n = 0;
  wire         sioc;
  wire         siod;
  wire         cam_pwdn, cam_rst_n;
  wire         init_done, init_err;
  wire  [15:0] chip_id;

  pullup(siod);

  always #10 clk = ~clk;

  ov5640_init #(.CLK_PER_MS(50), .INIT_FILE("mem/ov5640_init.mem")) dut (
    .clk(clk), .rst_n(rst_n),
    .cam_pwdn(cam_pwdn), .cam_rst_n(cam_rst_n),
    .sioc(sioc), .siod(siod),
    .chip_id(chip_id),
    .init_done(init_done), .init_err(init_err)
  );

  logic        cam_low   = 0;
  integer      bit_n     = 0;
  integer      byte_n    = 0;
  logic [7:0]  shift     = 0;
  logic [15:0] cam_addr  = 0;
  logic        will_read = 0;
  logic        reading   = 0;
  logic [7:0]  tx_byte   = 0;

  assign siod = cam_low ? 1'b0 : 1'bz;

  always @(negedge siod) begin
    if (sioc === 1'b1) begin
      bit_n   = 0;
      byte_n  = 0;
      reading = 0;
    end
  end

  always @(posedge siod) begin
    if (sioc === 1'b1 && rst_n === 1'b1)
      $display("%t: camera saw STOP", $time);
  end

  always @(posedge sioc) begin
    if (!reading && bit_n < 8)
      shift = {shift[6:0], siod};
    bit_n = bit_n + 1;
  end

  always @(negedge sioc) begin
    if (bit_n == 8) begin
      if (!reading) begin
        cam_low = 1;   // acknowledge
        if (byte_n == 0 && shift == 8'h79) will_read = 1;
        if (byte_n == 1) cam_addr[15:8] = shift;
        if (byte_n == 2) cam_addr[7:0]  = shift;
        if (byte_n == 3) $display("%t: camera got write %h = %h", $time, cam_addr, shift);
        byte_n = byte_n + 1;
      end else begin
        cam_low = 0;
      end
    end else if (bit_n == 9) begin
      bit_n   = 0;
      cam_low = 0;
      if (will_read) begin
        will_read = 0;
        reading   = 1;
        case (cam_addr)
          16'h300A: tx_byte = 8'h56;
          16'h300B: tx_byte = 8'h40;
          default:  tx_byte = 8'hFF;
        endcase
        cam_low = ~tx_byte[7];
      end else if (reading) begin
        reading = 0;
      end
    end else if (reading) begin
      cam_low = ~tx_byte[7 - bit_n];
    end
  end

  initial begin
    $timeformat(-6, 1, " us", 0);
    $dumpfile("tb/init.vcd");
    $dumpvars(0, tb_ov5640_init);

    #100 rst_n = 1;

    wait (init_done || init_err);
    $display("%t: init_done=%b init_err=%b chip_id=%h", $time, init_done, init_err, chip_id);

    #1000 $finish;
  end

endmodule
