/*
*作者：zzq
*创建时间：2026-05-08
*模块功能：PipeDCache hit流水路径
*/
/*************\
bug:
\*************/
module DCacheHitFlushPipeDataPath #(
    parameter XLen=32,
    parameter BlockElemNum=4,
    parameter CacheLineDepth=256,
    parameter CacheWayNum=2
)(
    input  wire clk,
    input  wire rst_n,
    input  wire i_flush,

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

    //cache table读接口
    output wire o_cache_re,
    output wire [$clog2(CacheLineDepth)-1:0] o_cache_raddr,
    input  wire [(XLen-$clog2(CacheLineDepth)-$clog2(XLen*BlockElemNum/8))*CacheWayNum-1:0] i_cache_rtags,
    input  wire [CacheWayNum-1:0] i_cache_rvalids,
    input  wire [XLen*BlockElemNum*CacheWayNum-1:0] i_cache_rdatas,
    input  wire [CacheWayNum-1:0] i_cache_rdirtys,

    //cache table写接口
    output wire o_cache_we,
    output wire [$clog2(CacheWayNum)-1:0] o_cache_wway,
    output wire [$clog2(CacheLineDepth)-1:0] o_cache_waddr,
    output wire [XLen-$clog2(CacheLineDepth)-$clog2(XLen*BlockElemNum/8)-1:0] o_cache_wtag,
    output wire [XLen*BlockElemNum-1:0] o_cache_wdata,
    output wire o_cache_wvalid,
    output wire o_cache_wdirty,

    //miss处理接口
    input  wire i_not_hit_ready,
    output wire o_not_hit_req,
    output wire o_not_hit_writeback_en,
    output wire [XLen-1:0] o_not_hit_refill_addr,
    output wire [XLen-1:0] o_not_hit_writeback_addr,
    output wire [XLen*BlockElemNum-1:0] o_not_hit_writeback_data,
    input  wire i_handled_miss,
    input  wire [XLen*BlockElemNum-1:0] i_miss_return_data,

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

localparam CacheLineDataLen = XLen*BlockElemNum;
localparam CacheIndexLen = $clog2(CacheLineDepth);
localparam OffsetLen = $clog2(CacheLineDataLen/8);
localparam TagLen = XLen-CacheIndexLen-OffsetLen;
localparam PreToDataBusLen = XLen+XLen+4+2;

	wire lookup_allowin;
	reg [1:0] accept_num;
	reg [PreToDataBusLen-1:0] accept_data0;
	reg [PreToDataBusLen-1:0] accept_data1;
	wire accept_to_lookup_valid;
	wire [PreToDataBusLen-1:0] accept_to_lookup_data;
	wire accept_push;
	wire accept_pop;
	
	always @(posedge clk)begin
	    if(~rst_n|i_flush)begin
	        accept_num <= 2'b00;
	        accept_data0 <= {PreToDataBusLen{1'b0}};
	        accept_data1 <= {PreToDataBusLen{1'b0}};
	    end else begin
	        case({accept_push,accept_pop})
	            2'b10:begin
	                if(accept_num==2'b00)begin
	                    accept_data0 <= {i_access_cache_we,i_uncache,i_store_wstrb,i_store_wdata,i_access_addr};
	                end else begin
	                    accept_data1 <= {i_access_cache_we,i_uncache,i_store_wstrb,i_store_wdata,i_access_addr};
	                end
	                accept_num <= accept_num+2'b01;
	            end
	            2'b01:begin
	                accept_data0 <= accept_data1;
	                accept_num <= accept_num-2'b01;
	            end
	            2'b11:begin
	                if(accept_num==2'b01)begin
	                    accept_data0 <= {i_access_cache_we,i_uncache,i_store_wstrb,i_store_wdata,i_access_addr};
	                end else begin
	                    accept_data0 <= accept_data1;
	                    accept_data1 <= {i_access_cache_we,i_uncache,i_store_wstrb,i_store_wdata,i_access_addr};
	                end
	            end
	            default:begin
	                accept_num <= accept_num;
	            end
	        endcase
	    end
	end
	
	assign accept_push = i_access_cache_req&o_accept_req_ready&(~i_flush);
	assign accept_pop = accept_to_lookup_valid&lookup_allowin;
	assign o_accept_req_ready = (accept_num!=2'b10);
	assign accept_to_lookup_valid = (accept_num!=2'b00)&(~i_flush);
	assign accept_to_lookup_data = accept_data0;

ReadDCacheTablePipe #(
    PreToDataBusLen,
    XLen,
    CacheWayNum,
    CacheLineDataLen,
    TagLen,
    CacheIndexLen,
    OffsetLen
)ReadDCacheTablePipe_Item(
    .clk(clk),
    .rst_n(rst_n),
    .i_flush(i_flush),
    .i_pre_to_valid(accept_to_lookup_valid),
    .i_pre_to_data_bus(accept_to_lookup_data),
    .o_now_allowin(lookup_allowin),
    .i_next_to_allowin(i_access_cache_rdata_ready),
    .o_load_data_valid(o_cache_rdata_valid),
    .o_load_data(o_cache_rdata),
    .o_store_finish_valid(o_store_finish_valid),
    .o_cache_re(o_cache_re),
    .o_cache_raddr(o_cache_raddr),
    .i_cache_rtags(i_cache_rtags),
    .i_cache_rvalids(i_cache_rvalids),
    .i_cache_rdatas(i_cache_rdatas),
    .i_cache_rdirtys(i_cache_rdirtys),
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
