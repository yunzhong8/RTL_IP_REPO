/*
*作者：zzq
*创建时间：2025-01-27
*email:3486829357@qq.com
*github:yunzhong8
*输入：
*输出：
*模块功能：
* 这是一个组合逻辑读，时序逻辑写，双端口dram
*/
/*************\
bug:
\*************/
//`include xxx.h
/*
dram #(,)dramItem(
    //时序
    .clk ()    ,
    .rst_n ()  ,

    //写端口
    .i_we(),
    .i_waddr() ,
    .i_wdata(),

    //读端口
    .i_re(),
    .i_raddr() ,
    .o_rdata()
);
*/
module dram  #(
	    parameter DataElemLen=128,
	    parameter DataDepth=128,
	    parameter WriteForward=1,
	    parameter ResetRam=1
	 )(
    input  wire  clk      ,
    input  wire  rst_n    ,
    input  wire  [DataElemLen-1:0]i_init_data,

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
/****************************************input decode(输入解码)***************************************/
integer i;

/****************************************output code(输出解码)***************************************/

/*******************************complete logical function (逻辑功能实现)*******************************/

generate
    if(ResetRam)begin:ResetRamGenerate
        always @(posedge clk)begin
            if(~rst_n)begin
                for( i=0;i<DataDepth;i=i+1)begin
                    ram[i] <= i_init_data;
                end
            end else begin
                if(i_we)begin
                    ram[i_waddr] <= i_wdata;
                end 
            end
        end
    end else begin:NoResetRamGenerate
        always @(posedge clk)begin
            if(i_we)begin
                ram[i_waddr] <= i_wdata;
            end 
        end
    end
endgenerate

	assign o_rdata = ~rst_n?ZeroWord:(
	                            i_re ?(
	                                    (WriteForward&&i_we&&(i_raddr==i_waddr)) ? i_wdata:ram[i_raddr]
	                                   ):ZeroWord
	                        );
    
endmodule
