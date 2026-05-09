/*
*作者：zzq
*创建时间：2026-05-08
*模块功能：PipeDCache lookup流水级寄存器
*/
/*************\
bug:
\*************/
module ReadDCacheTablePipe #(
    parameter PreToDataBusLen=70,
    parameter XLen=32,
    parameter CacheWayNum=2,
    parameter CacheLineDataLen=128,
    parameter CacheTagLen=20,
    parameter CacheIndexLen=8,
    parameter CacheOffsetLen=4
)(
    input  wire clk,
    input  wire rst_n,
    input  wire i_flush,

    //和上一级握手
    input  wire i_pre_to_valid,
    input  wire [PreToDataBusLen-1:0] i_pre_to_data_bus,
    output wire o_now_allowin,

    //CPU返回通道
    input  wire i_next_to_allowin,
    output wire o_load_data_valid,
    output wire [XLen-1:0] o_load_data,
    output wire o_store_finish_valid,

    //cache table读接口
    output wire o_cache_re,
    output wire [CacheIndexLen-1:0] o_cache_raddr,
    input  wire [CacheTagLen*CacheWayNum-1:0] i_cache_rtags,
    input  wire [CacheWayNum-1:0] i_cache_rvalids,
    input  wire [CacheLineDataLen*CacheWayNum-1:0] i_cache_rdatas,
    input  wire [CacheWayNum-1:0] i_cache_rdirtys,

    //cache table写接口
    output wire o_cache_we,
    output wire [$clog2(CacheWayNum)-1:0] o_cache_wway,
    output wire [CacheIndexLen-1:0] o_cache_waddr,
    output wire [CacheTagLen-1:0] o_cache_wtag,
    output wire [CacheLineDataLen-1:0] o_cache_wdata,
    output wire o_cache_wvalid,
    output wire o_cache_wdirty,

    //miss处理接口
    input  wire i_not_hit_ready,
    output wire o_not_hit_req,
    output wire o_not_hit_writeback_en,
    output wire [XLen-1:0] o_not_hit_refill_addr,
    output wire [XLen-1:0] o_not_hit_writeback_addr,
    output wire [CacheLineDataLen-1:0] o_not_hit_writeback_data,
    input  wire i_handled_miss,
    input  wire [CacheLineDataLen-1:0] i_miss_return_data,

    //mmio处理接口
    input  wire i_mmio_ready,
    output wire o_mmio_req,
    output wire o_mmio_we,
    output wire [XLen-1:0] o_mmio_addr,
    output wire [XLen-1:0] o_mmio_wdata,
    output wire [3:0] o_mmio_wstrb,
    input  wire i_mmio_finish,
    input  wire [XLen-1:0] i_mmio_rdata
);

wire req_valid;
wire [PreToDataBusLen-1:0] req_data;
wire lookup_allowin;
reg lookup_valid;
reg [PreToDataBusLen-1:0] lookup_data;
reg [CacheTagLen*CacheWayNum-1:0] lookup_cache_rtags;
reg [CacheWayNum-1:0] lookup_cache_rvalids;
reg [CacheLineDataLen*CacheWayNum-1:0] lookup_cache_rdatas;
reg [CacheWayNum-1:0] lookup_cache_rdirtys;
wire req_we;
wire req_uncache;
wire [3:0] req_wstrb;
wire [XLen-1:0] req_wdata;
wire [XLen-1:0] req_addr;

assign {req_we,req_uncache,req_wstrb,req_wdata,req_addr} = req_data;
assign o_cache_re = req_valid&(~req_uncache)&(~i_flush);
assign o_cache_raddr = req_addr[CacheOffsetLen+CacheIndexLen-1:CacheOffsetLen];
assign o_now_allowin = (!lookup_valid)||lookup_allowin;

always @(posedge clk)begin
    if(~rst_n|i_flush)begin
        lookup_valid <= 1'b0;
        lookup_data <= {PreToDataBusLen{1'b0}};
        lookup_cache_rtags <= {(CacheTagLen*CacheWayNum){1'b0}};
        lookup_cache_rvalids <= {CacheWayNum{1'b0}};
        lookup_cache_rdatas <= {(CacheLineDataLen*CacheWayNum){1'b0}};
        lookup_cache_rdirtys <= {CacheWayNum{1'b0}};
    end else if(o_now_allowin)begin
        lookup_valid <= req_valid;
        lookup_data <= req_data;
        lookup_cache_rtags <= i_cache_rtags;
        lookup_cache_rvalids <= i_cache_rvalids;
        lookup_cache_rdatas <= i_cache_rdatas;
        lookup_cache_rdirtys <= i_cache_rdirtys;
    end
end

PipleLineBm #(PreToDataBusLen) ReadDCacheTablePipeBM_Item(
    .clk(clk),
    .rst_n(rst_n),
    .i_init_value({PreToDataBusLen{1'b0}}),
    .i_pre_to_now_valid(i_pre_to_valid&(~i_flush)),
    .i_pre_to_data(i_pre_to_data_bus),
    .i_now_allowin(o_now_allowin),
    .o_now_valid(req_valid),
    .o_now_data(req_data),
    .i_flush(i_flush)
);

ReadDCacheTable #(
    PreToDataBusLen,
    XLen,
    CacheWayNum,
    CacheLineDataLen,
    CacheTagLen,
    CacheIndexLen,
    CacheOffsetLen
)ReadDCacheTable_Item(
    .clk(clk),
    .rst_n(rst_n),
    .i_flush(i_flush),
    .i_now_valid(lookup_valid&(~i_flush)),
    .i_now_data(lookup_data),
    .o_now_allowin(lookup_allowin),
    .i_next_allowin(i_next_to_allowin),
    .o_load_data_valid(o_load_data_valid),
    .o_load_data(o_load_data),
    .o_store_finish_valid(o_store_finish_valid),
    .o_cache_re(),
    .o_cache_raddr(),
    .i_cache_rtags(lookup_cache_rtags),
    .i_cache_rvalids(lookup_cache_rvalids),
    .i_cache_rdatas(lookup_cache_rdatas),
    .i_cache_rdirtys(lookup_cache_rdirtys),
    .o_cache_we(o_cache_we),
    .o_cache_wway(o_cache_wway),
    .o_cache_waddr(o_cache_waddr),
    .o_cache_wtag(o_cache_wtag),
    .o_cache_wdata(o_cache_wdata),
    .o_cache_wvalid(o_cache_wvalid),
    .o_cache_wdirty(o_cache_wdirty),
    .i_not_hit_ready(i_not_hit_ready),
    .o_not_hit_req(o_not_hit_req),
    .o_not_hit_writeback_en(o_not_hit_writeback_en),
    .o_not_hit_refill_addr(o_not_hit_refill_addr),
    .o_not_hit_writeback_addr(o_not_hit_writeback_addr),
    .o_not_hit_writeback_data(o_not_hit_writeback_data),
    .i_handled_miss(i_handled_miss),
    .i_miss_return_data(i_miss_return_data),
    .i_mmio_ready(i_mmio_ready),
    .o_mmio_req(o_mmio_req),
    .o_mmio_we(o_mmio_we),
    .o_mmio_addr(o_mmio_addr),
    .o_mmio_wdata(o_mmio_wdata),
    .o_mmio_wstrb(o_mmio_wstrb),
    .i_mmio_finish(i_mmio_finish),
    .i_mmio_rdata(i_mmio_rdata)
);

endmodule
