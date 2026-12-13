// Camera control register on the Ibex bus (one 32-bit register at offset 0x0).
//   write: bit 0 = freeze (1 = ask the camera to keep the current frame in BRAM 2)
//   read : bit 0      freeze (what Ibex wrote)
//          bit 1      frame_ready (a complete frozen frame is in BRAM 2)
//          bit 2      init_done
//          bit 3      init_err
//          bits 31:16 chip_id (0x5640)
// Same bus rules as the other devices: the answer comes one clock after the request.
module cam_regs (
  input  logic        clk_i,
  input  logic        rst_ni,

  input  logic        device_req_i,
  input  logic [31:0] device_addr_i,
  input  logic        device_we_i,
  input  logic [3:0]  device_be_i,
  input  logic [31:0] device_wdata_i,
  output logic        device_rvalid_o,
  output logic [31:0] device_rdata_o,

  output logic        freeze_o,
  input  logic        frame_ready_i,    // from the camera clock domain
  input  logic        init_done_i,
  input  logic        init_err_i,
  input  logic [15:0] chip_id_i
);

  logic [1:0] ready_sync;
  logic       unused;

  assign unused = ^{device_addr_i, device_be_i[3:1], device_wdata_i[31:1]};

  always_ff @(posedge clk_i or negedge rst_ni) begin
    if (!rst_ni) begin
      freeze_o        <= 1'b0;
      ready_sync      <= 2'b00;
      device_rvalid_o <= 1'b0;
      device_rdata_o  <= '0;
    end else begin
      ready_sync      <= {ready_sync[0], frame_ready_i};
      device_rvalid_o <= device_req_i;

      if (device_req_i && device_we_i && device_be_i[0])
        freeze_o <= device_wdata_i[0];

      device_rdata_o <= {chip_id_i, 12'd0, init_err_i, init_done_i, ready_sync[1], freeze_o};
    end
  end

endmodule
