`timescale 1ns/1ps

module BatchFifoConfigurable_iverilog_tb;
    localparam DATA_WIDTH = 8;
    localparam FIFO_DEPTH = 8;
    localparam WRITE_MAX = 2;
    localparam READ_MAX = 2;
    localparam CLEAR_MAX = 2;
    localparam ADDR_WIDTH = $clog2(FIFO_DEPTH);

    reg clk;
    reg rst_n;
    reg i_flush;
    reg [WRITE_MAX-1:0] i_write_enable_vector;
    reg [ADDR_WIDTH*WRITE_MAX-1:0] i_write_addrs;
    reg [DATA_WIDTH*WRITE_MAX-1:0] i_write_datas;
    wire o_write_success;
    wire [WRITE_MAX-1:0] o_write_lane_success;
    reg i_read_enable;
    reg [ADDR_WIDTH*READ_MAX-1:0] i_read_addrs;
    wire [DATA_WIDTH*READ_MAX-1:0] o_read_datas;
    wire [READ_MAX-1:0] o_read_valids;
    reg [CLEAR_MAX-1:0] i_clear_enable_vector;
    reg [ADDR_WIDTH*CLEAR_MAX-1:0] i_clear_addrs;
    wire [CLEAR_MAX-1:0] o_clear_lane_success;
    wire [ADDR_WIDTH-1:0] o_head_ptr;
    wire [ADDR_WIDTH-1:0] o_tail_ptr;
    wire o_fifo_empty;
    wire o_fifo_full;
    wire [$clog2(FIFO_DEPTH+1)-1:0] o_item_count;
    wire seq_write_success;
    wire [DATA_WIDTH*READ_MAX-1:0] seq_read_datas;
    wire [READ_MAX-1:0] seq_read_valids;
    wire [ADDR_WIDTH-1:0] seq_head_ptr;
    wire [ADDR_WIDTH-1:0] seq_tail_ptr;
    wire [$clog2(FIFO_DEPTH+1)-1:0] seq_item_count;

    BatchFifoConfigurable #(
        .DATA_WIDTH(DATA_WIDTH),
        .FIFO_DEPTH(FIFO_DEPTH),
        .FIFO_WRITE_MAX_NUM(WRITE_MAX),
        .FIFO_READ_MAX_NUM(READ_MAX),
        .FIFO_CLEAR_MAX_NUM(CLEAR_MAX),
        .WRITE_OUT_OF_ORDER(1),
        .READ_OUT_OF_ORDER(1),
        .CLEAR_OUT_OF_ORDER(1)
    ) dut (
        .clk(clk),
        .rst_n(rst_n),
        .i_write_enable_vector(i_write_enable_vector),
        .i_write_addrs(i_write_addrs),
        .i_write_datas(i_write_datas),
        .o_write_success(o_write_success),
        .o_write_lane_success(o_write_lane_success),
        .i_read_enable(i_read_enable),
        .i_read_addrs(i_read_addrs),
        .o_read_datas(o_read_datas),
        .o_read_valids(o_read_valids),
        .i_clear_enable_vector(i_clear_enable_vector),
        .i_clear_addrs(i_clear_addrs),
        .o_clear_lane_success(o_clear_lane_success),
        .i_flush(i_flush),
        .o_head_ptr(o_head_ptr),
        .o_tail_ptr(o_tail_ptr),
        .o_fifo_empty(o_fifo_empty),
        .o_fifo_full(o_fifo_full),
        .o_item_count(o_item_count)
    );

    BatchFifoConfigurable #(
        .DATA_WIDTH(DATA_WIDTH),
        .FIFO_DEPTH(FIFO_DEPTH),
        .FIFO_WRITE_MAX_NUM(WRITE_MAX),
        .FIFO_READ_MAX_NUM(READ_MAX),
        .FIFO_CLEAR_MAX_NUM(CLEAR_MAX)
    ) seq_dut (
        .clk(clk),
        .rst_n(rst_n),
        .i_write_enable_vector(i_write_enable_vector),
        .i_write_addrs({ADDR_WIDTH*WRITE_MAX{1'b0}}),
        .i_write_datas(i_write_datas),
        .o_write_success(seq_write_success),
        .o_write_lane_success(),
        .i_read_enable(i_read_enable),
        .i_read_addrs({ADDR_WIDTH*READ_MAX{1'b0}}),
        .o_read_datas(seq_read_datas),
        .o_read_valids(seq_read_valids),
        .i_clear_enable_vector(i_clear_enable_vector),
        .i_clear_addrs({ADDR_WIDTH*CLEAR_MAX{1'b0}}),
        .o_clear_lane_success(),
        .i_flush(i_flush),
        .o_head_ptr(seq_head_ptr),
        .o_tail_ptr(seq_tail_ptr),
        .o_fifo_empty(),
        .o_fifo_full(),
        .o_item_count(seq_item_count)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    task check;
        input cond;
        input [255:0] msg;
        begin
            if (!cond) begin
                $display("FAIL: %0s", msg);
                $finish;
            end
        end
    endtask

    task tick;
        begin
            @(posedge clk);
            #1;
        end
    endtask

    initial begin
        rst_n = 1'b0;
        i_flush = 1'b0;
        i_write_enable_vector = 0;
        i_write_addrs = 0;
        i_write_datas = 0;
        i_read_enable = 1'b0;
        i_read_addrs = 0;
        i_clear_enable_vector = 0;
        i_clear_addrs = 0;
        repeat (2) tick();
        rst_n = 1'b1;
        tick();

        check(o_fifo_empty, "fifo should reset empty");
        check(o_item_count == 0, "item_count should reset to zero");

        i_write_enable_vector = 2'b11;
        i_write_datas = {8'h22, 8'h11};
        #1;
        check(seq_write_success, "sequential fifo should accept two writes");
        tick();
        i_write_enable_vector = 2'b00;
        i_read_enable = 1'b1;
        #1;
        check(seq_read_valids == 2'b11, "sequential read should use tail_ptr addresses");
        check(seq_read_datas[7:0] == 8'h11, "sequential lane 0 should read first pushed data");
        check(seq_read_datas[15:8] == 8'h22, "sequential lane 1 should read second pushed data");
        i_clear_enable_vector = 2'b01;
        #1;
        tick();
        i_clear_enable_vector = 2'b00;
        #1;
        check(seq_tail_ptr == 1, "sequential clear should advance tail pointer");
        check(seq_item_count == 1, "sequential clear should decrement item_count");

        i_flush = 1'b1;
        tick();
        i_flush = 1'b0;
        tick();

        i_write_enable_vector = 2'b11;
        i_write_addrs = {3'd5, 3'd2};
        i_write_datas = {8'hb5, 8'ha2};
        #1;
        check(o_write_success, "two unordered writes to empty slots should be accepted");
        tick();
        i_write_enable_vector = 2'b00;

        check(o_item_count == 2, "two accepted writes should increment item_count");
        check(o_head_ptr == 2, "head pointer should advance by accepted write count");

        i_read_enable = 1'b1;
        i_read_addrs = {3'd2, 3'd5};
        #1;
        check(o_read_valids == 2'b11, "unordered reads should see both written slots valid");
        check(o_read_datas[7:0] == 8'hb5, "read lane 0 should return slot 5 data");
        check(o_read_datas[15:8] == 8'ha2, "read lane 1 should return slot 2 data");

        i_clear_enable_vector = 2'b01;
        i_clear_addrs = {3'd0, 3'd5};
        #1;
        check(o_clear_lane_success[0], "clear lane should accept valid slot 5");
        tick();
        i_clear_enable_vector = 2'b00;

        check(o_item_count == 1, "clearing one valid slot should decrement item_count");
        i_read_addrs = {3'd2, 3'd5};
        #1;
        check(o_read_valids == 2'b10, "slot 5 should be invalid after clear while slot 2 remains valid");

        i_write_enable_vector = 2'b01;
        i_write_addrs = {3'd0, 3'd2};
        i_write_datas = {8'h00, 8'hcc};
        #1;
        check(!o_write_success, "write to occupied slot 2 should be rejected");
        tick();
        i_write_enable_vector = 2'b00;
        check(o_item_count == 1, "rejected write should not change item_count");

        i_write_enable_vector = 2'b11;
        i_write_addrs = {3'd6, 3'd6};
        i_write_datas = {8'h66, 8'h77};
        #1;
        check(!o_write_success, "duplicate write addresses should be rejected");
        tick();
        i_write_enable_vector = 2'b00;
        check(o_item_count == 1, "duplicate rejected write should not change item_count");

        i_clear_enable_vector = 2'b11;
        i_clear_addrs = {3'd2, 3'd2};
        #1;
        check(o_clear_lane_success == 2'b01, "duplicate clear addresses should only clear once");
        tick();
        i_clear_enable_vector = 2'b00;
        check(o_item_count == 0, "duplicate clear should decrement item_count once");
        check(o_fifo_empty, "fifo should be empty after final clear");

        $display("PASS");
        $finish;
    end
endmodule
