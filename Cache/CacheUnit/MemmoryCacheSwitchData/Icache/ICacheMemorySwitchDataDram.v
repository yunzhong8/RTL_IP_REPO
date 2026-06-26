/*
*作者：zzq
*创建时间：2025-01-27
*email:3486829357@qq.com
*github:yunzhong8
*输入：
*输出：
*模块功能：这是实现从下级是一次读出一个数据的存储器中，读出一个block的数据的模块，通过valid和ready信号和上层对接
* 要求下级存储器是一个dram即：满足读请求是多周期返回，并使用valid和ready信号控制。
*/
/*************\
bug: 
\*************/
/*
module ICacheMemorySwitchData  #(
    parameter DataElemLen=32,//单个数据的大小
    parameter DataNumLen=4,//数据个数
    parameter AddrLen =32//地址长度
 )(
    .clk    ()  ,
    .rst_n  ()  ,

    //和cache hit 检查的接口
    .i_re (),//表示读外部存储器
    .i_raddr (),
    // input wire   i_we,//表示写外部存储器
    // input wire  [DataElemLen*DataNumLen-1:0] i_wdata,//要写入外部存储器的数据

    .o_ready(),


    //和memory或者下级Cache的接口(本处采用aix接口形式)
    .o_axi_rd_req             (),//输出类AXI读请求
    .i_axi_rd_ready           (),//下级存储器可以接收读请求
    .o_axi_rd_addr            (),//输出类AXI读请求的起始地址
    .i_axi_ret_valid          (),//axi转接桥输入的读回数据有效
    .o_axi_ret_ready          (),//当前模块可以接收读回数据
    .i_axi_ret_data           (),//axi转接桥输入的读回数据
                                                            
  

    //和cache handle miss的接口
    .o_mem_block_rdata_valid (),//输出这个是valid的信号数据
    .o_mem_block_rdata       (),//输出mem读出的一个block数据
    .i_receive_rdata_ready   () //handlie miss部分可以接受这个数据
       
);


*/
//`include xxx.h
module ICacheMemorySwitchDataDram  #(
    parameter DataElemLen=32,//单个数据的大小
    parameter DataNumLen=4,//数据个数
    parameter AddrLen =32//地址长度
 )(
    input  wire  clk      ,
    input  wire  rst_n    ,
    input  wire  i_flush  ,

    //和cache hit 检查的接口(cache miss 向下级存储器发起读请求)
    input wire   i_re,//表示读外部存储器
    input wire   [AddrLen-1:0]i_raddr,
    // input wire   i_we,//表示写外部存储器
    // input wire  [DataElemLen*DataNumLen-1:0] i_wdata,//要写入外部存储器的数据

    output wire o_ready,


    //和memory或者下级Cache的接口
    //(本处采用aix接口形式，认定外部存储器是一个dram即：满足读请求是多周期返回，并使用valid和ready信号控制)
    output wire                         o_axi_rd_req             ,//输出类AXI读请求
    input  wire                         i_axi_rd_ready           ,//下级存储器可以接收读请求
    output wire [AddrLen-1:0]           o_axi_rd_addr            ,//输出类AXI读请求的起始地址
    input  wire                         i_axi_ret_valid          ,//axi转接桥输入的读回数据有效
    output wire                         o_axi_ret_ready          ,//当前模块可以接收读回数据
    input  wire [DataElemLen-1:0]       i_axi_ret_data           ,//axi转接桥输入的读回数据
                                                            
  

    //和cache handle miss的接口(向上级存储器返回数据)
    output wire  o_mem_block_rdata_valid,//输出这个是valid的信号数据
    output wire [DataElemLen*DataNumLen-1:0]o_mem_block_rdata,//输出mem读出的一个block数据
    input  wire i_receive_rdata_ready//handlie miss部分可以接受这个数据
       
);
/***************************************input variable define(输入变量定义)**************************************/

/***************************************output variable define(输出变量定义)**************************************/

/***************************************parameter define(常量定义)**************************************/
//状态定义
localparam STATE_VALUE_LEN = 3;
localparam ERROR           = 3'b000;
localparam RIDLE           = 3'b001;//空闲态
localparam ACCESS          = 3'b010;//2 比较读出数据是否命中，动作：检查是不是命中，命中返回数据给CPU， 状态转移：命中则转移到空闲态，没有命中则进入等待处理未命中状态
localparam RETURN          = 3'b100;//3 等待处理not_hit的状态机完成任务

localparam DataNumLenLog2 = $clog2(DataNumLen);
localparam BlockAddrOffsetLen = DataNumLenLog2+2;
localparam [DataNumLenLog2-1:0] CounterMaxNum = DataNumLen[DataNumLenLog2-1:0]-1'b1;
genvar i;
/***************************************inner variable define(内部变量定义)**************************************/
//状态机的当前态和next态
reg [STATE_VALUE_LEN-1:0] r_cs;
wire[STATE_VALUE_LEN-1:0] r_ns;

//当前是什么状态
wire cs_eq_ridle,cs_eq_access,cs_eq_return;

//不同状态下的的next状态定义
wire  [STATE_VALUE_LEN-1:0]cs_eq_ridle_ns, cs_eq_access_ns,cs_eq_return_ns;

//缓存地址
wire  raddr_save_en ;
wire [AddrLen-1:0]raddr;//读地址

//缓存数据
wire save_rdata_en;//使能保存读数据


