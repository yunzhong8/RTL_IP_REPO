/*
*作者：zzq
*创建时间：2025-01-27
*email:3486829357@qq.com
*github:yunzhong8
*输入：
*输出：
*模块功能：
* 
*/
/*************\
bug:
\*************/
//`include xxx.h
/*
Rand  #(
    parameter CacheWayNum=2
 )Rand_Way(
    .clk   ()   ,
    .rst_n ()   ,
    .rand  ()
       
);

*/
module Rand  #(
    parameter CacheWayNum=2
 )(
    input  wire  clk      ,
    input  wire  rst_n    ,
    output wire  [$clog2(CacheWayNum)-1:0] rand_o
       
);

/***************************************input variable define(输入变量定义)**************************************/

/***************************************output variable define(输出变量定义)**************************************/

/***************************************parameter define(常量定义)**************************************/
localparam CacheWayNumDataLen = $clog2(CacheWayNum);
localparam ZeroWord = {CacheWayNumDataLen{1'b0}};
/***************************************inner variable define(内部变量定义)**************************************/

/****************************************input decode(输入解码)***************************************/


/****************************************output code(输出解码)***************************************/

/*******************************complete logical function (逻辑功能实现)*******************************/

  //随机way_id产生器
  reg [CacheWayNumDataLen-1:0] rand_count;

    always @(posedge clk)begin
       if( rst_n == 1'b0)begin
          rand_count <= ZeroWord;
       end else begin
          rand_count <= rand_count +1;
       end
    end
     
    assign rand_o = rand_count;
endmodule
