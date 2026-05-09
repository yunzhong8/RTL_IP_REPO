`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2023/05/19 18:27:27
// Design Name: 
// Module Name: cache_way
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////
//g功能：1组1×256的D,1组{1,20}*256的tagb,4组32*256的data
//offset[3:2]相同的不能同时读写
//offset[3:2]不同的可以同时读写
//路大小:4KB
//这是单端口读写,所以应该设在读优先,因为不存在读写同时(对一个ip核是不会存在又读又写)
//双端口读写,需要设在写优先
//不同域的读写时机我没有分析清楚导致错误,cache的tag域在部分写的也是要写的
/*
cache_way(
.clk     ()     ,
.rst_n   ()     ,

//读端口
.i_re     ()     ,
.i_raddr  ()   ,
.o_rtag   ()  ,
.o_rdata  () , 
.o_valid  () ,

//写端口
.i_we     (),
.i_waddr  ()   ,//写地址
.i_wtag   (),
.i_wdata  ()   //发生部分写，则使用[31:0]位
);


*/
module cache_way#(
    parameter CacheLineDataLen = 128  ,
    parameter TagLen=20,
    parameter CacheLineDepth =256 
    
)(
clk          ,
rst_n        ,

//读端口
i_re         ,
i_raddr    ,
o_rtag ,
o_rdata      , 
o_valid,

//写端口
i_we,
i_waddr     ,//写地址
i_wtag ,
i_wdata     //发生部分写，则使用[31:0]位
                                                
    );
   /***************************************constant(常量)**************************************/
  localparam AddrLen = $clog2(CacheLineDepth);
  /***************************************input variable define(输入变量定义)**************************************/
input     wire                      clk          ;
input     wire                      rst_n        ;
//读端口
input  wire                     i_re         ;
input  wire [AddrLen-1:0]  i_raddr    ;
output wire [TagLen-1:0]o_rtag ;
output wire [CacheLineDataLen-1:0]             o_rdata      ;
output wire o_valid;

//写端口
input wire   i_we;
input wire  [AddrLen-1:0]  i_waddr     ;//写地址
input wire  [TagLen-1:0]i_wtag ;
input wire  [CacheLineDataLen-1:0]             i_wdata    ;//发生部分写，则使用[31:0]位
  /***************************************output variable define(输出变量定义)**************************************/ 

  /***************************************inner variable define(内部变量定义)**************************************/ 
  reg v_reg[CacheLineDepth-1:0];  
                                                                                                                                                                                                            
  /***************************************inner variable define(输入解码)**************************************/   

  /***************************************inner variable define(输出解码)**************************************/ 

 /***************************************inner variable define(逻辑实现)**************************************/  

 //valid初始化
   integer i;
    initial begin
        for(i=0;i<CacheLineDepth;i=i+1) v_reg[i] = 0;   // 仿真使用，因为仿真中未初始化的reg初值为X (其实可综合)
    end

    
  //valid数据往位(只要发生store则写入1,否则保持原值,部分写和全写都可能是store请求)
  //读
  always @(posedge clk)begin
    if(i_we)begin
        v_reg[i_waddr]<= 1'b1;
    end
  end

  assign o_valid = v_reg[i_raddr];
  
  
  
//tagv只有在全写模式才会进行写
dram #(
    TagLen,
    CacheLineDepth
)TagBankItem(
    //时序
    .clk ( clk)    ,
    .rst_n (rst_n)  ,
    .i_init_data({TagLen{1'b0}}),

    //写端口
    .i_we(i_we),
    .i_waddr(i_waddr) ,
    .i_wdata(i_wtag),

    //读端口
    .i_re(i_re),
    .i_raddr(i_raddr) ,
    .o_rdata(o_rtag)
);
    
  
    
//数据域    
 dram #(
    CacheLineDataLen,
    CacheLineDepth
 )DataBankItem(
    //时序
    .clk ( clk)    ,
    .rst_n (rst_n)  ,
    .i_init_data({CacheLineDataLen{1'b0}}),

    //写端口
    .i_we(i_we),
    .i_waddr(i_waddr) ,
    .i_wdata(i_wdata),

    //读端口
    .i_re(i_re),
    .i_raddr(i_raddr) ,
    .o_rdata(o_rdata)
);
                                                       
                                                                    
                                                                                    
endmodule          
