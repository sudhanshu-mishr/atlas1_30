module tt_um_sudhanshu_atlas16(input wire [7:0] ui_in,output wire [7:0] uo_out,input wire [7:0] uio_in,output wire [7:0] uio_out,uio_oe,input wire ena,clk,rst_n);
wire ready,available,done,fail;
assign uio_oe=8'hf0;
assign uio_out={fail,done,available,ready,4'b0};
bridge u(clk,!rst_n || !ena,uio_in[2],uio_in[0],uio_in[1],ui_in,ready,available,uo_out,done,fail);
endmodule
