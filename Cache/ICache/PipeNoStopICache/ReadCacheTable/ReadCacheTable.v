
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

     //cache表查找接口
    .i_cache_rtags  (),
    .i_cache_rvalid (),
    .i_cache_rdatas (),
）；
*/
module ReadCacheTable #(
    parameter PreToDataBusLen=64,
    parameter ToNextDataBusLen=64,
    parameter CacheTagLen=128,
    parameter CacheWayNum=2
 )(
   
    //和下一级流水级握手信号
    input wire i_next_allowin,//下一级是否允许输入
    output wire  o_to_next_valid,//是否要传给下一级一个有效数据
    output wire  [ToNextDataBusLen-1:0]  o_to_next_data_bus, //传给下一级的数据

    //和本级缓存or上一级的握手信号
    input wire   i_now_valid, //当前缓存是否保存一个有效数据要被处理
    output wire  o_now_allowin,  //是否允许缓存存入新数据：条件：当前数据本组合逻辑已经处理完成and下一级流水级允许输入
    output wire  [PreToDataBusLen-1:0 ]  i_now_data,//当前缓存中保存的数据  

    //cpu交互接口
    input wire i_tag_valid,
    input wire [CacheTagLen-1:0]i_tga,
    output wire o_tag_ready,

    //cache表查找接口
    output wire o_cache_re,
    output wire [CacheIndexLen-1:0]o_cache_raddr,
    input  wire [CacheTagLen-1:0]i_cache_rtags[ CacheWayNum-1:0],
    input  wire [CacheWayNum-1:0]i_cache_rvalid,
    input  wire [CacheLineLen-1:0]i_cache_rdatas[ CacheWayNum-1:0],

);

/***************************************input variable define(输入变量定义)**************************************/

/***************************************output variable define(输出变量定义)**************************************/

/***************************************parameter define(常量定义)**************************************/
  
/***************************************inner variable define(内部变量定义)**************************************/
wire [$clog2(CacheWayNum) -1:0] hit_way_id;
wire cache_hit;
/****************************************input decode(输入解码)***************************************/


/****************************************output code(输出解码)***************************************/

/*******************************complete logical function (逻辑功能实现)*******************************/

assign o_tag_ready = i_now_valid;//当前有一条指令则就在这里等待接受tag

//检查是否命中
CacheHitCheck  #(
    parameter CacheWayNum= CacheWayNum,
    parameter TagLen=TagLen
 )CacheHitCheckItem(
    .i_tag(i_tag),
    .i_cache_tags(i_cache_rtags),

    .o_hit_way(hit_way_id),
    .o_hit(cache_hit)   
);

assign o_cache_re    = i_now_valid;
assign o_cache_raddr = i_now_data[CacheIndexLen+CacheOffsetLen-1:CacheOffsetLen];

assign o_to_next_data_bus={i_now_data,i_cache_rdatas[cache_hit],i_cache_rtags[cahce_hit]}

// 握手
     //本级要成功获取到cpu对应的mmu翻译出来的tag才算是任务完成
     //ready_go中now_valid=0的时候的任务可以不用考虑
      assign ready_go   = (i_now_valid&i_tag_valid)&(cache_hit||); //当前组合电路是否完成任务了

      //是否允许本级的缓存存入新的数据，有两种情况：
      assign o_now_allowin  = !i_now_valid //本级无有效数据
                           || (ready_go && i_next_allowin);//本级缓存有有效数据数据处理，当前钟周期：数据处理完成and下一级允许数据输入

      //往下一级输出有效数据要求：本级任务完成，且有有效数据
      assign o_to_next_valid = i_now_valid && ready_go;


endmodule