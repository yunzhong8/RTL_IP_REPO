/*
*作者：zzq
*创建时间：2026-05-08
*email:3486829357@qq.com
*github:yunzhong8
*输入：
*输出：
*模块功能：这是实现DCache访问下级存储器的模块
* miss请求支持按需要先写回一个block，再burst读出一个block
* mmio请求支持单beat读写，写请求支持字节写使能
* 要求下级存储器是一个接近AXI协议即：读写请求是多周期返回，并使用valid和ready信号控制。固定一次beat是32位，默认递增burst
*/
/*************\
bug:
\*************/
/*
module DCacheMemorySwitchDataAxiV2 #(
    parameter DataElemLen=32,
    parameter DataNumLen=4,
    parameter AddrLen =32
)(
    .clk(),
    .rst_n(),

    //cache miss block请求接口
    .i_miss_req(),
    .i_miss_writeback_en(),
    .i_miss_raddr(),
    .i_miss_waddr(),
    .i_miss_wdata(),
    .o_miss_ready(),
    .o_miss_rdata_valid(),
    .o_miss_rdata(),
    .i_miss_rdata_ready(),

    //mmio单beat请求接口
    .i_mmio_req(),
    .i_mmio_we(),
    .i_mmio_addr(),
    .i_mmio_wdata(),
    .i_mmio_wstrb(),
    .o_mmio_ready(),
    .o_mmio_data_valid(),
    .o_mmio_rdata(),
    .i_mmio_data_ready(),

    //和memory或者下级Cache的类AXI写接口
    .o_axi_aw_valid(),
    .i_axi_aw_ready(),
    .o_axi_aw_addr(),
    .o_axi_aw_len(),
    .o_axi_aw_wstrb(),
    .o_axi_w_valid(),
    .i_axi_w_ready(),
    .o_axi_w_data(),
    .o_axi_w_last(),
    .i_axi_b_valid(),
    .o_axi_b_ready(),

    //和memory或者下级Cache的类AXI读接口
    .o_axi_ar_valid(),
    .i_axi_ar_ready(),
    .o_axi_ar_addr(),
    .o_axi_ar_len(),
    .i_axi_r_valid(),
    .o_axi_r_ready(),
    .i_axi_r_data(),
    .i_axi_r_last()
);
*/
module DCacheMemorySwitchDataAxiV2 #(
    parameter DataElemLen=32,//单个数据的大小
    parameter DataNumLen=4,//数据个数
    parameter AddrLen =32//地址长度
 )(
    input  wire  clk      ,
    input  wire  rst_n    ,

    //和cache miss处理的接口
    input  wire                         i_miss_req              ,//表示有miss block请求
    input  wire                         i_miss_writeback_en     ,//表示读之前需要先写回外部存储器
    input  wire [AddrLen-1:0]           i_miss_raddr            ,
    input  wire [AddrLen-1:0]           i_miss_waddr            ,
    input  wire [DataElemLen*DataNumLen-1:0] i_miss_wdata       ,
    output wire                         o_miss_ready            ,
    output wire                         o_miss_rdata_valid      ,
    output wire [DataElemLen*DataNumLen-1:0] o_miss_rdata       ,
    input  wire                         i_miss_rdata_ready      ,

    //和mmio处理的接口
    input  wire                         i_mmio_req              ,//表示有mmio单beat请求
    input  wire                         i_mmio_we               ,//1表示写，0表示读
    input  wire [AddrLen-1:0]           i_mmio_addr             ,
    input  wire [DataElemLen-1:0]       i_mmio_wdata            ,
    input  wire [3:0]                   i_mmio_wstrb            ,
    output wire                         o_mmio_ready            ,
    output wire                         o_mmio_data_valid       ,
    output wire [DataElemLen-1:0]       o_mmio_rdata            ,
    input  wire                         i_mmio_data_ready       ,

    //和memory或者下级Cache的写接口
    //(本处采用接近axi接口形式，固定一次beat是32位，默认递增burst)
    output wire                         o_axi_aw_valid          ,//输出类AXI写地址有效
    input  wire                         i_axi_aw_ready          ,//下级存储器可以接收写地址
    output wire [AddrLen-1:0]           o_axi_aw_addr           ,//输出类AXI写请求的起始地址
    output wire [7:0]                   o_axi_aw_len            ,//输出类AXI burst长度，真实beat数量=len+1
    output wire [3:0]                   o_axi_aw_wstrb          ,//输出类AXI写请求的字节写使能
    output wire                         o_axi_w_valid           ,//输出类AXI写数据有效
    input  wire                         i_axi_w_ready           ,//下级存储器可以接收写数据
    output wire [DataElemLen-1:0]       o_axi_w_data            ,//输出类AXI写数据
    output wire                         o_axi_w_last            ,//输出类AXI最后一个写数据
    input  wire                         i_axi_b_valid           ,//下级存储器写响应有效
    output wire                         o_axi_b_ready           ,//当前模块可以接收写响应

    //和memory或者下级Cache的读接口
    output wire                         o_axi_ar_valid          ,//输出类AXI读地址有效
    input  wire                         i_axi_ar_ready          ,//下级存储器可以接收读地址
    output wire [AddrLen-1:0]           o_axi_ar_addr           ,//输出类AXI读请求的起始地址
    output wire [7:0]                   o_axi_ar_len            ,//输出类AXI burst长度，真实beat数量=len+1
    input  wire                         i_axi_r_valid           ,//axi转接桥输入的读回数据有效
    output wire                         o_axi_r_ready           ,//当前模块可以接收读回数据
    input  wire [DataElemLen-1:0]       i_axi_r_data            ,//axi转接桥输入的读回数据
    input  wire                         i_axi_r_last             //axi转接桥输入的最后一个读回数据
);
/***************************************input variable define(输入变量定义)**************************************/

