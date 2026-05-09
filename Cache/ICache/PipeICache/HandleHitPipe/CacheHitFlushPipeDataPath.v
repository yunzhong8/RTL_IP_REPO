/*
*作者：zzq
*创建时间：2025-01-27
*email:3486829357@qq.com
*github:yunzhong8
*输入：
*输出：
*模块功能：
* 这里实现的是一个cache命中时候的状态机控制的Cache
  *对miss处理状态机的结果返回定义：要求返回数据和finishi信号，而且这个数据最好是从一个寄存器出来的，中间不要进过组合逻辑，因为这个还要传给cpu，经过太多组合逻辑关于太慢的
关于和CPU的握手:如果cpu接收数据没有ready的话，Cache状态机会卡住知道CPU将数据接收完成
*/
/*************\
bug:
\*************/
/*
CacheHitStateCtrl  #(
    parameter XLen=32,
    parameter CacheLineDepth = 256,
    parameter CacheLineDataLen=128,
    parameter CacheWayNum=2
 )CacheHitStateCtrl_Item(
    .clk      (),
    .rst_n    (),

    //CPU交互信号
    .i_re     (),
    .i_offset ()           ,//pc[3:0]
    .i_index  ()           ,//pc[11:4]
    .i_tag    ()           ,//p_pc[31:12]
    .o_addr_ok ()           ,//输出已经接收地址ok

    //CPU数据握手信号
    .o_rdata_ok ()   ,//输出数据准备好啦
    .o_rdata    (),//输出查找到的数据

    //cache表查找接口
    .o_cache_re     (),
    .o_cache_raddr  (),
    .i_cache_rtags  (),
    .i_cache_rvalids (),
    .i_cache_rdatas (),

    //触发未命中的状态机接口
    .o_is_miss         (),//输出是否命中的信号
    .i_handled_miss    (), //表示处理好miss了
    .i_miss_return_data()

       
);

*/
//`include xxx.h
module CacheHitFlushPipeDataPath  #(
    parameter XLen=32,
    parameter CacheWayNum=2,
    parameter CacheLineDepth = 256,
    parameter CacheLineDataLen=128,    
    parameter CacheOffsetLen=4
 )(
    clk      ,
    rst_n    ,

    i_flush,

    //CPU交互信号
    i_re,
    i_offset            ,//pc[3:0]
    i_index             ,//pc[11:4]
    i_tag               ,//p_pc[31:12]
    o_addr_ok            ,//输出已经接收地址ok

    //CPU数据握手信号
    o_rdata_ok    ,//输出数据准备好啦
    o_raddr,
    o_rdata,//输出查找到的数据
    i_access_cache_rdata_ready,

    //cache表查找接口
    o_cache_re,
    o_cache_raddr,
    i_cache_rtags,
    i_cache_rvalids,
    i_cache_rdatas,

    //触发未命中的状态机接口
    o_is_miss,//输出是否命中的信号
    o_miss_addr,

    i_handled_miss, //表示处理好miss了
    i_miss_return_data,
    o_accept_return_data_ready

       
);

