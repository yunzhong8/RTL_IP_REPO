/*
*作者：zzq
*创建时间：2025-01-27
*email:3486829357@qq.com
*github:yunzhong8
*输入：
*输出：
*模块功能：
* 处理 RInstNum 个读端口和 WInstNum 个写回候选的数据相关
*/
/*************\
bug:
\*************/
//`include xxx.h
module NM_Data_Relate  #(
    parameter  RegsAddrLen = 5,
    parameter  RegsDataLen =32,
    parameter  WInstNum=3,
    parameter  RInstNum=2

 )(
    i_w_to_bus,
    i_regs_rdatas_array,
    i_regs_raddrs_array,
    o_rectify_data_array
);
/***************************************parameter define(常量定义)**************************************/
genvar i;
localparam WBusDataLen=RegsAddrLen+RegsDataLen+2;
localparam ReadDataLen=RegsDataLen+1;
localparam ReadAddrLen=RegsAddrLen+1;
localparam RectifyDataLen=RegsDataLen+1;

/***************************************input variable define(输入变量定义)**************************************/
input wire [WBusDataLen*WInstNum-1:0] i_w_to_bus;
input wire [ReadDataLen*RInstNum-1:0] i_regs_rdatas_array;
input wire [ReadAddrLen*RInstNum-1:0] i_regs_raddrs_array;

/***************************************output variable define(输出变量定义)**************************************/
output wire [RectifyDataLen*RInstNum-1:0] o_rectify_data_array;

/***************************************inner variable define(内部变量定义)**************************************/
wire [ReadDataLen-1:0] regs_rdatas[RInstNum-1:0];
wire [ReadAddrLen-1:0] regs_raddrs[RInstNum-1:0];
wire [RectifyDataLen-1:0] rectify_data[RInstNum-1:0];
wire [RegsDataLen-1:0] regs_read_data[RInstNum-1:0];
wire regs_read_ready[RInstNum-1:0];
wire [RegsAddrLen-1:0] regs_read_addr[RInstNum-1:0];
wire regs_re[RInstNum-1:0];

/****************************************input decode(输入解码)***************************************/
generate
    for(i=0;i<RInstNum;i=i+1)begin: read_msg_decode
        assign regs_raddrs[i] = i_regs_raddrs_array[(i+1)*ReadAddrLen-1:i*ReadAddrLen];
        assign regs_rdatas[i] = i_regs_rdatas_array[(i+1)*ReadDataLen-1:i*ReadDataLen];
        assign {regs_re[i],regs_read_addr[i]}=regs_raddrs[i];
        assign {regs_read_ready[i],regs_read_data[i]}=regs_rdatas[i];
        assign o_rectify_data_array[(i+1)*RectifyDataLen-1:i*RectifyDataLen]=rectify_data[i];
    end
endgenerate

/****************************************output code(输出解码)***************************************/

/*******************************complete logical function (逻辑功能实现)*******************************/
generate
    for(i=0;i<RInstNum;i=i+1)begin: relate_check
        Data_Relevant #( RegsAddrLen,RegsDataLen,WInstNum) Data_Relevant_item(
            .i_regs_wmsg_array(i_w_to_bus),
            .i_regs_rmsg({regs_re[i],regs_read_addr[i],regs_read_data[i]}),
            .o_rectify_data(rectify_data[i])
        );
    end
endgenerate

endmodule
