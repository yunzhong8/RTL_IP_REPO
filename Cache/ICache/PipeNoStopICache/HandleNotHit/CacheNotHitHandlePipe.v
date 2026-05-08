/*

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

*/


module CacheNotHitHandlePipe #(
  parameter PreToDataBusLen=64,
  parameter ToNextDataBusLen=64
  )(
    input  wire  clk      ,
    input  wire  rst_n    ,
    //冲刷信号
    input wire   i_flush  ,

    //和上一级握手
    input  wire                         i_pre_to_valid     ,
    input  wire  [PreToDataBusLen-1:0 ] i_pre_to_data_bus ,
    output wire                         o_now_allowin   ,//allowin传递

    //搜索端口
    input wire    i_success_tag,
    output wire    o_search_success ,

    //清理端口
    input wire  i_msrh_clear,

    //和下一级握手
    input  wire                         i_next_to_allowin  ,//下一级是否允许进入数据
    output wire                         o_to_next_valid   ,//是否有一个有效数据传入下一级
    output wire  [ToNextDataBusLen-1:0] o_to_next_data_bus
);

wire now_valid;
wire [PreToDataBusLen-1:0 ]now_data;
wire now_allowin;

// xx #(PreToDataBusLen) xx_item(
//     .clk                  (clk)                 ,
//     .rst_n                (rst_n)               ,
//     .i_init_value         (0   )                ,  

//     //和上一级的握手                           
//     .i_pre_to_now_valid (i_pre_to_valid), //前一级是不是要写入一个有效数据                                                   
//     .i_pre_to_data      (i_pre_to_data_bus), //上一级传入的数据  

//     //和下一级（组合逻辑模块）进行握手                                                                           
//     .i_now_allowin (o_now_allowin),//处理当前缓存的组合逻辑的任务是否完成，是不是允许输入一个数据                                                                                                                                                                                                                  
//     .o_now_valid   (now_valid),//当前缓存中是否有一个有效数据  
//     .o_now_data    (now_data)                                                                                                                  
//     //冲刷信号                                                                                                                                                
//     //.input wire i_flush (),   //是否要将缓存中的数据清空                                         
                                                  
          
//   );

module RWSFifo
#(parameter DataLen= 32,QueueElementNum=8)
(
    .clk ( clk )     ,
    .rst_n (rst_n)   ,

    //clear all elements in fifo,namely:set all valid signal is false
    .flush_i () , //清空整个队列,当前时钟周期发过来flush信号，且当前时钟周期读出的数据的valid=0，下一个时钟周期时队列里面数据全空
    
    //fifo write enable
    .we_i (i_pre_to_valid),

    //want write data to fifo 
    .wdata_i (i_pre_to_data_bus),

    //队列清理信号，表示要清理掉队尾指针指向的数据
    //fifo clean enable signal,if clear_i == 1, express:clear tail point element in this clk
    .clear_i(i_msrh_clear),
    //signal:fifo is full ,if full_o == 1,express:this fifo is full 
    .full_o(),
    
    //fifo:read data
    .rdata_used_i(now_allowin),
    .rdata_o(now_data),
    //fifo:read data is valid ? 1:express this valid ,
    .rdata_valid_o(now_valid), //读出的数据是否有效

    //found port 
    .f_data_i(i_success_tag), //input want search data 
    .f_sucess_o( o_search_success)  //output this data is found in fifo
);

xx #(PreToDataBusLen,ToNextDataBusLen) xx_item(

    //和本级缓存的握手信号
    .i_now_valid   (now_valid), //当前缓存是否保存一个有效数据要被处理
    .i_now_data    (now_data),//当前缓存中保存的数据  
    .o_now_allowin (now_allowin),  //是否允许缓存存入新数据：条件：当前数据本组合逻辑已经处理完成and下一级流水级允许输入
   
    //和下一级流水级握手信号
    .i_next_allowin     (i_next_to_allowin),//下一级是否允许输入
    .o_to_next_valid    (o_to_next_valid),//是否要传给下一级一个有效数据
    .o_to_next_data_bus (o_to_next_data_bus) //传给下一级的数据
   
    
);

endmodule