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
/*
module IcachePipeDataPath  #(
  #(
    parameter XLen=32,
    parameter BlockElemNum=4,
    parameter CacheLineDepth = 256,
    parameter CacheWayNum=2
   
 )IcachePipeDataPath_Item(
    .clk    ()  ,
    .rst_n  ()  ,

    .i_flush,
    //CPU
    //CPU访问Cache请求
    .i_access_cache_req (),//CPU访问cache的请求
    .i_access_addr (),//要访问的地址
    .o_accept_req_ready (),//1:表示可以接收请求 

    //Cache返回CPU的访问请求的结果
    .i_access_cache_rdata_ready(),//外部CPU不一定能接收我这个data
    .o_cache_rdata_valid (),
    .o_cache_rdata (),//返回cache的读出数据


    //下级存储器
    //访问下级存储器请求
    .o_access_mem_req(),
    .o_access_mem_addr(),

    //接收下级存储器的访问结果
    .i_mem_rdata()
       
);


*/
module IcachePipeDataPath  #(
    parameter XLen=32,
    parameter BlockElemNum=4,
    parameter CacheLineDepth = 256,
    parameter CacheWayNum=2
   
 )(
    clk      ,
    rst_n    ,
    i_flush,

    //CPU
    //CPU访问Cache请求
    i_access_cache_req,//CPU访问cache的请求
    i_access_addr,//要访问的地址
    o_accept_req_ready,//1:表示可以接收请求 

    //Cache返回CPU的访问请求的结果
    i_access_cache_rdata_ready,//外部CPU不一定能接收我这个data
    o_cache_rdata_valid,
    o_cache_raddr,
    o_cache_rdata,//返回cache的读出数据


    //下级存储器
    //访问下级存储器请求
    o_access_mem_req,
    i_access_mem_ready,
    o_access_mem_addr,

    //接收下级存储器的访问结果
    i_mem_rdata_valid,
    o_mem_rdata_ready,
    i_mem_rdata
       
);

/***************************************parameter define(常量定义)**************************************/
  localparam CacheLineDataLen = XLen*BlockElemNum;
  localparam CacheIndexLen = $clog2(CacheLineDepth);//256==8
  localparam OffsetLen = $clog2(CacheLineDataLen/8);//128/8=16---》4
  localparam TagLen   = XLen-CacheIndexLen-OffsetLen;//20
  localparam WayIdLen = $clog2(CacheWayNum);
  localparam CacheIndexMiB = OffsetLen-1;//3
  localparam CacheIndexMAB = OffsetLen+CacheIndexLen-1;//11
/***************************************input variable define(输入变量定义)**************************************/
    input  wire  clk      ;
    input  wire  rst_n    ;

    input  wire  i_flush;

    //CPU
    //CPU访问Cache请求
    input  wire i_access_cache_req;//CPU访问cache的请求
    input  wire [XLen-1:0]i_access_addr;//要访问的地址
    output wire o_accept_req_ready;//1:表示可以接收请求 

    //Cache返回CPU的访问请求的结果
    input  wire i_access_cache_rdata_ready;//外部CPU不一定能接收我这个data
    output wire o_cache_rdata_valid;
    output wire [XLen-1:0]o_cache_raddr;
    output wire [CacheLineDataLen-1:0]o_cache_rdata;//返回cache的读出数据


    //下级存储器
    //访问下级存储器请求
    output wire o_access_mem_req;
    input  wire i_access_mem_ready;
    output wire [XLen-1:0]o_access_mem_addr;

    //接收下级存储器的访问结果
    input  wire i_mem_rdata_valid;
    output wire o_mem_rdata_ready;
    input  wire [XLen-1:0]i_mem_rdata;
/***************************************output variable define(输出变量定义)**************************************/



/***************************************inner variable define(内部变量定义)**************************************/



//cache table 变量
    //读
    wire cache_table_re;
    wire [CacheIndexLen-1:0]cache_table_raddr;
    wire [TagLen*CacheWayNum-1:0]cache_table_rtags;
    wire [CacheLineDataLen*CacheWayNum-1:0]cache_table_rdatas;
    wire [CacheWayNum-1:0]cache_table_rvalids;
    //写
    wire cache_table_we;
    wire [CacheIndexLen-1:0]cache_table_waddr;
    wire [WayIdLen-1:0]cache_table_replace_way_id;
    wire [TagLen-1:0] cache_table_wtag;
    wire [CacheLineDataLen-1:0] cache_table_wdata;

