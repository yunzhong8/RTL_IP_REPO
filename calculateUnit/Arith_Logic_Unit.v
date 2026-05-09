/*
*作者：zzq
*创建时间：2023-03-31
*email:3486829357@qq.com
*github:i_yunzhong8
*输入：
*输出：
*模块功能：
*实现 rh,rl = i_x op i_y的运算器
*/
/*************\
bug:
\*************/
`include "DefineAluOp.vh"
module Arith_Logic_Unit#(
    parameter OperandLen=32,
    parameter OpLen=3
    )(
    input  wire  clk      ,
    input  wire  rst_n    ,

    input  wire  i_valid,
    input  wire  i_flush,
    input  wire  [OperandLen-1:0] i_x       ,   // 源操作数i_x, 不一定是rs的值, 需进一步确定 (如 sll, srl, sra)
    input  wire  [OperandLen-1: 0] i_y       ,   // 源操作数i_y, 不一定是rt的值, 需进一步确定 (如 I型指令)
    input  wire  [OpLen-1: 0] i_aluop   ,   // alu op
    output wire  o_ready,
    output wire  [OperandLen-1: 0] o_alu_rl,            // 运算结果 result
    output wire  [OperandLen-1:0]  o_alu_rh

);
/***************************************input variable define(输入变量定义)**************************************/

/***************************************output variable define(输出变量定义)**************************************/

/***************************************parameter define(常量定义)**************************************/

/***************************************inner variable define(内部变量定义)**************************************/
reg [OperandLen-1:0] rl;
reg [OperandLen-1:0] rh;
reg mul_req_valid;
reg div_req_valid;
reg complex_running;
reg complex_flush_reg;
reg [OpLen-1:0] complex_aluop;
reg [OperandLen-1:0] complex_x;
reg [OperandLen-1:0] complex_y;

wire is_mul_op;
wire is_div_op;
wire is_complex_op;
wire mul_ready;
wire mul_accept;
wire [63:0] mul_result;
wire div_ready;
wire [31:0] div_quotient;
wire [31:0] div_remainder;
wire div_signed;
wire complex_ready;
wire div_running;
wire mul_running;
wire [OpLen-1:0] calc_aluop;
wire complex_rst_n;
wire complex_inner_rst_n;
/****************************************input decode(输入解码)***************************************/
localparam ShamtLen=$clog2(OperandLen);

assign is_mul_op = (i_aluop==`MulAluOp)|(i_aluop==`MulhAluOp)|
                   (i_aluop==`MuluAluOp)|(i_aluop==`MulhuAluOp);
assign is_div_op = (i_aluop==`DivAluOp)|(i_aluop==`ModAluOp)|
                   (i_aluop==`DivuAluOp)|(i_aluop==`ModuAluOp);
assign is_complex_op = is_mul_op|is_div_op;
assign div_signed = (complex_aluop==`DivAluOp)|(complex_aluop==`ModAluOp);
assign mul_running = complex_running&((complex_aluop==`MulAluOp)|(complex_aluop==`MulhAluOp)|
                                      (complex_aluop==`MuluAluOp)|(complex_aluop==`MulhuAluOp));
assign div_running = complex_running&((complex_aluop==`DivAluOp)|(complex_aluop==`ModAluOp)|
                                      (complex_aluop==`DivuAluOp)|(complex_aluop==`ModuAluOp));
assign complex_ready = (mul_running&mul_ready)|(div_running&div_ready);
assign calc_aluop = complex_running ? complex_aluop : i_aluop;
assign complex_rst_n = rst_n;
assign complex_inner_rst_n = rst_n&(~complex_flush_reg);
/****************************************output code(输出解码)***************************************/
assign {o_alu_rh,o_alu_rl}={rh,rl};
assign o_ready = complex_running ? complex_ready : (~is_complex_op);
/*******************************complete logical function (逻辑功能实现)*******************************/
wallace_mul_cycle wallace_mul_cycle_item(
    .clk(clk),
    .rst_n(complex_inner_rst_n),
    .i_valid(mul_req_valid),
    .o_accept(mul_accept),
    .i_sign((complex_aluop==`MulAluOp)|(complex_aluop==`MulhAluOp)),
    .i_x(complex_x),
    .i_y(complex_y),
    .o_ready(mul_ready),
    .o_result(mul_result)
);

Div #(OperandLen) Div_item(
    .clk(clk),
    .rst_n(complex_inner_rst_n),
    .div_en_i(div_req_valid),
    .div_signed_i(div_signed),
    .divisor_i(complex_y),
    .dividend_i(complex_x),
    .quotient_o(div_quotient),
    .remainder_o(div_remainder),
    .finished_o(div_ready)
);

always @(posedge clk)begin
    if(~complex_rst_n)begin
        mul_req_valid <= 1'b0;
        div_req_valid <= 1'b0;
        complex_running <= 1'b0;
        complex_flush_reg <= 1'b0;
        complex_aluop <= {OpLen{1'b0}};
        complex_x <= {OperandLen{1'b0}};
        complex_y <= {OperandLen{1'b0}};
    end else begin
        complex_flush_reg <= i_flush;
        mul_req_valid <= 1'b0;
        div_req_valid <= 1'b0;
        if(complex_flush_reg)begin
            complex_running <= 1'b0;
        end else if(i_valid&is_complex_op&(~complex_running))begin
            complex_running <= 1'b1;
            complex_aluop <= i_aluop;
            complex_x <= i_x;
            complex_y <= i_y;
            mul_req_valid <= is_mul_op;
            div_req_valid <= is_div_op;
        end else if(complex_ready)begin
            complex_running <= 1'b0;
        end
    end
end

always @(*)begin
    case(calc_aluop)
        `SllAluOp: {rh,rl} = (i_x << i_y[ShamtLen-1:0]);                     // 0sll, sllv
        `SrlAluOp: {rh,rl} = (i_x >> i_y[ShamtLen-1:0]);                     // 1srl, srlv
        `SraAluOp: {rh,rl} = ($signed(i_x) >>> i_y[ShamtLen-1:0]);           // 2sra, srav

        `AddAluOp: {rh,rl} = i_x + i_y;                             // 3add发生溢出，默认将进位删除了，只保留32位，而不是多出一位33位
        `SubAluOp: {rh,rl} = i_x - i_y;                             // 4sub

        `AndAluOp: {rh,rl}   =  (i_x & i_y);                          // 5and
        `OrAluOp : {rh,rl}   =  (i_x | i_y);                          // 6or
        `XorAluOp: {rh,rl}   =  (i_x ^ i_y);                          // 7i_xor
        `NorAluOp: {rh,rl}   = ~(i_x | i_y);                          // 8nor

        `SltAluOp : {rh,rl}  = ($signed(i_x) < $signed(i_y))? 1 : 0; //9slt
        `SltuAluOp: {rh,rl}  = (i_x < i_y)? 1 : 0;                   //10sltu

        `LuiAluOp: begin
            rl = {i_y[19:0], 12'h000};
            rh = {OperandLen{1'b0}};
        end
        `MulAluOp:  {rh,rl}  = mul_result;
        `MulhAluOp: begin
            rl = mul_result[63:32];
            rh = {OperandLen{1'b0}};
        end
        `MuluAluOp: {rh,rl}  = mul_result;
        `MulhuAluOp: begin
            rl = mul_result[63:32];
            rh = {OperandLen{1'b0}};
        end

        `DivAluOp: begin
            rl = div_quotient;
            rh = {OperandLen{1'b0}};
        end
        `ModAluOp: begin
            rl = div_remainder;
            rh = {OperandLen{1'b0}};
        end
        `DivuAluOp: begin
            rl = div_quotient;
            rh = {OperandLen{1'b0}};
        end
        `ModuAluOp: begin
            rl = div_remainder;
            rh = {OperandLen{1'b0}};
        end
        `PcAddAluOp: begin
            rl = i_x + {i_y[19:0], 12'h000};
            rh = {OperandLen{1'b0}};
        end
        default:    {rh,rl} = 0;
    endcase
end
endmodule