/***************************************output variable define(输出变量定义)**************************************/

/***************************************parameter define(常量定义)**************************************/
//状态定义
localparam STATE_VALUE_LEN = 10;
localparam ERROR           = 10'b0000000000;
localparam RIDLE           = 10'b0000000001;//空闲态
localparam MISS_WRITEBACK  = 10'b0000000010;//miss时写回旧的cache block
localparam MISS_WAITB      = 10'b0000000100;//等待miss写回响应
localparam MISS_ACCESS     = 10'b0000001000;//miss时读出新的cache block
localparam MISS_RETURN     = 10'b0000010000;//返回miss读出的block
localparam MMIO_READ_ADDR  = 10'b0000100000;//mmio发单beat读地址
localparam MMIO_READ_DATA  = 10'b0001000000;//mmio接收单beat读数据
localparam MMIO_WRITE      = 10'b0010000000;//mmio发单beat写地址和写数据
localparam MMIO_WAITB      = 10'b0100000000;//等待mmio写响应
localparam MMIO_RETURN     = 10'b1000000000;//返回mmio请求完成

localparam DataNumLenLog2 = $clog2(DataNumLen);
localparam BlockAddrOffsetLen = DataNumLenLog2+2;
localparam [DataNumLenLog2-1:0] CounterMaxNum = DataNumLen[DataNumLenLog2-1:0]-1'b1;
genvar i;
/***************************************inner variable define(内部变量定义)**************************************/
//状态机的当前态和next态
reg  [STATE_VALUE_LEN-1:0] r_cs;
wire [STATE_VALUE_LEN-1:0] r_ns;

//当前是什么状态
wire cs_eq_ridle,cs_eq_miss_writeback,cs_eq_miss_waitb,cs_eq_miss_access,cs_eq_miss_return;
wire cs_eq_mmio_read_addr,cs_eq_mmio_read_data,cs_eq_mmio_write,cs_eq_mmio_waitb,cs_eq_mmio_return;

//不同状态下的的next状态定义
wire [STATE_VALUE_LEN-1:0] cs_eq_ridle_ns,cs_eq_miss_writeback_ns,cs_eq_miss_waitb_ns,cs_eq_miss_access_ns,cs_eq_miss_return_ns;
wire [STATE_VALUE_LEN-1:0] cs_eq_mmio_read_addr_ns,cs_eq_mmio_read_data_ns,cs_eq_mmio_write_ns,cs_eq_mmio_waitb_ns,cs_eq_mmio_return_ns;

