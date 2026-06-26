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
    parameter CacheOffsetLen=4,
    parameter RollbackTagLen=5
)(
    input  wire clk,
    input  wire rst_n,
    input  wire i_flush,
    input  wire [RollbackTagLen-1:0] i_flush_rollback_tag,

    //和本级缓存的握手信号
    input  wire i_now_valid,
    input  wire [PreToDataBusLen-1:0] i_now_data,
    output wire o_now_allowin,
    output wire o_flush_downstream,

    //CPU返回通道
    input  wire i_next_allowin,
    output wire o_load_data_valid,
    output wire [XLen-1:0] o_load_data,
    output wire [RollbackTagLen-1:0] o_load_data_rollback_tag,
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
    output wire o_not_hit_we,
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
wire req_flushable;
wire [RollbackTagLen-1:0] req_rollback_tag;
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
wire [WayIdLen-1:0] selected_victim_way;
wire [WayIdLen-1:0] next_selected_victim_way;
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
wire req_pending;
wire req_killed_by_flush;
wire req_killed_now;
wire req_killed_active;
wire return_killed_by_flush;
wire cache_write_fire;
wire start_miss_req;
wire start_mmio_req;
wire handled_miss_for_req;
wire mmio_finish_for_req;

wire [CacheLineDataLen-1:0] hit_line_data;
wire [XLen-1:0] hit_word_data;
wire [CacheLineDataLen-1:0] store_hit_line_data;
wire [CacheLineDataLen-1:0] refill_store_line_data;
wire [XLen-1:0] refill_load_word;

reg return_valid;
reg return_is_store;
reg [XLen-1:0] return_data;
reg [RollbackTagLen-1:0] return_rollback_tag;
reg [WayIdLen-1:0] replace_way;
reg cache_write_valid;
reg [WayIdLen-1:0] cache_write_way;
reg [CacheIndexLen-1:0] cache_write_addr;
reg [CacheTagLen-1:0] cache_write_tag;
reg [CacheLineDataLen-1:0] cache_write_data;
reg cache_write_line_valid;
reg cache_write_dirty;
reg miss_req_sent;
reg mmio_req_sent;
reg req_killed_reg;
reg [WayIdLen-1:0] next_replace_way[(1<<CacheIndexLen)-1:0];
reg cache_hit_r;
reg [WayIdLen-1:0] hit_way_r;
reg [WayIdLen-1:0] selected_victim_way_r;
reg found_invalid_way;
integer replace_i;
integer way_i;
`ifdef SIMULATION
reg [63:0] perf_lookup_counter;
reg [63:0] perf_hit_counter;
reg [63:0] perf_hit_load_counter;
reg [63:0] perf_hit_store_counter;
reg [63:0] perf_miss_counter;
reg [63:0] perf_miss_load_counter;
reg [63:0] perf_miss_store_counter;
reg [63:0] perf_way_tag_match_invalid_counter[CacheWayNum-1:0];
reg [63:0] perf_victim_way_counter[CacheWayNum-1:0];
reg [63:0] perf_victim_valid_counter;
reg [63:0] perf_victim_dirty_counter;
reg [63:0] perf_refill_write_counter;
reg [63:0] perf_refill_store_merge_counter;
reg [63:0] perf_hit_store_write_counter;
integer perf_i;
`endif

genvar i;
generate
    for(i=0;i<CacheWayNum;i=i+1)begin:CacheTableDataTransGenerate
        assign cache_rtags[i] = i_cache_rtags[(i+1)*CacheTagLen-1:i*CacheTagLen];
        assign cache_rdatas[i] = i_cache_rdatas[(i+1)*CacheLineDataLen-1:i*CacheLineDataLen];
    end
endgenerate

assign {req_flushable,req_rollback_tag,req_we,req_uncache,req_wstrb,req_wdata,req_addr} = i_now_data;
assign req_index = req_addr[CacheOffsetLen+CacheIndexLen-1:CacheOffsetLen];
assign req_tag = req_addr[XLen-1:CacheOffsetLen+CacheIndexLen];
assign req_word_offset = req_addr[CacheOffsetLen-1:2];
assign req_block_base_addr = {req_addr[XLen-1:CacheOffsetLen],{CacheOffsetLen{1'b0}}};

assign ret_can_accept = (~return_valid)|i_next_allowin;
assign can_lookup = ~cache_write_valid;
assign req_pending = miss_req_sent | mmio_req_sent;
assign req_killed_now = i_flush & req_flushable & rollback_younger_than(req_rollback_tag, i_flush_rollback_tag);
assign req_killed_active = req_killed_reg | req_killed_now;
assign req_killed_by_flush = req_killed_now & ~req_pending;
assign return_killed_by_flush = i_flush & return_valid & (~return_is_store) &
                                rollback_younger_than(return_rollback_tag, i_flush_rollback_tag);
assign o_flush_downstream = req_killed_by_flush;
assign handled_miss_for_req = i_handled_miss&miss_req_sent&~req_killed_active;
assign mmio_finish_for_req = i_mmio_finish&mmio_req_sent&~req_killed_active;

assign o_cache_re = i_now_valid&(~req_uncache)&can_lookup&(~req_killed_by_flush);
assign o_cache_raddr = req_index;

always @(*) begin
    cache_hit_r = 1'b0;
    hit_way_r = {WayIdLen{1'b0}};
    for(way_i=0; way_i<CacheWayNum; way_i=way_i+1) begin
        if((~cache_hit_r) & i_cache_rvalids[way_i] & (cache_rtags[way_i] == req_tag)) begin
            cache_hit_r = 1'b1;
            hit_way_r = way_i;
        end
    end
end

always @(*) begin
    selected_victim_way_r = next_replace_way[req_index];
    found_invalid_way = 1'b0;
    for(way_i=0; way_i<CacheWayNum; way_i=way_i+1) begin
        if((~found_invalid_way) & (~i_cache_rvalids[way_i])) begin
            selected_victim_way_r = way_i;
            found_invalid_way = 1'b1;
        end
    end
end

assign cache_hit = cache_hit_r;
assign hit_way = hit_way_r;
assign selected_victim_way = selected_victim_way_r;
assign next_selected_victim_way = (selected_victim_way == (CacheWayNum-1)) ? {WayIdLen{1'b0}} :
                                  selected_victim_way + 1'b1;
assign start_miss_req = need_miss&i_not_hit_ready&(~miss_req_sent);
assign start_mmio_req = need_mmio&i_mmio_ready&(~mmio_req_sent);
assign miss_req_fire = start_miss_req;
assign victim_way = miss_req_fire ? selected_victim_way : replace_way;

assign hit_load = i_now_valid&can_lookup&(~req_uncache)&cache_hit&(~req_we);
assign hit_store = i_now_valid&can_lookup&(~req_uncache)&cache_hit&req_we;
assign need_miss = i_now_valid&can_lookup&(~req_uncache)&(~cache_hit);
assign need_mmio = i_now_valid&can_lookup&req_uncache;

assign ready_go = hit_load|hit_store|handled_miss_for_req|mmio_finish_for_req|
                  (req_killed_active & ((i_handled_miss & miss_req_sent) | (i_mmio_finish & mmio_req_sent)));
assign lookup_finish = i_now_valid&ready_go&ret_can_accept;
assign o_now_allowin = can_lookup&((~i_now_valid)|lookup_finish)&((~req_pending)|lookup_finish);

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

assign cache_write_fire = lookup_finish&(hit_store|handled_miss_for_req)&~req_killed_active;

assign o_cache_we = cache_write_valid;
assign o_cache_wway = cache_write_way;
assign o_cache_waddr = cache_write_addr;
assign o_cache_wtag = cache_write_tag;
assign o_cache_wdata = cache_write_data;
assign o_cache_wvalid = cache_write_line_valid;
assign o_cache_wdirty = cache_write_dirty;

always @(posedge clk)begin
    if(~rst_n|req_killed_by_flush)begin
        return_valid <= 1'b0;
        return_is_store <= 1'b0;
        return_data <= {XLen{1'b0}};
        return_rollback_tag <= {RollbackTagLen{1'b0}};
        replace_way <= {WayIdLen{1'b0}};
        cache_write_valid <= 1'b0;
        cache_write_way <= {WayIdLen{1'b0}};
        cache_write_addr <= {CacheIndexLen{1'b0}};
        cache_write_tag <= {CacheTagLen{1'b0}};
        cache_write_data <= {CacheLineDataLen{1'b0}};
        cache_write_line_valid <= 1'b0;
        cache_write_dirty <= 1'b0;
        miss_req_sent <= 1'b0;
        mmio_req_sent <= 1'b0;
        req_killed_reg <= 1'b0;
        for(replace_i=0; replace_i<(1<<CacheIndexLen); replace_i=replace_i+1) begin
            next_replace_way[replace_i] <= {WayIdLen{1'b0}};
        end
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
        if(return_killed_by_flush)begin
            return_valid <= 1'b0;
            return_is_store <= 1'b0;
            return_rollback_tag <= {RollbackTagLen{1'b0}};
        end else if(return_valid&i_next_allowin)begin
            return_valid <= 1'b0;
            return_is_store <= 1'b0;
            return_rollback_tag <= {RollbackTagLen{1'b0}};
        end
        if(lookup_finish&(~req_we)&~req_killed_active)begin
            return_valid <= 1'b1;
            return_is_store <= 1'b0;
            return_rollback_tag <= req_rollback_tag;
            if(hit_load)begin
                return_data <= hit_word_data;
            end else if(handled_miss_for_req)begin
                return_data <= req_we ? req_wdata : refill_load_word;
            end else if(mmio_finish_for_req)begin
                return_data <= i_mmio_rdata;
            end
        end else if(lookup_finish&req_we&~req_killed_active)begin
            return_valid <= 1'b1;
            return_is_store <= 1'b1;
            return_data <= req_wdata;
            return_rollback_tag <= req_rollback_tag;
        end
        if(miss_req_fire)begin
            replace_way <= selected_victim_way;
            next_replace_way[req_index] <= next_selected_victim_way;
        end
        if(~i_now_valid|lookup_finish)begin
            miss_req_sent <= 1'b0;
            mmio_req_sent <= 1'b0;
            req_killed_reg <= 1'b0;
        end else begin
            if(req_killed_now & req_pending)begin
                req_killed_reg <= 1'b1;
            end
            if(start_miss_req)begin
                miss_req_sent <= 1'b1;
            end
            if(start_mmio_req)begin
                mmio_req_sent <= 1'b1;
            end
        end
    end
end

`ifdef SIMULATION
always @(posedge clk) begin
    if(~rst_n) begin
        perf_lookup_counter <= 64'b0;
        perf_hit_counter <= 64'b0;
        perf_hit_load_counter <= 64'b0;
        perf_hit_store_counter <= 64'b0;
        perf_miss_counter <= 64'b0;
        perf_miss_load_counter <= 64'b0;
        perf_miss_store_counter <= 64'b0;
        for(perf_i=0; perf_i<CacheWayNum; perf_i=perf_i+1) begin
            perf_way_tag_match_invalid_counter[perf_i] <= 64'b0;
            perf_victim_way_counter[perf_i] <= 64'b0;
        end
        perf_victim_valid_counter <= 64'b0;
        perf_victim_dirty_counter <= 64'b0;
        perf_refill_write_counter <= 64'b0;
        perf_refill_store_merge_counter <= 64'b0;
        perf_hit_store_write_counter <= 64'b0;
    end else begin
        if(i_now_valid & can_lookup & ~req_uncache & ~req_killed_by_flush) begin
            perf_lookup_counter <= perf_lookup_counter + 64'b1;
            if(cache_hit) begin
                perf_hit_counter <= perf_hit_counter + 64'b1;
                if(req_we) begin
                    perf_hit_store_counter <= perf_hit_store_counter + 64'b1;
                end else begin
                    perf_hit_load_counter <= perf_hit_load_counter + 64'b1;
                end
            end else begin
                perf_miss_counter <= perf_miss_counter + 64'b1;
                if(req_we) begin
                    perf_miss_store_counter <= perf_miss_store_counter + 64'b1;
                end else begin
                    perf_miss_load_counter <= perf_miss_load_counter + 64'b1;
                end
                for(perf_i=0; perf_i<CacheWayNum; perf_i=perf_i+1) begin
                    if((cache_rtags[perf_i] == req_tag) & ~i_cache_rvalids[perf_i]) begin
                        perf_way_tag_match_invalid_counter[perf_i] <= perf_way_tag_match_invalid_counter[perf_i] + 64'b1;
                    end
                end
            end
        end
        if(miss_req_fire & ~req_killed_by_flush) begin
            perf_victim_way_counter[victim_way] <= perf_victim_way_counter[victim_way] + 64'b1;
            if(i_cache_rvalids[victim_way]) begin
                perf_victim_valid_counter <= perf_victim_valid_counter + 64'b1;
            end
            if(i_cache_rvalids[victim_way] & i_cache_rdirtys[victim_way]) begin
                perf_victim_dirty_counter <= perf_victim_dirty_counter + 64'b1;
            end
        end
        if(cache_write_fire & ~req_killed_by_flush) begin
            if(hit_store) begin
                perf_hit_store_write_counter <= perf_hit_store_write_counter + 64'b1;
            end else if(handled_miss_for_req) begin
                perf_refill_write_counter <= perf_refill_write_counter + 64'b1;
                if(req_we) begin
                    perf_refill_store_merge_counter <= perf_refill_store_merge_counter + 64'b1;
                end
            end
        end
    end
end
`endif

assign o_load_data_valid = return_valid & ~return_is_store;
assign o_load_data = return_data;
assign o_load_data_rollback_tag = return_rollback_tag;
assign o_store_finish_valid = return_valid & return_is_store;

assign o_not_hit_req = start_miss_req;
assign o_not_hit_we = req_we;
assign o_not_hit_writeback_en = i_cache_rdirtys[victim_way]&i_cache_rvalids[victim_way];
assign o_not_hit_refill_addr = req_block_base_addr;
assign o_not_hit_writeback_addr = {cache_rtags[victim_way],req_index,{CacheOffsetLen{1'b0}}};
assign o_not_hit_writeback_data = cache_rdatas[victim_way];

assign o_mmio_req = start_mmio_req;
assign o_mmio_we = req_we;
assign o_mmio_addr = req_addr;
assign o_mmio_wdata = req_wdata;
assign o_mmio_wstrb = req_wstrb;

function rollback_younger_than;
    input [RollbackTagLen-1:0] current_tag;
    input [RollbackTagLen-1:0] branch_tag;
    reg current_flag;
    reg branch_flag;
    reg [RollbackTagLen-2:0] current_entry;
    reg [RollbackTagLen-2:0] branch_entry;
begin
    current_flag = current_tag[RollbackTagLen-1];
    branch_flag = branch_tag[RollbackTagLen-1];
    current_entry = current_tag[RollbackTagLen-2:0];
    branch_entry = branch_tag[RollbackTagLen-2:0];
    rollback_younger_than = (current_flag == branch_flag) ?
                            (current_entry > branch_entry) :
                            (current_entry < branch_entry);
end
endfunction

`ifdef SIMULATION
final begin
    $write(
        "CACHE_LOOKUP_PERF lookup=%0d hit=%0d hit_load=%0d hit_store=%0d miss=%0d miss_load=%0d miss_store=%0d",
        perf_lookup_counter,
        perf_hit_counter,
        perf_hit_load_counter,
        perf_hit_store_counter,
        perf_miss_counter,
        perf_miss_load_counter,
        perf_miss_store_counter
    );
    for(perf_i=0; perf_i<CacheWayNum; perf_i=perf_i+1) begin
        $write(" way%0d_tag_match_invalid=%0d", perf_i, perf_way_tag_match_invalid_counter[perf_i]);
    end
    for(perf_i=0; perf_i<CacheWayNum; perf_i=perf_i+1) begin
        $write(" victim_way%0d=%0d", perf_i, perf_victim_way_counter[perf_i]);
    end
    $display(
        " victim_valid=%0d victim_dirty=%0d refill_write=%0d refill_store_merge=%0d hit_store_write=%0d",
        perf_victim_valid_counter,
        perf_victim_dirty_counter,
        perf_refill_write_counter,
        perf_refill_store_merge_counter,
        perf_hit_store_write_counter
    );
end
`endif

endmodule
