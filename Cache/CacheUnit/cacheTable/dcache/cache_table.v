`timescale 1ns / 1ps
/*
*作者：zzq
*创建时间：2026-05-08
*模块功能：DCache通用cache table
* n路组相联，每次读出所有way的tag/data/valid/dirty；写入一个way的一整条cache line。
*/
/*************\
bug:
\*************/
module DCacheTable #(
    parameter AccessUintLen = 8,
    parameter CacheWayNum = 2,
    parameter XLen = 32,
    parameter CacheLineDepth = 256,
    parameter CacheLineDataLen = 128
)(
    input  wire clk,
    input  wire rst_n,

    //读
    input  wire i_re,
    input  wire [$clog2(CacheLineDepth)-1:0] i_raddr,
    output wire [CacheLineDataLen*CacheWayNum-1:0] o_rdatas,
    output wire [CacheWayNum-1:0] o_valids,
    output wire [CacheWayNum-1:0] o_dirtys,
    output wire [(XLen-$clog2(CacheLineDepth)-$clog2(CacheLineDataLen/AccessUintLen))*CacheWayNum-1:0] o_rtags,

    //写
    input  wire i_we,
    input  wire [$clog2(CacheWayNum)-1:0] i_way,
    input  wire [$clog2(CacheLineDepth)-1:0] i_waddr,
    input  wire [XLen-$clog2(CacheLineDepth)-$clog2(CacheLineDataLen/AccessUintLen)-1:0] i_wtag,
    input  wire [CacheLineDataLen-1:0] i_wdata,
    input  wire i_wvalid,
    input  wire i_wdirty
);

/***************************************constant(常量)**************************************/
localparam OffsetLen = $clog2(CacheLineDataLen/AccessUintLen);
localparam TagLen = XLen-$clog2(CacheLineDepth)-OffsetLen;
genvar i;

/***************************************inner variable define(内部变量定义)**************************************/
wire [CacheLineDataLen-1:0] rdatas[CacheWayNum-1:0];
wire [TagLen-1:0] rtags[CacheWayNum-1:0];
wire [CacheWayNum-1:0] way_id_one_hot;

/***************************************output code(输出解码)**************************************/
generate
    for(i=0;i<CacheWayNum;i=i+1)begin:TransformDataGenerate
        assign o_rdatas[(i+1)*CacheLineDataLen-1:i*CacheLineDataLen] = rdatas[i];
        assign o_rtags[(i+1)*TagLen-1:i*TagLen] = rtags[i];
    end
endgenerate

/*******************************complete logical function (逻辑功能实现)*******************************/
log2nDecoder #(
    CacheWayNum
)log2nDecoder_Item(
    .in(i_way),
    .out(way_id_one_hot)
);

generate
    for(i=0;i<CacheWayNum;i=i+1)begin:WayGenerate
        DCacheWay #(
            CacheLineDataLen,
            TagLen,
            CacheLineDepth
        )DCacheWay_Item(
            .clk(clk),
            .rst_n(rst_n),
            .i_re(i_re),
            .i_raddr(i_raddr),
            .o_rtag(rtags[i]),
            .o_rdata(rdatas[i]),
            .o_valid(o_valids[i]),
            .o_dirty(o_dirtys[i]),
            .i_we(i_we&way_id_one_hot[i]),
            .i_waddr(i_waddr),
            .i_wtag(i_wtag),
            .i_wdata(i_wdata),
            .i_wvalid(i_wvalid),
            .i_wdirty(i_wdirty)
        );
    end
endgenerate

endmodule