//保存请求信息
reg  [AddrLen-1:0] raddr;
reg  [AddrLen-1:0] waddr;
reg  [DataElemLen*DataNumLen-1:0] wdata;
reg  writeback_en;
reg  [AddrLen-1:0] mmio_addr;
reg  [DataElemLen-1:0] mmio_wdata;
reg  [3:0] mmio_wstrb;
reg  mmio_we;

//传输状态
reg aw_finish;
reg ar_finish;
reg w_finish;
reg [DataNumLenLog2-1:0] write_data_counter_value;
reg [DataNumLenLog2-1:0] accept_data_counter_value;
reg [DataElemLen-1:0] save_data[DataNumLen-1:0];
reg [DataElemLen-1:0] mmio_rdata;

wire miss_req_fire,mmio_req_fire;
wire aw_fire,w_fire,b_fire,ar_fire,accept_data_fire;
wire write_data_done,accept_data_done;
wire mmio_write_done,mmio_read_done;
wire [AddrLen-1:0] read_block_base_addr,write_block_base_addr;
wire [DataElemLen-1:0] write_data[DataNumLen-1:0];

/****************************************input decode(输入解码)***************************************/

/****************************************output code(输出解码)***************************************/

/*******************************complete logical function (逻辑功能实现)*******************************/
//计算当前是什么状态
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

//计算不同状态下的next状态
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

//主状态转移
always @(posedge clk)begin
    if(~rst_n)begin
        r_cs <= RIDLE;
    end else begin
        r_cs <= r_ns;
    end
end

//**********************************************动作执行******************************//
assign o_miss_ready = cs_eq_ridle;
assign o_mmio_ready = cs_eq_ridle&(~i_miss_req);
assign miss_req_fire = i_miss_req&o_miss_ready;
assign mmio_req_fire = i_mmio_req&o_mmio_ready;

