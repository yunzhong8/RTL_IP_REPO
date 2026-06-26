`timescale 1ns/1ps

module PopCount #(
    parameter WIDTH = 2,
    parameter COUNT_WIDTH = $clog2(WIDTH + 1)
)(
    input  wire [WIDTH-1:0] i_bits,
    output reg  [COUNT_WIDTH-1:0] o_count
);

integer bit_idx;

always @(*) begin
    o_count = {COUNT_WIDTH{1'b0}};
    for (bit_idx = 0; bit_idx < WIDTH; bit_idx = bit_idx + 1) begin
        o_count = o_count + i_bits[bit_idx];
    end
end

endmodule
