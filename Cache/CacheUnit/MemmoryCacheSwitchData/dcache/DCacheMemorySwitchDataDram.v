/*
*作者：zzq
*创建时间：2026-05-08
*模块功能：DCache访问下级DRAM的转接模块
* miss请求支持按需要先写回一个block，再读出一个block；mmio请求支持单个word读写。
* 下级存储器一次传输一个32位word，使用valid/ready多周期返回。
*/
/*************\
bug:
\*************/
module DCacheMemorySwitchDataDram #(
    parameter DataElemLen=32,
    parameter DataNumLen=4,
    parameter AddrLen =32
 )(
    input  wire  clk      ,
    input  wire  rst_n    ,
    input  wire  i_flush  ,

    //和cache miss处理的接口
    input  wire                         i_miss_req              ,
    input  wire                         i_miss_writeback_en     ,
    input  wire [AddrLen-1:0]           i_miss_raddr            ,
    input  wire [AddrLen-1:0]           i_miss_waddr            ,
    input  wire [DataElemLen*DataNumLen-1:0] i_miss_wdata       ,
    output wire                         o_miss_ready            ,
    output wire                         o_miss_rdata_valid      ,
    output wire [DataElemLen*DataNumLen-1:0] o_miss_rdata       ,
    input  wire                         i_miss_rdata_ready      ,

    //和mmio处理的接口
    input  wire                         i_mmio_req              ,
    input  wire                         i_mmio_we               ,
    input  wire [AddrLen-1:0]           i_mmio_addr             ,
    input  wire [DataElemLen-1:0]       i_mmio_wdata            ,
    input  wire [3:0]                   i_mmio_wstrb            ,
    output wire                         o_mmio_ready            ,
    output wire                         o_mmio_data_valid       ,
    output wire [DataElemLen-1:0]       o_mmio_rdata            ,
    input  wire                         i_mmio_data_ready       ,

    //和下级DRAM写接口
    output wire                         o_mem_we                ,
    output wire [3:0]                   o_mem_wstrb             ,
    output wire [AddrLen-1:0]           o_mem_waddr             ,
    output wire [DataElemLen-1:0]       o_mem_wdata             ,
    output wire                         o_mem_wdata_valid       ,
    input  wire                         i_mem_wdata_ready       ,
    input  wire                         i_mem_bvalid            ,
    output wire                         o_mem_bready            ,

    //和下级DRAM读接口
    output wire                         o_mem_re                ,
    output wire [AddrLen-1:0]           o_mem_raddr             ,
    input  wire                         i_mem_raddr_ready       ,
    input  wire                         i_mem_rdata_valid       ,
    output wire                         o_mem_rdata_ready       ,
    input  wire [DataElemLen-1:0]       i_mem_rdata
);

/***************************************parameter define(常量定义)**************************************/
localparam STATE_VALUE_LEN = 10;
localparam ERROR           = 10'b0000000000;
localparam RIDLE           = 10'b0000000001;
localparam MISS_WRITEBACK  = 10'b0000000010;
localparam MISS_WAITB      = 10'b0000000100;
localparam MISS_ACCESS     = 10'b0000001000;
localparam MISS_RETURN     = 10'b0000010000;
localparam MMIO_READ_ADDR  = 10'b0000100000;
localparam MMIO_READ_DATA  = 10'b0001000000;
localparam MMIO_WRITE      = 10'b0010000000;
localparam MMIO_WAITB      = 10'b0100000000;
localparam MMIO_RETURN     = 10'b1000000000;

localparam DataNumLenLog2 = $clog2(DataNumLen);
localparam BlockAddrOffsetLen = DataNumLenLog2+2;
localparam [DataNumLenLog2-1:0] CounterMaxNum = DataNumLen[DataNumLenLog2-1:0]-1'b1;
genvar i;

/***************************************inner variable define(内部变量定义)**************************************/
reg  [STATE_VALUE_LEN-1:0] r_cs;
wire [STATE_VALUE_LEN-1:0] r_ns;

