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
CacheNotHitStateCtrl(
    parameter XLen=32,
    parameter CacheIndexLen = 8,
    parameter CacheLineDataLen=128,
    parameter CacheWayNum=2
 )CacheNotHitStateCtrlITEM(
    .clk      (),
    .rst_n    (),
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

    //将替换数据返给HitState和CacheTable
    .o_handled_miss (),
    .o_refill_addr  (),
    .o_refill_data  ()
       
);

*/
module CacheNotHitStateCtrl #(
    parameter CacheLineDataLen=128,
    parameter CacheWayNum=2,
    parameter AddrLen=32
 )(
    input  wire  clk      ,
    input  wire  rst_n    ,

    //告诉hitcheck状态机可以接收你的请求
    output wire o_ready,
    input  wire i_not_hit_req,//请求处理nothit
    input  wire [AddrLen-1:0]i_not_hit_addr,

    //读地址接收
    output wire o_ra_en,
    output wire [AddrLen-1:0]o_ra_addr,
    input  wire  i_ra_ready,

    //从外部获取到的重填数据
    output wire o_rd_ready,
    input wire i_refill_line_data_valid,//表示输入重填的数据有效
    input wire [CacheLineDataLen-1:0]i_refill_line_data,//从存储器或者下级Cache中获取到的数据

    //将替换数据返给HitState和CacheTable
    output wire  o_handled_miss,
    output wire  [$clog2(CacheWayNum)-1:0]o_refill_way_id,
    output wire  [AddrLen-1:0] o_refill_addr,
    output wire  [CacheLineDataLen-1:0] o_refill_data
       
);

/***************************************input variable define(输入变量定义)**************************************/

/***************************************output variable define(输出变量定义)**************************************/

/***************************************parameter define(常量定义)**************************************/
  localparam STATE_VALUE_LEN    = 3;
  localparam ERROR              = 3'b000;
  localparam RIDLE              = 3'b001; //接收到hit处理的触发信息，则保存访问地址（写回数据），然后切换到发送状态
  localparam ACCESS_MEM         = 3'b010;//获取到要写入的数据
  localparam REFILL             = 3'b100;//将数据回填到cacheTable，并且将数据传给Hit状态机


 
/***************************************inner variable define(内部变量定义)**************************************/
  //记录当前是状态
  wire cs_eq_ridle;
  wire cs_eq_access_mem;
  wire cs_eq_refill;

  
  //每个状态的next状态
  wire [STATE_VALUE_LEN-1:0]cs_eq_ridle_ns;
  wire [STATE_VALUE_LEN-1:0]cs_eq_access_mem_ns;
  wire [STATE_VALUE_LEN-1:0]cs_eq_refill_ns;


  reg [STATE_VALUE_LEN-1:0]r_cs;
  reg [STATE_VALUE_LEN-1:0]r_ns;//记录状态

  //缓存数据
  wire save_not_hit_addr_en;
  wire [AddrLen-1:0]not_hit_addr;

/****************************************input decode(输入解码)***************************************/


/****************************************output code(输出解码)***************************************/

/*******************************complete logical function (逻辑功能实现)*******************************/

//计算当前是什么状态
assign cs_eq_ridle      = r_cs== RIDLE;
assign cs_eq_access_mem = r_cs== ACCESS_MEM;
assign cs_eq_refill     = r_cs== REFILL;

//计算next 状态
always @(*)begin
    case(r_cs)
        RIDLE:begin
            r_ns = i_not_hit_req ? ACCESS_MEM:RIDLE;
        end
        ACCESS_MEM:begin
            r_ns = i_ra_ready ? REFILL:ACCESS_MEM;
        end
        REFILL:begin
            r_ns = i_refill_line_data_valid ? RIDLE:REFILL;
        end
        default:begin
            r_ns = RIDLE;
        end
    endcase
end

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
    .init_data(0),
    .en  (save_not_hit_addr_en),
    .din   (i_not_hit_addr)   ,
    .dout (not_hit_addr) 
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
assign o_ra_en   = cs_eq_access_mem;
assign o_ra_addr = not_hit_addr;

//接收到外部数据然后重填写cache
assign o_rd_ready     = cs_eq_refill;
assign o_handled_miss = cs_eq_refill & i_refill_line_data_valid;
assign o_refill_addr  = not_hit_addr;
assign o_refill_data  = i_refill_line_data;


    
endmodule