//hit 控制器
    wire cache_miss;
    wire [XLen-1:0]cache_miss_addr;
    wire hit_accept_return_data_ready;

//not_hit控制器
    wire handled_miss;
    wire not_hit_controller_ready;
    wire not_hit_controller_accept_hit_control_req_ready;

    //回填cache
    wire [CacheLineDataLen-1:0]refill_data;
    wire [XLen-1:0]refill_addr;

    //访问转接桥信息
    wire not_hit_controller_access_switcher_en;
    wire[XLen-1:0] not_hit_controller_access_switcher_addr;
    wire not_hit_controller_accept_refill_data_ready;

//转接桥
    wire switcher_ready;
    wire [CacheLineDataLen-1:0]switcher_read_block_data;
    wire switcher_read_data_valid;
    (* keep = "true" *) reg [63:0] perf_icache_access_counter;
    (* keep = "true" *) reg [63:0] perf_icache_miss_counter;
    wire perf_icache_access_fire;
    wire perf_icache_miss_fire;
/****************************************input decode(输入解码)***************************************/


/****************************************output code(输出解码)***************************************/

/*******************************complete logical function (逻辑功能实现)*******************************/
assign perf_icache_access_fire = i_access_cache_req & o_accept_req_ready & ~i_flush;
assign perf_icache_miss_fire = cache_miss & not_hit_controller_ready & ~i_flush;

always @(posedge clk) begin
    if(~rst_n) begin
        perf_icache_access_counter <= 64'b0;
        perf_icache_miss_counter <= 64'b0;
    end else begin
        if(perf_icache_access_fire) begin
            perf_icache_access_counter <= perf_icache_access_counter + 64'b1;
        end
        if(perf_icache_miss_fire) begin
            perf_icache_miss_counter <= perf_icache_miss_counter + 64'b1;
        end
    end
end

`ifdef SIMULATION
final begin
    $display(
        "CACHE_PERF icache access=%0d hit=%0d miss=%0d",
        perf_icache_access_counter,
        perf_icache_access_counter - perf_icache_miss_counter,
        perf_icache_miss_counter
    );
end
`endif

