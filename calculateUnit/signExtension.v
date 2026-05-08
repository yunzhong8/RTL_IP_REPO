/*
*作者：zzq
*创建时间：2025-02-03
*email:3486829357@qq.com
*github:yunzhong8
*输入：
*输出：
*模块功能：
*思路: 输入数据为二进制补码，判断输入数据的最高位，为1则高位补1，为0则高位补0;
*
*/
/*************\
bug:
\*************/
//`include xxx.h
module signExtension
#(
  parameter INPUT_WIDTH  = 24,
  parameter OUTPUT_WIDTH = 32
)(
  input  wire signed [INPUT_WIDTH-1  : 0] i_data,
  output wire signed [OUTPUT_WIDTH-1 : 0] o_data
);

/***************************************input variable define(输入变量定义)**************************************/

/***************************************output variable define(输出变量定义)**************************************/

/***************************************parameter define(常量定义)**************************************/

/***************************************inner variable define(内部变量定义)**************************************/

/****************************************input decode(输入解码)***************************************/


/****************************************output code(输出解码)***************************************/

/*******************************complete logical function (逻辑功能实现)*******************************/


assign   o_data = {{(OUTPUT_WIDTH - INPUT_WIDTH){i_data[INPUT_WIDTH-1]}}, i_data};


endmodule
