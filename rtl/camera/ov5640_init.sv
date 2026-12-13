module ov5640_init #(
  parameter int    CLK_PER_MS = 50000,              // clocks in 1 ms (50 MHz -> 50000)
  parameter        INIT_FILE  = "ov5640_init.mem"  // register table, see mem/gen_tables.py
) (
  input  logic        clk,
  input  logic        rst_n,
  output logic        cam_pwdn,       
  output logic        cam_rst_n,      
  output logic        sioc,
  inout  wire         siod,
  output logic [15:0] chip_id,        
  output logic        init_done,
  output logic        init_err
);

  localparam [3:0] PWR_WAIT1 = 4'd0,
                   PWR_WAIT2 = 4'd1,
                   PWR_WAIT3 = 4'd2,
                   READ_ID_H = 4'd3,
                   READ_ID_L = 4'd4,
                   CHECK_ID  = 4'd5,
                   SOFT_RST  = 4'd6,
                   TABLE     = 4'd7,
                   DONE      = 4'd8,
                   ERROR     = 4'd9,
                   SOFT_WAIT  = 4'd10,
                   TABLE_WAIT = 4'd11;
  logic [3:0]  state;
  logic [23:0] wait_cnt;
  logic        sent;
  logic        sccb_start;
  logic        sccb_rw;
  logic [15:0] sccb_addr;
  logic [7:0]  sccb_wdata;
  logic [7:0]  sccb_rdata;
  logic        sccb_busy;
  logic        sccb_done;
  logic        sccb_ack_err;
  logic [23:0] init_rom [0:255];
  logic [7:0]  rom_idx;
  logic [23:0] entry;

  initial $readmemh(INIT_FILE, init_rom);
  assign entry = init_rom[rom_idx];
  sccb_master u_sccb (
    .clk(clk), .rst_n(rst_n), .start(sccb_start), .rw(sccb_rw),
    .reg_addr(sccb_addr), .wdata(sccb_wdata), .rdata(sccb_rdata),
    .busy(sccb_busy), .done(sccb_done), .ack_err(sccb_ack_err),
    .sioc(sioc), .siod(siod)
  );

  always_ff @(posedge clk) begin
    if (!rst_n) begin
      state      <= PWR_WAIT1;
      wait_cnt   <= 24'd0;
      cam_pwdn   <= 1'b1;
      cam_rst_n  <= 1'b0;
      chip_id    <= 16'd0;
      init_done  <= 1'b0;
      init_err   <= 1'b0;
      sccb_start <= 1'b0;
      sccb_rw    <= 1'b0;
      sccb_addr  <= 16'd0;
      sccb_wdata <= 8'd0;
      sent       <= 1'b0;
      rom_idx    <= 8'd0;
    end else begin
      sccb_start <= 1'b0;
      case (state)
        PWR_WAIT1: begin
          cam_pwdn  <= 1'b1;
          cam_rst_n <= 1'b0;
          if (wait_cnt == CLK_PER_MS - 1) begin
            wait_cnt <= 24'd0;
            state    <= PWR_WAIT2;
          end else begin
            wait_cnt <= wait_cnt + 24'd1;
          end
        end
        PWR_WAIT2: begin
        cam_pwdn <= 1'b0;
        if (wait_cnt == CLK_PER_MS - 1) begin
        wait_cnt <= 24'd0;    
        state <= PWR_WAIT3;
        end else begin
        wait_cnt <= wait_cnt + 24'd1;        
        end
        end
        PWR_WAIT3: begin
        cam_rst_n <= 1'b1;
        if (wait_cnt == 20 * CLK_PER_MS - 1) begin
        wait_cnt <= 24'd0;
          state <= READ_ID_H;
        end else begin
        wait_cnt <= wait_cnt + 24'd1;        
        end 
        end
        READ_ID_H: begin
          if (!sent) begin
            sccb_rw    <= 1'b1;
            sccb_addr  <= 16'h300A;
            sccb_start <= 1'b1;
            sent       <= 1'b1;
          end else if (sccb_done) begin
            chip_id[15:8] <= sccb_rdata;
            sent          <= 1'b0;
            if (sccb_ack_err)
              state <= ERROR;
            else
              state <= READ_ID_L;
          end
        end
        READ_ID_L: begin
          if (!sent) begin
            sccb_rw    <= 1'b1;
            sccb_addr  <= 16'h300B;
            sccb_start <= 1'b1;
            sent       <= 1'b1;
          end else if (sccb_done) begin
            chip_id[7:0] <= sccb_rdata;
            sent          <= 1'b0;
            if (sccb_ack_err)
              state <= ERROR;
            else
              state <= CHECK_ID;
          end
        end
        CHECK_ID: begin
        if (chip_id == 16'h5640) begin
        state <= SOFT_RST;
        end
        else begin
        state <= ERROR;
        end
        end
        SOFT_RST: begin
          if (!sent) begin
            sccb_rw <= 1'b0;
            sccb_addr <= 16'h3008;
            sccb_wdata <= 8'h82;
            sccb_start <= 1'b1;
            sent       <= 1'b1;
          end else if (sccb_done) begin
            sent <= 1'b0;
            if (sccb_ack_err)
              state <= ERROR;
            else
              state <= SOFT_WAIT;
          end
        end
        SOFT_WAIT: begin
        cam_rst_n <= 1'b1;
        if (wait_cnt == 5 * CLK_PER_MS - 1) begin
        wait_cnt <= 24'd0;
          state <= TABLE;
        end else begin
        wait_cnt <= wait_cnt + 24'd1;        
        end 
        end 
        TABLE: begin
          if (entry[23:8] == 16'hFFFE) begin
          state <= DONE;
          end else if (entry[23:8] == 16'hFFFF) begin
          state <= TABLE_WAIT;
          end else if (!sent) begin
            sccb_rw <= 1'b0;
            sccb_addr <= entry[23:8];
            sccb_wdata <= entry[7:0];
            sccb_start <= 1'b1;
            sent       <= 1'b1;
          end else if (sccb_done) begin
          sent <= 1'b0;
            if (sccb_ack_err) begin
              state <= ERROR;
            end
            else begin
            rom_idx <= rom_idx + 8'd1;
          end
          end
        end
        
        TABLE_WAIT: begin
          if (wait_cnt == entry[7:0] * CLK_PER_MS - 1) begin
            wait_cnt <= 24'd0;
            rom_idx  <= rom_idx + 8'd1;
            state    <= TABLE;
          end else begin
            wait_cnt <= wait_cnt + 24'd1;
          end
        end               
        DONE: begin
        init_done <= 1'b1;
        end
        ERROR: begin
        init_err <= 1'b1;    
        end           
        default: state <= state;
      endcase
    end
  end       
endmodule
