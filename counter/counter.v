/*
*作者：zzq
*创建时间：2025-01-27
*email:3486829357@qq.com
*github:yunzhong8
*输入：
*输出：
*模块功能：
* 复位和清理的时候将值复位到初始值，ce表示增加一个数据
*/
/*************\
bug:
\*************/
//`include xxx.h
/*
计数到0，1，2，Num-1
counter  #(
    parameter Num=3
 )counter(
    .clk ()     ,
    .rst_n()    ,

    .i_ce(),
    .i_en(),
    .o_count()
       
);

*/
module counter  #(
    parameter Num=3
 )(
    input  wire  clk      ,
    input  wire  rst_n    ,

    input  wire i_ce,
    input  wire i_en,
    output wire [$clog2(Num)-1:0] o_count
       
);

/***************************************input variable define(输入变量定义)**************************************/

/***************************************output variable define(输出变量定义)**************************************/

/***************************************parameter define(常量定义)**************************************/
localparam MaxNum =Num -1;
localparam CounterDataLen = $clog2(Num);
localparam ZeroWord = {CounterDataLen{1'b0}};
/***************************************inner variable define(内部变量定义)**************************************/
reg [$clog2(Num)-1:0]counter;
/****************************************input decode(输入解码)***************************************/


/****************************************output code(输出解码)***************************************/

/*******************************complete logical function (逻辑功能实现)*******************************/
always @(posedge clk)begin
    if(~rst_n|i_ce)begin
        counter <= ZeroWord;
    end else if(i_en)begin
        if(counter== MaxNum)begin
            counter <= ZeroWord;
        end else begin
            counter <= counter +1;
        end
    end else begin
        counter <= counter;
    end
end
assign o_count = counter;
     
    
endmodule
