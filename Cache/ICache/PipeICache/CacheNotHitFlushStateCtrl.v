/*
*作者：zzq
*创建时间：2025-01-27
*email:3486829357@qq.com
*github:yunzhong8
*输入：
*输出：
*模块功能：
* 由于cache和外部的接口是不一定是axi的，所我们打算将替换数据的过程解耦到另外一个文件里面去
*/
/*************\
bug:
\*************/
//`include xxx.h
/*
CacheNotHitFlushStateCtrl(
    parameter XLen=32,
    parameter CacheIndexLen = 8,
    parameter CacheLineDataLen=128,
    parameter CacheWayNum=2
 )CacheNotHitFlushStateCtrl_ITEM(
    .clk      (),
    .rst_n    (),
    
    .i_flush(),

    //告诉hitcheck状态机可以接收你的请求
    .o_ready  (),
    .i_not_hit_req  (),//请求处理nothit
    .i_not_hit_addr (),

    //读地址接收
    .o_ra_en    (),
    .o_ra_addr  (),
    .i_ra_ready (),

    //从外部获取到的重填数据
    .o_rd_ready (),
    .i_refill_line_data_valid (),//表示输入重填的数据有效
    .i_refill_line_data (),//从存储器或者下级Cache中获取到的数据

    //将替换数据返给HitState
    .o_handled_miss(),
    .o_miss_data(),

    //CacheTable
    .o_refill_en(),
    .o_refill_way_id(),
    .o_refill_addr  (),
    .o_refill_data  ()
       
);

*/
module CacheNotHitFlushStateCtrl #(
    parameter CacheLineDataLen=128,
    parameter CacheWayNum=2,
    parameter AddrLen=32
 )(
    input  wire  clk      ,
    input  wire  rst_n    ,

    input wire i_flush,
    //告诉hitcheck状态机可以接收你的请求
    output wire o_ready,
    input  wire i_not_hit_req,//请求处理nothit
    input  wire [AddrLen-1:0]i_not_hit_addr,

    //读地址接收
    output wire o_ra_en,
    output wire [AddrLen-1:0]o_ra_addr,
    input  wire  i_ra_ready,

    //从外部获取到的重填数据
    output wire o_accept_refill_data_ready,
    input wire i_refill_line_data_valid,//表示输入重填的数据有效
    input wire [CacheLineDataLen-1:0]i_refill_line_data,//从存储器或者下级Cache中获取到的数据

    //将替换数据返给HitState
    input  wire  i_hit_ctrl_ready,
    output wire  o_handled_miss,
    output wire  [CacheLineDataLen-1:0]o_miss_data,

    //将替换数据返回CacheTable
    output wire  o_refill_en,
    output wire  [$clog2(CacheWayNum)-1:0]o_refill_way_id,
    output wire  [AddrLen-1:0] o_refill_addr,
    output wire  [CacheLineDataLen-1:0] o_refill_data
       
);

/***************************************input variable define(输入变量定义)**************************************/

/***************************************output variable define(输出变量定义)**************************************/

/***************************************parameter define(常量定义)**************************************/
  localparam STATE_VALUE_LEN    = 5;
  localparam ERROR              = 5'b00000;
  localparam RIDLE              = 5'b00001; //接收到hit处理的触发信息，则保存访问地址（写回数据），然后切换到发送状态
  localparam ACCESS_MEM         = 5'b00010;//获取到要写入的数据
  localparam REFILL             = 5'b00100;//将数据回填到cacheTable，并且将数据传给Hit状态机
  localparam WaitAccept         = 5'b01000;//等待hit状态机接收我的数据
  localparam Flush              = 5'b10000;//等待转接桥返回的数据，将其冲刷抛弃了

 
/***************************************inner variable define(内部变量定义)**************************************/
  //记录当前是状态
  wire cs_eq_ridle;
  wire cs_eq_access_mem;
  wire cs_eq_refill;
  wire cs_eq_wait_accept;
  wire cs_eq_flush;
  
  //每个状态的next状态
  wire [STATE_VALUE_LEN-1:0]cs_eq_ridle_ns;
  wire [STATE_VALUE_LEN-1:0]cs_eq_access_mem_ns;
  wire [STATE_VALUE_LEN-1:0] cs_eq_refill_ns;
  wire [STATE_VALUE_LEN-1:0]cs_eq_wait_accept_ns;
  wire [STATE_VALUE_LEN-1:0]cs_eq_flush_ns;

  reg [STATE_VALUE_LEN-1:0]r_cs;
  wire[STATE_VALUE_LEN-1:0]r_ns;//记录状态

  //缓存数据
  wire save_not_hit_addr_en;
  wire [AddrLen-1:0]not_hit_addr;

  wire save_miss_return_data_en;
  wire [CacheLineDataLen-1:0]wait_return_data,return_data;

