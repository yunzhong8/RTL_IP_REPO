/*
*作者：zzq
*创建时间：2025-01-27
*email:3486829357@qq.com
*github:yunzhong8
*输入：
*输出：
*模块功能：
* 这是一个组合逻辑读，时序逻辑写，双端口dram
*/
/*************\
bug:
\*************/
/*
Btb  #(
    parameter DataElemLen=128,
    parameter DataDepth=128
 ) btbItem (
    .clk     (),
    .rst_n   (),

    .i_we    (),
    .i_waddr (),
    .i_wdata (),

    .i_raddr (),
    .o_rdata (),
    .o_miss  () //为1表示btb没有命中（因为btb中可能没有保存对应的数据）
       
);
*/
module Btb  #(
    parameter DataElemLen=32,
    parameter DataDepth=128
 )(
    input  wire  clk      ,
    input  wire  rst_n    ,

    input wire i_we,
    input wire [$clog2(DataDepth)-1:0]i_waddr,
    input wire [DataElemLen-1:0]i_wdata,

    input wire i_re,
    input wire  [$clog2(DataDepth)-1:0]i_raddr,
    output wire  [DataElemLen-1:0] o_rdata,
    output wire  o_miss //为1表示btb没有命中（因为btb中可能没有保存对应的数据）
       
);

/***************************************input variable define(输入变量定义)**************************************/

/***************************************output variable define(输出变量定义)**************************************/

/***************************************parameter define(常量定义)**************************************/
localparam True=1'b1;
localparam Zeroword = {DataElemLen{1'b0}};
/***************************************inner variable define(内部变量定义)**************************************/
wire valid_we;
wire data_valid;
/****************************************input decode(输入解码)***************************************/


/****************************************output code(输出解码)***************************************/

/*******************************complete logical function (逻辑功能实现)*******************************/


dram #(DataElemLen,DataDepth)DatadramItem(
    //时序
    .clk ( clk)    ,
    .rst_n (rst_n)   ,
    .i_init_data(Zeroword),

    //写端口
    .i_we(i_we),
    .i_waddr(i_waddr) ,
    .i_wdata(i_wdata),

    //读端口
    .i_re(i_re),
    .i_raddr(i_raddr) ,
    .o_rdata(o_rdata)
);

//标记这个btb是不是保存了有效数据
dram #(1,DataDepth)ValidDramItem(
    //时序
    .clk ( clk)    ,
    .rst_n (rst_n)   ,
    .i_init_data(1'b0),

   

    //写端口
    .i_we(i_we),
    .i_waddr(i_waddr) ,
    .i_wdata(True),

    //读端口
    .i_re(i_re),
    .i_raddr(i_raddr) ,
    .o_rdata(data_valid)
);
assign o_miss = ~data_valid;
//assign o_miss = 1'b1;
    
endmodule
