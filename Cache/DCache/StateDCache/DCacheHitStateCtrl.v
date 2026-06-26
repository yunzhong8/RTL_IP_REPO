/*
*作者：zzq
*创建时间：2026-05-08
*模块功能：DCache hit路径控制器
* 负责接收CPU请求，判断hit/miss/mmio，并将请求转发给miss或mmio处理模块
*/
/*************\
bug:
\*************/
module DCacheHitStateCtrl #(
    parameter XLen=32,
    parameter BlockElemNum=4,
    parameter CacheLineDepth=256,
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
localparam WayIdLen = $clog2(CacheWayNum);
localparam WordOffsetLen = $clog2(BlockElemNum);

localparam STATE_VALUE_LEN = 5;
localparam ERROR = 5'b00000;
localparam RIDLE = 5'b00001;
localparam LOOKUP = 5'b00010;
localparam HANDLE_NO_HIT = 5'b00100;
localparam HANDLE_MMIO = 5'b01000;
localparam WAIT_CPU_ACCEPT = 5'b10000;

localparam CacheIndexMiB = OffsetLen;
localparam CacheIndexMAB = OffsetLen+CacheIndexLen-1;

reg [STATE_VALUE_LEN-1:0] r_cs;
wire [STATE_VALUE_LEN-1:0] r_ns;
wire cs_eq_ridle,cs_eq_lookup,cs_eq_handle_no_hit,cs_eq_handle_mmio,cs_eq_wait_cpu_accept;
wire [STATE_VALUE_LEN-1:0] cs_eq_ridle_ns,cs_eq_lookup_ns,cs_eq_handle_no_hit_ns,cs_eq_handle_mmio_ns,cs_eq_wait_cpu_accept_ns;

reg req_we;
reg req_uncache;
reg [XLen-1:0] req_addr;
reg [XLen-1:0] req_wdata;
reg [3:0] req_wstrb;
reg [WayIdLen-1:0] replace_way;
wire [WayIdLen-1:0] rand_way;
reg [XLen-1:0] ret_data;
reg ret_is_store;

wire [CacheIndexLen-1:0] req_index;
wire [TagLen-1:0] req_tag;
wire [WordOffsetLen-1:0] req_word_offset;
wire [XLen-1:0] req_block_base_addr;
wire [WayIdLen-1:0] hit_way;
wire cache_hit;
wire [WayIdLen-1:0] victim_way;
wire victim_valid;
wire victim_dirty;
wire [CacheLineDataLen-1:0] hit_line_data;
wire [XLen-1:0] hit_word_data;
wire [CacheLineDataLen-1:0] store_hit_line_data;
wire [CacheLineDataLen-1:0] refill_store_line_data;
wire [XLen-1:0] refill_load_word;
wire [TagLen-1:0] cache_rtags[CacheWayNum-1:0];
wire [CacheLineDataLen-1:0] cache_rdatas[CacheWayNum-1:0];
wire req_fire;
wire hit_store_finish;
wire hit_load_finish;
wire miss_finish;
wire mmio_finish;

`ifdef SIMULATION
// NAGI_PERF_COUNTER: label="DCache 命中次数"
reg [63:0] perf_dcache_hit_counter;
// NAGI_PERF_COUNTER: label="DCache 读 miss 次数"
reg [63:0] perf_dcache_read_miss_counter;
// NAGI_PERF_COUNTER: label="DCache 写 miss 次数"
reg [63:0] perf_dcache_write_miss_counter;
// NAGI_PERF_COUNTER: label="DCache dirty victim 次数"
reg [63:0] perf_dcache_dirty_victim_counter;
// NAGI_PERF_COUNTER: label="DCache clean victim 次数"
reg [63:0] perf_dcache_clean_victim_counter;
`endif

genvar i;

generate
    for(i=0;i<CacheWayNum;i=i+1)begin:CacheTableDataTransGenerate
        assign cache_rtags[i] = i_cache_rtags[(i+1)*TagLen-1:i*TagLen];
        assign cache_rdatas[i] = i_cache_rdatas[(i+1)*CacheLineDataLen-1:i*CacheLineDataLen];
    end
endgenerate

