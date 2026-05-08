/*
*作者：zzq
*创建时间：2026-05-08
*email:3486829357@qq.com
*github:yunzhong8
*输入：
*输出：
*模块功能：DCache状态机版本，支持cache load/store、dirty写回、refill和mmio直通访问
* 说明：第一版不支持cache维护指令，不支持TLB。下级存储器使用接近AXI的valid/ready接口，固定32bit beat，默认递增burst。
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
localparam CacheIndexMiB = OffsetLen;
localparam CacheIndexMAB = OffsetLen+CacheIndexLen-1;
localparam WordOffsetLen = $clog2(BlockElemNum);
localparam [WordOffsetLen-1:0] CounterMaxNum = BlockElemNum[WordOffsetLen-1:0]-1'b1;

localparam STATE_VALUE_LEN = 12;
localparam ERROR        = 12'b0000_0000_0000;
localparam RIDLE        = 12'b0000_0000_0001;
localparam LOOKUP       = 12'b0000_0000_0010;
localparam HIT_RETURN   = 12'b0000_0000_0100;
localparam WRITEBACK    = 12'b0000_0000_1000;
localparam WAITB        = 12'b0000_0001_0000;
localparam REFILL_ADDR  = 12'b0000_0010_0000;
localparam REFILL_DATA  = 12'b0000_0100_0000;
localparam REFILL_WRITE = 12'b0000_1000_0000;
localparam MMIO_RD_ADDR = 12'b0001_0000_0000;
localparam MMIO_RD_DATA = 12'b0010_0000_0000;
localparam MMIO_WR      = 12'b0100_0000_0000;
localparam MMIO_WAITB   = 12'b1000_0000_0000;

integer k;
genvar i;

/***************************************inner variable define(内部变量定义)**************************************/
reg [STATE_VALUE_LEN-1:0] r_cs;
wire [STATE_VALUE_LEN-1:0] r_ns;

wire cs_eq_ridle,cs_eq_lookup,cs_eq_hit_return,cs_eq_writeback,cs_eq_waitb;
wire cs_eq_refill_addr,cs_eq_refill_data,cs_eq_refill_write;
wire cs_eq_mmio_rd_addr,cs_eq_mmio_rd_data,cs_eq_mmio_wr,cs_eq_mmio_waitb;

wire [STATE_VALUE_LEN-1:0] cs_eq_ridle_ns,cs_eq_lookup_ns,cs_eq_hit_return_ns;
wire [STATE_VALUE_LEN-1:0] cs_eq_writeback_ns,cs_eq_waitb_ns,cs_eq_refill_addr_ns;
wire [STATE_VALUE_LEN-1:0] cs_eq_refill_data_ns,cs_eq_refill_write_ns;
wire [STATE_VALUE_LEN-1:0] cs_eq_mmio_rd_addr_ns,cs_eq_mmio_rd_data_ns,cs_eq_mmio_wr_ns,cs_eq_mmio_waitb_ns;

reg req_we;
reg req_uncache;
reg [XLen-1:0] req_addr;
reg [XLen-1:0] req_wdata;
reg [3:0] req_wstrb;

reg [XLen-1:0] ret_data;
reg [CacheLineDataLen-1:0] refill_line_data;
reg [WordOffsetLen-1:0] burst_counter;
reg [WayIdLen-1:0] replace_way;
reg [WayIdLen-1:0] hit_way;
reg [WayIdLen-1:0] victim_way;
reg [XLen-1:0] writeback_addr;
reg [CacheLineDataLen-1:0] writeback_data;
reg aw_finish;
reg w_finish;
reg ar_finish;

reg [TagLen-1:0] tag_table[0:CacheWayNum-1][0:CacheLineDepth-1];
reg [CacheLineDataLen-1:0] data_table[0:CacheWayNum-1][0:CacheLineDepth-1];
reg valid_table[0:CacheWayNum-1][0:CacheLineDepth-1];
reg dirty_table[0:CacheWayNum-1][0:CacheLineDepth-1];

