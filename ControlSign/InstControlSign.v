/*
*作者：zzq
*创建时间：2023-04-05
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
`include "DefineBusLenWidth.vh"
module InstControlSign #(
    parameter InstNum=46,
    parameter SignLen=32,
    parameter AluOpLen=5
)(
    input  wire [InstNum-1:0]  i_inst_types,
    output wire [SignLen-1:0]  o_inst_sign  ,
    output wire [AluOpLen-1:0] o_inst_aluop
);

/***************************************input variable define(输入变量定义)**************************************/
wire  inst_b         ;
wire  inst_bl        ;
wire  inst_jirl      ;
wire  inst_beq       ;
wire  inst_bne       ;
wire  inst_blt       ;
wire  inst_bge       ;
wire  inst_bltu      ;
wire  inst_bgeu      ;
wire  inst_pcaddu12i ;
wire  inst_lu12i_w   ;
wire  inst_addi_w    ;
wire  inst_ld_b      ;
wire  inst_ld_h      ;
wire  inst_ld_w      ;
wire  inst_ld_bu     ;
wire  inst_ld_hu     ;
wire  inst_st_b      ;
wire  inst_st_h      ;
wire  inst_st_w      ;
wire  inst_add_w     ;
wire  inst_sub_w     ;
wire  inst_slt       ;
wire  inst_sltu      ;
wire  inst_nor       ;
wire  inst_and       ;
wire  inst_or        ;
wire  inst_ori       ;
wire  inst_andi      ;
wire  inst_xori      ;
wire  inst_slti      ;
wire  inst_sltui     ;
wire  inst_xor       ;
wire  inst_sll_w     ;
wire  inst_srl_w     ;
wire  inst_sra_w     ;
wire  inst_mul_w     ;
wire  inst_mulh_w    ;
wire  inst_mulh_wu   ;
wire  inst_div_w     ;
wire  inst_mod_w     ;
wire  inst_div_wu    ;
wire  inst_mod_wu    ;
wire  inst_slli_w    ;
wire  inst_srli_w    ;
wire  inst_srai_w    ;
/***************************************output variable define(输出变量定义)**************************************/

/***************************************parameter define(常量定义)**************************************/

/***************************************inner variable define(内部变量定义)**************************************/

/****************************************input decode(输入解码)***************************************/

assign {inst_slti, inst_sltui, inst_andi, inst_xori, inst_ld_b, inst_ld_h, inst_ld_bu, inst_ld_hu, inst_st_b, inst_st_h,
 inst_ori, inst_blt, inst_bge, inst_bltu, inst_bgeu, inst_pcaddu12i, inst_add_w, inst_sub_w, inst_slt, inst_sltu, inst_nor, inst_and, inst_or, inst_xor, inst_sll_w, inst_srl_w, inst_sra_w,
 inst_mul_w, inst_mulh_w, inst_mulh_wu, inst_div_w, inst_mod_w, inst_div_wu, inst_mod_wu,
 inst_slli_w, inst_srli_w, inst_srai_w,
 inst_addi_w, inst_ld_w, inst_st_w, inst_jirl, inst_b, inst_bl, inst_beq, inst_bne, inst_lu12i_w }=i_inst_types;
/****************************************output code(输出解码)***************************************/

