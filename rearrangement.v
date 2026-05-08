/*
*作者：zzq
*创建时间：2025-01-27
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
/*
rearrangement  #(
    parameter DATA_WIDTH = 8,
    parameter N = 4,
    parameter M = 8
 )rearrangement_item(
    .i_data(),     // N个输入数据
    .i_valid(),    // M位有效位掩码
    .o_data()      // 输出数据，填在valid=1的位置
)


*/
module rearrangement  #(
     parameter DATA_WIDTH = 8,
    parameter N = 4,
    parameter M = 8
 )(
    input  wire [DATA_WIDTH*N-1:0] i_data,     // N个输入数据
    input  wire [M-1:0]            i_valid,    // M位有效位掩码
    output reg  [DATA_WIDTH*M-1:0] o_data      // 输出数据，填在valid=1的位置
       
);
/***************************************parameter define(常量定义)**************************************/
integer i, data_idx;
/***************************************input variable define(输入变量定义)**************************************/

/***************************************output variable define(输出变量定义)**************************************/



/***************************************inner variable define(内部变量定义)**************************************/

/****************************************input decode(输入解码)***************************************/


/****************************************output code(输出解码)***************************************/

/*******************************complete logical function (逻辑功能实现)*******************************/

    

    always @(*) begin
        o_data = {DATA_WIDTH*M{1'b0}};  // 清零
        data_idx = 0;

        for (i = 0; i < M; i = i + 1) begin
            if (i_valid[i] && data_idx < N) begin
                o_data[i*DATA_WIDTH +: DATA_WIDTH] = i_data[data_idx*DATA_WIDTH +: DATA_WIDTH];
                data_idx = data_idx + 1;
            end
        end
    end

endmodule

