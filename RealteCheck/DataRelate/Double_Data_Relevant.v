/*
*作者：zzq
*创建时间：2025-01-23
*email:3486829357@qq.com
*github:yunzhong8
*输入：
*输出：
*模块功能：这是一个用检查不同时钟周期的指令的WAR相关
*
*/
/*************\
bug:
\*************/
//`include xxx.h
/*
Double_Data_Relevant#(
parameter  RegsAddrLen=5,
    parameter  RegsDataLen =32,
    parameter  WInstNum=2
)(
    .i_w_to_bus(),
    .i_regs_rdatas(),
    .i_regs_raddrs(),
    .o_rectify_data()
);
*/
module Double_Data_Relevant#(parameter  RegsAddrLen=5,
    parameter  RegsDataLen =32
)(
	i_ex_to_bus,
	i_mem_to_bus,
	i_wb_to_bus,
	i_regs_rdatas,
	i_regs_raddrs,
	o_rectify_data
);
/***************************************parameter define(常量定义)**************************************/
localparam  WInstNum = 3;
localparam  RInstNum = 2;

localparam  ReadDataLen = (RegsDataLen+1);
localparam  ReadAddrLen = RegsAddrLen*1+1;
localparam  RectifyDataLen = (RegsDataLen+1);
localparam  WBusDataLen = RegsAddrLen+RegsDataLen+2;

/***************************************input variable define(输入变量定义)**************************************/
input wire [RegsAddrLen+RegsDataLen+1:0] i_ex_to_bus;
input wire [RegsAddrLen+RegsDataLen+1:0] i_mem_to_bus;
input wire [RegsAddrLen+RegsDataLen:0] i_wb_to_bus;
input wire [ReadDataLen*RInstNum-1:0]   i_regs_rdatas;
input wire [ReadAddrLen*RInstNum-1:0] i_regs_raddrs;
	
output wire [RectifyDataLen*RInstNum-1:0]o_rectify_data;

/***************************************output variable define(输出变量定义)**************************************/
	
/***************************************inner variable define(内部变量定义)**************************************/
wire [WBusDataLen*WInstNum-1:0] w_to_bus;

/****************************************input decode(输入解码)***************************************/
assign w_to_bus = {
    {i_wb_to_bus[RegsAddrLen+RegsDataLen],1'b1,
     i_wb_to_bus[RegsAddrLen+RegsDataLen-1:RegsDataLen],
     i_wb_to_bus[RegsDataLen-1:0]},
    i_mem_to_bus,
    i_ex_to_bus
};

/****************************************output code(输出解码)***************************************/

/*******************************complete logical function (逻辑功能实现)*******************************/
NM_Data_Relate #(RegsAddrLen,RegsDataLen,WInstNum,RInstNum) NM_Data_Relate_item(
    .i_w_to_bus(w_to_bus),
    .i_regs_rdatas_array(i_regs_rdatas),
    .i_regs_raddrs_array(i_regs_raddrs),
    .o_rectify_data_array(o_rectify_data)
);

endmodule
