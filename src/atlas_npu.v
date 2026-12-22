`default_nettype none
module atlas_npu (
    input wire clk, rst,
    input wire cmd_valid,
    output wire cmd_ready,
    input wire [8:0] cmd_k,
    input wire cmd_quant, cmd_relu,
    input wire [4:0] cmd_shift,
    output reg cmd_error,
    input wire in_valid,
    output wire in_ready,
    input wire [31:0] in_a, in_b,
    output wire out_valid,
    input wire out_ready,
    output wire [3:0] out_index,
    output wire signed [31:0] out_data
);
    localparam IDLE=2'd0, RUN=2'd1, DRAIN=2'd2, FLUSH=2'd3;
    reg [1:0] state;
    reg pending, raw_valid;
    always @(posedge clk) pending <= !rst && in_ready && in_valid;
    reg [8:0] left;
    reg quant, relu;
    reg [4:0] shift;
    reg [3:0] idx;
    wire signed [31:0] accum [0:15];
    assign cmd_ready = state == IDLE && !rst;
    assign in_ready = state == RUN && !rst;
    assign out_valid = state == DRAIN && raw_valid && !rst;
    assign out_index = idx;
    genvar i,j;
    generate for(i=0;i<4;i=i+1) begin: rows
      for(j=0;j<4;j=j+1) begin: cols
        reg signed [31:0] acc;
        wire signed [7:0] a = in_a[8*i+:8];
        wire signed [7:0] b = in_b[8*j+:8];
        wire signed [15:0] prod = a*b;
        reg signed [15:0] pipe_prod;
        always @(posedge clk) pipe_prod <= prod;
        assign accum[4*i+j] = acc;
        always @(posedge clk) begin
          if(rst || (cmd_ready && cmd_valid &&
                     cmd_k>=1 && cmd_k<=256))
            acc <= 0;
          else if(pending)
            acc <= acc + {{16{pipe_prod[15]}},pipe_prod};
        end
      end
    end endgenerate

    // Arithmetic shift rounds toward minus infinity, not nearest.
    // Prefetch once after FLUSH. Advance only on a complete word handshake.
    reg signed [31:0] raw;

    always @(posedge clk) begin
      if (rst || state != DRAIN) raw_valid <= 0;
      else begin
        raw_valid <= 1;
        if (!raw_valid) raw <= accum[0];
        else if (out_ready && idx != 15) raw <= accum[idx + 4'd1];
      end
    end
    wire signed [31:0] act = (relu && raw<0) ? 32'sd0 : raw;
    wire signed [31:0] scaled = act >>> shift;
    assign out_data = !quant ? act :
                     scaled > 32'sd127 ? 32'sd127 :
                     scaled < -32'sd128 ? -32'sd128 : scaled;

    always @(posedge clk) begin
      if(rst) begin
        state<=IDLE; left<=0; idx<=0;
        quant<=0; relu<=0; shift<=0; cmd_error<=0;
      end else begin
        cmd_error<=0;
        case(state)
          IDLE: if(cmd_valid) begin
            if(cmd_k==0 || cmd_k>256) cmd_error<=1;
            else begin
              left<=cmd_k; quant<=cmd_quant;
              relu<=cmd_relu; shift<=cmd_shift;
              idx<=0; state<=RUN;
            end
          end
          RUN: if(in_valid) begin
            left<=left-1'b1;
            if(left==1) state<=FLUSH;
          end
          FLUSH: state<=DRAIN;
          DRAIN: if(out_valid && out_ready) begin
            if(idx==15) state<=IDLE;
            else idx<=idx+1'b1;
          end
          default: state<=IDLE;
        endcase
      end
    end
endmodule
`default_nettype wire
