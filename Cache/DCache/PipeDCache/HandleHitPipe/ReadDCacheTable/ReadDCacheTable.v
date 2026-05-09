/*
*作者：zzq
*创建时间：2026-05-08
*模块功能：PipeDCache lookup级组合/返回控制
* 负责查cache table、处理hit load/store、向miss/mmio控制器发请求，并保存返回CPU的数据
*/
/*************\
bug:
\*************/
module ReadDCacheTable #(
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

    //和本级缓存的握手信号
    input  wire i_now_valid,
    input  wire [PreToDataBusLen-1:0] i_now_data,
    output wire o_now_allowin,

    //CPU返回通道
    input  wire i_next_allowin,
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

localparam WayIdLen = $clog2(CacheWayNum);
localparam WordOffsetLen = $clog2(CacheLineDataLen/XLen);

wire req_we;
wire req_uncache;
wire [3:0] req_wstrb;
wire [XLen-1:0] req_wdata;
wire [XLen-1:0] req_addr;
wire [CacheIndexLen-1:0] req_index;
wire [CacheTagLen-1:0] req_tag;
wire [WordOffsetLen-1:0] req_word_offset;
wire [XLen-1:0] req_block_base_addr;

wire [CacheLineDataLen-1:0] cache_rdatas[CacheWayNum-1:0];
wire [CacheTagLen-1:0] cache_rtags[CacheWayNum-1:0];
wire [WayIdLen-1:0] hit_way;
wire [WayIdLen-1:0] victim_way;
wire [WayIdLen-1:0] rand_way;
wire miss_req_fire;
wire cache_hit;
wire hit_load;
wire hit_store;
wire need_miss;
wire need_mmio;
wire ready_go;
wire lookup_finish;
wire ret_can_accept;
wire can_lookup;
wire cache_write_fire;

wire [CacheLineDataLen-1:0] hit_line_data;
wire [XLen-1:0] hit_word_data;
wire [CacheLineDataLen-1:0] store_hit_line_data;
wire [CacheLineDataLen-1:0] refill_store_line_data;
wire [XLen-1:0] refill_load_word;

reg return_valid;
reg return_is_store;
reg [XLen-1:0] return_data;
reg [WayIdLen-1:0] replace_way;
reg cache_write_valid;
reg [WayIdLen-1:0] cache_write_way;
reg [CacheIndexLen-1:0] cache_write_addr;
reg [CacheTagLen-1:0] cache_write_tag;
reg [CacheLineDataLen-1:0] cache_write_data;
reg cache_write_line_valid;
reg cache_write_dirty;

genvar i;
generate
    for(i=0;i<CacheWayNum;i=i+1)begin:CacheTableDataTransGenerate
        assign cache_rtags[i] = i_cache_rtags[(i+1)*CacheTagLen-1:i*CacheTagLen];
        assign cache_rdatas[i] = i_cache_rdatas[(i+1)*CacheLineDataLen-1:i*CacheLineDataLen];
    end
endgenerate

assign {req_we,req_uncache,req_wstrb,req_wdata,req_addr} = i_now_data;
assign req_index = req_addr[CacheOffsetLen+CacheIndexLen-1:CacheOffsetLen];
assign req_tag = req_addr[XLen-1:CacheOffsetLen+CacheIndexLen];
assign req_word_offset = req_addr[CacheOffsetLen-1:2];
assign req_block_base_addr = {req_addr[XLen-1:CacheOffsetLen],{CacheOffsetLen{1'b0}}};

assign ret_can_accept = ~return_valid;
assign can_lookup = ~cache_write_valid;

assign o_cache_re = i_now_valid&(~req_uncache)&can_lookup;
assign o_cache_raddr = req_index;

assign cache_hit = (i_cache_rvalids[0]&(cache_rtags[0]==req_tag))|
                   (i_cache_rvalids[1]&(cache_rtags[1]==req_tag));
	assign hit_way = (i_cache_rvalids[1]&(cache_rtags[1]==req_tag)) ? 1'b1 : {WayIdLen{1'b0}};
assign miss_req_fire = need_miss&i_not_hit_ready;
assign victim_way = miss_req_fire ? rand_way : replace_way;

Rand #(
    CacheWayNum
)Rand_Way(
    .clk(clk),
    .rst_n(rst_n),
    .rand_o(rand_way)
	);

