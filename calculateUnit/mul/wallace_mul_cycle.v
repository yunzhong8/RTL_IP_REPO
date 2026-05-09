// 单请求乘法器顶层。内部复用 wallace_mul.v 的三段组合逻辑，
// 外部通过 i_valid/o_ready 发起和接收一次乘法结果。
(* keep_hierarchy = "yes" *)
module wallace_mul_cycle(
    input  wire        clk,
    input  wire        rst_n,
    input  wire        i_valid,
    output wire        o_accept,
    input  wire        i_sign,
    input  wire [31:0] i_x,
    input  wire [31:0] i_y,
    output wire        o_ready,
    output wire [63:0] o_result
);

    (* keep = "true", dont_touch = "true" *) reg [1:0] state;
    (* keep = "true", dont_touch = "true" *) reg [63:0] s00_reg,s01_reg,s02_reg,s03_reg;
    (* keep = "true", dont_touch = "true" *) reg [62:0] c00_reg,c01_reg,c02_reg,c03_reg;
    (* keep = "true", dont_touch = "true" *) reg [63:0] s10_reg,s11_reg;
    (* keep = "true", dont_touch = "true" *) reg [62:0] c10_reg,c11_reg;
    (* keep = "true", dont_touch = "true" *) reg [63:0] result_reg;

    wire [63:0] s00,c00,s01,c01,s02,c02,s03,c03;
    wire [63:0] s10,s11;
    wire [62:0] c10,c11;
    wire [63:0] result;
    wire [63:0] c00_reg_bus,c01_reg_bus,c02_reg_bus,c03_reg_bus;
    wire [63:0] c10_reg_bus,c11_reg_bus;

    localparam IDLE = 2'd0;
    localparam CALC2 = 2'd1;
    localparam CALC3 = 2'd2;
    localparam DONE = 2'd3;

    assign c00_reg_bus = {1'b0,c00_reg};
    assign c01_reg_bus = {1'b0,c01_reg};
    assign c02_reg_bus = {1'b0,c02_reg};
    assign c03_reg_bus = {1'b0,c03_reg};
    assign c10_reg_bus = {1'b0,c10_reg};
    assign c11_reg_bus = {1'b0,c11_reg};

    (* keep_hierarchy = "yes", dont_touch = "true" *) wallace_mul_pipeline1 pipeline1(
        .sign(i_sign),
        .x(i_x),
        .y(i_y),
        .s00(s00),
        .c00(c00),
        .s01(s01),
        .c01(c01),
        .s02(s02),
        .c02(c02),
        .s03(s03),
        .c03(c03)
    );

    (* keep_hierarchy = "yes", dont_touch = "true" *) wallace_mul_pipeline2 pipeline2(
        .s00(s00_reg),
        .c00(c00_reg_bus),
        .s01(s01_reg),
        .c01(c01_reg_bus),
        .s02(s02_reg),
        .c02(c02_reg_bus),
        .s03(s03_reg),
        .c03(c03_reg_bus),
        .s10(s10),
        .c10(c10),
        .s11(s11),
        .c11(c11)
    );

    (* keep_hierarchy = "yes", dont_touch = "true" *) wallace_mul_pipeline3 pipeline3(
        .s10(s10_reg),
        .c10(c10_reg_bus),
        .s11(s11_reg),
        .c11(c11_reg_bus),
        .r(result)
    );

    always @(posedge clk)begin
        if(~rst_n)begin
            state <= IDLE;
            s00_reg <= 64'b0;
            c00_reg <= 63'b0;
            s01_reg <= 64'b0;
            c01_reg <= 63'b0;
            s02_reg <= 64'b0;
            c02_reg <= 63'b0;
            s03_reg <= 64'b0;
            c03_reg <= 63'b0;
            s10_reg <= 64'b0;
            c10_reg <= 63'b0;
            s11_reg <= 64'b0;
            c11_reg <= 63'b0;
            result_reg <= 64'b0;
        end else begin
            case(state)
                IDLE:begin
                    if(i_valid)begin
                        s00_reg <= s00;
                        c00_reg <= c00[62:0];
                        s01_reg <= s01;
                        c01_reg <= c01[62:0];
                        s02_reg <= s02;
                        c02_reg <= c02[62:0];
                        s03_reg <= s03;
                        c03_reg <= c03[62:0];
                        state <= CALC2;
                    end
                end
                CALC2:begin
                    s10_reg <= s10;
                    c10_reg <= c10;
                    s11_reg <= s11;
                    c11_reg <= c11;
                    state <= CALC3;
                end
                CALC3:begin
                    result_reg <= result;
                    state <= DONE;
                end
                DONE:begin
                    state <= IDLE;
                end
                default:begin
                    state <= IDLE;
                end
            endcase
        end
    end

    assign o_accept = (state==IDLE);
    assign o_ready = (state==DONE);
    assign o_result = result_reg;

endmodule
