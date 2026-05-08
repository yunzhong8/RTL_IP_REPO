/*
*作者：zzq
*创建时间：2025-01-27
*email:3486829357@qq.com
*github:yunzhong8
*输入：
*输出：
*模块功能：
* Fully Associative Memory 这是一个全相连存储器
* 支持读，和写，和查找
*/
/*************\
bug:
\*************/
//`include xxx.h
module fam  #(
    parameter DataLen=128,
    parameter TagLen=128,
    parameter DataDepth=64
 )(
    input  wire  clk      ,
    input  wire  rst_n    ,

    //按照地址写入
    i_we,i_tag,i_tag,i_wdata,
    //按照地址读出

    //按照tag查找
    i_fe,i_tag, o_find_sucess,o_data//输入查找使能和查找tag，输出读出数据
       
);

/***************************************input variable define(输入变量定义)**************************************/

/***************************************output variable define(输出变量定义)**************************************/

/***************************************parameter define(常量定义)**************************************/
genvar i;
localparam AddrLen = $clog2(DataDepth);
/***************************************inner variable define(内部变量定义)**************************************/
wire match[DataDepth-1:0];
/****************************************input decode(输入解码)***************************************/


/****************************************output code(输出解码)***************************************/
reg [DataLen-1:0]DataRegs[DataDepth-1:0];
reg [TagLen-1:0]TagLenRegs[DataDepth-1:0];
wire [AddrLen-1:0]hit_addr;
/*******************************complete logical function (逻辑功能实现)*******************************/
always @( posedge clk )begin
    if(i_we)begin
        DataRegs[]
    end
end

//检查是否存在tag匹配的
generate 
    for(i=0;i<DataDepth;i++)begin
       assign match[i] = TagLenRegs[i]==i_tag;
    end
endgenerate

//如果有一个bit为1则表示存在
assign o_find_sucess = &match;

//将匹配情况的热独码转成二进制表示
log2nEncoder #(
   DataLen
) log2nEncoder_Item (
    .in(match),          // 输入 (one-hot 编码)
    .out(hit_addr)          // 输出 (二进制编码)
);

//使用地址访问数据寄存器堆
o_data = DataRegs[hit_addr];

endmodule
