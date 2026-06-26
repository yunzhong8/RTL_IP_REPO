/*
 * Configurable batch FIFO.
 *
 * Default mode keeps the original BatchFIFO style:
 *   write address = head_ptr + lane
 *   read address  = tail_ptr + lane
 *   clear address = tail_ptr + lane
 *
 * Out-of-order modes replace the corresponding address with an external
 * address vector. Data is stored in fixed slots, and valid_fifo_mem is the
 * source of truth for whether a slot currently contains an item.
 */
module BatchFifoConfigurable #(
    parameter DATA_WIDTH = 8,
    parameter FIFO_DEPTH = 16,
    parameter FIFO_WRITE_MAX_NUM = 4,
    parameter FIFO_READ_MAX_NUM = 4,
    parameter FIFO_CLEAR_MAX_NUM = 4,
    parameter WRITE_OUT_OF_ORDER = 0,
    parameter READ_OUT_OF_ORDER = 0,
    parameter CLEAR_OUT_OF_ORDER = 0,
    parameter ADDR_WIDTH = $clog2(FIFO_DEPTH),
    parameter COUNT_WIDTH = $clog2(FIFO_DEPTH + 1)
)(
    input wire clk,
    input wire rst_n,

    input wire [FIFO_WRITE_MAX_NUM-1:0] i_write_enable_vector,
    input wire [ADDR_WIDTH*FIFO_WRITE_MAX_NUM-1:0] i_write_addrs,
    input wire [DATA_WIDTH*FIFO_WRITE_MAX_NUM-1:0] i_write_datas,
    output wire o_write_success,
    output wire [FIFO_WRITE_MAX_NUM-1:0] o_write_lane_success,

    input wire i_read_enable,
    input wire [ADDR_WIDTH*FIFO_READ_MAX_NUM-1:0] i_read_addrs,
    output wire [DATA_WIDTH*FIFO_READ_MAX_NUM-1:0] o_read_datas,
    output wire [FIFO_READ_MAX_NUM-1:0] o_read_valids,

    input wire [FIFO_CLEAR_MAX_NUM-1:0] i_clear_enable_vector,
    input wire [ADDR_WIDTH*FIFO_CLEAR_MAX_NUM-1:0] i_clear_addrs,
    output wire [FIFO_CLEAR_MAX_NUM-1:0] o_clear_lane_success,

    input wire i_flush,
    output wire [ADDR_WIDTH-1:0] o_head_ptr,
    output wire [ADDR_WIDTH-1:0] o_tail_ptr,
    output wire o_fifo_empty,
    output wire o_fifo_full,
    output wire [COUNT_WIDTH-1:0] o_item_count
);

