/*
 * Bitmap freelist for out-of-order slot allocation.
 *
 * The freelist owns only slot addresses. Data should live in a storage module
 * such as BatchFifoConfigurable, addressed by o_alloc_addrs and release addrs.
 */
module FreeList #(
    parameter ENTRY_NUM = 8,
    parameter ALLOC_MAX_NUM = 2,
    parameter FREE_MAX_NUM = 2,
    parameter ADDR_WIDTH = $clog2(ENTRY_NUM),
    parameter COUNT_WIDTH = $clog2(ENTRY_NUM + 1)
)(
    input wire clk,
    input wire rst_n,
    input wire i_flush,

    input wire [ALLOC_MAX_NUM-1:0] i_alloc_req,
    output wire [ALLOC_MAX_NUM-1:0] o_alloc_valid,
    output wire [ADDR_WIDTH*ALLOC_MAX_NUM-1:0] o_alloc_addrs,

    input wire [FREE_MAX_NUM-1:0] i_free_valid,
    input wire [ADDR_WIDTH*FREE_MAX_NUM-1:0] i_free_addrs,
    output wire [FREE_MAX_NUM-1:0] o_free_success,

    output wire [COUNT_WIDTH-1:0] o_free_count,
    output wire [ENTRY_NUM-1:0] o_free_bitmap,
    output wire o_empty,
    output wire o_full
);

localparam TRUE = 1'b1;
localparam FALSE = 1'b0;

integer int_i;
genvar gen_i;

reg [ENTRY_NUM-1:0] free_bitmap;
reg [COUNT_WIDTH-1:0] free_count;

wire [ADDR_WIDTH-1:0] free_addrs [0:FREE_MAX_NUM-1];
wire [FREE_MAX_NUM-1:0] free_addr_in_range;
wire [FREE_MAX_NUM-1:0] free_addr_unique;
wire [FREE_MAX_NUM-1:0] free_success;
wire [ENTRY_NUM-1:0] alloc_search_bitmap [0:ALLOC_MAX_NUM];
wire [ALLOC_MAX_NUM-1:0] alloc_valid;
wire [ADDR_WIDTH-1:0] alloc_addrs [0:ALLOC_MAX_NUM-1];
wire [ENTRY_NUM-1:0] alloc_success_bitmap;
wire [COUNT_WIDTH-1:0] alloc_count;
wire [COUNT_WIDTH-1:0] free_success_count;

function [COUNT_WIDTH-1:0] count_alloc_ones;
    input [ALLOC_MAX_NUM-1:0] value;
    integer idx;