always @(posedge clk)begin
    if(~rst_n)begin
        raddr        <= {AddrLen{1'b0}};
        waddr        <= {AddrLen{1'b0}};
        wdata        <= {(DataElemLen*DataNumLen){1'b0}};
        writeback_en <= 1'b0;
    end else if(miss_req_fire)begin
        raddr        <= i_miss_raddr;
        waddr        <= i_miss_waddr;
        wdata        <= i_miss_wdata;
        writeback_en <= i_miss_writeback_en;
    end
end

always @(posedge clk)begin
    if(~rst_n)begin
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

assign aw_fire          = o_axi_aw_valid&i_axi_aw_ready;
assign w_fire           = o_axi_w_valid&i_axi_w_ready;
assign b_fire           = i_axi_b_valid&o_axi_b_ready;
assign ar_fire          = o_axi_ar_valid&i_axi_ar_ready;
assign accept_data_fire = i_axi_r_valid&o_axi_r_ready;
assign write_data_done  = cs_eq_miss_writeback&w_fire&(write_data_counter_value==CounterMaxNum);
assign accept_data_done = accept_data_fire&(accept_data_counter_value==CounterMaxNum)&i_axi_r_last;
assign mmio_write_done  = cs_eq_mmio_write&w_fire;
assign mmio_read_done   = cs_eq_mmio_read_data&accept_data_fire&i_axi_r_last;

always @(posedge clk)begin
    if(~rst_n)begin
        aw_finish <= 1'b0;
    end else if(miss_req_fire|mmio_req_fire|((cs_eq_miss_waitb|cs_eq_mmio_waitb)&b_fire))begin
        aw_finish <= 1'b0;
    end else if(aw_fire)begin
        aw_finish <= 1'b1;
    end
end

always @(posedge clk)begin
    if(~rst_n)begin
        w_finish <= 1'b0;
    end else if(miss_req_fire|mmio_req_fire|((cs_eq_miss_waitb|cs_eq_mmio_waitb)&b_fire))begin
        w_finish <= 1'b0;
    end else if(write_data_done|mmio_write_done)begin
        w_finish <= 1'b1;
    end
end

always @(posedge clk)begin
    if(~rst_n)begin
        ar_finish <= 1'b0;
    end else if(miss_req_fire|mmio_req_fire|((cs_eq_miss_return&i_miss_rdata_ready)|(cs_eq_mmio_return&i_mmio_data_ready)))begin
        ar_finish <= 1'b0;
    end else if(ar_fire)begin
        ar_finish <= 1'b1;
    end
end

always @(posedge clk)begin
    if(~rst_n)begin
        write_data_counter_value <= {DataNumLenLog2{1'b0}};
    end else if(miss_req_fire|mmio_req_fire|(cs_eq_miss_waitb&b_fire)|(cs_eq_mmio_waitb&b_fire))begin
        write_data_counter_value <= {DataNumLenLog2{1'b0}};
    end else if(w_fire&(~write_data_done)&cs_eq_miss_writeback)begin
        write_data_counter_value <= write_data_counter_value+1'b1;
    end
end

always @(posedge clk)begin
    if(~rst_n)begin
        accept_data_counter_value <= {DataNumLenLog2{1'b0}};
    end else if(miss_req_fire|mmio_req_fire|(cs_eq_miss_return&i_miss_rdata_ready)|(cs_eq_mmio_return&i_mmio_data_ready))begin
        accept_data_counter_value <= {DataNumLenLog2{1'b0}};
    end else if(accept_data_fire&(~accept_data_done)&cs_eq_miss_access)begin
        accept_data_counter_value <= accept_data_counter_value+1'b1;
    end
end

always @(posedge clk)begin
    if(~rst_n)begin
        mmio_rdata <= {DataElemLen{1'b0}};
    end else if(cs_eq_mmio_read_data&accept_data_fire)begin
        mmio_rdata <= i_axi_r_data;
    end
end

generate
    for(i=0;i<DataNumLen;i=i+1)begin:SaveDataGenerate
        always @(posedge clk)begin
            if(~rst_n)begin
                save_data[i] <= {DataElemLen{1'b0}};
            end else if(cs_eq_miss_access&accept_data_fire&(accept_data_counter_value==i[DataNumLenLog2-1:0]))begin
                save_data[i] <= i_axi_r_data;
            end
        end
    end
endgenerate

//和下级存储器写回交接
assign write_block_base_addr = waddr&{{(AddrLen-BlockAddrOffsetLen){1'b1}},{BlockAddrOffsetLen{1'b0}}};
assign o_axi_aw_valid = (cs_eq_miss_writeback&writeback_en&(~aw_finish))|(cs_eq_mmio_write&mmio_we&(~aw_finish));
assign o_axi_aw_addr  = cs_eq_mmio_write ? mmio_addr : write_block_base_addr;
assign o_axi_aw_len   = cs_eq_mmio_write ? 8'd0 : {{(8-DataNumLenLog2){1'b0}},CounterMaxNum};
assign o_axi_aw_wstrb = cs_eq_mmio_write ? mmio_wstrb : 4'b1111;
assign o_axi_w_valid  = (cs_eq_miss_writeback&writeback_en&aw_finish&(~w_finish))|(cs_eq_mmio_write&mmio_we&aw_finish&(~w_finish));
assign o_axi_w_data   = cs_eq_mmio_write ? mmio_wdata : write_data[write_data_counter_value];
assign o_axi_w_last   = cs_eq_mmio_write ? 1'b1 : (write_data_counter_value==CounterMaxNum);
assign o_axi_b_ready  = cs_eq_miss_waitb|cs_eq_mmio_waitb;

//和下级存储器读交接
assign read_block_base_addr = raddr&{{(AddrLen-BlockAddrOffsetLen){1'b1}},{BlockAddrOffsetLen{1'b0}}};
assign o_axi_ar_valid = (cs_eq_miss_access&(~ar_finish))|cs_eq_mmio_read_addr;
assign o_axi_ar_addr  = cs_eq_mmio_read_addr ? mmio_addr : read_block_base_addr;
assign o_axi_ar_len   = cs_eq_mmio_read_addr ? 8'd0 : {{(8-DataNumLenLog2){1'b0}},CounterMaxNum};
assign o_axi_r_ready  = (cs_eq_miss_access&ar_finish)|cs_eq_mmio_read_data;

//返回数据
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