/*************************handle cache hit ****************/
CacheHitFlushPipeDataPath  #(
    XLen,
    CacheWayNum,
    CacheLineDepth ,
    CacheLineDataLen,
    OffsetLen
 )CacheHitFlushPipeDataPath_Item(
    .clk      (clk),
    .rst_n    (rst_n),
    .i_flush  (i_flush),

    //CPU交互信号
    .i_re      (i_access_cache_req),
    .i_offset  (i_access_addr[3:0])           ,//pc[3:0]
    .i_index   (i_access_addr[CacheIndexMAB:OffsetLen])           ,//pc index
    .i_tag     (i_access_addr[XLen-1:OffsetLen+CacheIndexLen])           ,//pc tag
    .o_addr_ok (o_accept_req_ready)           ,//输出已经接收地址ok

    //CPU数据握手信号
    .o_rdata_ok (o_cache_rdata_valid)   ,//输出数据准备好啦
    .o_raddr    (o_cache_raddr),
    .o_rdata    (o_cache_rdata),//输出查找到的数据
    .i_access_cache_rdata_ready(i_access_cache_rdata_ready),

    //cache表查找接口
    .o_cache_re      (cache_table_re),
    .o_cache_raddr   (cache_table_raddr),
    .i_cache_rtags   (cache_table_rtags),
    .i_cache_rvalids (cache_table_rvalids),
    .i_cache_rdatas  (cache_table_rdatas),

    //触发未命中的状态机接口
    //发地址
    .o_is_miss         (cache_miss),//输出是否命中的信号
    .o_miss_addr       (cache_miss_addr),//miss的地址

    //接收数据
    .i_handled_miss    (handled_miss), //表示处理好miss了
    .i_miss_return_data(refill_data),
    .o_accept_return_data_ready(hit_accept_return_data_ready)
    
);
/**********************cache_table************************/
assign cache_table_waddr = refill_addr[CacheIndexMAB:CacheIndexMiB+1];
assign cache_table_wtag  =  refill_addr[XLen-1:CacheIndexMAB+1];
cache_table#(
    8,//pc按照字节大小为单元
    CacheWayNum ,//表示使用多少路，2表示使用2路
    XLen ,//一条指令的宽度
    CacheLineDepth ,//cache由多少个cache line，即cache的深度
    CacheLineDataLen //cache的每一个line的大小，128表示cache line是128bit
)cache_table_item(
    .clk   (clk)          ,
    .rst_n (rst_n),

    //读
    .i_re     (cache_table_re),//读写请求
    .i_raddr  (cache_table_raddr),//读地址
    .o_rdatas (cache_table_rdatas),//读出数据   //(20+1+1+128)*2=300 
    .o_valids (cache_table_rvalids),
    .o_rtags  (cache_table_rtags),

    //写
    .i_we     (cache_table_we),
    .i_way    (cache_table_replace_way_id),//写的wayid 001表示写入way_id=0，即有多少个way则这个变量有多少bit，因为写入只有一个way所以这个信号只可能有一个bit有效
    .i_waddr  (cache_table_waddr),//部分写和全写的地址
    .i_wtag   ( cache_table_wtag),
    .i_wdata  ( cache_table_wdata) //部分写和全的写数据(发生部分写，则使用[31:1]位,[0]}

);
/*************************handle cache not hit ****************/
CacheNotHitFlushStateCtrl #(
    CacheLineDataLen,
    CacheWayNum,
    XLen
 )CacheNotHitStateCtrl_ITEM(
    .clk      (clk),
    .rst_n    (rst_n),

    .i_flush( i_flush),

    //告诉hitcheck状态机可以接收你的请求
    .o_ready        (not_hit_controller_ready),
    .i_not_hit_req  (cache_miss),//请求处理nothit
    .i_not_hit_addr (cache_miss_addr),

    //访问cache和外部存储器的转接桥
    .o_ra_en    (not_hit_controller_access_switcher_en),
    .o_ra_addr  (not_hit_controller_access_switcher_addr),
    .i_ra_ready (switcher_ready),

    //cache和外部存储器的转接桥返回数据
    .o_accept_refill_data_ready(not_hit_controller_accept_refill_data_ready),
    .i_refill_line_data_valid (switcher_read_data_valid),//表示输入重填的数据有效
    .i_refill_line_data (switcher_read_block_data),//从存储器或者下级Cache中获取到的数据

    //将替换数据返给HitState
    .o_handled_miss   (handled_miss),
    .o_miss_data      (refill_data),
    .i_hit_ctrl_ready (hit_accept_return_data_ready),

    //将数据写入cache中
    .o_refill_en    (cache_table_we),
    .o_refill_way_id(cache_table_replace_way_id),
    .o_refill_addr  (refill_addr),
    .o_refill_data  (cache_table_wdata)
       
);
/**********************cahce protocol  switch memory protocol**********/
ICacheMemorySwitchDataDram  #(
    XLen,//单个数据的大小
    BlockElemNum,//数据个数
    XLen//地址长度
)CacheMemorySwitchData_Item(
    .clk    (clk)  ,
    .rst_n  (rst_n)  ,
    .i_flush(i_flush),

    //和cache hit 检查的接口
    .i_re    (not_hit_controller_access_switcher_en),//表示读外部存储器
    .i_raddr (not_hit_controller_access_switcher_addr),
    // input wire   i_we,//表示写外部存储器
    // input wire  [DataElemLen*DataNumLen-1:0] i_wdata,//要写入外部存储器的数据

    .o_ready(switcher_ready),


    //和memory或者下级Cache的接口(本处采用aix接口形式)
    .o_axi_rd_req             (o_access_mem_req),//输出类AXI读请求
    .i_axi_rd_ready           (i_access_mem_ready),
    .o_axi_rd_addr            (o_access_mem_addr),//输出类AXI读请求的起始地址
    .i_axi_ret_valid          (i_mem_rdata_valid),
    .o_axi_ret_ready          (o_mem_rdata_ready),
    .i_axi_ret_data           (i_mem_rdata),//axi转接桥输入的读回数据
                                                            

    //和cache handle miss的接口
    .o_mem_block_rdata_valid (switcher_read_data_valid),//输出这个是valid的信号数据
    .o_mem_block_rdata       (switcher_read_block_data),//输出mem读出的一个block数据
    .i_receive_rdata_ready   (not_hit_controller_accept_refill_data_ready) //handlie miss部分可以接受这个数据
       
);

endmodule
