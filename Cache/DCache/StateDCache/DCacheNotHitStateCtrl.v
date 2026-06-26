/*
*作者：zzq
*创建时间：2026-05-08
*模块功能：DCache miss处理控制器
* 根据hit控制器给出的victim信息，按需要请求下级先写回旧cache line，再refill新cache line
*/
/*************\
bug:
\*************/
module DCacheNotHitStateCtrl #(
    parameter XLen=32,
    parameter CacheLineDataLen=128
)(
    input  wire clk,
    input  wire rst_n,
    input  wire i_flush,

    //和hit状态机的接口
    output wire o_ready,
    input  wire i_not_hit_req,
    input  wire i_writeback_en,
    input  wire [XLen-1:0] i_refill_addr,
    input  wire [XLen-1:0] i_writeback_addr,
    input  wire [CacheLineDataLen-1:0] i_writeback_data,
    output wire o_handled_miss,
    output wire [CacheLineDataLen-1:0] o_refill_data,

    //和DCacheMemorySwitchDataAxiV2的miss接口
    output wire o_mem_req,
    output wire o_mem_writeback_en,
    output wire [XLen-1:0] o_mem_raddr,
    output wire [XLen-1:0] o_mem_waddr,
    output wire [CacheLineDataLen-1:0] o_mem_wdata,
    input  wire i_mem_ready,
    input  wire i_mem_rdata_valid,
    input  wire [CacheLineDataLen-1:0] i_mem_rdata,
    output wire o_mem_rdata_ready
);

localparam STATE_VALUE_LEN = 2;
localparam ERROR = 2'b00;
localparam RIDLE = 2'b01;
localparam WAIT_MEM = 2'b10;

reg [STATE_VALUE_LEN-1:0] r_cs;
wire [STATE_VALUE_LEN-1:0] r_ns;
wire cs_eq_ridle,cs_eq_wait_mem;
wire [STATE_VALUE_LEN-1:0] cs_eq_ridle_ns,cs_eq_wait_mem_ns;

reg writeback_en;
reg [XLen-1:0] refill_addr;
reg [XLen-1:0] writeback_addr;
reg [CacheLineDataLen-1:0] writeback_data;
reg mem_req_sent;
reg req_saved_delay;

wire save_req_en;
wire mem_req_fire;
wire mem_rdata_fire;

assign cs_eq_ridle = r_cs==RIDLE;
assign cs_eq_wait_mem = r_cs==WAIT_MEM;

assign cs_eq_ridle_ns = cs_eq_ridle?(i_not_hit_req ? WAIT_MEM : RIDLE):ERROR;
assign cs_eq_wait_mem_ns = cs_eq_wait_mem?(mem_rdata_fire ? RIDLE : WAIT_MEM):ERROR;
assign r_ns = cs_eq_ridle_ns|cs_eq_wait_mem_ns;

always @(posedge clk)begin
    if(~rst_n|i_flush)begin
        r_cs <= RIDLE;
    end else begin
        r_cs <= r_ns;
    end
end

assign save_req_en = cs_eq_ridle&i_not_hit_req;

always @(posedge clk)begin
    if(~rst_n|i_flush)begin
        writeback_en   <= 1'b0;
        refill_addr    <= {XLen{1'b0}};
        writeback_addr <= {XLen{1'b0}};
        writeback_data <= {CacheLineDataLen{1'b0}};
    end else if(save_req_en)begin
        writeback_en   <= i_writeback_en;
        refill_addr    <= i_refill_addr;
        writeback_addr <= i_writeback_addr;
        writeback_data <= i_writeback_data;
    end
end

assign mem_req_fire = o_mem_req&i_mem_ready;
assign mem_rdata_fire = i_mem_rdata_valid&o_mem_rdata_ready;

always @(posedge clk)begin
    if(~rst_n|i_flush)begin
        mem_req_sent <= 1'b0;
        req_saved_delay <= 1'b0;
    end else if(mem_rdata_fire)begin
        mem_req_sent <= 1'b0;
        req_saved_delay <= 1'b0;
    end else if(save_req_en)begin
        req_saved_delay <= 1'b1;
    end else if(req_saved_delay)begin
        req_saved_delay <= 1'b0;
    end else if(mem_req_fire)begin
        mem_req_sent <= 1'b1;
    end
end

assign o_ready = cs_eq_ridle;
assign o_mem_req = cs_eq_wait_mem&(~mem_req_sent)&(~req_saved_delay);
assign o_mem_writeback_en = writeback_en;
assign o_mem_raddr = refill_addr;
assign o_mem_waddr = writeback_addr;
assign o_mem_wdata = writeback_data;
assign o_mem_rdata_ready = cs_eq_wait_mem&(~i_flush);

assign o_handled_miss = mem_rdata_fire&(~i_flush);
assign o_refill_data = i_mem_rdata;

endmodule
