/*
*作者：zzq
*创建时间：2025-01-27
*email:3486829357@qq.com
*github:yunzhong8
*输入：
*输出：
*模块功能：
* 这是2位饱和计数器的更新逻辑代码（bht表格的）
*/
/*************\
bug:
\*************/
//`include xxx.h
/*
bht_update  bht_update_item(

    .i_bht_state(),    //输入该指令在bht的预测结果
    .i_actual_taken(), //输入指令实际跳转情况，1表示实际跳转，0表示实际未跳转

    .o_bht_update_state() //输出该指令的对应bht的更新状态
       
);
*/
module bht_update (

    input  wire [1:0] i_bht_state,    //输入该指令在bht的预测结果
    input  wire     i_actual_taken, //输入指令实际跳转情况，1表示实际跳转，0表示实际未跳转

    output wire  o_update_en,
    output wire [1:0] o_bht_update_state //输出该指令的对应bht的更新状态
    
       
);

/***************************************input variable define(输入变量定义)**************************************/

/***************************************output variable define(输出变量定义)**************************************/

/***************************************parameter define(常量定义)**************************************/
localparam StrongTaken   = 2'b11;
localparam WeakTaken     = 2'b10;
localparam WeakNoTaken   = 2'b01;
localparam StrongNoTaken = 2'b00;
/***************************************inner variable define(内部变量定义)**************************************/
wire predict_taken;
wire [1:0] state_update_turn_taken ;

wire [1:0] state_update_turn_no_taken ;
/****************************************input decode(输入解码)***************************************/


/****************************************output code(输出解码)***************************************/
assign o_update_en = i_bht_state[1]!=i_actual_taken;
/*******************************complete logical function (逻辑功能实现)*******************************/
assign predict_taken = i_bht_state[1];

//往taken方向的bht状态更新
assign state_update_turn_taken =  predict_taken ? StrongTaken :(//10,11--->11
                                                        i_bht_state[0] ? WeakTaken://01--->10
                                                        WeakNoTaken);//00---->01

//往no_taken方向的bht状态更新
assign state_update_turn_no_taken =  ~predict_taken? StrongNoTaken :(//01,00--->00
                                                                i_bht_state[0] ? WeakTaken://11--->10
                                                                WeakNoTaken);//10--->01

//有分支指令的实际跳转方向i_actual_taken 决定 bht的跳转方向                                                                
assign o_bht_update_state = i_actual_taken ? state_update_turn_taken : state_update_turn_no_taken;
    
endmodule
