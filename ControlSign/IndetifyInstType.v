/*
*作者：zzq
*创建时间：2023-03-31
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

module IndetifyInstType #(
    parameter InstLen=32,
    parameter InstNum=46,
    parameter FuTypeWidth=2,
    parameter FuTypeMem=2'd0,
    parameter FuTypeAlu=2'd1,
    parameter FuTypeMdu=2'd2,
    parameter FuTypeBru=2'd3
)(
    input   wire  [InstLen-1:0] i_inst,
    output  wire [InstNum-1:0] o_inst_type,
    output  wire [FuTypeWidth-1:0] o_inst_fu_type
);
/***************************************parameter define(常量定义)**************************************/

/***************************************variable define(变量定义)**************************************/

wire [InstLen-1:0]inst_i;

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
wire  inst_mem       ;
wire  inst_mdu       ;
wire  inst_bru       ;

assign o_inst_type={inst_slti, inst_sltui, inst_andi, inst_xori, inst_ld_b, inst_ld_h, inst_ld_bu, inst_ld_hu, inst_st_b, inst_st_h,
 inst_ori, inst_blt, inst_bge, inst_bltu, inst_bgeu, inst_pcaddu12i, inst_add_w, inst_sub_w, inst_slt, inst_sltu, inst_nor, inst_and, inst_or, inst_xor, inst_sll_w, inst_srl_w, inst_sra_w,
 inst_mul_w, inst_mulh_w, inst_mulh_wu, inst_div_w, inst_mod_w, inst_div_wu, inst_mod_wu,
 inst_slli_w, inst_srli_w, inst_srai_w,
 inst_addi_w, inst_ld_w, inst_st_w, inst_jirl, inst_b, inst_bl, inst_beq, inst_bne, inst_lu12i_w };

assign inst_mem = inst_ld_b | inst_ld_h | inst_ld_w | inst_ld_bu | inst_ld_hu |
                  inst_st_b | inst_st_h | inst_st_w;
assign inst_mdu = inst_mul_w | inst_mulh_w | inst_mulh_wu |
                  inst_div_w | inst_mod_w | inst_div_wu | inst_mod_wu;
assign inst_bru = inst_jirl | inst_b | inst_bl | inst_beq | inst_bne |
                  inst_blt | inst_bge | inst_bltu | inst_bgeu;

assign o_inst_fu_type = inst_mem ? FuTypeMem :
                        inst_mdu ? FuTypeMdu :
                        inst_bru ? FuTypeBru :
                                   FuTypeAlu;

/*******************************complete logical function (逻辑功能实现)*******************************/
assign inst_add_w        = i_inst[31:15] == 17'b00000000000100000;
assign inst_sub_w        = i_inst[31:15] == 17'b00000000000100010;
assign inst_slt          = i_inst[31:15] == 17'b00000000000100100;
assign inst_sltu         = i_inst[31:15] == 17'b00000000000100101;
assign inst_nor          = i_inst[31:15] == 17'b00000000000101000;
assign inst_and          = i_inst[31:15] == 17'b00000000000101001;
assign inst_or           = i_inst[31:15] == 17'b00000000000101010;
assign inst_ori          = i_inst[31:22] == 10'b0000001110;
assign inst_andi         = i_inst[31:22] == 10'b0000001101;
assign inst_xori         = i_inst[31:22] == 10'b0000001111;
assign inst_slti         = i_inst[31:22] == 10'b0000001000;
assign inst_sltui        = i_inst[31:22] == 10'b0000001001;
assign inst_xor          = i_inst[31:15] == 17'b00000000000101011;
assign inst_sll_w        = i_inst[31:15] == 17'b00000000000101110;
assign inst_srl_w        = i_inst[31:15] == 17'b00000000000101111;
assign inst_sra_w        = i_inst[31:15] == 17'b00000000000110000;
assign inst_mul_w        = i_inst[31:15] == 17'b00000000000111000;
assign inst_mulh_w       = i_inst[31:15] == 17'b00000000000111001;
assign inst_mulh_wu      = i_inst[31:15] == 17'b00000000000111010;
assign inst_div_w        = i_inst[31:15] == 17'b00000000001000000;
assign inst_mod_w        = i_inst[31:15] == 17'b00000000001000001;
assign inst_div_wu       = i_inst[31:15] == 17'b00000000001000010;
assign inst_mod_wu       = i_inst[31:15] == 17'b00000000001000011;
assign inst_slli_w       = i_inst[31:15] == 17'b00000000010000001;
assign inst_srli_w       = i_inst[31:15] == 17'b00000000010001001;
assign inst_srai_w       = i_inst[31:15] == 17'b00000000010010001;
assign inst_addi_w       = i_inst[31:22] == 10'b0000001010;
assign inst_ld_b         = i_inst[31:22] == 10'b0010100000;
assign inst_ld_h         = i_inst[31:22] == 10'b0010100001;
assign inst_ld_w         = i_inst[31:22] == 10'b0010100010;
assign inst_ld_bu        = i_inst[31:22] == 10'b0010101000;
assign inst_ld_hu        = i_inst[31:22] == 10'b0010101001;
assign inst_st_b         = i_inst[31:22] == 10'b0010100100;
assign inst_st_h         = i_inst[31:22] == 10'b0010100101;
assign inst_st_w         = i_inst[31:22] == 10'b0010100110;
assign inst_jirl         = i_inst[31:26] == 6'b010011;
assign inst_b            = i_inst[31:26] == 6'b010100;
assign inst_bl           = i_inst[31:26] == 6'b010101;
assign inst_beq          = i_inst[31:26] == 6'b010110;
assign inst_bne          = i_inst[31:26] == 6'b010111;
assign inst_blt          = i_inst[31:26] == 6'b011000;
assign inst_bge          = i_inst[31:26] == 6'b011001;
assign inst_bltu         = i_inst[31:26] == 6'b011010;
assign inst_bgeu         = i_inst[31:26] == 6'b011011;
assign inst_lu12i_w      = i_inst[31:25] == 7'b0001010;
assign inst_pcaddu12i    = i_inst[31:25] == 7'b0001110;

   
endmodule
