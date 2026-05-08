
//这是一个流水线上带有shakehandle组合逻辑电路的模板代码
//为什么流水线的缓存要一个valid的信号，因为在握手中：不关心气泡这种东西，或不存在气泡这种东西，但是在CPU流水中是存在的且要做区分
/*

ReadCacheTable（ 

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
    parameter XLen=32,
    parameter CacheWayNum=2,
    parameter CacheLineDataLen=128,
    parameter CacheTagLen=20,    
    parameter CacheIndexLen=8,
    parameter CacheOffsetLen=4

 )(
   
    //和下一级流水级握手信号
    i_next_allowin,//下一级是否允许输入
    o_to_next_valid,//是否要传给下一级一个有效数据
    o_to_next_data_bus, //传给下一级的数据

    //和本级缓存or上一级的握手信号
    i_now_valid, //当前缓存是否保存一个有效数据要被处理
    o_now_allowin,  //是否允许缓存存入新数据：条件：当前数据本组合逻辑已经处理完成and下一级流水级允许输入
    i_now_data,//当前缓存中保存的数据  

    //cpu交互接口
    // i_tag_valid,
    // i_tga,
    // o_tag_ready,


    //cache表查找接口
    o_cache_re,
    o_cache_raddr,
    i_cache_rtags,
    i_cache_rvalids,
    i_cache_rdatas,

    //触发未命中的状态机接口
    o_is_miss,//输出是否命中的信号
    o_miss_addr,

    i_handled_miss, //表示处理好miss了
    o_accept_return_data_ready,
    i_miss_return_data
    


);

/***************************************input variable define(输入变量定义)**************************************/
 //和下一级流水级握手信号
    //CPU数据握手信号
     //CPU数据握手信号
    input wire   i_next_allowin;//下一级是否允许输入
    output wire  o_to_next_valid;//是否要传给下一级一个有效数据
    output wire  [ToNextDataBusLen-1:0]  o_to_next_data_bus; //传给下一级的数据

    //和本级缓存or上一级的握手信号
    input wire   i_now_valid; //当前缓存是否保存一个有效数据要被处理
    output wire  o_now_allowin;  //是否允许缓存存入新数据：条件：当前数据本组合逻辑已经处理完成and下一级流水级允许输入
    output wire  [PreToDataBusLen-1:0 ]  i_now_data;//当前缓存中保存的数据  

    //cpu交互接口
    // input wire i_tag_valid;
    // input wire [CacheTagLen-1:0]i_tga;
    // output wire o_tag_ready;


    //cache表查找接口
    output wire o_cache_re;
    output wire [CacheIndexLen-1:0]o_cache_raddr;
    input  wire [CacheTagLen*CacheWayNum-1:0]i_cache_rtags;
    input  wire [CacheWayNum-1:0]i_cache_rvalids;
    input  wire [CacheLineDataLen*CacheWayNum-1:0]i_cache_rdatas;

     //触发未命中的状态机接口
    output wire                         o_is_miss;//输出是否命中的信号
    output wire  [XLen-1:0]             o_miss_addr;

    input  wire                             i_handled_miss; //表示处理好miss了
    input  wire   [CacheLineDataLen-1:0]    i_miss_return_data;
    output wire                             o_accept_return_data_ready;

/***************************************output variable define(输出变量定义)**************************************/

/***************************************parameter define(常量定义)**************************************/
  
/***************************************inner variable define(内部变量定义)**************************************/

wire  [CacheLineDataLen-1:0] cache_rdatas[CacheWayNum-1:0];
wire  [CacheTagLen-1:0]cache_rtags[CacheWayNum-1:0];
wire [$clog2(CacheWayNum) -1:0] hit_way_id;
wire cache_hit;
/****************************************input decode(输入解码)***************************************/
genvar i;
generate
    for(i=0;i<CacheWayNum;i=i+1)begin:transform_dia
        assign cache_rdatas[i] = i_cache_rdatas[CacheLineDataLen*(i+1)-1:CacheLineDataLen*i];
        assign cache_rtags[i]  = i_cache_rtags[CacheTagLen*(i+1)-1:CacheTagLen*i];
    end
endgenerate

/****************************************output code(输出解码)***************************************/

/*******************************complete logical function (逻辑功能实现)*******************************/

assign o_tag_ready = i_now_valid;//当前有一条指令则就在这里等待接受tag

//检查是否命中
CacheHitCheck  #(
 CacheWayNum,CacheTagLen
 )CacheHitCheckItem(
    .i_tag(i_now_data[XLen-1:CacheIndexLen+CacheOffsetLen]),
    .i_cache_tags(i_cache_rtags),
    .i_valids(i_cache_rvalids),

    .o_hit_way(hit_way_id),
    .o_hit(cache_hit)   
);

//cache 交互
assign o_cache_re    = i_now_valid;
assign o_cache_raddr = i_now_data[CacheIndexLen+CacheOffsetLen-1:CacheOffsetLen];

//handle not hit 
assign o_is_miss   = ~cache_hit&i_now_valid;
assign o_miss_addr = i_now_data;
//接收数据
assign o_accept_return_data_ready =  i_now_valid&i_next_allowin;

//返回数据给CPU
assign o_to_next_data_bus = {i_now_data,cache_hit ? cache_rdatas[hit_way_id] : i_miss_return_data};
 

// 握手
     //ready_go中now_valid=0的时候的任务可以不用考虑
     //如果命中的话可以直接返回
     //如果没有命中,处理完成miss
      assign ready_go   = i_handled_miss|cache_hit; //当前组合电路是否完成任务了

      //是否允许本级的缓存存入新的数据，有两种情况：
      assign o_now_allowin  = !i_now_valid //本级无有效数据
                           || (ready_go && i_next_allowin);//本级缓存有有效数据数据处理，当前钟周期：数据处理完成and下一级允许数据输入

      //往下一级输出有效数据要求：本级任务完成，且有有效数据
      assign o_to_next_valid = i_now_valid && ready_go;


endmodule
