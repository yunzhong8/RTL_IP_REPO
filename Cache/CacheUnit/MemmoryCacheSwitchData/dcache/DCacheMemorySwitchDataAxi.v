/*
*作者：zzq
*创建时间：2025-01-27
*email:3486829357@qq.com
*github:yunzhong8
*输入：
*输出：
*模块功能：这是实现DCache miss时，按需要先写回一个block，再从下级存储器读出一个block的数据的模块
* 要求下级存储器是一个接近AXI协议即：读写请求是多周期返回，并使用valid和ready信号控制。固定一次beat是32位，默认递增burst
*/
/*************\
bug: 
\*************/
/*
module DCacheMemorySwitchDataAxi  #(
    parameter DataElemLen=32,//单个数据的大小
    parameter DataNumLen=4,//数据个数
    parameter AddrLen =32//地址长度
 )(
    .clk    ()  ,
    .rst_n  ()  ,

    //和cache miss处理的接口
    .i_re (),
    .i_writeback_en(),
    .i_raddr (),
    .i_waddr (),
    .i_wdata (),
    .o_ready(),

    //和memory或者下级Cache的写接口
    .o_axi_aw_valid(),
    .i_axi_aw_ready(),
    .o_axi_aw_addr (),
    .o_axi_aw_len  (),
    .o_axi_w_valid (),
    .i_axi_w_ready (),
    .o_axi_w_data  (),
    .o_axi_w_last  (),
    .i_axi_b_valid (),
    .o_axi_b_ready (),

    //和memory或者下级Cache的读接口
    .o_axi_ar_valid(),
    .i_axi_ar_ready(),
    .o_axi_ar_addr (),
    .o_axi_ar_len  (),
    .i_axi_r_valid (),
    .o_axi_r_ready (),
    .i_axi_r_data  (),
    .i_axi_r_last  (),

    .o_mem_block_rdata_valid (),
    .o_mem_block_rdata       (),
    .i_receive_rdata_ready   ()
);
*/
//`include xxx.h
module DCacheMemorySwitchDataAxi  #(
    parameter DataElemLen=32,//单个数据的大小
    parameter DataNumLen=4,//数据个数
    parameter AddrLen =32//地址长度
 )(
    input  wire  clk      ,
    input  wire  rst_n    ,

    //和cache miss处理的接口
    input wire   i_re,//表示读外部存储器
    input wire   i_writeback_en,//表示读之前需要先写回外部存储器
    input wire   [AddrLen-1:0]i_raddr,
    input wire   [AddrLen-1:0]i_waddr,
    input wire   [DataElemLen*DataNumLen-1:0] i_wdata,

    output wire o_ready,


    //和memory或者下级Cache的写接口
    //(本处采用接近axi接口形式，固定一次beat是32位，默认递增burst)
    output wire                         o_axi_aw_valid           ,//输出类AXI写地址有效
    input  wire                         i_axi_aw_ready           ,//下级存储器可以接收写地址
    output wire [AddrLen-1:0]           o_axi_aw_addr            ,//输出类AXI写请求的起始地址
    output wire [7:0]                   o_axi_aw_len             ,//输出类AXI burst长度，真实beat数量=len+1
    output wire                         o_axi_w_valid            ,//输出类AXI写数据有效
    input  wire                         i_axi_w_ready            ,//下级存储器可以接收写数据
    output wire [DataElemLen-1:0]       o_axi_w_data             ,//输出类AXI写数据
    output wire                         o_axi_w_last             ,//输出类AXI最后一个写数据
    input  wire                         i_axi_b_valid            ,//下级存储器写响应有效
    output wire                         o_axi_b_ready            ,//当前模块可以接收写响应

    //和memory或者下级Cache的读接口
    output wire                         o_axi_ar_valid           ,//输出类AXI读地址有效
    input  wire                         i_axi_ar_ready           ,//下级存储器可以接收读地址
    output wire [AddrLen-1:0]           o_axi_ar_addr            ,//输出类AXI读请求的起始地址
    output wire [7:0]                   o_axi_ar_len             ,//输出类AXI burst长度，真实beat数量=len+1
    input  wire                         i_axi_r_valid            ,//axi转接桥输入的读回数据有效
    output wire                         o_axi_r_ready            ,//当前模块可以接收读回数据
    input  wire [DataElemLen-1:0]       i_axi_r_data             ,//axi转接桥输入的读回数据
    input  wire                         i_axi_r_last             ,//axi转接桥输入的最后一个读回数据
                                                            
  

    //和cache handle miss的接口(向上级存储器返回数据)
    output wire  o_mem_block_rdata_valid,//输出这个是valid的信号数据
    output wire [DataElemLen*DataNumLen-1:0]o_mem_block_rdata,//输出mem读出的一个block数据
    input  wire i_receive_rdata_ready//handlie miss部分可以接受这个数据
       
);
/***************************************input variable define(输入变量定义)**************************************/

