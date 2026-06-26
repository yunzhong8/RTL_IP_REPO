/*
 * Compacting issue queue storage.
 *
 * Entries are kept age-ordered and densely packed at the front of the queue.
 * External select logic may inspect all entries through o_entry_valids and
 * o_entry_datas, then provide issued indexes through i_issue_idxs.
 */
module CompactIssueQueue #(
    parameter ENTRY_WIDTH = 8,
    parameter QUEUE_DEPTH = 8,
    parameter ENQUEUE_MAX_NUM = 2,
    parameter ISSUE_MAX_NUM = 2,
    parameter ADDR_WIDTH = $clog2(QUEUE_DEPTH),
    parameter COUNT_WIDTH = $clog2(QUEUE_DEPTH + 1)
)(
    input wire clk,
    input wire rst_n,
    input wire i_flush,

    input wire [ENQUEUE_MAX_NUM-1:0] i_enqueue_valid,
    input wire [ENTRY_WIDTH*ENQUEUE_MAX_NUM-1:0] i_enqueue_datas,
    output wire o_enqueue_allow,

    input wire [ISSUE_MAX_NUM-1:0] i_issue_valid,
    input wire [ADDR_WIDTH*ISSUE_MAX_NUM-1:0] i_issue_idxs,
    output wire [ISSUE_MAX_NUM-1:0] o_issue_success,
    input wire [QUEUE_DEPTH-1:0] i_kill_valids,

    output wire [QUEUE_DEPTH-1:0] o_entry_valids,
    output wire [ENTRY_WIDTH*QUEUE_DEPTH-1:0] o_entry_datas,
    output wire [COUNT_WIDTH-1:0] o_entry_count,
    output wire o_empty,
    output wire o_full
);

