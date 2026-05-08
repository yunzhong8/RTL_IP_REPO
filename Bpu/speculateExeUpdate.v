/*
*作者：zzq
*创建时间：2025-01-27
*email:3486829357@qq.com
*github:yunzhong8
*输入：
*输出：
*模块功能：
* this moudle function is: use predicator offer message to Branch instruction update speculate exe .namely 纠正上一级分支预测的结果的模块
*/
/*************\
bug:
\*************/
//`include xxx.h
/*
speculateExeUpdate  #(
    parameter XLen=32
 )speculateExeUpdate_Item(

    // prediction unit message 
    .i_use_en (), //1:express use this message to update speculate pc
    .i_predict_taken  (),//1：express predict taken 
    .i_predict_target (),//express predict taken target

    .i_now_speculate_exe_next_pc (),//input : this instruction speculate next pc 
    
    .o_speculate_exe_en (),// ouput :i want update now speculate exe pc
    .o_speculate_exe_next_pc()
       
);

*/
module speculateExeUpdate  #(
    parameter XLen=32
 )(

    // prediction unit message 
    input  wire i_use_en, //1:express use this message to update speculate pc
    input  wire i_predict_taken,//1：express predict taken 
    input  wire [XLen-1:0]i_predict_target,//express predict taken target

    input  wire [XLen-1:0]i_now_speculate_exe_next_pc,//input : this instruction speculate next pc 
    
    output wire o_speculate_exe_en,// ouput :i want update now speculate exe pc
    output wire [XLen-1:0]o_speculate_exe_next_pc
       
);

/***************************************input variable define(输入变量定义)**************************************/

/***************************************output variable define(输出变量定义)**************************************/

/***************************************parameter define(常量定义)**************************************/
localparam  TRUE = 1'b1 ;
localparam FALSE = 1'b0 ;
/***************************************inner variable define(内部变量定义)**************************************/

/****************************************input decode(输入解码)***************************************/


/****************************************output code(输出解码)***************************************/

/*******************************complete logical function (逻辑功能实现)*******************************/
// update sepculate pc
   assign o_speculate_exe_next_pc = i_use_en ? (
                                                 i_predict_taken ? i_predict_target : i_now_speculate_exe_next_pc
                                               ):i_now_speculate_exe_next_pc;
//ID阶段使用
    assign o_speculate_exe_en = i_use_en ? (
                                                i_predict_taken ? TRUE : FALSE
                                            ):FALSE;
                                                         

     
    
endmodule
