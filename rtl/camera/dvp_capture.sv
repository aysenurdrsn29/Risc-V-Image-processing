// Captures the Y (gray) bytes of a YUYV camera stream and writes them to two frame buffers.
//   BRAM 1 (VGA):  one 8-bit pixel per address,  address = y * H_PIX + x
//   BRAM 2 (Ibex): four pixels per 32-bit word,  word address = pixel index / 4
//                  pixel 4k is in bits [7:0], pixel 4k+3 is in bits [31:24]
// freeze = 1: BRAM 2 stops being written at the next frame start, then frame_ready = 1.
// Everything here runs on the camera pixel clock (pclk).
module dvp_capture #(
  parameter int H_PIX      = 320,
  parameter int V_PIX      = 240,
  parameter bit VSYNC_HIGH = 1'b1     // 1: VSYNC pulse is high (either works, see notes)
) (
  input  logic        pclk,
  input  logic        rst_n,
  input  logic        vsync,
  input  logic        href,
  input  logic [7:0]  d,

  input  logic        freeze,         // from Ibex (other clock domain)
  output logic        frame_ready,    // to Ibex (synchronize on that side)
  output logic        frame_tick,     // toggles once per frame (for an LED)

  // BRAM 1: VGA copy, one pixel per address
  output logic        we1,
  output logic [16:0] addr1,
  output logic [7:0]  din1,

  // BRAM 2: Ibex copy, four pixels per word
  output logic        we2,
  output logic [14:0] addr2,
  output logic [31:0] din2
);

  localparam int NUM_PIX = H_PIX * V_PIX;

  logic        vs;
  logic        vs_d;
  logic        frame_start;
  logic        byte_phase;
  logic [16:0] pix_cnt;
  logic [23:0] word_buf;
  logic [1:0]  freeze_sync;
  logic        write2_en;

  assign vs          = VSYNC_HIGH ? vsync : ~vsync;
  assign frame_start = vs & ~vs_d;

  // freeze comes from another clock: pass it through two flip-flops
  always_ff @(posedge pclk) begin
    if (!rst_n) freeze_sync <= 2'b00;
    else        freeze_sync <= {freeze_sync[0], freeze};
  end

  always_ff @(posedge pclk) begin
    if (!rst_n) begin
      vs_d        <= 1'b0;
      byte_phase  <= 1'b0;
      pix_cnt     <= '0;
      word_buf    <= '0;
      write2_en   <= 1'b1;
      frame_ready <= 1'b0;
      frame_tick  <= 1'b0;
      we1         <= 1'b0;
      addr1       <= '0;
      din1        <= '0;
      we2         <= 1'b0;
      addr2       <= '0;
      din2        <= '0;
    end else begin
      we1  <= 1'b0;
      we2  <= 1'b0;
      vs_d <= vs;

      if (frame_start) begin
        pix_cnt    <= '0;
        byte_phase <= 1'b0;
        frame_tick <= ~frame_tick;
        if (!freeze_sync[1]) begin
          write2_en <= 1'b1;                     // normal: keep updating BRAM 2
        end else if (frame_ready) begin
          write2_en <= 1'b0;                     // already frozen: hold the frame
        end else if (write2_en) begin
          write2_en   <= 1'b0;                   // the frame that just ended is complete
          frame_ready <= 1'b1;
        end else begin
          write2_en <= 1'b1;                     // freeze came back quickly: take one full new frame
        end
      end else if (!href) begin
        byte_phase <= 1'b0;                      // every line starts with a Y byte
      end else if (byte_phase) begin
        byte_phase <= 1'b0;                      // U or V byte: skip
      end else begin
        byte_phase <= 1'b1;                      // Y byte
        if (pix_cnt < NUM_PIX) begin
          we1   <= 1'b1;
          addr1 <= pix_cnt;
          din1  <= d;
          case (pix_cnt[1:0])
            2'd0: word_buf[7:0]   <= d;
            2'd1: word_buf[15:8]  <= d;
            2'd2: word_buf[23:16] <= d;
            default: begin
              if (write2_en) begin
                we2   <= 1'b1;
                addr2 <= pix_cnt[16:2];
                din2  <= {d, word_buf};
              end
            end
          endcase
          pix_cnt <= pix_cnt + 17'd1;
        end
      end

      if (!freeze_sync[1]) frame_ready <= 1'b0;
    end
  end

endmodule
