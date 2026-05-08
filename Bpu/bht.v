
/*
*作者：zzq
*创建时间：2025-01-27
*email:3486829357@qq.com
*github:yunzhong8
*输入：
*输出：
*模块功能：
* 这是一个bht模块，我还是打算把bht的update更新逻辑放在这个模块里面，原因是：可以减少这个模块的使用难度，
如果可以随机放在CPU流水线内部的话，就会导致初学者不知道如何放置bht_update的位置，熟悉Bht逻辑的应该可以自己进行修改的
*/
/*************\
bug:
\*************/
/*
Bht  #(
    parameter DataElemLen=2,
    parameter DataDepth=128
 ) btbItem (
    .clk     (),
    .rst_n   (),

    .i_we    (),
    .i_waddr (),
    .i_actual_taken (),
    .i_pc_bht_state()

    .i_re    ()
    .i_raddr (),
    .o_bht_state ()
);
*/

module Bht  #(
    parameter DataElemLen=2,
    parameter DataDepth=128
 )(
    input  wire  clk      ,
    input  wire  rst_n    ,

    input wire i_we,
    input wire [$clog2(DataDepth)-1:0]i_waddr,
    input wire i_actual_taken,//该pc是否实际发生跳转，1表示跳转，0表示非跳转
    input wire [DataElemLen-1:0]i_pc_bht_state,//这个pc访问bht时候的值(不是更新值)

    input wire  i_re,
    input wire  [$clog2(DataDepth)-1:0]i_raddr,
    output wire  [DataElemLen-1:0] o_bht_state//根据pc预测出的跳转状态
 
       
);

/***************************************input variable define(输入变量定义)**************************************/

/***************************************output variable define(输出变量定义)**************************************/

/***************************************parameter define(常量定义)**************************************/
localparam True=1'b1;
/***************************************inner variable define(内部变量定义)**************************************/
wire valid_we;
wire data_valid;

wire [1:0]bht_update_state;
wire update_en;
/****************************************input decode(输入解码)***************************************/


/****************************************output code(输出解码)***************************************/

/*******************************complete logical function (逻辑功能实现)*******************************/
bht_update  bht_update_item(

    .i_bht_state(i_pc_bht_state),    //输入该指令在bht的预测结果
    .i_actual_taken(i_actual_taken), //输入指令实际跳转情况，1表示实际跳转，0表示实际未跳转

     .o_update_en(update_en),
    .o_bht_update_state(bht_update_state) //输出该指令的对应bht的更新状态
       
);

dram #(DataElemLen,DataDepth)DatadramItem(
    //时序
    .clk ( clk)    ,
    .rst_n (rst_n)   ,
    .i_init_data(2'b01),

    //写端口
    .i_we(update_en&i_we),
    .i_waddr(i_waddr) ,
    .i_wdata(bht_update_state),

    //读端口
    .i_re(i_re),
    .i_raddr(i_raddr) ,
    .o_rdata(o_bht_state)
//    .o_rdata()
);

//assign o_bht_state = 2'b0;
endmodule
