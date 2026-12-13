module sccb_master (
  input  logic        clk,    
  input  logic        rst_n,
  input  logic        start,    
  input  logic        rw,       
  input  logic [15:0] reg_addr,
  input  logic [7:0]  wdata,
  output logic [7:0]  rdata,
  output logic        busy,
  output logic        done,     
  output logic        ack_err,  
  output logic        sioc,
  inout  wire         siod
);

  localparam [2:0] IDLE       = 3'd0,
                   START      = 3'd1,
                   WRITE_BYTE = 3'd2,
                   READ_BYTE  = 3'd3,
                   STOP       = 3'd4,
                   DONE       = 3'd5;

  logic [2:0] state;
  logic [6:0] tick_cnt;   
  logic       tick;
  logic [1:0] phase;
  logic [3:0] bit_cnt;   
  logic [1:0] byte_idx;
  logic       second_half;
  logic       siod_low;   
  logic        rw_r;
  logic [15:0] addr_r;
  logic [7:0]  wdata_r;
  logic [7:0] cur_byte;
  logic [1:0] last_idx;

  assign siod = siod_low ? 1'b0 : 1'bz;

          always_comb begin
            case (byte_idx)
            2'd0: cur_byte = second_half ? 8'h79 : 8'h78;
            2'd1: cur_byte = addr_r[15:8];
            2'd2: cur_byte = addr_r[7:0];
            default: cur_byte = wdata_r; //2'd3
            endcase  
          if (second_half) begin
            last_idx = 2'd0;
          end 
          else if (rw_r)begin
            last_idx = 2'd2;
          end
          else begin 
            last_idx = 2'd3;
          end
          end

  always_ff @(posedge clk) begin
    if (!rst_n) begin
      tick_cnt <= 7'd0;
      tick     <= 1'b0;
    end else begin
      if (tick_cnt == 7'd124) begin
        tick_cnt <= 7'd0;
        tick     <= 1'b1;
      end else begin
        tick_cnt <= tick_cnt + 7'd1;
        tick     <= 1'b0;
      end
    end
  end

  
  always_ff @(posedge clk) begin
    if (!rst_n) begin
      state <= IDLE;
      done <= 1'b0;
      rw_r <= 1'b0;
      addr_r <= 16'd0;
      wdata_r <= 8'd0;
      phase <= 2'd0;
      bit_cnt <= 4'd0;
      byte_idx <= 2'd0;
      second_half <= 1'b0;
      siod_low <= 1'b0;
      sioc <= 1'b1;
      rdata <= 8'd0;
      busy <= 1'b0;
      ack_err <= 1'b0;

    end else begin
      done <= 1'b0;
      case (state)
        IDLE:       begin  
            if(start) begin
              state <= START;
              rw_r <= rw;
              addr_r <= reg_addr;
              wdata_r <= wdata;
              phase <= 2'd0;
              bit_cnt <= 4'd0;
              byte_idx <= 2'd0;
              second_half <= 1'b0;
              siod_low <= 1'b0;
              sioc <= 1'b1;
              rdata <= 8'd0;
              busy <= 1'b1;
              ack_err <= 1'b0;
            end
        end
        START:      if (tick) begin
          case (phase)
            2'd0: begin
              siod_low <= 1'b0;
              sioc <= 1'b1;
              phase <= 2'd1;
            end
            2'd1: begin
              siod_low <= 1'b1;
              phase <= 2'd2;
            end
            2'd2: begin
              sioc <= 1'b0;
              phase <= 2'd3;
            end
            2'd3: begin
              bit_cnt <= 4'd0;
              state <= WRITE_BYTE;
              phase <= 2'd0;
              byte_idx <= 2'd0; //?
            end
          endcase
        end
        WRITE_BYTE: if (tick) begin
        case (phase)
          2'd0: begin
              sioc <= 1'b0;
              siod_low <= (bit_cnt < 4'd8) ? ~cur_byte[3'd7 - bit_cnt[2:0]] : 1'b0;
              phase <= 2'd1;
            end
            2'd1: begin
              sioc <= 1'b1;
              phase <= 2'd2;
            end
            2'd2: begin
            ack_err <= (bit_cnt == 4'd8 && siod == 1'b1) ? 1'b1 : ack_err;
              phase <= 2'd3;
            end
            2'd3: begin
              sioc <= 1'b0;
              phase <= 2'd0;
              if (bit_cnt < 4'd8) begin
              bit_cnt <= bit_cnt + 4'd1;
              end 
              else if (bit_cnt == 4'd8) begin 
                bit_cnt <= 4'd0;
              if (byte_idx == last_idx) begin
                if (second_half == 1'b1) begin
                  state <= READ_BYTE;
                end
                else begin
                  state <= STOP;
                end
              end
              else begin 
                byte_idx <= byte_idx + 2'd1; 
              end
            end
            end
          endcase
        end
        READ_BYTE:  if (tick) begin
        case (phase)
        2'd0 : begin
        sioc <= 1'b0;
        siod_low <= 1'b0;
        phase <= 2'd1;
        end
        2'd1 : begin
        sioc <= 1'b1;
        phase <= 2'd2;
        end
        2'd2 : begin
        if (bit_cnt < 4'd8) begin
        rdata <= {rdata[6:0], siod};  
        end
        phase <= 2'd3;
        end
        2'd3 : begin
        sioc <= 1'b0;
        if (bit_cnt < 4'd8) begin 
          bit_cnt <= bit_cnt + 4'd1;
        end
        else if (bit_cnt == 4'd8) begin
        bit_cnt <= 4'd0;
        state <= STOP;
        end
        phase <= 2'd0;
        end
        endcase
        end
        STOP:       if (tick) begin
          case (phase)
          2'd0: begin
            sioc <= 1'b0;
            siod_low <= 1'b1;
            phase <= 2'd1;
          end
          2'd1: begin
            sioc <= 1'b1;
            phase <= 2'd2;
          end
          2'd2: begin
            siod_low <= 1'b0;
            phase <= 2'd3;
          end
        2'd3: begin
          if (rw_r == 1'b1 && second_half == 1'b0) begin
            second_half <= 1'b1;
            byte_idx <= 2'd0;
            state <= START;
          end else begin
            state <= DONE;
          end
          phase <= 2'd0;
        end
          endcase
          end
        DONE:       begin
          done <= 1'b1;
          busy <= 1'b0;
          state <= IDLE;
          end
        default:    state <= IDLE;
      endcase
    end
  end
endmodule
