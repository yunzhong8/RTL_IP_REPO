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
    parameter xxx=128
 )(
    input  wire  clk      ,
    input  wire  rst_n    ,

     //CPU交互信号
    input  wire              i_re,
    input  wire              i_addr,
    input  wire              i_id,
    output wire              o_addr_ready          ,//输出已经接收地址ok
    
    //hit
    output wire              o_data_valid  
    output wire              o_id,
    output wire              o_data,

    //not hit
    output wire              o_data_valid  
    output wire              o_id,
    output wire              o_data,
    
    //和外部存储器的接口
    output wire o_valid,
    output wire o_data,
    input  wire i_ready,

    input wire i_valid,
    input wire i_data,
    output wire i_ready



       
);

/***************************************input variable define(输入变量定义)**************************************/

/***************************************output variable define(输出变量定义)**************************************/

/***************************************parameter define(常量定义)**************************************/

/***************************************inner variable define(内部变量定义)**************************************/

/****************************************input decode(输入解码)***************************************/


/****************************************output code(输出解码)***************************************/

/*******************************complete logical function (逻辑功能实现)*******************************/

//接收CPU请求
CacheAcceptAddr  #(
    parameter PreToDataBusLen=64,
    parameter ToNextDataBusLen=64
 ) CacheAcceptAddr_Item(
    .clk     () ,
    .rst_n   () ,


    //和本级缓存的握手信号
    .i_now_valid (), //当前缓存是否保存一个有效数据要被处理
    .o_now_allowin (),  //是否允许缓存存入新数据：条件：当前数据本组合逻辑已经处理完成and下一级流水级允许输入
    .i_now_data (),//当前缓存中保存的数据  

   
    //和下一级流水级握手信号
    .i_next_allowin(),//下一级是否允许输入
    .o_to_next_valid(),//是否要传给下一级一个有效数据
    .o_to_next_data_bus() //传给下一级的数据
       
);

//查找CacheTable
Pipe #(
  parameter PreToDataBusLen=64,
  parameter ToNextDataBusLen=64
  ) PipeItem(
    .clk        (),
    .rst_n      (),
    //冲刷信号
    .i_flush    (),  

    //和上一级握手
    .i_pre_to_valid      (),
    .i_pre_to_data_bus   (),
    .o_now_allowin       (),//allowin传递

    //和下一级握手
    .i_next_to_allowin   (),//下一级是否允许进入数据
    .o_to_next_valid     (),//是否有一个有效数据传入下一级
    .o_to_next_data_bus  ()
);


//检查MSRH
Pipe #(
  parameter PreToDataBusLen=64,
  parameter ToNextDataBusLen=64
  ) PipeItem(
    .clk        (),
    .rst_n      (),
    //冲刷信号
    .i_flush    (),  

    //和上一级握手
    .i_pre_to_valid      (),
    .i_pre_to_data_bus   (),
    .o_now_allowin       (),//allowin传递

    //和下一级握手
    .i_next_to_allowin   (),//下一级是否允许进入数据
    .o_to_next_valid     (),//是否有一个有效数据传入下一级
    .o_to_next_data_bus  ()
);

//访问外部存储器
Pipe #(
  parameter PreToDataBusLen=64,
  parameter ToNextDataBusLen=64
  ) PipeItem(
    .clk        (),
    .rst_n      (),
    //冲刷信号
    .i_flush    (),  

    //和上一级握手
    .i_pre_to_valid      (),
    .i_pre_to_data_bus   (),
    .o_now_allowin       (),//allowin传递

    //和下一级握手
    .i_next_to_allowin   (),//下一级是否允许进入数据
    .o_to_next_valid     (),//是否有一个有效数据传入下一级
    .o_to_next_data_bus  ()
);

//接收外部返回数据
//need：write data to cache table
//change msrh : clear msrh
//push data to CPU:
Pipe #(
  parameter PreToDataBusLen=64,
  parameter ToNextDataBusLen=64
  ) PipeItem(
    .clk        (),
    .rst_n      (),
    //冲刷信号
    .i_flush    (),  

    //和上一级握手
    .i_pre_to_valid      (),
    .i_pre_to_data_bus   (),
    .o_now_allowin       (),//allowin传递

    //和下一级握手
    .i_next_to_allowin   (),//下一级是否允许进入数据
    .o_to_next_valid     (),//是否有一个有效数据传入下一级
    .o_to_next_data_bus  ()
);
    
endmodule
