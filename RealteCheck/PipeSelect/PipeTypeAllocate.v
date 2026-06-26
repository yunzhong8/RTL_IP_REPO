/*
 * Allocate typed requests to typed pipeline channels.
 *
 * Requests are handled from low lane to high lane. Each request takes the
 * lowest-index ready pipe with the same type that was not already used by an
 * earlier request in this combinational allocation.
 */
module PipeTypeAllocate #(
    parameter PIPE_NUM = 4,
    parameter REQ_NUM = 2,
    parameter TYPE_WIDTH = 2,
    parameter PIPE_INDEX_WIDTH = $clog2(PIPE_NUM)
)(
    input wire [TYPE_WIDTH*PIPE_NUM-1:0] i_pipe_type_vec,
    input wire [PIPE_NUM-1:0] i_pipe_ready_vec,
    input wire [TYPE_WIDTH*REQ_NUM-1:0] i_req_type_vec,
    input wire [REQ_NUM-1:0] i_req_valid_vec,

    output wire [REQ_NUM-1:0] o_req_can_use_vec,
    output wire [PIPE_INDEX_WIDTH*REQ_NUM-1:0] o_req_pipe_index_vec,
    output wire [PIPE_NUM-1:0] o_pipe_used_vec,
    output wire o_all_req_can_use
);

genvar gen_i;
integer req_i;
integer pipe_i;

wire [TYPE_WIDTH-1:0] pipe_type [0:PIPE_NUM-1];
wire [TYPE_WIDTH-1:0] req_type [0:REQ_NUM-1];
reg [REQ_NUM-1:0] req_can_use_vec_reg;
reg [PIPE_INDEX_WIDTH-1:0] req_pipe_index [0:REQ_NUM-1];
reg [PIPE_NUM-1:0] pipe_used_vec_reg;
reg [PIPE_NUM-1:0] pipe_used_next;
reg found_pipe;

generate
    for (gen_i = 0; gen_i < PIPE_NUM; gen_i = gen_i + 1) begin : pipe_type_decode
        assign pipe_type[gen_i] = i_pipe_type_vec[(gen_i+1)*TYPE_WIDTH-1:gen_i*TYPE_WIDTH];
    end
endgenerate

generate
    for (gen_i = 0; gen_i < REQ_NUM; gen_i = gen_i + 1) begin : req_type_decode
        assign req_type[gen_i] = i_req_type_vec[(gen_i+1)*TYPE_WIDTH-1:gen_i*TYPE_WIDTH];
        assign o_req_pipe_index_vec[(gen_i+1)*PIPE_INDEX_WIDTH-1:gen_i*PIPE_INDEX_WIDTH] =
            req_pipe_index[gen_i];
    end
endgenerate

always @(*) begin
    req_can_use_vec_reg = {REQ_NUM{1'b0}};
    pipe_used_vec_reg = {PIPE_NUM{1'b0}};
    pipe_used_next = {PIPE_NUM{1'b0}};

    for (req_i = 0; req_i < REQ_NUM; req_i = req_i + 1) begin
        req_pipe_index[req_i] = {PIPE_INDEX_WIDTH{1'b0}};
    end

    for (req_i = 0; req_i < REQ_NUM; req_i = req_i + 1) begin
        found_pipe = 1'b0;
        for (pipe_i = 0; pipe_i < PIPE_NUM; pipe_i = pipe_i + 1) begin
            if ((!found_pipe) &&
                i_req_valid_vec[req_i] &&
                i_pipe_ready_vec[pipe_i] &&
                (!pipe_used_next[pipe_i]) &&
                (pipe_type[pipe_i] == req_type[req_i])) begin
                req_can_use_vec_reg[req_i] = 1'b1;
                req_pipe_index[req_i] = pipe_i[PIPE_INDEX_WIDTH-1:0];
                pipe_used_next[pipe_i] = 1'b1;
                found_pipe = 1'b1;
            end
        end
    end

    pipe_used_vec_reg = pipe_used_next;
end

assign o_req_can_use_vec = req_can_use_vec_reg;
assign o_pipe_used_vec = pipe_used_vec_reg;
assign o_all_req_can_use = ((o_req_can_use_vec | (~i_req_valid_vec)) == {REQ_NUM{1'b1}});

endmodule
