/*
*作者：zzq
*创建时间：2025-01-27
*email:3486829357@qq.com
*github:yunzhong8
*输入：
*输出：
*模块功能：
* 实现一个比较器，1和n进行比较
*/
/*************\
bug:
\*************/
/*
CacheHitCheck  #(
    parameter CacheWayNum= 2,
    parameter TagLen=20
 )CacheHitCheckItem(
    .i_tag(),
    .i_valids(),
    .i_cache_tags(),


    .o_hit_way(),
    .o_hit()
       
);
*/

module CacheHitCheck  #(
    parameter CacheWayNum= 2,
    parameter TagLen=20
 )(
    input  wire  [TagLen-1:0]i_tag,
    input  wire  [CacheWayNum-1:0]i_valids,
    // input  wire  [TagLen-1:0]i_cache_tags[CacheWayNum-1:0],
    input  wire  [TagLen*CacheWayNum-1:0]i_cache_tags,

    output wire [$clog2( CacheWayNum)-1:0] o_hit_way,
    output wire o_hit
       
);

/***************************************input variable define(输入变量定义)**************************************/

/***************************************output variable define(输出变量定义)**************************************/

/***************************************parameter define(常量定义)**************************************/
genvar i;
/***************************************inner variable define(内部变量定义)**************************************/
reg [CacheWayNum-1:0] match;
wire [TagLen-1:0]cache_tags[CacheWayNum-1:0];
/****************************************input decode(输入解码)***************************************/


/****************************************output code(输出解码)***************************************/

/*******************************complete logical function (逻辑功能实现)*******************************/
//将一维映射成二维
generate
    for (i = 0; i < CacheWayNum; i = i + 1) begin : transfrom_dim
        assign cache_tags[i] = i_cache_tags[(i+1)*TagLen-1:i*TagLen];
    end
endgenerate
// 使用 generate 语句生成 n 个比较器
    generate
        for (i = 0; i < CacheWayNum; i = i + 1) begin : compare_instances
            always @(*) begin
                match[i] = (i_tag == cache_tags[i])&i_valids[i]; // 比较 tag 和 cache_tags[i]
            end
        end
    endgenerate

    //按位或，如果match中有一个bit的值是1,则o_hit就是1
    assign o_hit = |match;

    
    //这是将n热独码转成数字
    //热独码One-Hot编码，又称为一位有效编码，主要是采用N位状态寄存器来对N个状态进行编码，每个状态都由他独立的寄存器位，并且在任意时候只有一位有效
     log2nEncoder #(CacheWayNum)log2nEncoderItem (
        .in(match),
        .out(o_hit_way)
     );
    
endmodule
