
/*

log2nEncoder #(
    parameter N = 8            // 输入位数 (n)
)log2nEncoder_Item (
    .in(),          // 输入 (one-hot 编码)
    .out()          // 输出 (二进制编码)
);

*/

module log2nEncoder #(
    parameter N = 8            // 输入位数 (n)
) (
    input  [N-1:0] in,          // 输入 (one-hot 编码)
    output [$clog2(N)-1:0] out          // 输出 (二进制编码)
);
    reg [$clog2(N)-1:0] encoded;
    integer i;
    always @(*) begin
        encoded = 0;            // 默认输出为 0
        for (i = 0; i < N; i = i + 1) begin
            if (in[i]) begin
                encoded = i;    // 找到第一个高电平位并输出其索引
            end
        end
    end
    assign out = encoded;
endmodule