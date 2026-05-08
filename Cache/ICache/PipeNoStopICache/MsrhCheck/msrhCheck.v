//这是一个流水线上带有shakehandle组合逻辑电路的模板代码
//为什么流水线的缓存要一个valid的信号，因为在握手中：不关心气泡这种东西，或不存在气泡这种东西，但是在CPU流水中是存在的且要做区分
/*

PipeClc PipeClcItem（ 

    //和本级缓存的握手信号
    .i_now_valid   (), //当前缓存是否保存一个有效数据要被处理
    .i_now_data    (),//当前缓存中保存的数据  
    .o_now_allowin (),  //是否允许缓存存入新数据：条件：当前数据本组合逻辑已经处理完成and下一级流水级允许输入

    //和下一级流水级握手信号
    .i_next_allowin     (),//下一级是否允许输入
    .o_to_next_valid    (),//是否要传给下一级一个有效数据
    .o_to_next_data_bus () //传给下一级的数据
）；
*/
module msrhCheck #(
 parameter PreToDataBusLen=64,
 parameter ToNextDataBusLen=64,
 parameter CacheLineDataLen=128,
 parameter XLen=32
 )(
   
    //和下一级流水级握手信号
    input wire i_next_allowin,//下一级是否允许输入
    output wire o_to_next_valid,//是否要传给下一级一个有效数据
    output wire  [ToNextDataBusLen-1:0]  o_to_next_data_bus, //传给下一级的数据

    //cache_读外部存储器接口

    //查找msrh表
    input wire i_msrh_search_success,//check this req is in msrh ,1 epxress:yes
    output wire [XLen-1:0]o_search_tag,

    //和本级缓存or上一级的握手信号 往msrh写入数据
    input  wire  i_now_valid, //当前缓存是否保存一个有效数据要被处理
    output wire  o_now_allowin,  //是否允许缓存存入新数据：条件：当前数据本组合逻辑已经处理完成and下一级流水级允许输入
    output wire  [PreToDataBusLen-1:0 ]  i_now_data//当前缓存中保存的数据  

);

/***************************************input variable define(输入变量定义)**************************************/
wire [CacheLineDataLen-1:0]i_write_back_data;//写回数据
wire i_tag;//目标标记
wire i_block_addr;//块地址
/***************************************output variable define(输出变量定义)**************************************/

/***************************************parameter define(常量定义)**************************************/
  
/***************************************inner variable define(内部变量定义)**************************************/

/****************************************input decode(输入解码)***************************************/


/****************************************output code(输出解码)***************************************/
    assign o_search_tag = i_now_data;
/*******************************complete logical function (逻辑功能实现)*******************************/

//互联存储器查找

// 握手
      assign ready_go   = o_valid&i_ready; //握手完成后这个组合逻辑器件才把任务完成

      //是否允许本级的缓存存入新的数据，有两种情况：
      assign o_now_allowin  = !i_now_valid //本级无有效数据
                           || (ready_go && i_next_allowin);//本级缓存有有效数据数据处理，当前钟周期：数据处理完成and下一级允许数据输入

      //往下一级输出有效数据要求：本级任务完成，且有有效数据
      // assign o_to_next_valid = i_now_valid && ready_go;
      assign o_to_next_valid = i_msrh_search_success;


endmodule
