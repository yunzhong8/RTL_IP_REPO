`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2023/05/19 18:25:18
// Design Name: 
// Module Name: cache_table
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
/*
module cache_table#(
    parameter CacheWayNum = 2,//表示使用多少路，2表示使用2路
    parameter XLen = 32,//一条指令的宽度
    parameter CacheLineDepth =256 ,//cache由多少个cache line，即cache的深度
    parameter CacheLineDataLen = 128 ,//cache的每一个line的大小，128表示cache line是128bit
    parameter FetchInstSize = 1//取指令的尺度，单位是XLen
)(
.clk   ()          ,
.rst_n (),

i_re     (),//读写请求
i_raddr  (),//读地址
o_rdatas (),//读出数据   //(20+1+1+128)*2=300 
o_valids (),
o_rtags  (),

//写
i_we     (),
i_way    (),//写的wayid 001表示写入way_id=0，即有多少个way则这个变量有多少bit，因为写入只有一个way所以这个信号只可能有一个bit有效
i_waddr  (),//部分写和全写的地址
i_wtag   (),
i_wdata  () //部分写和全的写数据(发生部分写，则使用[31:1]位,[0]}

);

*/
//实现的是n路组相联,每次是将n路数据读出，默认大小是：ISA32,line保存4条指令，cache的大小是4kB
module cache_table#(
    parameter AccessUintLen=8,
    parameter CacheWayNum = 2,//表示使用多少路，2表示使用2路
    parameter XLen = 32,//一条指令的宽度
    parameter CacheLineDepth =256 ,//cache由多少个cache line，即cache的深度
    parameter CacheLineDataLen = 128 //cache的每一个line的大小，128表示cache line是128bit
)(
clk           ,
rst_n,

i_re         ,//读写请求
i_raddr     ,//读地址
o_rdatas,//读出数据   //(20+1+1+128)*2=300 
o_valids,
o_rtags,

//写
i_we,
i_way   ,//写的wayid 001表示写入way_id=0，即有多少个way则这个变量有多少bit，因为写入只有一个way所以这个信号只可能有一个bit有效
i_waddr    ,//部分写和全写的地址
i_wtag ,
i_wdata       //部分写和全的写数据(发生部分写，则使用[31:1]位,[0]}

    );
/***************************************constant(常量)**************************************/
  localparam IndexLen      = $clog2(CacheLineDepth);
  localparam OffsetLen     = $clog2(CacheLineDataLen/AccessUintLen);
  localparam TagLen        = XLen-IndexLen-OffsetLen;
  localparam IndexOffsetLen= $clog2(CacheLineDepth);
  localparam WayIdLen      = $clog2(CacheWayNum);
  genvar i;
/***************************************input variable define(输入变量定义)**************************************/
input                           clk           ;
input wire rst_n;

input  wire                     i_re         ;//读写请求
input  wire [IndexLen-1:0]  i_raddr     ;//读地址
output wire [CacheLineDataLen*CacheWayNum-1:0]  o_rdatas  ;//读出数据   //(20+1+1+128)*2=300 
output wire [CacheWayNum-1:0]o_valids;
output wire [ TagLen*CacheWayNum-1:0]o_rtags ;

//写
input wire  i_we;
input wire  [WayIdLen-1 :0]  i_way   ;//写的wayid 001表示写入way_id=0，即有多少个way则这个变量有多少bit，因为写入只有一个way所以这个信号只可能有一个bit有效
input wire  [IndexLen-1:0]  i_waddr    ;//部分写和全写的地址
input wire  [TagLen-1:0]i_wtag ;
input wire  [CacheLineDataLen-1:0]             i_wdata       ;//部分写和全的写数据(发生部分写，则使用[31:1]位,[0]}
    
  /***************************************inner variable define(内部变量定义)**************************************/    
 wire [CacheLineDataLen-1:0]             rdatas[CacheWayNum-1:0]    ;//读出数据   //(20+1+1+128)*2=300 
 wire [ TagLen-1:0] rtags[CacheWayNum-1:0] ;
 wire [CacheWayNum-1 :0]way_id_one_hot;

 /***************************************inner variable define(输出解码)**************************************/ 
  generate
    for (i = 0; i < CacheWayNum; i = i + 1) begin : transform_dia
      assign o_rdatas[(i+1)*CacheLineDataLen-1:i*CacheLineDataLen] = rdatas[i];
      assign o_rtags[(i+1)*TagLen-1:i*TagLen] = rtags[i];
    end
  endgenerate
 /***************************************inner variable define(逻辑实现)**************************************/

log2nDecoder #(
    CacheWayNum
)log2nDecoder_Item (
    .in(i_way),          // 输入 (二进制编码)
    .out(way_id_one_hot)          // 输出 (one-hot 编码)
);

    generate
        for (i = 0; i < CacheWayNum; i = i + 1) begin : way_item
            cache_way #( CacheLineDataLen,TagLen,CacheLineDepth  ) cache_way_item(
                    .clk     (clk)     ,
                    .rst_n   (rst_n)     ,

                    //读端口
                    .i_re     (i_re)     ,
                    .i_raddr  (i_raddr)   ,
                    .o_rtag   (rtags[i])  ,
                    .o_rdata  (rdatas[i]) , 
                    .o_valid  (o_valids[i]) ,

                    //写端口
                    .i_we     (i_we&way_id_one_hot[i]),
                    .i_waddr  (i_waddr)   ,//写地址
                    .i_wtag   (i_wtag ),
                    .i_wdata  (i_wdata )   //发生部分写，则使用[31:0]位
          );
        end
    endgenerate                                                                                                     
    
endmodule