localparam TRUE = 1'b1;
localparam FALSE = 1'b0;
localparam [ENTRY_WIDTH-1:0] ZERO_ENTRY = {ENTRY_WIDTH{1'b0}};

integer int_i;
integer scan_i;
integer enqueue_i;
integer compact_ptr;
genvar gen_i;

reg [ENTRY_WIDTH-1:0] entries [0:QUEUE_DEPTH-1];
reg [QUEUE_DEPTH-1:0] entry_valids;
reg [COUNT_WIDTH-1:0] entry_count;

reg [ENTRY_WIDTH-1:0] next_entries [0:QUEUE_DEPTH-1];
reg [QUEUE_DEPTH-1:0] next_entry_valids;
reg [COUNT_WIDTH-1:0] next_entry_count;
reg enqueue_allow_reg;

wire [ADDR_WIDTH-1:0] issue_idxs [0:ISSUE_MAX_NUM-1];
wire [ENTRY_WIDTH-1:0] enqueue_datas [0:ENQUEUE_MAX_NUM-1];
wire [ISSUE_MAX_NUM-1:0] issue_idx_in_range;
wire [ISSUE_MAX_NUM-1:0] issue_idx_unique;
wire [ISSUE_MAX_NUM-1:0] issue_success;
wire [QUEUE_DEPTH-1:0] issue_kill;
wire [COUNT_WIDTH-1:0] issue_count;
wire [COUNT_WIDTH-1:0] enqueue_count;

function [COUNT_WIDTH-1:0] count_enqueue_ones;
    input [ENQUEUE_MAX_NUM-1:0] value;
    integer idx;
begin
    count_enqueue_ones = {COUNT_WIDTH{1'b0}};
    for (idx = 0; idx < ENQUEUE_MAX_NUM; idx = idx + 1) begin
        if (value[idx]) begin
            count_enqueue_ones = count_enqueue_ones + {{(COUNT_WIDTH-1){1'b0}}, 1'b1};
        end
    end
end
endfunction

function [COUNT_WIDTH-1:0] count_issue_ones;
    input [ISSUE_MAX_NUM-1:0] value;
    integer idx;
begin
    count_issue_ones = {COUNT_WIDTH{1'b0}};
    for (idx = 0; idx < ISSUE_MAX_NUM; idx = idx + 1) begin
        if (value[idx]) begin
            count_issue_ones = count_issue_ones + {{(COUNT_WIDTH-1){1'b0}}, 1'b1};
        end
    end
end
endfunction

generate
    for (gen_i = 0; gen_i < ENQUEUE_MAX_NUM; gen_i = gen_i + 1) begin : gen_enqueue_inputs
        assign enqueue_datas[gen_i] =
            i_enqueue_datas[(gen_i+1)*ENTRY_WIDTH-1 -: ENTRY_WIDTH];
    end
endgenerate

generate
    for (gen_i = 0; gen_i < ISSUE_MAX_NUM; gen_i = gen_i + 1) begin : gen_issue_inputs
        localparam integer GEN_I_VALUE = gen_i;
        reg earlier_issue_match;
        integer earlier_idx;

        assign issue_idxs[gen_i] =
            i_issue_idxs[(gen_i+1)*ADDR_WIDTH-1 -: ADDR_WIDTH];
        assign issue_idx_in_range[gen_i] = issue_idxs[gen_i] < QUEUE_DEPTH;

        always @(*) begin
            earlier_issue_match = FALSE;
            for (earlier_idx = 0; earlier_idx < GEN_I_VALUE; earlier_idx = earlier_idx + 1) begin
                if (i_issue_valid[earlier_idx] && (issue_idxs[earlier_idx] == issue_idxs[gen_i])) begin
                    earlier_issue_match = TRUE;
                end
            end
        end

        assign issue_idx_unique[gen_i] = ~earlier_issue_match;
        assign issue_success[gen_i] =
            i_issue_valid[gen_i] &
            issue_idx_in_range[gen_i] &
            issue_idx_unique[gen_i] &
            entry_valids[issue_idxs[gen_i]];
        assign o_issue_success[gen_i] = issue_success[gen_i];
    end
endgenerate

generate
    for (gen_i = 0; gen_i < QUEUE_DEPTH; gen_i = gen_i + 1) begin : gen_issue_kill
        reg kill_match;
        integer issue_i;

        always @(*) begin
            kill_match = FALSE;
            for (issue_i = 0; issue_i < ISSUE_MAX_NUM; issue_i = issue_i + 1) begin
                if (issue_success[issue_i] && (issue_idxs[issue_i] == gen_i[ADDR_WIDTH-1:0])) begin
                    kill_match = TRUE;
                end
            end
        end

        assign issue_kill[gen_i] = kill_match | i_kill_valids[gen_i];
        assign o_entry_valids[gen_i] = entry_valids[gen_i];
        assign o_entry_datas[(gen_i+1)*ENTRY_WIDTH-1 -: ENTRY_WIDTH] = entries[gen_i];
    end
endgenerate

assign issue_count = count_issue_ones(issue_success);
assign enqueue_count = count_enqueue_ones(i_enqueue_valid);

always @(*) begin
    for (int_i = 0; int_i < QUEUE_DEPTH; int_i = int_i + 1) begin
        next_entries[int_i] = ZERO_ENTRY;
        next_entry_valids[int_i] = FALSE;
    end

    compact_ptr = 0;

    for (scan_i = 0; scan_i < QUEUE_DEPTH; scan_i = scan_i + 1) begin
        if (entry_valids[scan_i] && (!issue_kill[scan_i])) begin
            if (compact_ptr < QUEUE_DEPTH) begin
                next_entries[compact_ptr] = entries[scan_i];
                next_entry_valids[compact_ptr] = TRUE;
            end
            compact_ptr = compact_ptr + 1;
        end
    end

    enqueue_allow_reg = (compact_ptr + enqueue_count) <= QUEUE_DEPTH;

    if (enqueue_allow_reg) begin
        for (enqueue_i = 0; enqueue_i < ENQUEUE_MAX_NUM; enqueue_i = enqueue_i + 1) begin
            if (i_enqueue_valid[enqueue_i]) begin
                if (compact_ptr < QUEUE_DEPTH) begin
                    next_entries[compact_ptr] = enqueue_datas[enqueue_i];
                    next_entry_valids[compact_ptr] = TRUE;
                end
                compact_ptr = compact_ptr + 1;
            end
        end
    end

    next_entry_count = compact_ptr[COUNT_WIDTH-1:0];
end

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        entry_valids <= {QUEUE_DEPTH{1'b0}};
        entry_count <= {COUNT_WIDTH{1'b0}};
        for (int_i = 0; int_i < QUEUE_DEPTH; int_i = int_i + 1) begin
            entries[int_i] <= ZERO_ENTRY;
        end
    end else if (i_flush) begin
        entry_valids <= {QUEUE_DEPTH{1'b0}};
        entry_count <= {COUNT_WIDTH{1'b0}};
        for (int_i = 0; int_i < QUEUE_DEPTH; int_i = int_i + 1) begin
            entries[int_i] <= ZERO_ENTRY;
        end
    end else begin
        entry_valids <= next_entry_valids;
        entry_count <= next_entry_count;
        for (int_i = 0; int_i < QUEUE_DEPTH; int_i = int_i + 1) begin
            entries[int_i] <= next_entries[int_i];
        end
    end
end

assign o_enqueue_allow = enqueue_allow_reg;
assign o_entry_count = entry_count;
assign o_empty = entry_count == {COUNT_WIDTH{1'b0}};
assign o_full = entry_count == QUEUE_DEPTH[COUNT_WIDTH-1:0];

endmodule
