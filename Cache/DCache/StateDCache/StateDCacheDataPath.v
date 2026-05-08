/*
*作者：zzq
*创建时间：2026-05-08
*email:3486829357@qq.com
*github:yunzhong8
*输入：
*输出：
*模块功能：DCache状态机版本顶层
* hit路径、miss处理、mmio处理拆分成独立控制模块，miss和mmio共享一个DCacheMemorySwitchDataAxiV2下级访问部件
*/
/*************\
bug:
\*************/
//`include xxx.h
module StateDCacheDataPath #(
    parameter XLen=32,
    parameter BlockElemNum=4,
    parameter CacheLineDepth = 256,
    parameter CacheWayNum=2
)(
    input  wire clk,
    input  wire rst_n,

    //CPU访问Cache请求
    input  wire i_access_cache_req,
    input  wire i_access_cache_we,
    input  wire [XLen-1:0] i_access_addr,
    input  wire [XLen-1:0] i_store_wdata,
    input  wire [3:0] i_store_wstrb,
    input  wire i_uncache,
    output wire o_accept_req_ready,

    //Cache返回CPU的访问请求的结果
    input  wire i_access_cache_rdata_ready,
    output wire o_cache_rdata_valid,
    output wire [XLen-1:0] o_cache_rdata,
    output wire o_store_finish_valid,

    //下级存储器写接口
    output wire o_axi_aw_valid,
    input  wire i_axi_aw_ready,
    output wire [XLen-1:0] o_axi_aw_addr,
    output wire [7:0] o_axi_aw_len,
    output wire o_axi_w_valid,
    input  wire i_axi_w_ready,
    output wire [XLen-1:0] o_axi_w_data,
    output wire o_axi_w_last,
    input  wire i_axi_b_valid,
    output wire o_axi_b_ready,

    //下级存储器读接口
    output wire o_axi_ar_valid,
    input  wire i_axi_ar_ready,
    output wire [XLen-1:0] o_axi_ar_addr,
    output wire [7:0] o_axi_ar_len,
    input  wire i_axi_r_valid,
    output wire o_axi_r_ready,
    input  wire [XLen-1:0] i_axi_r_data,
    input  wire i_axi_r_last
);

/***************************************parameter define(常量定义)**************************************/
localparam CacheLineDataLen = XLen*BlockElemNum;
localparam CacheIndexLen = $clog2(CacheLineDepth);
localparam OffsetLen = $clog2(CacheLineDataLen/8);
localparam TagLen = XLen-CacheIndexLen-OffsetLen;
localparam WayIdLen = $clog2(CacheWayNum);

/***************************************inner variable define(内部变量定义)**************************************/
wire cache_re;
wire [CacheIndexLen-1:0] cache_raddr;
wire [TagLen*CacheWayNum-1:0] cache_rtags_bus;
wire [CacheLineDataLen*CacheWayNum-1:0] cache_rdatas_bus;
wire [CacheWayNum-1:0] cache_rvalids;
wire [CacheWayNum-1:0] cache_rdirtys;
wire cache_we;
wire [WayIdLen-1:0] cache_wway;
wire [CacheIndexLen-1:0] cache_waddr;
wire [TagLen-1:0] cache_wtag;
wire [CacheLineDataLen-1:0] cache_wdata;
wire cache_wvalid;
wire cache_wdirty;

wire not_hit_ready;
wire not_hit_req;
wire not_hit_writeback_en;
wire [XLen-1:0] not_hit_refill_addr;
wire [XLen-1:0] not_hit_writeback_addr;
wire [CacheLineDataLen-1:0] not_hit_writeback_data;
wire handled_miss;
wire [CacheLineDataLen-1:0] miss_return_data;

wire mmio_ready;
wire mmio_req;
wire mmio_we;
wire [XLen-1:0] mmio_addr;
wire [XLen-1:0] mmio_wdata;
wire [3:0] mmio_wstrb;
wire mmio_finish;
wire [XLen-1:0] mmio_rdata;

wire mem_miss_req;
wire mem_miss_writeback_en;
wire [XLen-1:0] mem_miss_raddr;
wire [XLen-1:0] mem_miss_waddr;
wire [CacheLineDataLen-1:0] mem_miss_wdata;
wire mem_miss_ready;
wire mem_miss_rdata_valid;
wire [CacheLineDataLen-1:0] mem_miss_rdata;
wire mem_miss_rdata_ready;

