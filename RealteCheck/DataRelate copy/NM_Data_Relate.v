/*
*作者：zzq
*创建时间：2025-01-27
*email:3486829357@qq.com
*github:yunzhong8
*输入：
*输出：
*模块功能：
* 
*/
/*************\
bug:
\*************/
//`include xxx.h
module xxxx  #(
    parameter  RegsAddrLen = 5,
    parameter  RegsDataLen =32,
    parameter  WInstNum=2,
    parameter  RInstNum=2,

 )(
    i_w_to_bus,
    i_regs_rdatas_array,
    i_regs_raddrs_array,
    o_rectify_data_array
       
);
/***************************************parameter define(常量定义)**************************************/
genvar i;
localparam ReadDataLen=RegsDataLen*2;
localparam ReadAddrLen=RegsAddrLen*2+2;
localparam RectifyDataLen=RegsDataLen*2+2;

/***************************************input variable define(输入变量定义)**************************************/

/***************************************output variable define(输出变量定义)**************************************/



/***************************************inner variable define(内部变量定义)**************************************/
input wire [ReadDataLen-1:0] regs_rdatas[RInstNum-1:0];
input wire [ReadAddrLen-1:0] regs_raddrs[RInstNum-1:0];

output wire [ RectifyDataLe-1:0] rectify_data[RInstNum-1:0];
/****************************************input decode(输入解码)***************************************/
generate
    for(i=0;i<RInstNum;i=i+1)begin
        assign regs_raddrs[i] = i_regs_raddrs_array[(i+1)*ReadAddrLen:i*ReadAddrLen];
        assign regs_rdatas[i] = i_regs_rdatas_array[(i+1)*ReadDataLen:i*ReadDataLen];
        assign o_rectify_data_array[(i+1)*RectifyDataLen:i*RectifyDataLen]=rectify_data[i];
    end
endgenerate

/****************************************output code(输出解码)***************************************/

/*******************************complete logical function (逻辑功能实现)*******************************/

generate
    for(i=0;i<RInstNum;i=i+1)begin
         Double_Data_Relevant#(
            RegsAddrLen=5,
            RegsDataLen =32,
            WInstNum=2
        )(
            .i_w_to_bus(i_w_to_bus),
            .i_regs_rdatas(regs_rdatas),
            .i_regs_raddrs(regs_raddrs),
            .o_rectify_data(rectify_data[i])
        ); 
            
    end
   
    
endmodule
