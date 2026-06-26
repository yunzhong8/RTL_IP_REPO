/*
*作者：zzq
*创建时间：2025-01-22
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
//`include xxx.h
module ControlSignUint #(
    parameter InstLen  = 32,
    parameter InstNum  = 46,
    parameter SignLen  = 32,
    parameter AluOpLen = 5,
    parameter FuTypeWidth = 2,
    parameter FuTypeMem = 2'd0,
    parameter FuTypeAlu = 2'd1,
    parameter FuTypeMdu = 2'd2,
    parameter FuTypeBru = 2'd3
)(
    input  wire   [InstLen-1:0]  i_inst       ,
    output wire   [SignLen-1:0]  o_inst_sign  ,
    output wire   [AluOpLen-1:0] o_inst_aluop ,
    output wire   [FuTypeWidth-1:0] o_inst_fu_type
);

/***************************************input variable define(输入变量定义)**************************************/

/***************************************output variable define(输出变量定义)**************************************/

/***************************************parameter define(常量定义)**************************************/

/***************************************inner variable define(内部变量定义)**************************************/

wire [InstNum-1:0] inst_types;
/****************************************input decode(输入解码)***************************************/


/****************************************output code(输出解码)***************************************/

/*******************************complete logical function (逻辑功能实现)*******************************/

IndetifyInstType  #(
    InstLen,InstNum,FuTypeWidth,FuTypeMem,FuTypeAlu,FuTypeMdu,FuTypeBru
)IndetifyInstType_item(
    .i_inst(i_inst),
    .o_inst_type(inst_types),
    .o_inst_fu_type(o_inst_fu_type)
);

InstControlSign  #(
    InstNum,SignLen,AluOpLen
)InstControlSign_item(
    .i_inst_types  (inst_types),
    .o_inst_sign   (o_inst_sign),
    .o_inst_aluop  (o_inst_aluop)
);

endmodule
