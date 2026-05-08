/*
*作者：zzq
*创建时间：2025-01-27
*email:3486829357@qq.com
*github:yunzhong8
*输入：
*输出：
*模块功能：
* 这是一个根据跳转计算模块计算出的结果，进行纠正流水线使用预测器进行推测执行的指令
*/
/*************\
bug:
\*************/
//`include xxx.h
/*
RectifyBranchSpeculatieExe  #(
    parameter XLen=32
 )RectifyBranchSpeculatieExe_Item(
    .i_speculatie_exe_pc(),//本条分支指令的的推测执行的后一条指令的pc值

    .i_actual_taken(),// 1:express this instruction actual taken 
    .i_jmp_target(),//跳转时的nextpc
    .i_order_next_pc(),//不跳转时的nextpc

    //输出要求pc重定向到新的pc
    .o_redirect_en(),//要求重定向pc
    .o_redirect_pc()
);
*/
module RectifyBranchSpeculatieExe  #(
    parameter XLen=32
 )(
    input  wire [XLen-1:0] i_speculatie_exe_pc,//本条分支指令的的推测执行的后一条指令的pc值

    input  wire  i_actual_taken,// 1:express this instruction actual taken 
    input  wire [XLen-1:0] i_jmp_target,//跳转时的nextpc
    input  wire [XLen-1:0] i_order_next_pc,//不跳转时的nextpc

    //输出要求pc重定向到新的pc
    output wire o_redirect_en,//要求重定向pc
    output wire [XLen-1:0]o_redirect_pc
);

/***************************************input variable define(输入变量定义)**************************************/

/***************************************output variable define(输出变量定义)**************************************/

/***************************************parameter define(常量定义)**************************************/

/***************************************inner variable define(内部变量定义)**************************************/
wire [XLen-1:0] actual_next_pc;
/****************************************input decode(输入解码)***************************************/


/****************************************output code(输出解码)***************************************/

/*******************************complete logical function (逻辑功能实现)*******************************/
//根据是否跳转计算指令真实的next pc
assign actual_next_pc = i_actual_taken ?   i_jmp_target:i_order_next_pc;

//推测执行的pc和实际要求执行的pc不相同则要求冲刷流水线
assign o_redirect_en  =  i_speculatie_exe_pc != actual_next_pc;

assign o_redirect_pc = o_redirect_en ? actual_next_pc : i_speculatie_exe_pc;
     
    
endmodule
