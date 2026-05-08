/*
*作者：zzq
*创建时间：2023-03-31
*email:3486829357@qq.com
*github:i_yunzhong8
*输入：
*输出：
*模块功能：
*实现 rh,rl = i_x op i_y的运算器，这是一个组合逻辑
*/
/*************\
bug:
\*************/
`include "DefineAluOp.vh"
module Arith_Logic_Unit#(
    parameter OperandLen=32,
    parameter OpLen=3
    )(
    input  wire  [OperandLen-1:0] i_x       ,   // 源操作数i_x, 不一定是rs的值, 需进一步确定 (如 sll, srl, sra)
    input  wire  [OperandLen-1: 0] i_y       ,   // 源操作数i_y, 不一定是rt的值, 需进一步确定 (如 I型指令)
    input  wire  [OpLen-1: 0] i_aluop   ,   // alu op
    output wire  [OperandLen-1: 0] o_alu_rl,            // 运算结果 result
    output wire  [OperandLen-1:0]  o_alu_rh

);
/***************************************input variable define(输入变量定义)**************************************/

/***************************************output variable define(输出变量定义)**************************************/

/***************************************parameter define(常量定义)**************************************/

/***************************************inner variable define(内部变量定义)**************************************/
reg [OperandLen-1:0] rl;
reg [OperandLen-1:0] rh;
/****************************************input decode(输入解码)***************************************/
parameter ShamtLen=$clog2(OperandLen);

/****************************************output code(输出解码)***************************************/
assign {o_alu_rh,o_alu_rl}={rh,rl};
/*******************************complete logical function (逻辑功能实现)*******************************/
    always @(*)begin                // 本写法最简单明了 (还可优化，加减比较都可通过加法器解决)
        case(i_aluop)
            `SllAluOp: {rh,rl} = (i_x << i_y[ShamtLen-1:0]);                     // 0sll, sllv
            `SrlAluOp: {rh,rl} = (i_x >> i_y[ShamtLen-1:0]);                     // 1srl, srlv
            `SraAluOp: {rh,rl} = ($signed(i_x) >>> i_y[ShamtLen-1:0]);           // 2sra, srav   
            // (verilog变量默认无符号数, $signed()强制转换为有符号数, ">>>"算术右移运算符)
            
            `AddAluOp: {rh,rl} = i_x + i_y;                             // 3add发生溢出，默认将进位删除了，只保留32位，而不是多出一位33位
            `SubAluOp: {rh,rl} = i_x - i_y;                             // 4sub

            `AndAluOp: {rh,rl}   =  (i_x & i_y);                          // 5and
            `OrAluOp : {rh,rl}   =  (i_x | i_y);                          // 6or
            `XorAluOp: {rh,rl}   =  (i_x ^ i_y);                          // 7i_xor
            `NorAluOp: {rh,rl}   = ~(i_x | i_y);                          // 8nor

            `SltAluOp : {rh,rl}  = ($signed(i_x) < $signed(i_y))? 1 : 0; //9slt
            `SltuAluOp: {rh,rl}  = (i_x < i_y)? 1 : 0;                   //10sltu

            `LuiAluOp:  {rh,rl}  = {i_y[19:0], 12'h0000};               //11 lui
            `MulAluOp:  {rh,rl}  = $signed(i_x)*$signed(i_y);  //mul
            `MulhAluOp: begin
                {rh,rl} = $signed(i_x)*$signed(i_y);
                rl = rh;
                rh = {OperandLen{1'b0}};
            end
            `MuluAluOp: {rh,rl}  = $unsigned(i_x) * $unsigned(i_y);
            `MulhuAluOp: begin
                {rh,rl} = $unsigned(i_x) * $unsigned(i_y);
                rl = rh;
                rh = {OperandLen{1'b0}};
            end
            
            `DivAluOp:  {rh,rl}  = $signed(i_x)   / $signed(i_y);
            `ModAluOp:  {rh,rl}  = $signed(i_x)   % $signed(i_y);
            `DivuAluOp: {rh,rl}  = $unsigned(i_x) / $unsigned(i_y);
            `ModuAluOp: {rh,rl}  = $unsigned(i_x) % $unsigned(i_y);
            `PcAddAluOp: {rh,rl} = i_x + {i_y[19:0], 12'h0000};
            default:    {rh,rl} = 0;
        endcase
    end
endmodule


