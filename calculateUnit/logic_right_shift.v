/*
logical_right_shift #(
    parameter WIDTH = 8  // 输入和输出的位宽，默认为 8 位
) logical_right_shift(
    in_data(),  // 输入数据（WIDTH位）
    i_n(),  // 输入变量，表示要右移的位数
    out()  // 输出数据
);

*/

module logical_right_shift #(
    parameter WIDTH = 8  // 输入和输出的位宽，默认为 8 位
) (
    input [WIDTH-1:0] in_data,  // 输入数据（WIDTH位）
    input [$clog2(WIDTH)-1:0] i_n,  // 输入变量，表示要右移的位数
    output reg [WIDTH-1:0] out  // 输出数据
);

    // // 计算出位宽 WIDTH 的 log2 值，用于 i_n 的位宽计算
    // function integer clog2;
    //     input integer value;
    //     begin
    //         value = value - 1;
    //         for (clog2 = 0; value > 0; clog2 = clog2 + 1)
    //             value = value >> 1;
    //     end
    // endfunction

    always @(*) begin
        // 根据 i_n 来进行逻辑右移，空位填充 0
        out = in_data >> i_n;  // 使用右移操作符 >> 实现逻辑右移
    end

endmodule
