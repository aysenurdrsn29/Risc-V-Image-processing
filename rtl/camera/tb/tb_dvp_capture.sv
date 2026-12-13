`timescale 1ns/1ps

// Fake camera sends small 8x4 YUYV frames. Y value of pixel i in frame f = f*16 + i.
// Checks: BRAM 1 gets every frame, BRAM 2 stops on freeze, frame_ready works.
module tb_dvp_capture;

  localparam int W = 8;
  localparam int H = 4;
  localparam int N = W * H;

  logic       pclk = 0;
  logic       rst_n = 0;
  logic       vsync = 0, href = 0;
  logic [7:0] d = 0;
  logic       freeze = 0;
  wire        frame_ready, frame_tick;
  wire        we1, we2;
  wire [16:0] addr1;
  wire [14:0] addr2;
  wire [7:0]  din1;
  wire [31:0] din2;
  integer     errors = 0;

  always #20 pclk = ~pclk;          // 25 MHz camera clock

  dvp_capture #(.H_PIX(W), .V_PIX(H)) dut (
    .pclk(pclk), .rst_n(rst_n), .vsync(vsync), .href(href), .d(d),
    .freeze(freeze), .frame_ready(frame_ready), .frame_tick(frame_tick),
    .we1(we1), .addr1(addr1), .din1(din1),
    .we2(we2), .addr2(addr2), .din2(din2)
  );

  // the two frame buffers (read ports unused here, memory is checked directly)
  frame_buffer #(.WIDTH(8),  .DEPTH(N),   .ADDR_W(17)) fb1 (
    .clk_a(pclk), .we_a(we1), .addr_a(addr1), .din_a(din1),
    .clk_b(pclk), .addr_b(17'd0), .dout_b());
  frame_buffer #(.WIDTH(32), .DEPTH(N/4), .ADDR_W(15)) fb2 (
    .clk_a(pclk), .we_a(we2), .addr_a(addr2), .din_a(din2),
    .clk_b(pclk), .addr_b(15'd0), .dout_b());

  // one frame: VSYNC pulse, then H lines of 2*W bytes (Y U Y V ...)
  task send_frame(input integer f);
    integer y, x;
    begin
      @(negedge pclk) vsync = 1;
      repeat (4) @(negedge pclk);
      vsync = 0;
      repeat (4) @(negedge pclk);
      for (y = 0; y < H; y++) begin
        for (x = 0; x < 2 * W; x++) begin
          href = 1;
          d = (x % 2 == 0) ? (f * 16 + y * W + x / 2) : 8'h80;
          @(negedge pclk);
        end
        href = 0;
        d = 0;
        repeat (3) @(negedge pclk);
      end
      repeat (4) @(negedge pclk);
    end
  endtask

  task check_bram1(input integer f);
    integer i;
    begin
      for (i = 0; i < N; i++)
        if (fb1.mem[i] !== 8'(f * 16 + i)) begin
          errors++;
          $display("BRAM1 frame %0d pixel %0d: got %h", f, i, fb1.mem[i]);
        end
    end
  endtask

  task check_bram2(input integer f);
    integer i;
    logic [31:0] exp;
    begin
      for (i = 0; i < N / 4; i++) begin
        exp = {8'(f*16 + 4*i + 3), 8'(f*16 + 4*i + 2), 8'(f*16 + 4*i + 1), 8'(f*16 + 4*i)};
        if (fb2.mem[i] !== exp) begin
          errors++;
          $display("BRAM2 frame %0d word %0d: got %h, expected %h", f, i, fb2.mem[i], exp);
        end
      end
    end
  endtask

  initial begin
    #100 rst_n = 1;

    send_frame(1);
    send_frame(2);
    check_bram1(2);
    check_bram2(2);
    $display("frame 2 captured in both buffers");

    fork                             // Ibex asks for a frozen frame in the middle of frame 3
      send_frame(3);                 // frame 3 still goes to BRAM 2 (it started before freeze)
      #1500 freeze = 1;
    join
    send_frame(4);                   // at the start of frame 4 BRAM 2 stops
    check_bram1(4);
    check_bram2(3);
    if (!frame_ready) begin errors++; $display("frame_ready should be 1"); end
    send_frame(5);
    check_bram1(5);
    check_bram2(3);                  // still the frozen frame
    $display("freeze: BRAM1 shows frame 5, BRAM2 holds frame 3, frame_ready=%b", frame_ready);

    freeze = 0;
    repeat (4) @(negedge pclk);
    if (frame_ready) begin errors++; $display("frame_ready should be 0"); end
    send_frame(6);
    send_frame(7);
    check_bram2(7);
    $display("unfreeze: BRAM2 follows the camera again (frame 7)");

    if (errors == 0) $display("PASS");
    else             $display("FAIL: %0d errors", errors);
    $finish;
  end

endmodule