wire cs_eq_ridle,cs_eq_miss_writeback,cs_eq_miss_waitb,cs_eq_miss_access,cs_eq_miss_return;
wire cs_eq_mmio_read_addr,cs_eq_mmio_read_data,cs_eq_mmio_write,cs_eq_mmio_waitb,cs_eq_mmio_return;
wire [STATE_VALUE_LEN-1:0] cs_eq_ridle_ns,cs_eq_miss_writeback_ns,cs_eq_miss_waitb_ns,cs_eq_miss_access_ns,cs_eq_miss_return_ns;
wire [STATE_VALUE_LEN-1:0] cs_eq_mmio_read_addr_ns,cs_eq_mmio_read_data_ns,cs_eq_mmio_write_ns,cs_eq_mmio_waitb_ns,cs_eq_mmio_return_ns;

reg  [AddrLen-1:0] raddr;
reg  [AddrLen-1:0] waddr;
reg  [DataElemLen*DataNumLen-1:0] wdata;
reg  [AddrLen-1:0] mmio_addr;
reg  [DataElemLen-1:0] mmio_wdata;
reg  [3:0] mmio_wstrb;
reg  mmio_we;

reg [DataNumLenLog2-1:0] write_data_counter_value;
reg [DataNumLenLog2-1:0] send_addr_counter_value;
reg [DataNumLenLog2-1:0] accept_data_counter_value;
reg [DataNumLenLog2:0] read_pending_count;
reg [DataElemLen-1:0] save_data[DataNumLen-1:0];
reg [DataElemLen-1:0] mmio_rdata;
reg send_addr_finish;

wire miss_req_fire,mmio_req_fire;
wire w_fire,b_fire,ar_fire,accept_data_fire;
wire read_data_can_accept;
wire write_data_done,send_addr_done,accept_data_done;
wire mmio_write_done,mmio_read_done;
wire [AddrLen-1:0] read_block_base_addr,write_block_base_addr;
wire [DataElemLen-1:0] write_data[DataNumLen-1:0];

/*******************************complete logical function (逻辑功能实现)*******************************/
assign cs_eq_ridle          = r_cs == RIDLE;
assign cs_eq_miss_writeback = r_cs == MISS_WRITEBACK;
assign cs_eq_miss_waitb     = r_cs == MISS_WAITB;
assign cs_eq_miss_access    = r_cs == MISS_ACCESS;
assign cs_eq_miss_return    = r_cs == MISS_RETURN;
assign cs_eq_mmio_read_addr = r_cs == MMIO_READ_ADDR;
assign cs_eq_mmio_read_data = r_cs == MMIO_READ_DATA;
assign cs_eq_mmio_write     = r_cs == MMIO_WRITE;
assign cs_eq_mmio_waitb     = r_cs == MMIO_WAITB;
assign cs_eq_mmio_return    = r_cs == MMIO_RETURN;

assign cs_eq_ridle_ns          = cs_eq_ridle?(i_miss_req ? (i_miss_writeback_en ? MISS_WRITEBACK : MISS_ACCESS) :
                                             (i_mmio_req ? (i_mmio_we ? MMIO_WRITE : MMIO_READ_ADDR) : RIDLE)):ERROR;
assign cs_eq_miss_writeback_ns = cs_eq_miss_writeback?(write_data_done ? MISS_WAITB : MISS_WRITEBACK):ERROR;
assign cs_eq_miss_waitb_ns     = cs_eq_miss_waitb?(b_fire ? MISS_ACCESS : MISS_WAITB):ERROR;
assign cs_eq_miss_access_ns    = cs_eq_miss_access?(accept_data_done ? MISS_RETURN : MISS_ACCESS):ERROR;
assign cs_eq_miss_return_ns    = cs_eq_miss_return?(i_miss_rdata_ready ? RIDLE : MISS_RETURN):ERROR;
assign cs_eq_mmio_read_addr_ns = cs_eq_mmio_read_addr?(ar_fire ? MMIO_READ_DATA : MMIO_READ_ADDR):ERROR;
assign cs_eq_mmio_read_data_ns = cs_eq_mmio_read_data?(mmio_read_done ? MMIO_RETURN : MMIO_READ_DATA):ERROR;
assign cs_eq_mmio_write_ns     = cs_eq_mmio_write?(mmio_write_done ? MMIO_WAITB : MMIO_WRITE):ERROR;
assign cs_eq_mmio_waitb_ns     = cs_eq_mmio_waitb?(b_fire ? MMIO_RETURN : MMIO_WAITB):ERROR;
assign cs_eq_mmio_return_ns    = cs_eq_mmio_return?(i_mmio_data_ready ? RIDLE : MMIO_RETURN):ERROR;