wire [CacheIndexLen-1:0] req_index;
wire [TagLen-1:0] req_tag;
wire [WordOffsetLen-1:0] req_word_offset;
wire [XLen-1:0] req_block_base_addr;
wire [CacheLineDataLen-1:0] hit_line_data;
wire [XLen-1:0] hit_word_data;
wire [CacheLineDataLen-1:0] store_hit_line_data;
wire [CacheLineDataLen-1:0] refill_store_line_data;
wire cache_hit;
wire victim_dirty;
wire victim_valid;
wire aw_fire,w_fire,b_fire,ar_fire,r_fire;
wire w_done,r_done,mmio_read_done,mmio_write_done;

/****************************************input decode(输入解码)***************************************/
assign req_index = req_addr[CacheIndexMAB:CacheIndexMiB];
assign req_tag = req_addr[XLen-1:CacheIndexMAB+1];
assign req_word_offset = req_addr[OffsetLen-1:2];
assign req_block_base_addr = {req_addr[XLen-1:OffsetLen],{OffsetLen{1'b0}}};

assign cache_hit = (valid_table[0][req_index] && tag_table[0][req_index] == req_tag) |
                   (valid_table[1][req_index] && tag_table[1][req_index] == req_tag);

assign hit_line_data = data_table[hit_way][req_index];
assign hit_word_data = hit_line_data[(req_word_offset+1)*XLen-1-:XLen];
assign victim_dirty = dirty_table[victim_way][req_index];
assign victim_valid = valid_table[victim_way][req_index];

assign aw_fire = o_axi_aw_valid&i_axi_aw_ready;
assign w_fire  = o_axi_w_valid&i_axi_w_ready;
assign b_fire  = i_axi_b_valid&o_axi_b_ready;
assign ar_fire = o_axi_ar_valid&i_axi_ar_ready;
assign r_fire  = i_axi_r_valid&o_axi_r_ready;
assign w_done  = w_fire&(burst_counter==CounterMaxNum);
assign r_done  = r_fire&i_axi_r_last&(burst_counter==CounterMaxNum);
assign mmio_read_done  = r_fire&i_axi_r_last;
assign mmio_write_done = w_fire;

/****************************************output code(输出解码)***************************************/
assign o_accept_req_ready = cs_eq_ridle;
assign o_cache_rdata_valid = cs_eq_hit_return&(~req_we);
assign o_cache_rdata = ret_data;
assign o_store_finish_valid = cs_eq_hit_return&req_we;

assign o_axi_aw_valid = (cs_eq_writeback&(~aw_finish))|cs_eq_mmio_wr;
assign o_axi_aw_addr = cs_eq_mmio_wr ? req_addr : writeback_addr;
assign o_axi_aw_len = cs_eq_mmio_wr ? 8'd0 : {{(8-WordOffsetLen){1'b0}},CounterMaxNum};
assign o_axi_w_valid = (cs_eq_writeback&aw_finish&(~w_finish))|cs_eq_mmio_wr;
assign o_axi_w_data = cs_eq_mmio_wr ? req_wdata : writeback_data[(burst_counter+1)*XLen-1-:XLen];
assign o_axi_w_last = cs_eq_mmio_wr ? 1'b1 : (burst_counter==CounterMaxNum);
assign o_axi_b_ready = cs_eq_waitb|cs_eq_mmio_waitb;

assign o_axi_ar_valid = cs_eq_refill_addr|cs_eq_mmio_rd_addr;
assign o_axi_ar_addr = cs_eq_mmio_rd_addr ? req_addr : req_block_base_addr;
assign o_axi_ar_len = cs_eq_mmio_rd_addr ? 8'd0 : {{(8-WordOffsetLen){1'b0}},CounterMaxNum};
assign o_axi_r_ready = cs_eq_refill_data|cs_eq_mmio_rd_data;

