`timescale 1ns/1ps

module tb_sccb_master;

  logic        clk = 0;
  logic        rst_n = 0;
  logic        start = 0;
  logic        rw = 0;
  logic [15:0] reg_addr = 0;
  logic [7:0]  wdata = 0;
  wire  [7:0]  rdata;
  wire         busy, done, ack_err, sioc;
  wire         siod;

  pullup(siod);

  always #10 clk = ~clk;

  sccb_master dut (
    .clk(clk), .rst_n(rst_n), .start(start), .rw(rw),
    .reg_addr(reg_addr), .wdata(wdata), .rdata(rdata),
    .busy(busy), .done(done), .ack_err(ack_err),
    .sioc(sioc), .siod(siod)
  );

  // ---------------- fake camera ----------------
  logic        cam_low   = 0;   // 1 = camera pulls SIOD low
  integer      bit_n     = 0;   // bit position in the current byte
  integer      byte_n    = 0;   // byte position in the transaction
  logic [7:0]  shift     = 0;   // bits collected from the master
  logic [15:0] cam_addr  = 0;   // register address sent by the master
  logic        will_read = 0;   // 0x79 received, send data next
  logic        reading   = 0;   // camera is sending data now
  logic [7:0]  tx_byte   = 0;   // byte the camera sends

  assign siod = cam_low ? 1'b0 : 1'bz;

  // START: SIOD falls while SIOC is high
  always @(negedge siod) begin
    if (sioc === 1'b1) begin
      bit_n   = 0;
      byte_n  = 0;
      reading = 0;
    end
  end

  // STOP: SIOD rises while SIOC is high
  always @(posedge siod) begin
    if (sioc === 1'b1 && rst_n === 1'b1)
      $display("%t: camera saw STOP", $time);
  end

  // rising SIOC: take one bit from the master
  always @(posedge sioc) begin
    if (!reading && bit_n < 8)
      shift = {shift[6:0], siod};
    bit_n = bit_n + 1;
  end

  // falling SIOC: decide what the camera puts on SIOD next
  always @(negedge sioc) begin
    if (bit_n == 8) begin
      if (!reading) begin
        cam_low = 1;                                   // ACK
        if (byte_n == 0 && shift == 8'h79) will_read = 1;
        if (byte_n == 1) cam_addr[15:8] = shift;
        if (byte_n == 2) cam_addr[7:0]  = shift;
        if (byte_n == 3) $display("%t: camera got write %h = %h", $time, cam_addr, shift);
        byte_n = byte_n + 1;
      end else begin
        cam_low = 0;                                   // master sends NACK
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

  // ---------------- test sequence ----------------
  task sccb_write(input [15:0] a, input [7:0] d);
    begin
      @(posedge clk);
      reg_addr <= a;
      wdata    <= d;
      rw       <= 1'b0;
      start    <= 1'b1;
      @(posedge clk);
      start <= 1'b0;
      wait (done);
      $display("write %h <= %h, ack_err=%b", a, d, ack_err);
      @(posedge clk);
    end
  endtask

  task sccb_read(input [15:0] a);
    begin
      @(posedge clk);
      reg_addr <= a;
      rw       <= 1'b1;
      start    <= 1'b1;
      @(posedge clk);
      start <= 1'b0;
      wait (done);
      $display("read  %h -> %h, ack_err=%b", a, rdata, ack_err);
      @(posedge clk);
    end
  endtask

  initial begin
    $timeformat(-6, 1, " us", 0);
    $dumpfile("tb/sccb.vcd");
    $dumpvars(0, tb_sccb_master);

    #100 rst_n = 1;
    #100;

    sccb_write(16'h3008, 8'h82);
    sccb_read (16'h300A);
    sccb_read (16'h300B);

    #20000 $finish;
  end

endmodule