/***************************************parameter define(常量定义)**************************************/
  localparam CacheIndexLen = $clog2(CacheLineDepth);
  localparam OffsetLen = $clog2(CacheLineDataLen/8);
  localparam TagLen = XLen-CacheIndexLen-OffsetLen;
  localparam WayIdLen = $clog2(CacheWayNum);

  localparam ZeroWord = {CacheLineDataLen{1'b0}};

/***************************************input variable define(输入变量定义)**************************************/
    input  wire  clk      ;
    input  wire  rst_n    ;

    input  wire i_flush;

    //CPU交互信号
    input  wire                i_re;
    input  wire [OffsetLen-1:0]     i_offset            ;//pc[3:0]
    input  wire [CacheIndexLen-1:0]      i_index        ;//pc[11:4]
    input  wire [TagLen-1:0]        i_tag               ;//p_pc[31:12]
    output wire                         o_addr_ok       ;//输出已经接收地址ok

    //CPU数据握手信号
    output wire                         o_rdata_ok    ;//输出数据准备好啦
    output wire      [XLen-1:0]          o_raddr;
    output wire      [CacheLineDataLen-1:0]  o_rdata;//输出查找到的数据
    input  wire i_access_cache_rdata_ready;//外部CPU不一定能接收我这个data


    //cache表查找接口
    output wire o_cache_re;
    output wire [CacheIndexLen-1:0]o_cache_raddr;
    input  wire [TagLen*CacheWayNum-1:0]i_cache_rtags;
    input  wire [CacheWayNum-1:0]i_cache_rvalids;
    input  wire [CacheLineDataLen*CacheWayNum-1:0]i_cache_rdatas;

    //触发未命中的状态机接口
    output wire                         o_is_miss;//输出是否命中的信号
    output wire  [XLen-1:0]             o_miss_addr;

    input  wire                         i_handled_miss;//表示处理好miss了
    input  wire   [CacheLineDataLen-1:0]    i_miss_return_data;
    output wire o_accept_return_data_ready;
/***************************************output variable define(输出变量定义)**************************************/


/***************************************inner variable define(内部变量定义)**************************************/
	//accept req
	reg [1:0]accept_req_num;
	reg [XLen-1:0]accept_req_data0;
	reg [XLen-1:0]accept_req_data1;
	wire accept_req_to_next_valid;
	wire [XLen-1:0]accetp_req_to_next_data;
	wire look_up_allowin;
	wire accept_req_push;
	wire accept_req_pop;
/****************************************input decode(输入解码)***************************************/


/****************************************output code(输出解码)***************************************/

	/*******************************complete logical function (逻辑功能实现)*******************************/
	always @(posedge clk)begin
	    if(~rst_n|i_flush)begin
	        accept_req_num <= 2'b00;
	        accept_req_data0 <= {XLen{1'b0}};
	        accept_req_data1 <= {XLen{1'b0}};
	    end else begin
	        case({accept_req_push,accept_req_pop})
	            2'b10:begin
	                if(accept_req_num==2'b00)begin
	                    accept_req_data0 <= {i_tag,i_index,i_offset};
	                end else begin
	                    accept_req_data1 <= {i_tag,i_index,i_offset};
	                end
	                accept_req_num <= accept_req_num+2'b01;
	            end
	            2'b01:begin
	                accept_req_data0 <= accept_req_data1;
	                accept_req_num <= accept_req_num-2'b01;
	            end
	            2'b11:begin
	                if(accept_req_num==2'b01)begin
	                    accept_req_data0 <= {i_tag,i_index,i_offset};
	                end else begin
	                    accept_req_data0 <= accept_req_data1;
	                    accept_req_data1 <= {i_tag,i_index,i_offset};
	                end
	            end
	            default:begin
	                accept_req_num <= accept_req_num;
	            end
	        endcase
	    end
	end
	
	assign accept_req_push = i_re&o_addr_ok;
	assign accept_req_pop = accept_req_to_next_valid&look_up_allowin;
	assign o_addr_ok = (accept_req_num!=2'b10);
	assign accept_req_to_next_valid = (accept_req_num!=2'b00);
	assign accetp_req_to_next_data = accept_req_data0;


ReadCacheTablePipe  #(
  XLen,XLen+CacheLineDataLen,

  XLen,CacheWayNum,CacheLineDataLen,
  TagLen,CacheIndexLen,CacheOffsetLen
  
  ) ReadCacheTablePipe_Item(
    .clk        (clk),
    .rst_n      (rst_n),
    //冲刷信号
    .i_flush    (i_flush),  

    //和上一级握手
    .i_pre_to_valid      (accept_req_to_next_valid),
    .i_pre_to_data_bus   (accetp_req_to_next_data),
    .o_now_allowin       (look_up_allowin),//allowin传递

    //和cache table交互
    .o_cache_re      (o_cache_re),
    .o_cache_raddr   (o_cache_raddr),
    .i_cache_rtags   (i_cache_rtags),
    .i_cache_rvalids (i_cache_rvalids),
    .i_cache_rdatas  (i_cache_rdatas),


     //触发未命中的状态机接口
    .o_is_miss         (o_is_miss),//输出是否命中的信号
    .o_miss_addr       (o_miss_addr),


    .i_handled_miss             (i_handled_miss), //表示处理好miss了
    .i_miss_return_data         (i_miss_return_data),
    .o_accept_return_data_ready (o_accept_return_data_ready),

    //和下一级握手
    .i_next_to_allowin   (i_access_cache_rdata_ready),//下一级是否允许进入数据
    .o_to_next_valid     (o_rdata_ok),//是否有一个有效数据传入下一级
    .o_to_next_data_bus  ({o_raddr,o_rdata})
);
    
endmodule