assign hit_load = i_now_valid&can_lookup&(~req_uncache)&cache_hit&(~req_we);
assign hit_store = i_now_valid&can_lookup&(~req_uncache)&cache_hit&req_we;
assign need_miss = i_now_valid&can_lookup&(~req_uncache)&(~cache_hit);
assign need_mmio = i_now_valid&can_lookup&req_uncache;

assign ready_go = hit_load|hit_store|i_handled_miss|i_mmio_finish;
assign lookup_finish = i_now_valid&ready_go&ret_can_accept;
assign o_now_allowin = can_lookup&((~i_now_valid)|lookup_finish);

assign hit_line_data = cache_rdatas[hit_way];
assign hit_word_data = hit_line_data[(req_word_offset+1)*XLen-1-:XLen];
assign refill_load_word = i_miss_return_data[(req_word_offset+1)*XLen-1-:XLen];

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

assign cache_write_fire = lookup_finish&(hit_store|i_handled_miss);

assign o_cache_we = cache_write_valid;
assign o_cache_wway = cache_write_way;
assign o_cache_waddr = cache_write_addr;
assign o_cache_wtag = cache_write_tag;
assign o_cache_wdata = cache_write_data;
assign o_cache_wvalid = cache_write_line_valid;
assign o_cache_wdirty = cache_write_dirty;

always @(posedge clk)begin
    if(~rst_n|i_flush)begin
        return_valid <= 1'b0;
        return_is_store <= 1'b0;
        return_data <= {XLen{1'b0}};
        replace_way <= {WayIdLen{1'b0}};
        cache_write_valid <= 1'b0;
        cache_write_way <= {WayIdLen{1'b0}};
        cache_write_addr <= {CacheIndexLen{1'b0}};
        cache_write_tag <= {CacheTagLen{1'b0}};
        cache_write_data <= {CacheLineDataLen{1'b0}};
        cache_write_line_valid <= 1'b0;
        cache_write_dirty <= 1'b0;
    end else begin
        cache_write_valid <= cache_write_fire;
        if(cache_write_fire)begin
            cache_write_way <= hit_store ? hit_way : victim_way;
            cache_write_addr <= req_index;
            cache_write_tag <= req_tag;
            cache_write_data <= hit_store ? store_hit_line_data : (req_we ? refill_store_line_data : i_miss_return_data);
            cache_write_line_valid <= 1'b1;
            cache_write_dirty <= hit_store ? 1'b1 : req_we;
        end
        if(return_valid&i_next_allowin)begin
            return_valid <= 1'b0;
        end
        if(lookup_finish)begin
            return_valid <= 1'b1;
            return_is_store <= req_we;
            if(hit_load)begin
                return_data <= hit_word_data;
            end else if(i_handled_miss)begin
                return_data <= req_we ? req_wdata : refill_load_word;
            end else if(i_mmio_finish)begin
                return_data <= i_mmio_rdata;
            end else begin
                return_data <= req_wdata;
            end
        end
        if(miss_req_fire)begin
            replace_way <= rand_way;
        end
    end
end

assign o_load_data_valid = return_valid&(~return_is_store);
assign o_load_data = return_data;
assign o_store_finish_valid = return_valid&return_is_store;

assign o_not_hit_req = miss_req_fire;
assign o_not_hit_writeback_en = i_cache_rdirtys[victim_way]&i_cache_rvalids[victim_way];
assign o_not_hit_refill_addr = req_block_base_addr;
assign o_not_hit_writeback_addr = {cache_rtags[victim_way],req_index,{CacheOffsetLen{1'b0}}};
assign o_not_hit_writeback_data = cache_rdatas[victim_way];

assign o_mmio_req = need_mmio&i_mmio_ready;
assign o_mmio_we = req_we;
assign o_mmio_addr = req_addr;
assign o_mmio_wdata = req_wdata;
assign o_mmio_wstrb = req_wstrb;

endmodule
