
//`include xxx.h
module CacheNotHitCtrl #(
    parameter XLen=32,
    parameter CacheIndexLen = 8,
    parameter CacheLineDataLen=128,
    parameter CacheWayNum=2
 )(
    input  wire  clk      ,
    input  wire  rst_n    ,

    //从外部获取到的重填数据
    input wire i_refill_line_data_valid,//表示输入重填的数据有效
    input wire [CacheLineDataLen-1:0]i_refill_line_data,//从存储器或者下级Cache中获取到的数据

    //将替换数据返给HitState和CacheTable
    output wire  o_handled_miss,
    output wire  [CacheLineLen-1:0] o_replace_addr,
    output wire  [CacheLineLen-1:0] o_replace_data,
       
);

/***************************************input variable define(输入变量定义)**************************************/

/***************************************output variable define(输出变量定义)**************************************/

/***************************************parameter define(常量定义)**************************************/
  localparam RIDLE              = 2'b00; //接收到hit处理的触发信息，则保存访问地址（写回数据），然后切换到发送状态
  localparam GET_DATA           = 2'b01;//获取到要写入的数据
  localparam REFILL             = 2'b01;//将数据回填到cacheTable，并且将数据传给Hit状态机
//   localparam       = 2'b10;//将写入数据发给hitStateCtrl状态机，并且告诉数据完成
  localparam STATE_VALUE_LEN = 2;
/***************************************inner variable define(内部变量定义)**************************************/
  //记录当前是状态
  wire cs_eq_ridle;
  wire cs_eq_get_data;
  wire cs_eq_refill;
  //每个状态的next状态
  wire cs_eq_ridle_ns;
  wire cs_eq_get_data_ns;
  wire cs_eq_refill_ns;

  wire [STATE_VALUE_LEN-1:0]r_cs,r_ns;//记录状态

/****************************************input decode(输入解码)***************************************/


/****************************************output code(输出解码)***************************************/

/*******************************complete logical function (逻辑功能实现)*******************************/

//计算当前是什么状态
assign cs_eq_ridle    = r_cs== RIDLE;
assign cs_eq_get_data = r_cs== GET_DATA;
assign cs_eq_refill   = r_cs== REFILL;

//计算不同状态下的next状态
assign cs_eq_ridle_ns            = i_re ? READ:RIDLE;
assign cs_eq_get_data_ns         =      ? REFILL:GET_DATA;
assign cs_eq_refill_ns           = i_handled_miss ? HANDLE_NO_HIT : RIDLE;

//计算next 状态
assign r_ns = 

//主状态转移
    always @(posedge clk)begin
       if(~rst_n)begin
           r_cs <= RIDLE;
       end else begin
           r_cs <= r_ns;
       end
//
     
    
endmodule
