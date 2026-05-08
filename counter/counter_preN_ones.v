
/*


count_preN_ones #(
    parameter N = 32  // 默认长度为32，可以根据需要修改
)count_ones_item(
    .n()
    .binary_input(),  // 长度为 N 的二进制输入
    .count()        // 统计 1 的个数，最大为 N
);

*/

module count_PreN_ones #(
    parameter N = 32  // 默认长度为32，可以根据需要修改
)(
    input wire [$clog2(N)-1:0] n        // 统计 1 的个数，最大为 N
    input [N-1:0] binary_input,  // 长度为 N 的二进制输入
    output reg [$clog2(N)-1:0] count        // 统计 1 的个数，最大为 N
);

integer i;

always @(*) begin
    count = 0;
    // 遍历每一位，统计1的个数
    for (i = 0; i < N; i = i + 1) begin
        if (binary_input[i] == 1'b1&i<n)
            count = count + 1;
    end
end

endmodule
