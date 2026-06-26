/*
*作者：zzq
*创建时间：2026-05-08
*模块功能：PipeDCache顶层数据通路
* hit流水路径拆分到HandleHitPipe，miss/mmio流程复用StateDCache中的控制模块，共用一个DCacheMemorySwitchDataDram
*/
/*************\
bug:
\*************/
module PipeDCacheDataPath #(
    parameter XLen=32,
    parameter BlockElemNum=4,
    parameter CacheLineDepth = 256,
    parameter CacheWayNum=2,
    parameter RollbackTagLen=5
)(
    input  wire clk,
    input  wire rst_n,
    input  wire i_flush,
    input  wire [RollbackTagLen-1:0] i_flush_rollback_tag,
    output wire o_flush_downstream,

    input  wire i_access_cache_req,
    input  wire i_access_cache_we,
    input  wire [RollbackTagLen-1:0] i_access_rollback_tag,
    input  wire i_access_flushable,
    input  wire [XLen-1:0] i_access_addr,
    input  wire [XLen-1:0] i_store_wdata,
    input  wire [3:0] i_store_wstrb,
    input  wire i_uncache,
    output wire o_accept_req_ready,

    input  wire i_access_cache_rdata_ready,
    output wire o_cache_rdata_valid,
    output wire [XLen-1:0] o_cache_rdata,
    output wire [RollbackTagLen-1:0] o_cache_rdata_rollback_tag,
    output wire o_store_finish_valid,

    output wire o_mem_we,
    output wire [3:0] o_mem_wstrb,
    output wire [XLen-1:0] o_mem_waddr,
    output wire [XLen-1:0] o_mem_wdata,
    output wire o_mem_wdata_valid,
    input  wire i_mem_wdata_ready,
    input  wire i_mem_bvalid,
    output wire o_mem_bready,

    output wire o_mem_re,
    output wire [XLen-1:0] o_mem_raddr,
    input  wire i_mem_raddr_ready,
    input  wire i_mem_rdata_valid,
    output wire o_mem_rdata_ready,
    input  wire [XLen-1:0] i_mem_rdata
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
wire not_hit_we;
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
`ifdef SIMULATION
(* keep = "true" *) reg [63:0] perf_dcache_access_counter;
(* keep = "true" *) reg [63:0] perf_dcache_load_counter;
(* keep = "true" *) reg [63:0] perf_dcache_store_counter;
(* keep = "true" *) reg [63:0] perf_dcache_cacheable_counter;
(* keep = "true" *) reg [63:0] perf_dcache_miss_counter;
(* keep = "true" *) reg [63:0] perf_dcache_load_miss_counter;
(* keep = "true" *) reg [63:0] perf_dcache_store_miss_counter;
(* keep = "true" *) reg [63:0] perf_dcache_uncache_counter;
(* keep = "true" *) reg [63:0] perf_dcache_cpu_wait_counter;
(* keep = "true" *) reg [63:0] perf_dcache_miss_wait_counter;
(* keep = "true" *) reg [63:0] perf_dcache_mem_wait_counter;
(* keep = "true" *) reg [63:0] perf_dcache_mem_read_req_counter;
(* keep = "true" *) reg [63:0] perf_dcache_mem_write_req_counter;
(* keep = "true" *) reg [63:0] perf_dcache_mem_read_resp_counter;
(* keep = "true" *) reg [63:0] perf_dcache_mem_write_resp_counter;
reg perf_miss_is_store;
wire perf_dcache_access_fire;
wire perf_dcache_cacheable_access_fire;
wire perf_dcache_miss_fire;
wire perf_dcache_uncache_fire;
wire perf_dcache_cpu_wait;
wire perf_dcache_miss_wait;
wire perf_dcache_mem_read_req_fire;
wire perf_dcache_mem_write_req_fire;
wire perf_dcache_mem_read_resp_fire;
wire perf_dcache_mem_write_resp_fire;
wire perf_dcache_mem_wait;
`endif

/*******************************complete logical function (逻辑功能实现)*******************************/
`ifdef SIMULATION
assign perf_dcache_access_fire = i_access_cache_req & o_accept_req_ready & ~i_flush;
assign perf_dcache_cacheable_access_fire = i_access_cache_req & o_accept_req_ready & ~i_uncache & ~i_flush;
assign perf_dcache_miss_fire = not_hit_req & not_hit_ready & ~i_flush;
assign perf_dcache_uncache_fire = i_access_cache_req & o_accept_req_ready & i_uncache & ~i_flush;
assign perf_dcache_cpu_wait = i_access_cache_req & ~o_accept_req_ready & ~i_flush;
assign perf_dcache_miss_wait = not_hit_req & ~not_hit_ready & ~i_flush;
assign perf_dcache_mem_read_req_fire = o_mem_re & i_mem_raddr_ready & ~i_flush;
assign perf_dcache_mem_write_req_fire = o_mem_wdata_valid & i_mem_wdata_ready & ~i_flush;
assign perf_dcache_mem_read_resp_fire = i_mem_rdata_valid & o_mem_rdata_ready & ~i_flush;
assign perf_dcache_mem_write_resp_fire = i_mem_bvalid & o_mem_bready & ~i_flush;
assign perf_dcache_mem_wait =
    ((o_mem_re & ~i_mem_raddr_ready) |
     (o_mem_wdata_valid & ~i_mem_wdata_ready) |
     (i_mem_rdata_valid & ~o_mem_rdata_ready) |
     (i_mem_bvalid & ~o_mem_bready)) & ~i_flush;

always @(posedge clk) begin
    if(~rst_n) begin
        perf_dcache_access_counter <= 64'b0;
        perf_dcache_load_counter <= 64'b0;
        perf_dcache_store_counter <= 64'b0;
        perf_dcache_cacheable_counter <= 64'b0;
        perf_dcache_miss_counter <= 64'b0;
        perf_dcache_load_miss_counter <= 64'b0;
        perf_dcache_store_miss_counter <= 64'b0;
        perf_dcache_uncache_counter <= 64'b0;
        perf_dcache_cpu_wait_counter <= 64'b0;
        perf_dcache_miss_wait_counter <= 64'b0;
        perf_dcache_mem_wait_counter <= 64'b0;
        perf_dcache_mem_read_req_counter <= 64'b0;
        perf_dcache_mem_write_req_counter <= 64'b0;
        perf_dcache_mem_read_resp_counter <= 64'b0;
        perf_dcache_mem_write_resp_counter <= 64'b0;
        perf_miss_is_store <= 1'b0;
    end else begin
        if(perf_dcache_access_fire) begin
            perf_dcache_access_counter <= perf_dcache_access_counter + 64'b1;
            if(i_access_cache_we) begin
                perf_dcache_store_counter <= perf_dcache_store_counter + 64'b1;
            end else begin
                perf_dcache_load_counter <= perf_dcache_load_counter + 64'b1;
            end
        end
        if(perf_dcache_cacheable_access_fire) begin
            perf_dcache_cacheable_counter <= perf_dcache_cacheable_counter + 64'b1;
        end
        if(perf_dcache_miss_fire) begin
            perf_dcache_miss_counter <= perf_dcache_miss_counter + 64'b1;
            perf_miss_is_store <= not_hit_we;
            if(not_hit_we) begin
                perf_dcache_store_miss_counter <= perf_dcache_store_miss_counter + 64'b1;
            end else begin
                perf_dcache_load_miss_counter <= perf_dcache_load_miss_counter + 64'b1;
            end
        end
        if(perf_dcache_uncache_fire) begin
            perf_dcache_uncache_counter <= perf_dcache_uncache_counter + 64'b1;
        end
        if(perf_dcache_cpu_wait) begin
            perf_dcache_cpu_wait_counter <= perf_dcache_cpu_wait_counter + 64'b1;
        end
        if(perf_dcache_miss_wait) begin
            perf_dcache_miss_wait_counter <= perf_dcache_miss_wait_counter + 64'b1;
        end
        if(perf_dcache_mem_wait) begin
            perf_dcache_mem_wait_counter <= perf_dcache_mem_wait_counter + 64'b1;
        end
        if(perf_dcache_mem_read_req_fire) begin
            perf_dcache_mem_read_req_counter <= perf_dcache_mem_read_req_counter + 64'b1;
        end
        if(perf_dcache_mem_write_req_fire) begin
            perf_dcache_mem_write_req_counter <= perf_dcache_mem_write_req_counter + 64'b1;
        end
        if(perf_dcache_mem_read_resp_fire) begin
            perf_dcache_mem_read_resp_counter <= perf_dcache_mem_read_resp_counter + 64'b1;
        end
        if(perf_dcache_mem_write_resp_fire) begin
            perf_dcache_mem_write_resp_counter <= perf_dcache_mem_write_resp_counter + 64'b1;
        end
    end
end

final begin
    $display(
        "CACHE_PERF dcache access=%0d load=%0d store=%0d cacheable=%0d hit=%0d miss=%0d load_miss=%0d store_miss=%0d uncache=%0d cpu_wait_cycles=%0d miss_wait_cycles=%0d mem_wait_cycles=%0d mem_read_req=%0d mem_write_req=%0d mem_read_resp=%0d mem_write_resp=%0d last_miss_is_store=%0d",
        perf_dcache_access_counter,
        perf_dcache_load_counter,
        perf_dcache_store_counter,
        perf_dcache_cacheable_counter,
        perf_dcache_cacheable_counter - perf_dcache_miss_counter,
        perf_dcache_miss_counter,
        perf_dcache_load_miss_counter,
        perf_dcache_store_miss_counter,
        perf_dcache_uncache_counter,
        perf_dcache_cpu_wait_counter,
        perf_dcache_miss_wait_counter,
        perf_dcache_mem_wait_counter,
        perf_dcache_mem_read_req_counter,
        perf_dcache_mem_write_req_counter,
        perf_dcache_mem_read_resp_counter,
        perf_dcache_mem_write_resp_counter,
        perf_miss_is_store
    );
end
`endif

DCacheHitFlushPipeDataPath #(
    XLen,
    BlockElemNum,
    CacheLineDepth,
    CacheWayNum,
    RollbackTagLen
)DCacheHitFlushPipeDataPath_Item(
    .clk(clk),
    .rst_n(rst_n),
    .i_flush(i_flush),
    .i_flush_rollback_tag(i_flush_rollback_tag),
    .o_flush_downstream(o_flush_downstream),
    .i_access_cache_req(i_access_cache_req),
    .i_access_cache_we(i_access_cache_we),
    .i_access_rollback_tag(i_access_rollback_tag),
    .i_access_flushable(i_access_flushable),
    .i_access_addr(i_access_addr),
    .i_store_wdata(i_store_wdata),
    .i_store_wstrb(i_store_wstrb),
    .i_uncache(i_uncache),
    .o_accept_req_ready(o_accept_req_ready),
    .i_access_cache_rdata_ready(i_access_cache_rdata_ready),
    .o_cache_rdata_valid(o_cache_rdata_valid),
    .o_cache_rdata(o_cache_rdata),
    .o_cache_rdata_rollback_tag(o_cache_rdata_rollback_tag),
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
    .o_not_hit_we(not_hit_we),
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

DCacheNotHitStateCtrl #(
    XLen,
    CacheLineDataLen
)DCacheNotHitStateCtrl_Item(
    .clk(clk),
    .rst_n(rst_n),
    .i_flush(o_flush_downstream),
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
    .i_flush(o_flush_downstream),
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

DCacheMemorySwitchDataDram #(
    XLen,
    BlockElemNum,
    XLen
)DCacheMemorySwitchDataDram_Item(
    .clk(clk),
    .rst_n(rst_n),
    .i_flush(o_flush_downstream),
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
    .o_mem_we(o_mem_we),
    .o_mem_wstrb(o_mem_wstrb),
    .o_mem_waddr(o_mem_waddr),
    .o_mem_wdata(o_mem_wdata),
    .o_mem_wdata_valid(o_mem_wdata_valid),
    .i_mem_wdata_ready(i_mem_wdata_ready),
    .i_mem_bvalid(i_mem_bvalid),
    .o_mem_bready(o_mem_bready),
    .o_mem_re(o_mem_re),
    .o_mem_raddr(o_mem_raddr),
    .i_mem_raddr_ready(i_mem_raddr_ready),
    .i_mem_rdata_valid(i_mem_rdata_valid),
    .o_mem_rdata_ready(o_mem_rdata_ready),
    .i_mem_rdata(i_mem_rdata)
);

endmodule