/***************************************output variable define(输出变量定义)**************************************/

/***************************************parameter define(常量定义)**************************************/
//状态定义
localparam STATE_VALUE_LEN = 5;
localparam ERROR           = 5'b00000;
localparam RIDLE           = 5'b00001;//空闲态
localparam WRITEBACK       = 5'b00010;//先写回旧的cache block
localparam WAITB           = 5'b00100;//等待写响应
localparam ACCESS          = 5'b01000;//读出新的cache block
localparam RETURN          = 5'b10000;//等待上级接收读出的block

localparam DataNumLenLog2 = $clog2(DataNumLen);
localparam BlockAddrOffsetLen = DataNumLenLog2+2;
localparam [DataNumLenLog2-1:0] CounterMaxNum = DataNumLen[DataNumLenLog2-1:0]-1'b1;
genvar i;
/***************************************inner variable define(内部变量定义)**************************************/
//状态机的当前态和next态
reg [STATE_VALUE_LEN-1:0] r_cs;
wire[STATE_VALUE_LEN-1:0] r_ns;

//当前是什么状态
wire cs_eq_ridle,cs_eq_writeback,cs_eq_waitb,cs_eq_access,cs_eq_return;

//不同状态下的的next状态定义
wire  [STATE_VALUE_LEN-1:0]cs_eq_ridle_ns,cs_eq_writeback_ns,cs_eq_waitb_ns,cs_eq_access_ns,cs_eq_return_ns;

//缓存地址
wire  save_req_en ;
wire [AddrLen-1:0]raddr;//读地址
wire [AddrLen-1:0]waddr;//写回地址
wire writeback_en;

//缓存数据
wire save_rdata_en;//使能保存读数据
wire [DataElemLen*DataNumLen-1:0] wdata;//写回数据


//计数器
wire write_data_counter_ce,accept_data_counter_ce;
wire write_data_counter_en,accept_data_counter_en;
wire [DataNumLenLog2-1:0]write_data_counter_value,accept_data_counter_value;
wire [DataElemLen-1:0]write_data[DataNumLen-1:0];
wire aw_fire,w_fire,b_fire,ar_fire,accept_data_fire;
wire write_data_done,accept_data_done;
wire [AddrLen-1:0]read_block_base_addr,write_block_base_addr;
reg  aw_finish;
reg  w_finish;
reg  ar_finish;

//保存数据的独热码
wire [DataNumLen-1:0] save_data_en_one_hot;
wire [DataElemLen-1:0] save_data[DataNumLen-1:0] ;

/****************************************input decode(输入解码)***************************************/


/****************************************output code(输出解码)***************************************/

