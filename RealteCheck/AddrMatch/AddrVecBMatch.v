/*
 * Compare N addresses in i_addr_vec against one address i_addr_b.
 * o_match_vec marks every enabled lane whose address equals B.
 * o_match_index reports the lowest matching lane when o_match is high.
 */
module AddrVecBMatch #(
    parameter ADDR_WIDTH = 5,
    parameter ADDR_NUM = 4,
    parameter INDEX_WIDTH = $clog2(ADDR_NUM)
)(
    input wire [ADDR_WIDTH*ADDR_NUM-1:0] i_addr_vec,
    input wire [ADDR_NUM-1:0] i_addr_vec_en,
    input wire [ADDR_WIDTH-1:0] i_addr_b,
    input wire i_addr_b_en,

    output wire o_match,
    output wire [ADDR_NUM-1:0] o_match_vec,
    output wire [INDEX_WIDTH-1:0] o_match_index
);

genvar gen_i;
integer int_i;

wire [ADDR_WIDTH-1:0] addr_vec [0:ADDR_NUM-1];
reg [INDEX_WIDTH-1:0] match_index_reg;
reg match_index_found;

generate
    for (gen_i = 0; gen_i < ADDR_NUM; gen_i = gen_i + 1) begin : addr_decode
        assign addr_vec[gen_i] = i_addr_vec[(gen_i+1)*ADDR_WIDTH-1:gen_i*ADDR_WIDTH];
        assign o_match_vec[gen_i] = i_addr_b_en &
                                    i_addr_vec_en[gen_i] &
                                    (addr_vec[gen_i] == i_addr_b);
    end
endgenerate

always @(*) begin
    match_index_reg = {INDEX_WIDTH{1'b0}};
    match_index_found = 1'b0;
    for (int_i = 0; int_i < ADDR_NUM; int_i = int_i + 1) begin
        if ((!match_index_found) && o_match_vec[int_i]) begin
            match_index_reg = int_i[INDEX_WIDTH-1:0];
            match_index_found = 1'b1;
        end
    end
end

assign o_match = |o_match_vec;
assign o_match_index = match_index_reg;

endmodule
