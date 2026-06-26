/*
*作者：zzq
*创建时间：2026-05-08
*模块功能：DCache uncache/mmio处理控制器
* mmio load/store不访问cache table，直接通过DCacheMemorySwitchDataAxiV2单beat访问下级
*/
/*************\
bug:
\*************/
module DCacheMMIOStateCtrl #(
    parameter XLen=32
)(
    input  wire clk,
    input  wire rst_n,
    input  wire i_flush,

    //和hit状态机的接口
    output wire o_ready,
    input  wire i_mmio_req,
    input  wire i_mmio_we,
    input  wire [XLen-1:0] i_mmio_addr,
    input  wire [XLen-1:0] i_mmio_wdata,
    input  wire [3:0] i_mmio_wstrb,
    output wire o_mmio_finish,
    output wire [XLen-1:0] o_mmio_rdata,

    //和DCacheMemorySwitchDataAxiV2的mmio接口
    output wire o_mem_req,
    output wire o_mem_we,
    output wire [XLen-1:0] o_mem_addr,
    output wire [XLen-1:0] o_mem_wdata,
    output wire [3:0] o_mem_wstrb,
    input  wire i_mem_ready,
    input  wire i_mem_data_valid,
    input  wire [XLen-1:0] i_mem_rdata,
    output wire o_mem_data_ready
);

localparam STATE_VALUE_LEN = 2;
localparam ERROR = 2'b00;
localparam RIDLE = 2'b01;
localparam WAIT_MEM = 2'b10;

reg [STATE_VALUE_LEN-1:0] r_cs;
wire [STATE_VALUE_LEN-1:0] r_ns;
wire cs_eq_ridle,cs_eq_wait_mem;
wire [STATE_VALUE_LEN-1:0] cs_eq_ridle_ns,cs_eq_wait_mem_ns;

reg mmio_we;
reg [XLen-1:0] mmio_addr;
reg [XLen-1:0] mmio_wdata;
reg [3:0] mmio_wstrb;
reg mem_req_sent;
reg req_saved_delay;

wire save_req_en;
wire mem_req_fire;
wire mem_data_fire;

assign cs_eq_ridle = r_cs==RIDLE;
assign cs_eq_wait_mem = r_cs==WAIT_MEM;

assign cs_eq_ridle_ns = cs_eq_ridle?(i_mmio_req ? WAIT_MEM : RIDLE):ERROR;
assign cs_eq_wait_mem_ns = cs_eq_wait_mem?(mem_data_fire ? RIDLE : WAIT_MEM):ERROR;
assign r_ns = cs_eq_ridle_ns|cs_eq_wait_mem_ns;

always @(posedge clk)begin
    if(~rst_n|i_flush)begin
        r_cs <= RIDLE;
    end else begin
        r_cs <= r_ns;
    end
end

assign save_req_en = cs_eq_ridle&i_mmio_req;

always @(posedge clk)begin
    if(~rst_n|i_flush)begin
        mmio_we    <= 1'b0;
        mmio_addr  <= {XLen{1'b0}};
        mmio_wdata <= {XLen{1'b0}};
        mmio_wstrb <= 4'b0000;
    end else if(save_req_en)begin
        mmio_we    <= i_mmio_we;
        mmio_addr  <= i_mmio_addr;
        mmio_wdata <= i_mmio_wdata;
        mmio_wstrb <= i_mmio_wstrb;
    end
end

assign mem_req_fire = o_mem_req&i_mem_ready;
assign mem_data_fire = i_mem_data_valid&o_mem_data_ready;

always @(posedge clk)begin
    if(~rst_n|i_flush)begin
        mem_req_sent <= 1'b0;
        req_saved_delay <= 1'b0;
    end else if(mem_data_fire)begin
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
assign o_mem_we = mmio_we;
assign o_mem_addr = mmio_addr;
assign o_mem_wdata = mmio_wdata;
assign o_mem_wstrb = mmio_wstrb;
assign o_mem_data_ready = cs_eq_wait_mem&(~i_flush);

assign o_mmio_finish = mem_data_fire&(~i_flush);
assign o_mmio_rdata = i_mem_rdata;

endmodule