/*******************************complete logical function (逻辑功能实现)*******************************/
//计算当前是什么状态
assign cs_eq_ridle     = r_cs == RIDLE;
assign cs_eq_writeback = r_cs == WRITEBACK;
assign cs_eq_waitb     = r_cs == WAITB;
assign cs_eq_access    = r_cs == ACCESS;
assign cs_eq_return    = r_cs == RETURN;
//计算不同状态下的next状态
assign cs_eq_ridle_ns     = cs_eq_ridle?(i_re ? (i_writeback_en ? WRITEBACK : ACCESS) : RIDLE):ERROR;//当前是idle状态并且来了请求就转移到下一个状态
assign cs_eq_writeback_ns = cs_eq_writeback?(write_data_done ? WAITB : WRITEBACK):ERROR;
assign cs_eq_waitb_ns     = cs_eq_waitb?(b_fire ? ACCESS : WAITB):ERROR;
assign cs_eq_access_ns    = cs_eq_access?(accept_data_done ? RETURN : ACCESS):ERROR;
assign cs_eq_return_ns    = cs_eq_return?(i_receive_rdata_ready ? RIDLE : RETURN):ERROR;

//计算next 状态
assign r_ns = cs_eq_ridle_ns|cs_eq_writeback_ns|cs_eq_waitb_ns|cs_eq_access_ns|cs_eq_return_ns;

//主状态转移
    always @(posedge clk)begin
       if(~rst_n)begin
           r_cs <= RIDLE;
       end else begin
           r_cs <= r_ns;
       end
    end 

//**********************************************动作执行******************************//
assign aw_fire              = o_axi_aw_valid&i_axi_aw_ready;
assign w_fire               = o_axi_w_valid&i_axi_w_ready;
assign b_fire               = i_axi_b_valid&o_axi_b_ready;
assign ar_fire              = o_axi_ar_valid&i_axi_ar_ready;
assign accept_data_fire     = i_axi_r_valid&o_axi_r_ready;
assign write_data_done      = w_fire&(write_data_counter_value==CounterMaxNum);
assign accept_data_done     = accept_data_fire&(accept_data_counter_value==CounterMaxNum)&i_axi_r_last;

always @(posedge clk)begin
    if(~rst_n)begin
        aw_finish <= 1'b0;
    end else if(cs_eq_return&i_receive_rdata_ready)begin
        aw_finish <= 1'b0;
    end else if(aw_fire)begin
        aw_finish <= 1'b1;
    end
end

always @(posedge clk)begin
    if(~rst_n)begin
        w_finish <= 1'b0;
    end else if(cs_eq_return&i_receive_rdata_ready)begin
        w_finish <= 1'b0;
    end else if(write_data_done)begin
        w_finish <= 1'b1;
    end
end

always @(posedge clk)begin
    if(~rst_n)begin
        ar_finish <= 1'b0;
    end else if(cs_eq_return&i_receive_rdata_ready)begin
        ar_finish <= 1'b0;
    end else if(ar_fire)begin
        ar_finish <= 1'b1;
    end
end

//写回数据计数器
assign write_data_counter_ce = cs_eq_return &i_receive_rdata_ready;
assign write_data_counter_en = w_fire&(~write_data_done);

counter  #(
    DataNumLen
)write_data_counter(
    .clk (clk)     ,
    .rst_n(rst_n)    ,

    .i_ce(write_data_counter_ce),
    .i_en(write_data_counter_en),
    .o_count(write_data_counter_value)
       
);

//数据请求接收计数器
//当到了给上级存储器返回数据状态，并且上级存储器也准备接收了，
assign accept_data_counter_ce = cs_eq_return &i_receive_rdata_ready;

//当前在接收数据状态，且下级返回的数据有效，同时本模块可以接收
assign accept_data_counter_en = accept_data_fire&(~accept_data_done);

counter  #(
    DataNumLen
)accept_data_counter(
    .clk (clk)     ,
    .rst_n(rst_n)    ,

    .i_ce(accept_data_counter_ce),
    .i_en(accept_data_counter_en),
    .o_count(accept_data_counter_value)
       
);

//当前为空闲态且有读使能
assign save_req_en = cs_eq_ridle & i_re;
assign o_ready  = cs_eq_ridle;//当前是空闲态，才可以ready接收数据
Reg  #(
   AddrLen
) RAddrRegItem(
    .clk      (clk)    ,
    .rst_n    (rst_n)  ,
    .init_data(0),
    .en       (save_req_en),
    .din      (i_raddr)   ,
    .dout     (raddr) 
);