/*******************************complete logical function (逻辑功能实现)*******************************/
 assign o_inst_sign =  inst_b         ? `BInstSign       :
 inst_bl        ? `BlInstSign      :
 inst_jirl      ? `JirlInstSign    :
 inst_beq       ? `BeqInstSign     :
 inst_bne       ? `BneInstSign     :
 inst_blt       ? `BltInstSign     :
 inst_bge       ? `BgeInstSign     :
 inst_bltu      ? `BltuInstSign    :
 inst_bgeu      ? `BgeuInstSign    :
 inst_pcaddu12i ? `Pcaddu12iInstSign:
 inst_lu12i_w   ? `Lu12IwInstSign  :
 inst_addi_w     ? `AddiwInstSign   :
 inst_ld_b      ? `LdbInstSign     :
 inst_ld_h      ? `LdhInstSign     :
 inst_ld_w      ? `LdwInstSign     :
 inst_ld_bu     ? `LdbuInstSign    :
 inst_ld_hu     ? `LdhuInstSign    :
 inst_st_b      ? `StbInstSign     :
 inst_st_h      ? `SthInstSign     :
 inst_st_w      ? `StwInstSign     :
 inst_add_w     ? `AddwInstSign    :
 inst_sub_w     ? `SubwInstSign    :
 inst_slt       ? `SltInstSign     :
 inst_sltu      ? `SltuInstSign    :
 inst_nor       ? `NorInstSign     :
 inst_and       ? `AndInstSign     :
 inst_or        ? `OrInstSign      :
 inst_ori       ? `OriInstSign     :
 inst_andi      ? `AndiInstSign    :
 inst_xori      ? `XoriInstSign    :
 inst_slti      ? `SltiInstSign    :
 inst_sltui     ? `SltuiInstSign   :
 inst_xor       ? `XorInstSign     :
 inst_sll_w     ? `SllwInstSign    :
 inst_srl_w     ? `SrlwInstSign    :
 inst_sra_w     ? `SrawInstSign    :
 inst_mul_w     ? `MulwInstSign    :
 inst_mulh_w    ? `MulhwInstSign   :
 inst_mulh_wu   ? `MulhwuInstSign  :
 inst_div_w     ? `DivwInstSign    :
 inst_mod_w     ? `ModwInstSign    :
 inst_div_wu    ? `DivwuInstSign   :
 inst_mod_wu    ? `ModwuInstSign   :
 inst_slli_w    ? `SlliwInstSign   :
 inst_srli_w    ? `SrliwInstSign   :
 inst_srai_w    ? `SraiwInstSign   :  `NoexitInstSign  ;
 
  assign o_inst_aluop = inst_b         ? `AddAluOp :
 inst_bl        ? `AddAluOp :
 inst_jirl      ? `AddAluOp :
 inst_beq       ? `AddAluOp :
 inst_bne       ? `AddAluOp :
 inst_blt       ? `AddAluOp :
 inst_bge       ? `AddAluOp :
 inst_bltu      ? `AddAluOp :
 inst_bgeu      ? `AddAluOp :
 inst_pcaddu12i ? `PcAddAluOp :
 inst_lu12i_w   ? `LuiAluOp :
 inst_addi_w    ? `AddAluOp :
 inst_ld_b      ? `AddAluOp :
 inst_ld_h      ? `AddAluOp :
 inst_ld_w      ? `AddAluOp :
 inst_ld_bu     ? `AddAluOp :
 inst_ld_hu     ? `AddAluOp :
 inst_st_b      ? `AddAluOp :
 inst_st_h      ? `AddAluOp :
 inst_st_w      ? `AddAluOp :
 inst_add_w     ? `AddAluOp :
 inst_sub_w     ? `SubAluOp :
 inst_slt       ? `SltAluOp :
 inst_sltu      ? `SltuAluOp :
 inst_nor       ? `NorAluOp :
 inst_and       ? `AndAluOp :
 inst_or        ? `OrAluOp :
 inst_ori       ? `OrAluOp :
 inst_andi      ? `AndAluOp :
 inst_xori      ? `XorAluOp :
 inst_slti      ? `SltAluOp :
 inst_sltui     ? `SltuAluOp :
 inst_xor       ? `XorAluOp :
 inst_sll_w     ? `SllAluOp :
 inst_srl_w     ? `SrlAluOp :
 inst_sra_w     ? `SraAluOp :
 inst_mul_w     ? `MulAluOp :
 inst_mulh_w    ? `MulhAluOp :
 inst_mulh_wu   ? `MulhuAluOp :
 inst_div_w     ? `DivAluOp :
 inst_mod_w     ? `ModAluOp :
 inst_div_wu    ? `DivuAluOp :
 inst_mod_wu    ? `ModuAluOp :
 inst_slli_w    ? `SllAluOp :
 inst_srli_w    ? `SrlAluOp :
 inst_srai_w    ? `SraAluOp : `AddAluOp ;
 
 

endmodule