/*******************************complete logical function (逻辑功能实现)*******************************/
assign cs_eq_ridle        = r_cs == RIDLE;
assign cs_eq_lookup       = r_cs == LOOKUP;
assign cs_eq_hit_return   = r_cs == HIT_RETURN;
assign cs_eq_writeback    = r_cs == WRITEBACK;
assign cs_eq_waitb        = r_cs == WAITB;
assign cs_eq_refill_addr  = r_cs == REFILL_ADDR;
assign cs_eq_refill_data  = r_cs == REFILL_DATA;
assign cs_eq_refill_write = r_cs == REFILL_WRITE;
assign cs_eq_mmio_rd_addr = r_cs == MMIO_RD_ADDR;
assign cs_eq_mmio_rd_data = r_cs == MMIO_RD_DATA;
assign cs_eq_mmio_wr      = r_cs == MMIO_WR;
assign cs_eq_mmio_waitb   = r_cs == MMIO_WAITB;

assign cs_eq_ridle_ns = cs_eq_ridle?(i_access_cache_req ? (i_uncache ? (i_access_cache_we ? MMIO_WR : MMIO_RD_ADDR) : LOOKUP) : RIDLE):ERROR;
assign cs_eq_lookup_ns = cs_eq_lookup?(cache_hit ? HIT_RETURN : ((victim_dirty&victim_valid) ? WRITEBACK : REFILL_ADDR)):ERROR;
assign cs_eq_hit_return_ns = cs_eq_hit_return?((req_we|i_access_cache_rdata_ready) ? RIDLE : HIT_RETURN):ERROR;
assign cs_eq_writeback_ns = cs_eq_writeback?(w_done ? WAITB : WRITEBACK):ERROR;
assign cs_eq_waitb_ns = cs_eq_waitb?(b_fire ? REFILL_ADDR : WAITB):ERROR;
assign cs_eq_refill_addr_ns = cs_eq_refill_addr?(ar_fire ? REFILL_DATA : REFILL_ADDR):ERROR;
assign cs_eq_refill_data_ns = cs_eq_refill_data?(r_done ? REFILL_WRITE : REFILL_DATA):ERROR;
assign cs_eq_refill_write_ns = cs_eq_refill_write?HIT_RETURN:ERROR;
assign cs_eq_mmio_rd_addr_ns = cs_eq_mmio_rd_addr?(ar_fire ? MMIO_RD_DATA : MMIO_RD_ADDR):ERROR;
assign cs_eq_mmio_rd_data_ns = cs_eq_mmio_rd_data?(mmio_read_done ? HIT_RETURN : MMIO_RD_DATA):ERROR;
assign cs_eq_mmio_wr_ns = cs_eq_mmio_wr?(mmio_write_done ? MMIO_WAITB : MMIO_WR):ERROR;
assign cs_eq_mmio_waitb_ns = cs_eq_mmio_waitb?(b_fire ? HIT_RETURN : MMIO_WAITB):ERROR;

assign r_ns = cs_eq_ridle_ns|cs_eq_lookup_ns|cs_eq_hit_return_ns|cs_eq_writeback_ns|
              cs_eq_waitb_ns|cs_eq_refill_addr_ns|cs_eq_refill_data_ns|cs_eq_refill_write_ns|
              cs_eq_mmio_rd_addr_ns|cs_eq_mmio_rd_data_ns|cs_eq_mmio_wr_ns|cs_eq_mmio_waitb_ns;

always @(posedge clk)begin
    if(~rst_n)begin
        r_cs <= RIDLE;
    end else begin
        r_cs <= r_ns;
    end
end