assign r_ns = cs_eq_ridle_ns|cs_eq_miss_writeback_ns|cs_eq_miss_waitb_ns|cs_eq_miss_access_ns|cs_eq_miss_return_ns|
              cs_eq_mmio_read_addr_ns|cs_eq_mmio_read_data_ns|cs_eq_mmio_write_ns|cs_eq_mmio_waitb_ns|cs_eq_mmio_return_ns;

always @(posedge clk)begin
    if(~rst_n|i_flush)begin
        r_cs <= RIDLE;
    end else begin
        r_cs <= r_ns;
    end
end

assign o_miss_ready = cs_eq_ridle;
assign o_mmio_ready = cs_eq_ridle&(~i_miss_req);
assign miss_req_fire = i_miss_req&o_miss_ready;
assign mmio_req_fire = i_mmio_req&o_mmio_ready;

always @(posedge clk)begin
    if(~rst_n|i_flush)begin
        raddr <= {AddrLen{1'b0}};
        waddr <= {AddrLen{1'b0}};
        wdata <= {(DataElemLen*DataNumLen){1'b0}};
    end else if(miss_req_fire)begin
        raddr <= i_miss_raddr;
        waddr <= i_miss_waddr;
        wdata <= i_miss_wdata;
    end
end

always @(posedge clk)begin
    if(~rst_n|i_flush)begin
        mmio_addr  <= {AddrLen{1'b0}};
        mmio_wdata <= {DataElemLen{1'b0}};
        mmio_wstrb <= 4'b0000;
        mmio_we    <= 1'b0;
    end else if(mmio_req_fire)begin
        mmio_addr  <= i_mmio_addr;
        mmio_wdata <= i_mmio_wdata;
        mmio_wstrb <= i_mmio_wstrb;
        mmio_we    <= i_mmio_we;
    end
end

assign w_fire           = o_mem_wdata_valid&i_mem_wdata_ready;
assign b_fire           = i_mem_bvalid&o_mem_bready;
assign ar_fire          = o_mem_re&i_mem_raddr_ready;
assign read_data_can_accept = cs_eq_miss_access&(read_pending_count!={(DataNumLenLog2+1){1'b0}});
assign accept_data_fire = i_mem_rdata_valid&o_mem_rdata_ready;
assign write_data_done  = cs_eq_miss_writeback&w_fire&(write_data_counter_value==CounterMaxNum);
assign send_addr_done   = cs_eq_miss_access&ar_fire&(send_addr_counter_value==CounterMaxNum);
assign accept_data_done = cs_eq_miss_access&accept_data_fire&(accept_data_counter_value==CounterMaxNum);
assign mmio_write_done  = cs_eq_mmio_write&w_fire;
assign mmio_read_done   = cs_eq_mmio_read_data&accept_data_fire;

always @(posedge clk)begin
    if(~rst_n|i_flush)begin
        send_addr_finish <= 1'b0;
    end else if(miss_req_fire|mmio_req_fire|(cs_eq_miss_return&i_miss_rdata_ready))begin
        send_addr_finish <= 1'b0;
    end else if(send_addr_done)begin
        send_addr_finish <= 1'b1;
    end
end

always @(posedge clk)begin
    if(~rst_n|i_flush)begin
        write_data_counter_value <= {DataNumLenLog2{1'b0}};
    end else if(miss_req_fire|mmio_req_fire|(cs_eq_miss_waitb&b_fire)|(cs_eq_mmio_waitb&b_fire))begin
        write_data_counter_value <= {DataNumLenLog2{1'b0}};
    end else if(w_fire&(~write_data_done)&cs_eq_miss_writeback)begin
        write_data_counter_value <= write_data_counter_value+1'b1;
    end
end

always @(posedge clk)begin
    if(~rst_n|i_flush)begin
        send_addr_counter_value <= {DataNumLenLog2{1'b0}};
    end else if(miss_req_fire|mmio_req_fire|(cs_eq_miss_return&i_miss_rdata_ready))begin
        send_addr_counter_value <= {DataNumLenLog2{1'b0}};
    end else if(ar_fire&(~send_addr_done)&cs_eq_miss_access)begin
        send_addr_counter_value <= send_addr_counter_value+1'b1;
    end
end

always @(posedge clk)begin
    if(~rst_n|i_flush)begin
        accept_data_counter_value <= {DataNumLenLog2{1'b0}};
    end else if(miss_req_fire|mmio_req_fire|(cs_eq_miss_return&i_miss_rdata_ready)|(cs_eq_mmio_return&i_mmio_data_ready))begin
        accept_data_counter_value <= {DataNumLenLog2{1'b0}};
    end else if(accept_data_fire&(~accept_data_done)&cs_eq_miss_access)begin
        accept_data_counter_value <= accept_data_counter_value+1'b1;
    end
end

always @(posedge clk)begin
    if(~rst_n|i_flush)begin
        read_pending_count <= {(DataNumLenLog2+1){1'b0}};
    end else if(miss_req_fire|mmio_req_fire|(cs_eq_miss_return&i_miss_rdata_ready))begin
        read_pending_count <= {(DataNumLenLog2+1){1'b0}};
    end else if(ar_fire&(~accept_data_fire))begin
        read_pending_count <= read_pending_count+1'b1;
    end else if((~ar_fire)&accept_data_fire)begin
        read_pending_count <= read_pending_count-1'b1;
    end
end

always @(posedge clk)begin
    if(~rst_n|i_flush)begin
        mmio_rdata <= {DataElemLen{1'b0}};
    end else if(cs_eq_mmio_read_data&accept_data_fire)begin
        mmio_rdata <= i_mem_rdata;
    end
end

generate
    for(i=0;i<DataNumLen;i=i+1)begin:SaveDataGenerate
        always @(posedge clk)begin
            if(~rst_n|i_flush)begin
                save_data[i] <= {DataElemLen{1'b0}};
            end else if(cs_eq_miss_access&accept_data_fire&(accept_data_counter_value==i[DataNumLenLog2-1:0]))begin
                save_data[i] <= i_mem_rdata;
            end
        end
    end
endgenerate

assign write_block_base_addr = waddr&{{(AddrLen-BlockAddrOffsetLen){1'b1}},{BlockAddrOffsetLen{1'b0}}};
assign read_block_base_addr  = raddr&{{(AddrLen-BlockAddrOffsetLen){1'b1}},{BlockAddrOffsetLen{1'b0}}};

assign o_mem_we          = (cs_eq_miss_writeback)|(cs_eq_mmio_write&mmio_we);
assign o_mem_wstrb       = cs_eq_mmio_write ? mmio_wstrb : 4'b1111;
assign o_mem_waddr       = cs_eq_mmio_write ? mmio_addr : (write_block_base_addr|{{(AddrLen-BlockAddrOffsetLen){1'b0}},write_data_counter_value,2'b0});
assign o_mem_wdata       = cs_eq_mmio_write ? mmio_wdata : write_data[write_data_counter_value];
assign o_mem_wdata_valid = (cs_eq_miss_writeback)|(cs_eq_mmio_write&mmio_we);
assign o_mem_bready      = cs_eq_miss_waitb|cs_eq_mmio_waitb;

assign o_mem_re          = (cs_eq_miss_access&(~send_addr_finish))|cs_eq_mmio_read_addr;
assign o_mem_raddr       = cs_eq_mmio_read_addr ? mmio_addr : (read_block_base_addr|{{(AddrLen-BlockAddrOffsetLen){1'b0}},send_addr_counter_value,2'b0});
assign o_mem_rdata_ready = read_data_can_accept|cs_eq_mmio_read_data;

assign o_miss_rdata_valid = cs_eq_miss_return;
assign o_mmio_data_valid  = cs_eq_mmio_return;
assign o_mmio_rdata       = mmio_rdata;

generate
    for(i=0;i<DataNumLen;i=i+1)begin:OutDataGenerate
        assign write_data[i] = wdata[(i+1)*DataElemLen-1:i*DataElemLen];
        assign o_miss_rdata[(i+1)*DataElemLen-1:i*DataElemLen] = save_data[i];
    end
endgenerate

endmodule