Reg  #(
   AddrLen
) WAddrRegItem(
    .clk      (clk)    ,
    .rst_n    (rst_n)  ,
    .init_data(0),
    .en       (save_req_en),
    .din      (i_waddr)   ,
    .dout     (waddr) 
);

Reg  #(
   DataElemLen*DataNumLen
) WDataRegItem(
    .clk      (clk)    ,
    .rst_n    (rst_n)  ,
    .init_data({(DataElemLen*DataNumLen){1'b0}}),
    .en       (save_req_en),
    .din      (i_wdata)   ,
    .dout     (wdata) 
);

Reg  #(
   1
) WritebackEnRegItem(
    .clk      (clk)    ,
    .rst_n    (rst_n)  ,
    .init_data(1'b0),
    .en       (save_req_en),
    .din      (i_writeback_en)   ,
    .dout     (writeback_en) 
);

//和下级存储器写回交接
//当前是写回态且写地址还没发完的话就发写地址，ready握手成功后保持写数据直到一个block写完
assign write_block_base_addr = waddr&{{(AddrLen-BlockAddrOffsetLen){1'b1}},{BlockAddrOffsetLen{1'b0}}};
assign o_axi_aw_valid = cs_eq_writeback&writeback_en&(~aw_finish);
assign o_axi_aw_addr  = write_block_base_addr;//burst写请求只需要给出起始地址
assign o_axi_aw_len   = {{(8-DataNumLenLog2){1'b0}},CounterMaxNum};//AXI burst len=beat数量-1
assign o_axi_w_valid  = cs_eq_writeback&writeback_en&aw_finish&(~w_finish);
assign o_axi_w_data   = write_data[write_data_counter_value];
assign o_axi_w_last   = write_data_counter_value==CounterMaxNum;
assign o_axi_b_ready  = cs_eq_waitb;

//和下级存储器读交接
//当前是访问态且burst地址还没发完的话就发读请求，ready握手成功后等待burst数据返回
assign o_axi_ar_valid  = cs_eq_access&(~ar_finish);
assign read_block_base_addr = raddr&{{(AddrLen-BlockAddrOffsetLen){1'b1}},{BlockAddrOffsetLen{1'b0}}};
assign o_axi_ar_addr   = read_block_base_addr;//burst读请求只需要给出起始地址
assign o_axi_ar_len    = {{(8-DataNumLenLog2){1'b0}},CounterMaxNum};//AXI burst len=beat数量-1
assign o_axi_r_ready   = cs_eq_access&ar_finish;//访问态且读地址已发出后，可以接收下级存储器返回的数据

//缓存128的数据
//根据当前接收的数据计数器，生成对应的片选信号
log2nDecoder #(
    DataNumLen
)log2nDecoder_item (
    .in(accept_data_counter_value),          // 输入 (二进制编码)
    .out(save_data_en_one_hot)          // 输出 (one-hot 编码)
);

//根据写使能和片选信号将数据保存到寄存器里面
assign save_rdata_en = accept_data_fire;
generate 
    for(i=0;i<DataNumLen;i=i+1)begin
        Reg  #(
            DataElemLen
        ) RDataRegItem(
            .clk  (clk)    ,
            .rst_n  (rst_n)  ,
            .init_data(0),
            .en    (save_rdata_en&save_data_en_one_hot[i]),//写使能来了同时与上片选信号
            .din   (i_axi_r_data)   ,
            .dout  (save_data[i]) 
        );
    end
endgenerate


//返回数据
assign o_mem_block_rdata_valid = cs_eq_return;
generate 
     for(i=0;i<DataNumLen;i=i+1)begin
        assign write_data[i] = wdata[(i+1)*DataElemLen-1:i*DataElemLen];
        assign o_mem_block_rdata[(i+1)*DataElemLen-1:i*DataElemLen] = save_data[i];
     end
endgenerate


    
endmodule
