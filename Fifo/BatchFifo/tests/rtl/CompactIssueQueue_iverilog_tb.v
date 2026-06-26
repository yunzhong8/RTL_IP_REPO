`timescale 1ns/1ps

module CompactIssueQueue_iverilog_tb;
    localparam ENTRY_WIDTH = 8;
    localparam QUEUE_DEPTH = 4;
    localparam ENQUEUE_MAX = 2;
    localparam ISSUE_MAX = 2;
    localparam ADDR_WIDTH = $clog2(QUEUE_DEPTH);
    localparam COUNT_WIDTH = $clog2(QUEUE_DEPTH + 1);

    reg clk;
    reg rst_n;
    reg i_flush;
    reg [ENQUEUE_MAX-1:0] i_enqueue_valid;
    reg [ENTRY_WIDTH*ENQUEUE_MAX-1:0] i_enqueue_datas;
    wire o_enqueue_allow;
    reg [ISSUE_MAX-1:0] i_issue_valid;
    reg [ADDR_WIDTH*ISSUE_MAX-1:0] i_issue_idxs;
    wire [ISSUE_MAX-1:0] o_issue_success;
    wire [QUEUE_DEPTH-1:0] o_entry_valids;
    wire [ENTRY_WIDTH*QUEUE_DEPTH-1:0] o_entry_datas;
    wire [COUNT_WIDTH-1:0] o_entry_count;
    wire o_empty;
    wire o_full;

    CompactIssueQueue #(
        .ENTRY_WIDTH(ENTRY_WIDTH),
        .QUEUE_DEPTH(QUEUE_DEPTH),
        .ENQUEUE_MAX_NUM(ENQUEUE_MAX),
        .ISSUE_MAX_NUM(ISSUE_MAX)
    ) dut (
        .clk(clk),
        .rst_n(rst_n),
        .i_flush(i_flush),
        .i_enqueue_valid(i_enqueue_valid),
        .i_enqueue_datas(i_enqueue_datas),
        .o_enqueue_allow(o_enqueue_allow),
        .i_issue_valid(i_issue_valid),
        .i_issue_idxs(i_issue_idxs),
        .o_issue_success(o_issue_success),
        .i_kill_valids({QUEUE_DEPTH{1'b0}}),
        .o_entry_valids(o_entry_valids),
        .o_entry_datas(o_entry_datas),
        .o_entry_count(o_entry_count),
        .o_empty(o_empty),
        .o_full(o_full)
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

    function [ENTRY_WIDTH-1:0] entry_data;
        input integer idx;
        begin
            entry_data = o_entry_datas[(idx+1)*ENTRY_WIDTH-1 -: ENTRY_WIDTH];
        end
    endfunction

    initial begin
        rst_n = 1'b0;
        i_flush = 1'b0;
        i_enqueue_valid = {ENQUEUE_MAX{1'b0}};
        i_enqueue_datas = {ENTRY_WIDTH*ENQUEUE_MAX{1'b0}};
        i_issue_valid = {ISSUE_MAX{1'b0}};
        i_issue_idxs = {ADDR_WIDTH*ISSUE_MAX{1'b0}};
        repeat (2) tick();
        rst_n = 1'b1;
        tick();

        check(o_empty, "queue should reset empty");
        check(o_entry_count == 0, "entry_count should reset to zero");
        check(o_enqueue_allow, "empty queue should allow enqueue");

        i_enqueue_valid = 2'b11;
        i_enqueue_datas = {8'hb2, 8'ha1};
        #1;
        check(o_enqueue_allow, "two writes should fit in empty queue");
        tick();
        i_enqueue_valid = 2'b00;
        #1;
        check(o_entry_count == 2, "two enqueues should create two entries");
        check(o_entry_valids == 4'b0011, "first two entries should be valid");
        check(entry_data(0) == 8'ha1, "entry 0 should hold first enqueue lane");
        check(entry_data(1) == 8'hb2, "entry 1 should hold second enqueue lane");

        i_enqueue_valid = 2'b11;
        i_enqueue_datas = {8'hd4, 8'hc3};
        tick();
        i_enqueue_valid = 2'b00;
        #1;
        check(o_full, "queue should be full after four entries");
        check(o_entry_count == 4, "entry_count should be four");

        i_issue_valid = 2'b11;
        i_issue_idxs = {2'd3, 2'd1};
        #1;
        check(o_issue_success == 2'b11, "issue lanes 1 and 3 should both succeed");
        tick();
        i_issue_valid = 2'b00;
        #1;
        check(o_entry_count == 2, "issuing two entries should leave two");
        check(o_entry_valids == 4'b0011, "remaining entries should be compacted to front");
        check(entry_data(0) == 8'ha1, "entry 0 should keep oldest survivor");
        check(entry_data(1) == 8'hc3, "entry 1 should keep next survivor");

        i_issue_valid = 2'b01;
        i_issue_idxs = {2'd0, 2'd0};
        i_enqueue_valid = 2'b11;
        i_enqueue_datas = {8'hf6, 8'he5};
        #1;
        check(o_enqueue_allow, "same-cycle issue should make room for two enqueues");
        tick();
        i_issue_valid = 2'b00;
        i_enqueue_valid = 2'b00;
        #1;
        check(o_entry_count == 3, "one issue plus two enqueues should leave three entries");
        check(entry_data(0) == 8'hc3, "survivor should compact before new entries");
        check(entry_data(1) == 8'he5, "first new entry should append after survivors");
        check(entry_data(2) == 8'hf6, "second new entry should append after first new entry");

        i_issue_valid = 2'b11;
        i_issue_idxs = {2'd1, 2'd1};
        #1;
        check(o_issue_success == 2'b01, "duplicate issue index should only succeed once");
        tick();
        i_issue_valid = 2'b00;
        #1;
        check(o_entry_count == 2, "duplicate issue should remove only one entry");
        check(entry_data(0) == 8'hc3, "entry before duplicate issue target should remain");
        check(entry_data(1) == 8'hf6, "entry after duplicate issue target should compact");

        i_flush = 1'b1;
        tick();
        i_flush = 1'b0;
        #1;
        check(o_empty, "flush should empty queue");

        $display("CompactIssueQueue_iverilog_tb PASS");
        $finish;
    end
endmodule
