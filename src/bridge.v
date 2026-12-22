module bridge(input wire clk,rst,test_start,valid,accept,input wire [7:0] din,
 output wire ready,available,output wire [7:0] dout,output reg done,fail);
 localparam HEADER=0,CMD=1,LOAD=2,SEND=3,READ=4;
 reg [2:0] state,n;
 reg [63:0] data;
 reg [8:0] remaining;
 reg testing;
 reg [3:0] expected;
 wire cr,ir,ov,err;
 wire [31:0] result;
 wire [3:0] idx;
 assign ready=!rst && (state==LOAD || (state==HEADER && !(test_start && n==0)));
 assign available=!rst && state==READ && ov && !testing;
 assign dout=result[8*n[1:0]+:8];
 wire pop=state==READ && (testing || (accept && n==3));
 atlas_npu core(.clk(clk),.rst(rst),.cmd_valid(state==CMD),.cmd_ready(cr),
 .cmd_k(remaining),.cmd_quant(testing?1'b0:data[9]),.cmd_relu(testing?1'b0:data[10]),
 .cmd_shift(testing?5'd0:data[15:11]),.cmd_error(err),
 .in_valid(state==SEND),.in_ready(ir),.in_a(data[31:0]),.in_b(data[63:32]),
 .out_valid(ov),.out_ready(pop),.out_index(idx),.out_data(result));
 wire signed [31:0] row=1+expected[3:2];
 wire signed [31:0] col=1+expected[1:0];
 always @(posedge clk) begin
 if(rst) begin state<=HEADER;n<=0;done<=0;fail<=0;testing<=0;expected<=0;data<=0;remaining<=0;end
 else case(state)
 HEADER: if(test_start && n==0) begin
 testing<=1;done<=0;fail<=0;expected<=0;remaining<=2;state<=CMD;
 data<=64'hfcfdfeff_04030201;
 end else if(valid) begin
 done<=0;fail<=0;
 data[8*n+:8]<=din;
 if(n==1) begin
 n<=0;remaining<={din[0],data[7:0]};
 if({din[0],data[7:0]}==0 || {din[0],data[7:0]}>256) begin fail<=1;done<=1;end
 else state<=CMD;
 end else n<=1;
 end
 CMD: if(cr) state<=testing?SEND:LOAD;
 LOAD: if(valid) begin data[8*n+:8]<=din;n<=n+1'b1;if(n==7) state<=SEND;end
 SEND: if(ir) begin remaining<=remaining-1'b1;
 if(remaining==1) state<=READ;else state<=testing?SEND:LOAD; end
 READ: if(ov && (testing || accept)) begin
 if(testing || n==3) begin
 n<=0;
 if(testing && (idx!=expected || result!=(-2*row*col))) fail<=1;
 expected<=expected+1'b1;
 if(idx==15) begin state<=HEADER;testing<=0;done<=1;end
 end else n<=n+1'b1;
 end
 default: state<=HEADER;
 endcase
 end
endmodule
