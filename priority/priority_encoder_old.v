/*
priority_encoder_old #(parameter N = 8) 
priority_encoder_item
(
    .in(),
    .pos(),
    .valid()
);
*/
//输出出序列中最晚出现的1所在的id，
module priority_encoder_old #(
    parameter N = 8 //序列个数
) (
    input  wire [N-1:0] in,
    output reg  [$clog2(N)-1:0] pos,
    output reg valid
);

    integer i;
    always @(*) begin
        valid = 0;
        pos = 0;
        //for循环赋值会选择最后一次的赋值
        for (i = 1; i <N; i = i +1) begin
            if (in[i]) begin
                pos = i;
                valid = 1;
            end
        end
    end

endmodule
