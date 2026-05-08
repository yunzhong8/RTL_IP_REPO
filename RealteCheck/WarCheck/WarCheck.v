
//这是用于检查同一个时钟周期的指令之间的war相关
module check_WAR_dependency #(
    parameter WIDTH = 5,  // 位宽，可配置
    parameter N = 4       // 指令数量，可配置
)(
    input [WIDTH*N-1:0] i_rs1,   // 外部传入的n条指令的源寄存器1（展开为一维信号）
    input [WIDTH*N-1:0] i_rs2,   // 外部传入的n条指令的源寄存器2（展开为一维信号）
    input [WIDTH*N-1:0] i_rd,    // 外部传入的n条指令的目标寄存器（展开为一维信号）
    input [N-1:0] i_rs1_en,      // 每条指令是否启用源寄存器1的读取
    input [N-1:0] i_rs2_en,      // 每条指令是否启用源寄存器2的读取
    input [N-1:0] i_rd_en,       // 每条指令是否启用目标寄存器的写入
    output reg [N-1:0] o_WAR_dependency // 输出每条指令是否存在WAR相关性（1表示存在依赖，0表示无依赖）
);

    // 展开 i_rs1, i_rs2, i_rd 为实际的寄存器数组
    wire [WIDTH-1:0] rs1 [0:N-1];
    wire [WIDTH-1:0] rs2 [0:N-1];
    wire [WIDTH-1:0] rd [0:N-1];

    integer i, j;

    // 将 i_rs1, i_rs2, i_rd 展开到各条指令的 rs1, rs2, rd 寄存器
    generate
        genvar idx;
        for (idx = 0; idx < N; idx = idx + 1) begin
            assign rs1[idx] = i_rs1[WIDTH*(idx+1)-1:WIDTH*idx];  // 展开 i_rs1
            assign rs2[idx] = i_rs2[WIDTH*(idx+1)-1:WIDTH*idx];  // 展开 i_rs2
            assign rd[idx]  = i_rd[WIDTH*(idx+1)-1:WIDTH*idx];   // 展开 i_rd
        end
    endgenerate

    always @* begin
        // 初始化 WAR_dependency 数组为 0
        for (i = 0; i < N; i = i + 1) begin
            o_WAR_dependency[i] = 0;
        end
        
        // 检查每条指令与之前所有指令的依赖关系（WAR 相关性）
        for (i = 0; i < N; i = i + 1) begin
            // 排除零寄存器
            if (rs1[i] != {WIDTH{1'b0}} && rs2[i] != {WIDTH{1'b0}}) begin
                for (j = 0; j < i; j = j + 1) begin
                    // 如果当前指令的源寄存器与之前指令的目标寄存器相同
                    if ((rs1[i] == rd[j] && i_rs1_en[i]) || (rs2[i] == rd[j] && i_rs2_en[i])) begin
                        // 如果之前的指令确实进行了写操作
                        if (i_rd_en[j]) begin
                            o_WAR_dependency[i] = 1;  // 存在 WAR 相关性
                        end
                    end
                end
            end
        end
    end

endmodule