assign req_index = req_addr[CacheIndexMAB:CacheIndexMiB];
assign req_tag = req_addr[XLen-1:CacheIndexMAB+1];
assign req_word_offset = req_addr[OffsetLen-1:2];
assign req_block_base_addr = {req_addr[XLen-1:OffsetLen],{OffsetLen{1'b0}}};

assign cs_eq_ridle = r_cs==RIDLE;
assign cs_eq_lookup = r_cs==LOOKUP;
assign cs_eq_handle_no_hit = r_cs==HANDLE_NO_HIT;
assign cs_eq_handle_mmio = r_cs==HANDLE_MMIO;
assign cs_eq_wait_cpu_accept = r_cs==WAIT_CPU_ACCEPT;

assign hit_store_finish = cs_eq_lookup&cache_hit&req_we;
assign hit_load_finish = cs_eq_lookup&cache_hit&(~req_we);
assign miss_finish = cs_eq_handle_no_hit&i_handled_miss;
assign mmio_finish = cs_eq_handle_mmio&i_mmio_finish;

assign cs_eq_ridle_ns = cs_eq_ridle?(i_access_cache_req ? (i_uncache ? HANDLE_MMIO : LOOKUP) : RIDLE):ERROR;
assign cs_eq_lookup_ns = cs_eq_lookup?(cache_hit ? WAIT_CPU_ACCEPT : HANDLE_NO_HIT):ERROR;
assign cs_eq_handle_no_hit_ns = cs_eq_handle_no_hit?(i_handled_miss ? WAIT_CPU_ACCEPT : HANDLE_NO_HIT):ERROR;
assign cs_eq_handle_mmio_ns = cs_eq_handle_mmio?(i_mmio_finish ? WAIT_CPU_ACCEPT : HANDLE_MMIO):ERROR;
assign cs_eq_wait_cpu_accept_ns = cs_eq_wait_cpu_accept?((ret_is_store|i_access_cache_rdata_ready) ? RIDLE : WAIT_CPU_ACCEPT):ERROR;
assign r_ns = cs_eq_ridle_ns|cs_eq_lookup_ns|cs_eq_handle_no_hit_ns|cs_eq_handle_mmio_ns|cs_eq_wait_cpu_accept_ns;

always @(posedge clk)begin
    if(~rst_n)begin
        r_cs <= RIDLE;
    end else begin
        r_cs <= r_ns;
    end
end

assign req_fire = cs_eq_ridle&i_access_cache_req;

always @(posedge clk)begin
    if(~rst_n)begin
        req_we      <= 1'b0;
        req_uncache <= 1'b0;
        req_addr    <= {XLen{1'b0}};
        req_wdata   <= {XLen{1'b0}};
        req_wstrb   <= 4'b0000;
    end else if(req_fire)begin
        req_we      <= i_access_cache_we;
        req_uncache <= i_uncache;
        req_addr    <= i_access_addr;
        req_wdata   <= i_store_wdata;
        req_wstrb   <= i_store_wstrb;
    end
end

assign cache_hit = (i_cache_rvalids[0]&(cache_rtags[0]==req_tag))|
                   (i_cache_rvalids[1]&(cache_rtags[1]==req_tag));
assign hit_way = (i_cache_rvalids[1]&(cache_rtags[1]==req_tag)) ? {{(WayIdLen-1){1'b0}},1'b1} : {WayIdLen{1'b0}};

assign victim_way = replace_way;
assign victim_valid = i_cache_rvalids[victim_way];
assign victim_dirty = i_cache_rdirtys[victim_way];

assign hit_line_data = cache_rdatas[hit_way];
assign hit_word_data = hit_line_data[(req_word_offset+1)*XLen-1-:XLen];
assign refill_load_word = i_miss_return_data[(req_word_offset+1)*XLen-1-:XLen];

Rand #(
    CacheWayNum
)Rand_Way(
    .clk(clk),
    .rst_n(rst_n),
    .rand_o(rand_way)
);

function [XLen-1:0] merge_word;
    input [XLen-1:0] old_word;
    input [XLen-1:0] new_word;
    input [3:0] wstrb;
    begin
        merge_word[7:0]   = wstrb[0] ? new_word[7:0]   : old_word[7:0];
        merge_word[15:8]  = wstrb[1] ? new_word[15:8]  : old_word[15:8];
        merge_word[23:16] = wstrb[2] ? new_word[23:16] : old_word[23:16];
        merge_word[31:24] = wstrb[3] ? new_word[31:24] : old_word[31:24];
    end
endfunction

function [CacheLineDataLen-1:0] merge_line_word;
    input [CacheLineDataLen-1:0] old_line;
    input [WordOffsetLen-1:0] word_offset;
    input [XLen-1:0] new_word;
    input [3:0] wstrb;
    reg [CacheLineDataLen-1:0] tmp_line;
    begin
        tmp_line = old_line;
        tmp_line[(word_offset+1)*XLen-1-:XLen] = merge_word(old_line[(word_offset+1)*XLen-1-:XLen],new_word,wstrb);
        merge_line_word = tmp_line;
    end
endfunction

assign store_hit_line_data = merge_line_word(hit_line_data,req_word_offset,req_wdata,req_wstrb);
assign refill_store_line_data = merge_line_word(i_miss_return_data,req_word_offset,req_wdata,req_wstrb);

always @(posedge clk)begin
    if(~rst_n)begin
        replace_way <= {WayIdLen{1'b0}};
        ret_data <= {XLen{1'b0}};
        ret_is_store <= 1'b0;
    end else begin
        if(hit_load_finish)begin
            ret_data <= hit_word_data;
            ret_is_store <= 1'b0;
        end
        if(hit_store_finish)begin
            ret_is_store <= 1'b1;
        end
        if(miss_finish)begin
            ret_data <= req_we ? req_wdata : refill_load_word;
            ret_is_store <= req_we;
        end
        if(cs_eq_lookup&(~cache_hit))begin
            replace_way <= rand_way;
        end
        if(mmio_finish)begin
            ret_data <= i_mmio_rdata;
            ret_is_store <= req_we;
        end
    end
end

assign o_accept_req_ready = cs_eq_ridle;
assign o_cache_re = (req_fire&(~i_uncache))|cs_eq_lookup;
assign o_cache_raddr = req_fire ? i_access_addr[CacheIndexMAB:CacheIndexMiB] : req_index;

assign o_cache_we = hit_store_finish|miss_finish;
assign o_cache_wway = hit_store_finish ? hit_way : victim_way;
assign o_cache_waddr = req_index;
assign o_cache_wtag = req_tag;
assign o_cache_wdata = hit_store_finish ? store_hit_line_data : (req_we ? refill_store_line_data : i_miss_return_data);
assign o_cache_wvalid = 1'b1;
assign o_cache_wdirty = hit_store_finish ? 1'b1 : req_we;

assign o_not_hit_req = cs_eq_lookup&(~cache_hit)&i_not_hit_ready;
assign o_not_hit_writeback_en = victim_dirty&victim_valid;
assign o_not_hit_refill_addr = req_block_base_addr;
assign o_not_hit_writeback_addr = {cache_rtags[victim_way],req_index,{OffsetLen{1'b0}}};
assign o_not_hit_writeback_data = cache_rdatas[victim_way];

assign o_mmio_req = cs_eq_handle_mmio&i_mmio_ready;
assign o_mmio_we = req_we;
assign o_mmio_addr = req_addr;
assign o_mmio_wdata = req_wdata;
assign o_mmio_wstrb = req_wstrb;

assign o_cache_rdata_valid = cs_eq_wait_cpu_accept&(~ret_is_store);
assign o_cache_rdata = ret_data;
assign o_store_finish_valid = cs_eq_wait_cpu_accept&ret_is_store;

`ifdef SIMULATION
always @(posedge clk) begin
    if (~rst_n) begin
        perf_dcache_hit_counter <= 64'b0;
        perf_dcache_read_miss_counter <= 64'b0;
        perf_dcache_write_miss_counter <= 64'b0;
        perf_dcache_dirty_victim_counter <= 64'b0;
        perf_dcache_clean_victim_counter <= 64'b0;
    end else begin
        if (hit_load_finish || hit_store_finish) begin
            perf_dcache_hit_counter <= perf_dcache_hit_counter + 64'b1;
        end
        if (miss_finish) begin
            if (req_we) begin
                perf_dcache_write_miss_counter <= perf_dcache_write_miss_counter + 64'b1;
            end else begin
                perf_dcache_read_miss_counter <= perf_dcache_read_miss_counter + 64'b1;
            end
        end
        if (o_not_hit_req & i_not_hit_ready) begin
            if (o_not_hit_writeback_en) begin
                perf_dcache_dirty_victim_counter <= perf_dcache_dirty_victim_counter + 64'b1;
            end else begin
                perf_dcache_clean_victim_counter <= perf_dcache_clean_victim_counter + 64'b1;
            end
        end
    end
end

final begin
    $display(
        "DCACHE_HIT_PERF hit=%0d read_miss=%0d write_miss=%0d dirty_victim=%0d clean_victim=%0d",
        perf_dcache_hit_counter,
        perf_dcache_read_miss_counter,
        perf_dcache_write_miss_counter,
        perf_dcache_dirty_victim_counter,
        perf_dcache_clean_victim_counter
    );
end
`endif

endmodule