wire mem_mmio_req;
wire mem_mmio_we;
wire [XLen-1:0] mem_mmio_addr;
wire [XLen-1:0] mem_mmio_wdata;
wire [3:0] mem_mmio_wstrb;
wire mem_mmio_ready;
wire mem_mmio_data_valid;
wire [XLen-1:0] mem_mmio_rdata;
wire mem_mmio_data_ready;

wire [3:0] axi_aw_wstrb_unused;

/****************************************input decode(输入解码)***************************************/

/****************************************output code(输出解码)***************************************/

/*******************************complete logical function (逻辑功能实现)*******************************/
DCacheTable #(
    8,
    CacheWayNum,
    XLen,
    CacheLineDepth,
    CacheLineDataLen
)DCacheTable_Item(
    .clk(clk),
    .rst_n(rst_n),
    .i_re(cache_re),
    .i_raddr(cache_raddr),
    .o_rdatas(cache_rdatas_bus),
    .o_valids(cache_rvalids),
    .o_dirtys(cache_rdirtys),
    .o_rtags(cache_rtags_bus),
    .i_we(cache_we),
    .i_way(cache_wway),
    .i_waddr(cache_waddr),
    .i_wtag(cache_wtag),
    .i_wdata(cache_wdata),
    .i_wvalid(cache_wvalid),
    .i_wdirty(cache_wdirty)
);

DCacheHitStateCtrl #(
    XLen,
    BlockElemNum,
    CacheLineDepth,
    CacheWayNum
)DCacheHitStateCtrl_Item(
    .clk(clk),
    .rst_n(rst_n),
    .i_access_cache_req(i_access_cache_req),
    .i_access_cache_we(i_access_cache_we),
    .i_access_addr(i_access_addr),
    .i_store_wdata(i_store_wdata),
    .i_store_wstrb(i_store_wstrb),
    .i_uncache(i_uncache),
    .o_accept_req_ready(o_accept_req_ready),
    .i_access_cache_rdata_ready(i_access_cache_rdata_ready),
    .o_cache_rdata_valid(o_cache_rdata_valid),
    .o_cache_rdata(o_cache_rdata),
    .o_store_finish_valid(o_store_finish_valid),
    .o_cache_re(cache_re),
    .o_cache_raddr(cache_raddr),
    .i_cache_rtags(cache_rtags_bus),
    .i_cache_rvalids(cache_rvalids),
    .i_cache_rdatas(cache_rdatas_bus),
    .i_cache_rdirtys(cache_rdirtys),
    .o_cache_we(cache_we),
    .o_cache_wway(cache_wway),
    .o_cache_waddr(cache_waddr),
    .o_cache_wtag(cache_wtag),
    .o_cache_wdata(cache_wdata),
    .o_cache_wvalid(cache_wvalid),
    .o_cache_wdirty(cache_wdirty),
    .i_not_hit_ready(not_hit_ready),
    .o_not_hit_req(not_hit_req),
    .o_not_hit_writeback_en(not_hit_writeback_en),
    .o_not_hit_refill_addr(not_hit_refill_addr),
    .o_not_hit_writeback_addr(not_hit_writeback_addr),
    .o_not_hit_writeback_data(not_hit_writeback_data),
    .i_handled_miss(handled_miss),
    .i_miss_return_data(miss_return_data),
    .i_mmio_ready(mmio_ready),
    .o_mmio_req(mmio_req),
    .o_mmio_we(mmio_we),
    .o_mmio_addr(mmio_addr),
    .o_mmio_wdata(mmio_wdata),
    .o_mmio_wstrb(mmio_wstrb),
    .i_mmio_finish(mmio_finish),
    .i_mmio_rdata(mmio_rdata)
);

