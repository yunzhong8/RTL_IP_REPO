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
//`include xxx.h
/*
 bpu #(
    parameter BtbDataElemLen =32,
    parameter BhtDataElemLen = 2,
    parameter DataDepth=128
 )bpu_item(
    .clk     () ,
    .rst_n   () ,

    .i_btb_we (),
    .i_waddr  (),
    .i_btb_wdata (),
    .i_actual_taken (),//该pc是否实际发生跳转，1表示跳转，0表示非跳转
    .i_pc_bht_state (),//这个pc访问bht时候的值(不是更新值)

    .i_re (),
    .i_raddr (),
    .o_btb_rdata (),
    .o_btb_miss  (),//为1表示btb没有命中（因为btb中可能没有保存对应的数据）
    .o_bht_state ()//根据pc预测出的跳转状态
);
*/
// module bpu #(
//     parameter BtbDataElemLen =32,
//     parameter BhtDataElemLen = 2,
//     parameter DataDepth=128
//  )(
//     input  wire  clk      ,
//     input  wire  rst_n    ,

//     input wire [(1+$clog2(DataDepth)+BtbDataElemLen+1+BhtDataElemLen)-1]i_update_data,
//     input wire i_btb_we,
//     input wire [$clog2(DataDepth)-1:0]i_waddr,
//     input wire [BtbDataElemLen-1:0]i_btb_wdata,
//     input wire i_actual_taken,//该pc是否实际发生跳转，1表示跳转，0表示非跳转
//     input wire [BhtDataElemLen-1:0]i_pc_bht_state,//这个pc访问bht时候的值(不是更新值)

//     input wire [(1+$clog2(DataDepth))-1:0]
//     input  wire  i_re,
//     input  wire  [$clog2(DataDepth)-1:0]i_raddr,
//     output wire [(BtbDataElemLen+1+BhtDataElemLen)-1:0]
//     output wire  [DataElemLen-1:0] o_btb_rdata,
//     output wire  o_btb_miss ,//为1表示btb没有命中（因为btb中可能没有保存对应的数据）
//     output wire  [DataElemLen-1:0] o_bht_state//根据pc预测出的跳转状态
 
// );
/*
bpu #(
    parameter BtbDataElemLen =32,
    parameter BhtDataElemLen = 2,
    parameter DataDepth=128
 )(
    .clk     () ,
    .rst_n   () ,

    .i_update_data_bus(),
    .i_read_data_bus(),
   
    .o_read_data_bus()
);

*/
module bpu #(
    parameter BtbDataElemLen =32,
    parameter BhtDataElemLen = 2,
    parameter DataDepth=128
 )(
    input  wire  clk      ,
    input  wire  rst_n    ,

    input wire [(1+$clog2(DataDepth)+BtbDataElemLen+1+BhtDataElemLen)-1:0]i_update_data_bus,
    input wire [(1+$clog2(DataDepth))-1:0] i_read_data_bus,
   
    output wire [(BtbDataElemLen+1+BhtDataElemLen)-1:0] o_read_data_bus
    
 
);

/***************************************input variable define(输入变量定义)**************************************/
    wire i_btb_we;
    wire [$clog2(DataDepth)-1:0]i_waddr;
    wire [BtbDataElemLen-1:0]i_btb_wdata;

    wire i_actual_taken;//该pc是否实际发生跳转，1表示跳转，0表示非跳转
    wire [BhtDataElemLen-1:0]i_pc_bht_state;//这个pc访问bht时候的值(不是更新值)

    wire  i_re;
    wire  [$clog2(DataDepth)-1:0]i_raddr;
/***************************************output variable define(输出变量定义)**************************************/
     wire  o_btb_miss ;//为1表示btb没有命中（因为btb中可能没有保存对应的数据）
     wire  [BtbDataElemLen-1:0] o_btb_rdata;
  
     wire  [BhtDataElemLen-1:0] o_bht_state;//根据pc预测出的跳转状态
/***************************************parameter define(常量定义)**************************************/

/***************************************inner variable define(内部变量定义)**************************************/

/****************************************input decode(输入解码)***************************************/
assign {i_btb_we,i_waddr,i_btb_wdata,
i_actual_taken,i_pc_bht_state
}=i_update_data_bus;

assign {i_re,i_raddr}=i_read_data_bus;
/****************************************output code(输出解码)***************************************/
assign o_read_data_bus = {o_btb_miss,o_btb_rdata,o_bht_state};
/*******************************complete logical function (逻辑功能实现)*******************************/

Btb  #(
    BtbDataElemLen,DataDepth
 ) btbItem (
    .clk     (clk),
    .rst_n   (rst_n),

    .i_we    (i_btb_we),
    .i_waddr (i_waddr),
    .i_wdata (i_btb_wdata),

    .i_re    (i_re),
    .i_raddr (i_raddr),
    .o_rdata (o_btb_rdata),
    .o_miss  (o_btb_miss) //为1表示btb没有命中（因为btb中可能没有保存对应的数据）
       
);


Bht  #(
    BhtDataElemLen,DataDepth
) bhbItem (
    .clk     (clk),
    .rst_n   (rst_n),

    .i_we    (i_btb_we),
    .i_waddr (i_waddr),
    .i_actual_taken (i_actual_taken),
    .i_pc_bht_state(i_pc_bht_state),

    .i_re    (i_re),
    .i_raddr (i_raddr),
    .o_bht_state (o_bht_state)
);
     
    
endmodule