begin
    count_alloc_ones = {COUNT_WIDTH{1'b0}};
    for (idx = 0; idx < ALLOC_MAX_NUM; idx = idx + 1) begin
        if (value[idx]) begin
            count_alloc_ones = count_alloc_ones + {{(COUNT_WIDTH-1){1'b0}}, 1'b1};
        end
    end
end
endfunction

function [COUNT_WIDTH-1:0] count_free_ones;
    input [FREE_MAX_NUM-1:0] value;
    integer idx;
begin
    count_free_ones = {COUNT_WIDTH{1'b0}};
    for (idx = 0; idx < FREE_MAX_NUM; idx = idx + 1) begin
        if (value[idx]) begin
            count_free_ones = count_free_ones + {{(COUNT_WIDTH-1){1'b0}}, 1'b1};
        end
    end
end
endfunction

function [ADDR_WIDTH-1:0] first_one_addr;
    input [ENTRY_NUM-1:0] value;
    integer idx;
    reg found;
begin
    first_one_addr = {ADDR_WIDTH{1'b0}};
    found = FALSE;
    for (idx = 0; idx < ENTRY_NUM; idx = idx + 1) begin
        if ((!found) && value[idx]) begin
            first_one_addr = idx[ADDR_WIDTH-1:0];
            found = TRUE;
        end
    end
end
endfunction

function [ENTRY_NUM-1:0] onehot_addr;
    input [ADDR_WIDTH-1:0] addr;
    integer idx;
begin
    onehot_addr = {ENTRY_NUM{1'b0}};
    for (idx = 0; idx < ENTRY_NUM; idx = idx + 1) begin
        if (idx[ADDR_WIDTH-1:0] == addr) begin
            onehot_addr[idx] = TRUE;
        end
    end
end
endfunction

generate
    for (gen_i = 0; gen_i < FREE_MAX_NUM; gen_i = gen_i + 1) begin : gen_free_inputs
        localparam integer GEN_I_VALUE = gen_i;
        reg earlier_free_match;
        integer earlier_idx;

        assign free_addrs[gen_i] = i_free_addrs[(gen_i+1)*ADDR_WIDTH-1 -: ADDR_WIDTH];
        assign free_addr_in_range[gen_i] = free_addrs[gen_i] < ENTRY_NUM;

        always @(*) begin
            earlier_free_match = FALSE;
            for (earlier_idx = 0; earlier_idx < GEN_I_VALUE; earlier_idx = earlier_idx + 1) begin
                if (i_free_valid[earlier_idx] && (free_addrs[earlier_idx] == free_addrs[gen_i])) begin
                    earlier_free_match = TRUE;
                end
            end
        end

        assign free_addr_unique[gen_i] = ~earlier_free_match;
        assign free_success[gen_i] =
            i_free_valid[gen_i] &
            free_addr_in_range[gen_i] &
            free_addr_unique[gen_i] &
            (~free_bitmap[free_addrs[gen_i]]);
        assign o_free_success[gen_i] = free_success[gen_i];
    end
endgenerate

wire [ENTRY_NUM-1:0] free_success_bitmap_comb [0:FREE_MAX_NUM];
assign free_success_bitmap_comb[0] = {ENTRY_NUM{1'b0}};
generate
    for (gen_i = 0; gen_i < FREE_MAX_NUM; gen_i = gen_i + 1) begin : gen_free_bitmap_comb
        assign free_success_bitmap_comb[gen_i+1] =
            free_success_bitmap_comb[gen_i] |
            (free_success[gen_i] ? onehot_addr(free_addrs[gen_i]) : {ENTRY_NUM{1'b0}});
    end
endgenerate

assign alloc_search_bitmap[0] = free_bitmap | free_success_bitmap_comb[FREE_MAX_NUM];

generate
    for (gen_i = 0; gen_i < ALLOC_MAX_NUM; gen_i = gen_i + 1) begin : gen_alloc_outputs
        assign alloc_valid[gen_i] = i_alloc_req[gen_i] & (|alloc_search_bitmap[gen_i]);
        assign alloc_addrs[gen_i] = first_one_addr(alloc_search_bitmap[gen_i]);
        assign o_alloc_valid[gen_i] = alloc_valid[gen_i];
        assign o_alloc_addrs[(gen_i+1)*ADDR_WIDTH-1 -: ADDR_WIDTH] = alloc_addrs[gen_i];
        assign alloc_search_bitmap[gen_i+1] =
            alloc_valid[gen_i] ?
            (alloc_search_bitmap[gen_i] & ~onehot_addr(alloc_addrs[gen_i])) :
            alloc_search_bitmap[gen_i];
    end
endgenerate

wire [ENTRY_NUM-1:0] alloc_success_bitmap_comb [0:ALLOC_MAX_NUM];
assign alloc_success_bitmap_comb[0] = {ENTRY_NUM{1'b0}};
generate
    for (gen_i = 0; gen_i < ALLOC_MAX_NUM; gen_i = gen_i + 1) begin : gen_alloc_bitmap_comb
        assign alloc_success_bitmap_comb[gen_i+1] =
            alloc_success_bitmap_comb[gen_i] |
            (alloc_valid[gen_i] ? onehot_addr(alloc_addrs[gen_i]) : {ENTRY_NUM{1'b0}});
    end
endgenerate
assign alloc_success_bitmap = alloc_success_bitmap_comb[ALLOC_MAX_NUM];

assign alloc_count = count_alloc_ones(alloc_valid);
assign free_success_count = count_free_ones(free_success);

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        free_bitmap <= {ENTRY_NUM{1'b1}};
        free_count <= ENTRY_NUM[COUNT_WIDTH-1:0];
    end else if (i_flush) begin
        free_bitmap <= {ENTRY_NUM{1'b1}};
        free_count <= ENTRY_NUM[COUNT_WIDTH-1:0];
    end else begin
        free_bitmap <= (free_bitmap | free_success_bitmap_comb[FREE_MAX_NUM]) &
                       (~alloc_success_bitmap);
        free_count <= free_count + free_success_count - alloc_count;
    end
end

assign o_free_count = free_count;
assign o_free_bitmap = free_bitmap;
assign o_empty = free_count == {COUNT_WIDTH{1'b0}};
assign o_full = free_count == ENTRY_NUM[COUNT_WIDTH-1:0];

endmodule