localparam TRUE = 1'b1;
localparam FALSE = 1'b0;
localparam [DATA_WIDTH-1:0] ZERO_WORD = {DATA_WIDTH{1'b0}};

genvar gen_i;
integer int_i;
integer int_j;

reg [DATA_WIDTH-1:0] data_fifo_mem [0:FIFO_DEPTH-1];
reg valid_fifo_mem [0:FIFO_DEPTH-1];
reg [ADDR_WIDTH-1:0] head_ptr;
reg [ADDR_WIDTH-1:0] tail_ptr;
reg [COUNT_WIDTH-1:0] item_count;

wire [ADDR_WIDTH-1:0] write_ptrs [0:FIFO_WRITE_MAX_NUM-1];
wire [ADDR_WIDTH-1:0] read_ptrs [0:FIFO_READ_MAX_NUM-1];
wire [ADDR_WIDTH-1:0] clear_ptrs [0:FIFO_CLEAR_MAX_NUM-1];
wire [DATA_WIDTH-1:0] write_datas [0:FIFO_WRITE_MAX_NUM-1];

wire [FIFO_WRITE_MAX_NUM-1:0] write_slot_ok;
wire [FIFO_WRITE_MAX_NUM-1:0] write_addr_unique;
wire [FIFO_WRITE_MAX_NUM-1:0] write_lane_success;
wire [FIFO_CLEAR_MAX_NUM-1:0] clear_lane_success;
wire [COUNT_WIDTH-1:0] write_req_count;
wire [COUNT_WIDTH-1:0] write_fire_count;
wire [COUNT_WIDTH-1:0] clear_fire_count;
wire enough_space;
wire write_addrs_unique;
wire write_slots_ok;
wire write_req_valid;

function [ADDR_WIDTH-1:0] ptr_add;
    input [ADDR_WIDTH-1:0] base;
    input integer offset;
    integer value;
begin
    value = base + offset;
    while (value >= FIFO_DEPTH) begin
        value = value - FIFO_DEPTH;
    end
    ptr_add = value;
end
endfunction

function [COUNT_WIDTH-1:0] count_write_ones;
    input [FIFO_WRITE_MAX_NUM-1:0] value;
    integer idx;
begin
    count_write_ones = {COUNT_WIDTH{1'b0}};
    for (idx = 0; idx < FIFO_WRITE_MAX_NUM; idx = idx + 1) begin
        if (value[idx]) begin
            count_write_ones = count_write_ones + {{(COUNT_WIDTH-1){1'b0}}, 1'b1};
        end
    end
end
endfunction

function [COUNT_WIDTH-1:0] count_clear_ones;
    input [FIFO_CLEAR_MAX_NUM-1:0] value;
    integer idx;
begin
    count_clear_ones = {COUNT_WIDTH{1'b0}};
    for (idx = 0; idx < FIFO_CLEAR_MAX_NUM; idx = idx + 1) begin
        if (value[idx]) begin
            count_clear_ones = count_clear_ones + {{(COUNT_WIDTH-1){1'b0}}, 1'b1};
        end
    end
end
endfunction

generate
    for (gen_i = 0; gen_i < FIFO_WRITE_MAX_NUM; gen_i = gen_i + 1) begin : gen_write_inputs
        assign write_datas[gen_i] = i_write_datas[(gen_i+1)*DATA_WIDTH-1:gen_i*DATA_WIDTH];
        assign write_ptrs[gen_i] = WRITE_OUT_OF_ORDER ?
            i_write_addrs[(gen_i+1)*ADDR_WIDTH-1:gen_i*ADDR_WIDTH] :
            ptr_add(head_ptr, gen_i);
    end
endgenerate

generate
    for (gen_i = 0; gen_i < FIFO_READ_MAX_NUM; gen_i = gen_i + 1) begin : gen_read_outputs
        assign read_ptrs[gen_i] = READ_OUT_OF_ORDER ?
            i_read_addrs[(gen_i+1)*ADDR_WIDTH-1:gen_i*ADDR_WIDTH] :
            ptr_add(tail_ptr, gen_i);
        assign o_read_datas[(gen_i+1)*DATA_WIDTH-1:gen_i*DATA_WIDTH] =
            i_read_enable ? data_fifo_mem[read_ptrs[gen_i]] : ZERO_WORD;
        assign o_read_valids[gen_i] =
            i_read_enable & valid_fifo_mem[read_ptrs[gen_i]];
    end
endgenerate

generate
    for (gen_i = 0; gen_i < FIFO_CLEAR_MAX_NUM; gen_i = gen_i + 1) begin : gen_clear_inputs
        localparam integer GEN_I_VALUE = gen_i;
        reg earlier_clear_match;
        integer earlier_clear_idx;

        always @(*) begin
            earlier_clear_match = FALSE;
            for (earlier_clear_idx = 0; earlier_clear_idx < GEN_I_VALUE; earlier_clear_idx = earlier_clear_idx + 1) begin
                if (i_clear_enable_vector[earlier_clear_idx] &&
                    (clear_ptrs[earlier_clear_idx] == clear_ptrs[gen_i])) begin
                    earlier_clear_match = TRUE;
                end
            end
        end

        assign clear_ptrs[gen_i] = CLEAR_OUT_OF_ORDER ?
            i_clear_addrs[(gen_i+1)*ADDR_WIDTH-1:gen_i*ADDR_WIDTH] :
            ptr_add(tail_ptr, gen_i);
        assign clear_lane_success[gen_i] =
            i_clear_enable_vector[gen_i] &
            valid_fifo_mem[clear_ptrs[gen_i]] &
            (~earlier_clear_match);
        assign o_clear_lane_success[gen_i] = clear_lane_success[gen_i];
    end
endgenerate

generate
    for (gen_i = 0; gen_i < FIFO_WRITE_MAX_NUM; gen_i = gen_i + 1) begin : gen_write_checks
        wire cleared_same_slot;
        wire duplicate_addr;

        if (FIFO_CLEAR_MAX_NUM == 0) begin : gen_no_clear_same_slot
            assign cleared_same_slot = FALSE;
        end else begin : gen_clear_same_slot
            reg clear_match;
            integer clear_idx;
            always @(*) begin
                clear_match = FALSE;
                for (clear_idx = 0; clear_idx < FIFO_CLEAR_MAX_NUM; clear_idx = clear_idx + 1) begin
                    if (clear_lane_success[clear_idx] && (clear_ptrs[clear_idx] == write_ptrs[gen_i])) begin
                        clear_match = TRUE;
                    end
                end
            end
            assign cleared_same_slot = clear_match;
        end

        reg duplicate_match;
        integer write_idx;
        always @(*) begin
            duplicate_match = FALSE;
            for (write_idx = 0; write_idx < FIFO_WRITE_MAX_NUM; write_idx = write_idx + 1) begin
                if ((write_idx != gen_i) &&
                    i_write_enable_vector[gen_i] &&
                    i_write_enable_vector[write_idx] &&
                    (write_ptrs[gen_i] == write_ptrs[write_idx])) begin
                    duplicate_match = TRUE;
                end
            end
        end
        assign duplicate_addr = duplicate_match;

        assign write_slot_ok[gen_i] =
            (~i_write_enable_vector[gen_i]) |
            (~valid_fifo_mem[write_ptrs[gen_i]]) |
            cleared_same_slot;
        assign write_addr_unique[gen_i] = ~duplicate_addr;
        assign write_lane_success[gen_i] = i_write_enable_vector[gen_i] & o_write_success;
        assign o_write_lane_success[gen_i] = write_lane_success[gen_i];
    end
endgenerate

assign write_req_count = count_write_ones(i_write_enable_vector);
assign clear_fire_count = count_clear_ones(clear_lane_success);
assign enough_space = (item_count - clear_fire_count + write_req_count) <= FIFO_DEPTH[COUNT_WIDTH-1:0];
assign write_addrs_unique = &write_addr_unique;
assign write_slots_ok = &write_slot_ok;
assign write_req_valid = |i_write_enable_vector;
assign o_write_success = write_req_valid & enough_space & write_addrs_unique & write_slots_ok;
assign write_fire_count = o_write_success ? write_req_count : {COUNT_WIDTH{1'b0}};

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        head_ptr <= {ADDR_WIDTH{1'b0}};
        tail_ptr <= {ADDR_WIDTH{1'b0}};
        item_count <= {COUNT_WIDTH{1'b0}};
        for (int_i = 0; int_i < FIFO_DEPTH; int_i = int_i + 1) begin
            data_fifo_mem[int_i] <= ZERO_WORD;
            valid_fifo_mem[int_i] <= FALSE;
        end
    end else if (i_flush) begin
        head_ptr <= {ADDR_WIDTH{1'b0}};
        tail_ptr <= {ADDR_WIDTH{1'b0}};
        item_count <= {COUNT_WIDTH{1'b0}};
        for (int_i = 0; int_i < FIFO_DEPTH; int_i = int_i + 1) begin
            data_fifo_mem[int_i] <= ZERO_WORD;
            valid_fifo_mem[int_i] <= FALSE;
        end
    end else begin
        for (int_i = 0; int_i < FIFO_CLEAR_MAX_NUM; int_i = int_i + 1) begin
            if (clear_lane_success[int_i]) begin
                valid_fifo_mem[clear_ptrs[int_i]] <= FALSE;
            end
        end

        if (o_write_success) begin
            for (int_j = 0; int_j < FIFO_WRITE_MAX_NUM; int_j = int_j + 1) begin
                if (i_write_enable_vector[int_j]) begin
                    data_fifo_mem[write_ptrs[int_j]] <= write_datas[int_j];
                    valid_fifo_mem[write_ptrs[int_j]] <= TRUE;
                end
            end
        end

        head_ptr <= ptr_add(head_ptr, write_fire_count);
        tail_ptr <= ptr_add(tail_ptr, clear_fire_count);
        item_count <= item_count - clear_fire_count + write_fire_count;
    end
end

assign o_head_ptr = head_ptr;
assign o_tail_ptr = tail_ptr;
assign o_fifo_empty = (item_count == {COUNT_WIDTH{1'b0}});
assign o_fifo_full = (item_count == FIFO_DEPTH[COUNT_WIDTH-1:0]);
assign o_item_count = item_count;

endmodule
