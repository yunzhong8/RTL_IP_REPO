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
/*
Reg  #(
    parameter DataLen=128
 ) RegItem(
    .clk  ()    ,
    .rst_n  ()  ,
    .init_data(),
    .en  (),
    .din   ()   ,
    .dout () ,     
);

*/
module Reg  #(
    parameter DataLen=128
 )(
    input  wire  clk      ,
    input  wire  rst_n    ,
    input  wire [DataLen-1:0] init_data     ,
    input  wire  en,
    input  wire [DataLen-1:0] din      ,
    output reg  [DataLen-1:0]dout  
       
);

/***************************************input variable define(输入变量定义)**************************************/

/***************************************output variable define(输出变量定义)**************************************/

/***************************************parameter define(常量定义)**************************************/
localparam ZeroWord = {DataLen{1'b0}};
/***************************************inner variable define(内部变量定义)**************************************/

/****************************************input decode(输入解码)***************************************/


/****************************************output code(输出解码)***************************************/

/*******************************complete logical function (逻辑功能实现)*******************************/
always@(posedge clk)begin
    if(~rst_n)begin
        dout <= init_data;
    end else if (en)begin
        dout <= din;
    end
end

     
    
endmodule