//计数器
wire send_addr_counter_ce,accept_data_counter_ce;
wire send_addr_counter_en,accept_data_counter_en;
wire [DataNumLenLog2-1:0]send_addr_counter_value,accept_data_counter_value;
wire send_addr_fire,accept_data_fire;
wire send_addr_done,accept_data_done;
wire [AddrLen-1:0]block_base_addr;
wire [AddrLen-1:0]block_addr_offset;
reg  send_addr_finish;
reg  [DataNumLenLog2:0]outstanding_read_num;
wire has_outstanding_read;

//保存数据的独热码
wire [DataNumLen-1:0] save_data_en_one_hot;
wire [DataElemLen-1:0] save_data[DataNumLen-1:0] ;

/****************************************input decode(输入解码)***************************************/


/****************************************output code(输出解码)***************************************/

/*******************************complete logical function (逻辑功能实现)*******************************/
//计算当前是什么状态
assign cs_eq_ridle  = r_cs == RIDLE;
assign cs_eq_access = r_cs==ACCESS;
assign cs_eq_return =  r_cs == RETURN;
//计算不同状态下的next状态
assign cs_eq_ridle_ns  = cs_eq_ridle?(i_re ? ACCESS :RIDLE):ERROR;//当前是idle状态并且来了请求就转移到下一个状态
assign cs_eq_access_ns = cs_eq_access?(accept_data_done ? RETURN : ACCESS):ERROR;
assign cs_eq_return_ns = cs_eq_return?(i_receive_rdata_ready ? RIDLE : RETURN):ERROR;

//计算next 状态
assign r_ns = cs_eq_ridle_ns|cs_eq_access_ns|cs_eq_return_ns;

//主状态转移
    always @(posedge clk)begin
       if(~rst_n|i_flush)begin
           r_cs <= RIDLE;
       end else begin
           r_cs <= r_ns;
       end
    end 

//**********************************************动作执行******************************//
assign send_addr_fire       = o_axi_rd_req&i_axi_rd_ready;
assign accept_data_fire     = i_axi_ret_valid&o_axi_ret_ready;
assign send_addr_done       = send_addr_fire&(send_addr_counter_value==CounterMaxNum);
assign accept_data_done     = accept_data_fire&(accept_data_counter_value==CounterMaxNum);

assign has_outstanding_read = (outstanding_read_num != {(DataNumLenLog2+1){1'b0}});

always @(posedge clk)begin
    if(~rst_n|i_flush)begin
        outstanding_read_num <= {(DataNumLenLog2+1){1'b0}};
    end else if(cs_eq_return&i_receive_rdata_ready)begin
        outstanding_read_num <= {(DataNumLenLog2+1){1'b0}};
    end else begin
        case({send_addr_fire,accept_data_fire})
            2'b10: outstanding_read_num <= outstanding_read_num + {{DataNumLenLog2{1'b0}},1'b1};
            2'b01: outstanding_read_num <= outstanding_read_num - {{DataNumLenLog2{1'b0}},1'b1};
            default: outstanding_read_num <= outstanding_read_num;
        endcase
    end
end

always @(posedge clk)begin
    if(~rst_n|i_flush)begin
        send_addr_finish <= 1'b0;
    end else if(cs_eq_return&i_receive_rdata_ready)begin
        send_addr_finish <= 1'b0;
    end else if(send_addr_done)begin
        send_addr_finish <= 1'b1;
    end
end

assign send_addr_counter_en = send_addr_fire&(~send_addr_done);
assign send_addr_counter_ce = cs_eq_return &i_receive_rdata_ready;
//地址请求发送计数器,当前发送的是第几个地址
counter  #(
      DataNumLen
 )send_addr_counter(
    .clk (clk)     ,
    .rst_n(rst_n)    ,

    .i_ce(send_addr_counter_ce|i_flush),
    .i_en(send_addr_counter_en),
    .o_count(send_addr_counter_value)
       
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

    .i_ce(accept_data_counter_ce|i_flush),
    .i_en(accept_data_counter_en),
    .o_count(accept_data_counter_value)
       
);

//当前为空闲态且有读使能
assign raddr_save_en = cs_eq_ridle & i_re;
assign o_ready  = cs_eq_ridle;//当前是空闲态，才可以ready接收数据
Reg  #(
   AddrLen
) RAddrRegItem(
    .clk      (clk)    ,
    .rst_n    (rst_n)  ,
    .init_data(0),
    .en       (raddr_save_en),
    .din      (i_raddr)   ,
    .dout     (raddr) 
);

//和下级存储器交接
//当前是访问态且地址还没发完的话就发读请求，ready握手成功后才进入下一个地址
assign o_axi_rd_req    = cs_eq_access&(~send_addr_finish)&(~i_flush);
assign block_base_addr = raddr&{{(AddrLen-BlockAddrOffsetLen){1'b1}},{BlockAddrOffsetLen{1'b0}}};
assign block_addr_offset = {{(AddrLen-BlockAddrOffsetLen){1'b0}},send_addr_counter_value,2'b0};
assign o_axi_rd_addr   = block_base_addr|block_addr_offset;//计数器的低位作为地址索引
assign o_axi_ret_ready = cs_eq_access&has_outstanding_read&(~i_flush);//只接收已经发出地址后的返回数据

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
            .din   (i_axi_ret_data)   ,
            .dout  (save_data[i]) 
        );
    end
endgenerate


//返回数据
assign o_mem_block_rdata_valid = cs_eq_return;
generate 
     for(i=0;i<DataNumLen;i=i+1)begin
        assign o_mem_block_rdata[(i+1)*DataElemLen-1:i*DataElemLen] = save_data[i];
     end
endgenerate


    
endmodule

