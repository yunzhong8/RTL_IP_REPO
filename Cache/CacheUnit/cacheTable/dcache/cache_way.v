`timescale 1ns / 1ps
/*
*作者：zzq
*创建时间：2026-05-08
*模块功能：DCache一路cache存储体
* 保存dirty、valid、tag和data。结构参考Icache/cacheWay，内部使用通用dram，不依赖data_bank/tagv_ram IP。
*/
/*************\
bug:
\*************/
module DCacheWay #(
    parameter CacheLineDataLen = 128,
    parameter TagLen = 20,
    parameter CacheLineDepth = 256
)(
    input  wire clk,
    input  wire rst_n,

    //读端口
    input  wire i_re,
    input  wire [$clog2(CacheLineDepth)-1:0] i_raddr,
    output wire [TagLen-1:0] o_rtag,
    output wire [CacheLineDataLen-1:0] o_rdata,
    output wire o_valid,
    output wire o_dirty,

    //写端口
    input  wire i_we,
    input  wire [$clog2(CacheLineDepth)-1:0] i_waddr,
    input  wire [TagLen-1:0] i_wtag,
    input  wire [CacheLineDataLen-1:0] i_wdata,
    input  wire i_wvalid,
    input  wire i_wdirty
);

/***************************************inner variable define(内部变量定义)**************************************/
wire [TagLen+2-1:0] tag_info_wdata;
wire [TagLen+2-1:0] tag_info_rdata;

/*******************************complete logical function (逻辑功能实现)*******************************/
assign tag_info_wdata = {i_wdirty,i_wvalid,i_wtag};
assign {o_dirty,o_valid,o_rtag} = tag_info_rdata;

		dram #(
		    TagLen+2,
		    CacheLineDepth,
		    0,
		    1
		)TagInfoBankItem(
    .clk(clk),
    .rst_n(rst_n),
    .i_init_data({(TagLen+2){1'b0}}),
    .i_we(i_we),
    .i_waddr(i_waddr),
    .i_wdata(tag_info_wdata),
    .i_re(i_re),
    .i_raddr(i_raddr),
    .o_rdata(tag_info_rdata)
);

		dram #(
		    CacheLineDataLen,
		    CacheLineDepth,
		    0,
		    0
		)DataBankItem(
    .clk(clk),
    .rst_n(rst_n),
    .i_init_data({CacheLineDataLen{1'b0}}),
    .i_we(i_we),
    .i_waddr(i_waddr),
    .i_wdata(i_wdata),
    .i_re(i_re),
    .i_raddr(i_raddr),
    .o_rdata(o_rdata)
);

endmodule
