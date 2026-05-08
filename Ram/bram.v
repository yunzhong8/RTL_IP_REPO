/*
*作者：zzq
*创建时间：2025-01-27
*email:3486829357@qq.com
*github:yunzhong8
*输入：
*输出：
*模块功能：
* 这是一个时许逻辑读，时序逻辑写，双端口bram
*/
/*************\
bug:
\*************/
//`include xxx.h

module bram  #(
    parameter DataElemLen=128,
    parameter DataDepth=128
 )(
    input  wire  clk      ,
    input  wire  rst_n    ,

    //写端口
    input wire i_we,
    input wire [$clog2(DataDepth)-1:0]i_waddr ,
    input wire [DataElemLen-1:0] i_wdata,

    //读端口
    input wire i_re,
    input wire [$clog2(DataDepth)-1:0]i_raddr ,
    output wire [DataElemLen-1:0] o_rdata
       
);

/***************************************input variable define(输入变量定义)**************************************/

/***************************************output variable define(输出变量定义)**************************************/

/***************************************parameter define(常量定义)**************************************/
localparam ZeroWord = {DataElemLen{1'b0}};
/***************************************inner variable define(内部变量定义)**************************************/
reg[DataElemLen-1:0] ram [DataDepth-1:0];
reg [DataElemLen-1:0] rdata_reg;
wire wr_conflict = i_re &i_we &(i_waddr==i_raddr);
/****************************************input decode(输入解码)***************************************/


/****************************************output code(输出解码)***************************************/

/*******************************complete logical function (逻辑功能实现)*******************************/

//读逻辑
always @(posedge clk)begin
    if(i_we)begin
        ram[i_waddr] <= i_wdata;
    end 
end


// 写逻辑
always @(posedge clk)begin
    if( ~rst_n)begin
        rdata_reg <= ZeroWord;
    end if(wr_conflict)begin
        rdata_reg <= i_wdata;
    end else if(i_re)begin
        rdata_reg <= ram[i_raddr];
    end else begin
        rdata_reg <= ZeroWord;
    end
end

assign o_rdata = rdata_reg;
    
endmodule