/****************************************input decode(输入解码)***************************************/


/****************************************output code(输出解码)***************************************/

/*******************************complete logical function (逻辑功能实现)*******************************/

//计算当前是什么状态
assign cs_eq_ridle      = r_cs== RIDLE;
assign cs_eq_access_mem = r_cs== ACCESS_MEM;
assign cs_eq_refill     = r_cs== REFILL;
assign cs_eq_wait_accept= r_cs == WaitAccept;
assign cs_eq_flush      = r_cs==Flush;

//计算不同状态下的next状态
assign cs_eq_ridle_ns            = cs_eq_ridle      ? (i_not_hit_req ? ACCESS_MEM:RIDLE):ERROR;
assign cs_eq_access_mem_ns       = cs_eq_access_mem ? (
                                                            i_flush?RIDLE:(i_ra_ready?REFILL:ACCESS_MEM)
                                                        
                                                      ):ERROR;
//这里的状态我不想搞的这么复杂了，接收外部数据就是一个ready的，
assign cs_eq_refill_ns           = cs_eq_refill     ? (
                                                        i_flush?(i_refill_line_data_valid?RIDLE:Flush):(
                                                                    i_refill_line_data_valid ? WaitAccept :REFILL
                                                        
                                                                )
                                                    
                                                      ):ERROR;
//这个等待hit状态机接收这个返回数据的状态没有用了，因为我在refiil状态会将数据回填给cache，这样hit控制就能查找到这个了。但是性能会差一些
assign cs_eq_wait_accept_ns = cs_eq_wait_accept ?(i_flush?RIDLE:(i_hit_ctrl_ready?RIDLE:WaitAccept)) :ERROR;
assign cs_eq_flush_ns  = cs_eq_flush ?(i_flush?Flush:RIDLE):ERROR;

//计算next 状态
assign r_ns = cs_eq_ridle_ns | cs_eq_access_mem_ns | cs_eq_refill_ns|cs_eq_wait_accept_ns|cs_eq_flush_ns;

//主状态转移
    always @(posedge clk)begin
       if(~rst_n)begin
           r_cs <= RIDLE;
       end else begin
           r_cs <= r_ns;
       end
    end
  
//**********************动作执行***********************************//

assign save_not_hit_addr_en = cs_eq_ridle &i_not_hit_req;
//缓存hit状态机发过来的数据
Reg  #(
   AddrLen
 ) RegItem(
    .clk  (clk)    ,
    .rst_n  (rst_n)  ,
    .init_data({AddrLen{1'b0}}),
    .en  (save_not_hit_addr_en),
    .din   (i_not_hit_addr)   ,
    .dout (not_hit_addr) 
);

//缓存switcher写入数据
//只要switcher来了数据就接收，但是用不用是另外的事情
assign save_miss_return_data_en = cs_eq_refill&i_refill_line_data_valid;
                                   
Reg #(CacheLineDataLen) ReturnDataReg(
    .clk    (clk)    ,
    .rst_n  (rst_n)  ,
    .init_data({CacheLineDataLen{1'b0}}),
    .en     (save_miss_return_data_en),
    .din    (i_refill_line_data)   ,
    .dout   (return_data) 
);


//生成替换wayid
Rand  #(
    CacheWayNum
 )Rand_Way(
    .clk   (clk)     ,
    .rst_n (rst_n)   ,
    .rand_o(o_refill_way_id)
       
);

//接收hitCtrl状态机发过来的notHit处理请求
assign o_ready   = cs_eq_ridle;//只有当前是ridle状态时候才能接收


//cache协议和外部协议转接桥发请求
//读地址通道
assign o_ra_en   = cs_eq_access_mem&~i_flush;
assign o_ra_addr = not_hit_addr;

//接收数据通道
assign o_accept_refill_data_ready    = cs_eq_refill|cs_eq_flush;

//重填写cache
assign o_refill_en    = cs_eq_refill & i_refill_line_data_valid&~i_flush;
assign o_refill_addr  = not_hit_addr;
assign o_refill_data  = i_refill_line_data;

//返回给cache hit 状态机器
assign o_handled_miss  =  cs_eq_wait_accept&~i_flush;
assign o_miss_data     = return_data;


    
endmodule