always @(posedge clk)begin
    if(~rst_n)begin
        req_we <= 1'b0;
        req_uncache <= 1'b0;
        req_addr <= {XLen{1'b0}};
        req_wdata <= {XLen{1'b0}};
        req_wstrb <= 4'b0000;
    end else if(cs_eq_ridle&i_access_cache_req)begin
        req_we <= i_access_cache_we;
        req_uncache <= i_uncache;
        req_addr <= i_access_addr;
        req_wdata <= i_store_wdata;
        req_wstrb <= i_store_wstrb;
    end
end

always @(*)begin
    hit_way = {WayIdLen{1'b0}};
    if(valid_table[1][req_index] && tag_table[1][req_index] == req_tag)begin
        hit_way = {{(WayIdLen-1){1'b0}},1'b1};
    end
end

always @(*)begin
    victim_way = replace_way;
    if(~valid_table[0][req_index])begin
        victim_way = {WayIdLen{1'b0}};
    end else if(~valid_table[1][req_index])begin
        victim_way = {{(WayIdLen-1){1'b0}},1'b1};
    end
end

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
assign refill_store_line_data = merge_line_word(refill_line_data,req_word_offset,req_wdata,req_wstrb);

always @(posedge clk)begin
    if(~rst_n)begin
        replace_way <= {WayIdLen{1'b0}};
        ret_data <= {XLen{1'b0}};
        refill_line_data <= {CacheLineDataLen{1'b0}};
        burst_counter <= {WordOffsetLen{1'b0}};
        writeback_addr <= {XLen{1'b0}};
        writeback_data <= {CacheLineDataLen{1'b0}};
        aw_finish <= 1'b0;
        w_finish <= 1'b0;
        ar_finish <= 1'b0;
        for(k=0;k<CacheLineDepth;k=k+1)begin
            valid_table[0][k] <= 1'b0;
            valid_table[1][k] <= 1'b0;
            dirty_table[0][k] <= 1'b0;
            dirty_table[1][k] <= 1'b0;
            tag_table[0][k] <= {TagLen{1'b0}};
            tag_table[1][k] <= {TagLen{1'b0}};
            data_table[0][k] <= {CacheLineDataLen{1'b0}};
            data_table[1][k] <= {CacheLineDataLen{1'b0}};
        end
    end else begin
        if(cs_eq_lookup&cache_hit&req_we)begin
            data_table[hit_way][req_index] <= store_hit_line_data;
            dirty_table[hit_way][req_index] <= 1'b1;
        end
        if(cs_eq_lookup&cache_hit&(~req_we))begin
            ret_data <= hit_word_data;
        end
        if(cs_eq_lookup&(~cache_hit)&victim_dirty&victim_valid)begin
            writeback_addr <= {tag_table[victim_way][req_index],req_index,{OffsetLen{1'b0}}};
            writeback_data <= data_table[victim_way][req_index];
        end
        if(aw_fire)begin
            aw_finish <= 1'b1;
        end else if(cs_eq_ridle)begin
            aw_finish <= 1'b0;
        end
        if(w_done)begin
            w_finish <= 1'b1;
        end else if(cs_eq_ridle)begin
            w_finish <= 1'b0;
        end
        if(ar_fire)begin
            ar_finish <= 1'b1;
        end else if(cs_eq_ridle)begin
            ar_finish <= 1'b0;
        end
        if((w_fire|r_fire) && ~(w_done|r_done))begin
            burst_counter <= burst_counter+1'b1;
        end else if(cs_eq_refill_addr|cs_eq_writeback|cs_eq_mmio_rd_addr|cs_eq_mmio_wr|cs_eq_ridle)begin
            if(~(w_fire|r_fire))begin
                burst_counter <= {WordOffsetLen{1'b0}};
            end
        end
        if(r_fire)begin
            refill_line_data[(burst_counter+1)*XLen-1-:XLen] <= i_axi_r_data;
            ret_data <= i_axi_r_data;
        end
        if(cs_eq_refill_write)begin
            valid_table[victim_way][req_index] <= 1'b1;
            tag_table[victim_way][req_index] <= req_tag;
            data_table[victim_way][req_index] <= req_we ? refill_store_line_data : refill_line_data;
            dirty_table[victim_way][req_index] <= req_we;
            ret_data <= req_we ? req_wdata : refill_line_data[(req_word_offset+1)*XLen-1-:XLen];
            replace_way <= replace_way+1'b1;
        end
    end
end

endmodule
