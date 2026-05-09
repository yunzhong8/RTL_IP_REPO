/*

ReadCacheTablePipe  #(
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


module ReadCacheTablePipe #(
  parameter PreToDataBusLen=64,
  parameter ToNextDataBusLen=64,
  parameter XLen=32,
  parameter CacheWayNum=2,
  parameter CacheLineDataLen=128,
  parameter CacheTagLen=20,    
  parameter CacheIndexLen=8,
  parameter CacheOffsetLen=4
  )(
    input  wire  clk      ,
    input  wire  rst_n    ,
    //冲刷信号
    input wire   i_flush  ,

    //和上一级握手
    input  wire                         i_pre_to_valid     ,
    input  wire  [PreToDataBusLen-1:0 ] i_pre_to_data_bus ,
    output wire                         o_now_allowin   ,//allowin传递

    //和cache交互
    output wire o_cache_re,
    output wire [CacheIndexLen-1:0]o_cache_raddr,
    input  wire [CacheTagLen*CacheWayNum-1:0]i_cache_rtags,
    input  wire [CacheWayNum-1:0]i_cache_rvalids,
    input  wire [CacheLineDataLen*CacheWayNum-1:0]i_cache_rdatas,

    //触发未命中的状态机接口
    output wire                         o_is_miss,//输出是否命中的信号
    output wire  [XLen-1:0]             o_miss_addr,

    input  wire                             i_handled_miss,//表示处理好miss了
    input  wire   [CacheLineDataLen-1:0]    i_miss_return_data,
    output wire                             o_accept_return_data_ready,


    //和下一级握手
    input  wire                         i_next_to_allowin  ,//下一级是否允许进入数据
    output wire                         o_to_next_valid   ,//是否有一个有效数据传入下一级
    output wire  [ToNextDataBusLen-1:0] o_to_next_data_bus
);

wire req_valid;
wire [PreToDataBusLen-1:0 ]req_data;
wire lookup_allowin;
reg  lookup_valid;
reg  [PreToDataBusLen-1:0]lookup_data;
reg  [CacheTagLen*CacheWayNum-1:0]lookup_cache_rtags;
reg  [CacheWayNum-1:0]lookup_cache_rvalids;
reg  [CacheLineDataLen*CacheWayNum-1:0]lookup_cache_rdatas;
wire raw_to_next_valid;
wire [ToNextDataBusLen-1:0]raw_to_next_data_bus;
wire raw_is_miss;
wire [XLen-1:0]raw_miss_addr;
reg  [XLen-1:0]miss_addr_reg;
wire unused_cache_re;
wire [CacheIndexLen-1:0]unused_cache_raddr;

assign o_cache_re    = req_valid&(~i_flush);
assign o_cache_raddr = req_data[CacheIndexLen+CacheOffsetLen-1:CacheOffsetLen];
assign o_now_allowin = (!lookup_valid)||lookup_allowin;

always @(posedge clk)begin
    if(~rst_n|i_flush)begin
        lookup_valid <= 1'b0;
        lookup_data <= {PreToDataBusLen{1'b0}};
        lookup_cache_rtags <= {(CacheTagLen*CacheWayNum){1'b0}};
        lookup_cache_rvalids <= {CacheWayNum{1'b0}};
        lookup_cache_rdatas <= {(CacheLineDataLen*CacheWayNum){1'b0}};
    end else if(o_now_allowin)begin
        lookup_valid <= req_valid;
        lookup_data <= req_data;
        lookup_cache_rtags <= i_cache_rtags;
        lookup_cache_rvalids <= i_cache_rvalids;
        lookup_cache_rdatas <= i_cache_rdatas;
    end
end

always @(posedge clk)begin
    if(~rst_n|i_flush)begin
        miss_addr_reg <= {XLen{1'b0}};
    end else if(raw_is_miss)begin
        miss_addr_reg <= raw_miss_addr;
    end
end

assign o_is_miss         = raw_is_miss;
assign o_miss_addr       = raw_miss_addr;
assign o_to_next_valid   = raw_to_next_valid;
assign o_to_next_data_bus = i_handled_miss ? {miss_addr_reg,raw_to_next_data_bus[CacheLineDataLen-1:0]} :
                                             raw_to_next_data_bus;

PipleLineBm #(PreToDataBusLen) CacheAcceptAddrPipeBM_item(
    .clk                  (clk)                 ,
    .rst_n                (rst_n)               ,
    .i_init_value         (0   )                ,  

    //和上一级的握手                           
    .i_pre_to_now_valid (i_pre_to_valid), //前一级是不是要写入一个有效数据                                                   
    .i_pre_to_data      (i_pre_to_data_bus), //上一级传入的数据  

    //和下一级（组合逻辑模块）进行握手                                                                           
    .i_now_allowin (o_now_allowin),//处理当前缓存的组合逻辑的任务是否完成，是不是允许输入一个数据                                                                                                                                                                                                                  
    .o_now_valid   (req_valid),//当前缓存中是否有一个有效数据  
    .o_now_data    (req_data),
    .i_flush       (i_flush)                                                                                                                  
    //冲刷信号                                                                                                                                                
    //.input wire i_flush (),   //是否要将缓存中的数据清空                                         
                                                  
          
  );

ReadCacheTable #(PreToDataBusLen,ToNextDataBusLen,
  XLen,CacheWayNum,CacheLineDataLen,CacheTagLen, 
  CacheIndexLen,
  CacheOffsetLen
) ReadCacheTable_item(

    //和本级缓存的握手信号
    .i_now_valid   (lookup_valid&~i_flush), //当前缓存是否保存一个有效数据要被处理
    .i_now_data    (lookup_data),//当前缓存中保存的数据  
    .o_now_allowin (lookup_allowin),  //是否允许缓存存入新数据：条件：当前数据本组合逻辑已经处理完成and下一级流水级允许输入

    //和cache table交互
    .o_cache_re      (unused_cache_re),
    .o_cache_raddr   (unused_cache_raddr),
    .i_cache_rtags   (lookup_cache_rtags),
    .i_cache_rvalids (lookup_cache_rvalids),
    .i_cache_rdatas  (lookup_cache_rdatas),


     //触发未命中的状态机接口
    .o_is_miss         (raw_is_miss),//输出是否命中的信号
    .o_miss_addr       (raw_miss_addr),


    .i_handled_miss    (i_handled_miss), //表示处理好miss了
    .i_miss_return_data(i_miss_return_data),
    .o_accept_return_data_ready(o_accept_return_data_ready),
   
    //和下一级流水级握手信号
    .i_next_allowin     (i_next_to_allowin),//下一级是否允许输入
    .o_to_next_valid    (raw_to_next_valid),//是否要传给下一级一个有效数据
    .o_to_next_data_bus (raw_to_next_data_bus) //传给下一级的数据
   
    
);

endmodule
