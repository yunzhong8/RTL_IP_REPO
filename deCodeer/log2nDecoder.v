/*
输入数字解码成bit
*/
/*

log2nDecoder #(
    parameter N = 8            // 输出位数 (n)
) (
    .in(),          // 输入 (二进制编码)
    .out()          // 输出 (one-hot 编码)
);

*/
module log2nDecoder #(
    parameter N = 8            // 输出位数 (n)
) (
    input  [$clog2(N)-1:0] in,          // 输入 (二进制编码)
    output [N-1:0] out          // 输出 (one-hot 编码)
);
    reg [N-1:0] decoded;
    always @(*) begin
        decoded = 0;
        decoded[in] = 1;        // 将对应位设置为 1
    end
    assign out = decoded;
endmodule