DCacheNotHitStateCtrl #(
    XLen,
    CacheLineDataLen
)DCacheNotHitStateCtrl_Item(
    .clk(clk),
    .rst_n(rst_n),
    .o_ready(not_hit_ready),
    .i_not_hit_req(not_hit_req),
    .i_writeback_en(not_hit_writeback_en),
    .i_refill_addr(not_hit_refill_addr),
    .i_writeback_addr(not_hit_writeback_addr),
    .i_writeback_data(not_hit_writeback_data),
    .o_handled_miss(handled_miss),
    .o_refill_data(miss_return_data),
    .o_mem_req(mem_miss_req),
    .o_mem_writeback_en(mem_miss_writeback_en),
    .o_mem_raddr(mem_miss_raddr),
    .o_mem_waddr(mem_miss_waddr),
    .o_mem_wdata(mem_miss_wdata),
    .i_mem_ready(mem_miss_ready),
    .i_mem_rdata_valid(mem_miss_rdata_valid),
    .i_mem_rdata(mem_miss_rdata),
    .o_mem_rdata_ready(mem_miss_rdata_ready)
);

DCacheMMIOStateCtrl #(
    XLen
)DCacheMMIOStateCtrl_Item(
    .clk(clk),
    .rst_n(rst_n),
    .o_ready(mmio_ready),
    .i_mmio_req(mmio_req),
    .i_mmio_we(mmio_we),
    .i_mmio_addr(mmio_addr),
    .i_mmio_wdata(mmio_wdata),
    .i_mmio_wstrb(mmio_wstrb),
    .o_mmio_finish(mmio_finish),
    .o_mmio_rdata(mmio_rdata),
    .o_mem_req(mem_mmio_req),
    .o_mem_we(mem_mmio_we),
    .o_mem_addr(mem_mmio_addr),
    .o_mem_wdata(mem_mmio_wdata),
    .o_mem_wstrb(mem_mmio_wstrb),
    .i_mem_ready(mem_mmio_ready),
    .i_mem_data_valid(mem_mmio_data_valid),
    .i_mem_rdata(mem_mmio_rdata),
    .o_mem_data_ready(mem_mmio_data_ready)
);

DCacheMemorySwitchDataAxiV2 #(
    XLen,
    BlockElemNum,
    XLen
)DCacheMemorySwitchDataAxiV2_Item(
    .clk(clk),
    .rst_n(rst_n),
    .i_miss_req(mem_miss_req),
    .i_miss_writeback_en(mem_miss_writeback_en),
    .i_miss_raddr(mem_miss_raddr),
    .i_miss_waddr(mem_miss_waddr),
    .i_miss_wdata(mem_miss_wdata),
    .o_miss_ready(mem_miss_ready),
    .o_miss_rdata_valid(mem_miss_rdata_valid),
    .o_miss_rdata(mem_miss_rdata),
    .i_miss_rdata_ready(mem_miss_rdata_ready),
    .i_mmio_req(mem_mmio_req),
    .i_mmio_we(mem_mmio_we),
    .i_mmio_addr(mem_mmio_addr),
    .i_mmio_wdata(mem_mmio_wdata),
    .i_mmio_wstrb(mem_mmio_wstrb),
    .o_mmio_ready(mem_mmio_ready),
    .o_mmio_data_valid(mem_mmio_data_valid),
    .o_mmio_rdata(mem_mmio_rdata),
    .i_mmio_data_ready(mem_mmio_data_ready),
    .o_axi_aw_valid(o_axi_aw_valid),
    .i_axi_aw_ready(i_axi_aw_ready),
    .o_axi_aw_addr(o_axi_aw_addr),
    .o_axi_aw_len(o_axi_aw_len),
    .o_axi_aw_wstrb(axi_aw_wstrb_unused),
    .o_axi_w_valid(o_axi_w_valid),
    .i_axi_w_ready(i_axi_w_ready),
    .o_axi_w_data(o_axi_w_data),
    .o_axi_w_last(o_axi_w_last),
    .i_axi_b_valid(i_axi_b_valid),
    .o_axi_b_ready(o_axi_b_ready),
    .o_axi_ar_valid(o_axi_ar_valid),
    .i_axi_ar_ready(i_axi_ar_ready),
    .o_axi_ar_addr(o_axi_ar_addr),
    .o_axi_ar_len(o_axi_ar_len),
    .i_axi_r_valid(i_axi_r_valid),
    .o_axi_r_ready(o_axi_r_ready),
    .i_axi_r_data(i_axi_r_data),
    .i_axi_r_last(i_axi_r_last)
);

endmodule
