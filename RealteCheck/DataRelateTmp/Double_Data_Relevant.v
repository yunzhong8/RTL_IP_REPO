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
module Double_Data_Relevant#(parameter  RegsAddrLen=5,
    parameter  RegsDataLen =32
)(
input wire [RegsAddrLen+RegsDataLen+1:0] i_ex_to_bus,
input wire [RegsAddrLen+RegsDataLen+1:0] i_mem_to_bus,
input wire [RegsAddrLen+RegsDataLen:0] i_wb_to_bus,
input wire [(RegsDataLen+1)*2-1:0]   i_regs_rdatas,
input wire [RegsAddrLen*2+2-1:0] i_regs_raddrs,

output wire [RegsDataLen*2+2-1:0]o_rectify_data
);

/***************************************input variable define(输入变量定义)**************************************/

wire [RegsDataLen-1:0] i_reg1_read_data,i_reg2_read_data;
wire i_reg1_read_data_ready,i_reg2_read_data_ready;
wire [RegsAddrLen-1:0] i_reg1_read_addr,i_reg2_read_addr;
wire i_reg1_re,i_reg2_re;
/***************************************output variable define(输出变量定义)**************************************/
wire [RegsDataLen:0]o_reg1_rectify_data,o_reg2_rectify_data;
/***************************************parameter define(常量定义)**************************************/

/***************************************inner variable define(内部变量定义)**************************************/

/****************************************input decode(输入解码)***************************************/
assign {i_reg1_re,i_reg1_read_addr,i_reg2_re,i_reg2_read_addr}=i_regs_raddrs;
assign {i_reg1_read_data_ready,i_reg1_read_data,i_reg2_read_data_ready,i_reg2_read_data}=i_regs_rdatas;
/****************************************output code(输出解码)***************************************/
assign o_rectify_data={o_reg1_rectify_data,o_reg2_rectify_data};
/*******************************complete logical function (逻辑功能实现)*******************************/

//对第一个读地址进行检查
Data_Relevant #( RegsAddrLen,RegsDataLen)Data_Relevant_item1(
    .i_ex_to_bus(i_ex_to_bus),
    .i_mem_to_bus(i_mem_to_bus),
    .i_wb_to_bus(i_wb_to_bus),
    .i_regs_rmsg({i_reg1_re,i_reg1_read_addr,i_reg1_read_data}),
    .o_rectify_data(o_reg1_rectify_data)
);

//对第二个读地址进行检查
Data_Relevant #( RegsAddrLen,RegsDataLen)Data_Relevant_item2(
    .i_ex_to_bus(i_ex_to_bus),
    .i_mem_to_bus(i_mem_to_bus),
    .i_wb_to_bus(i_wb_to_bus),
    .i_regs_rmsg({i_reg2_re,i_reg2_read_addr,i_reg2_read_data}),
    .o_rectify_data(o_reg2_rectify_data)
);

endmodule
