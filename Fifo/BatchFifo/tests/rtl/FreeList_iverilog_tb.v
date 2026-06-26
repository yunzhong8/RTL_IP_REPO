`timescale 1ns/1ps

module FreeList_iverilog_tb;
    localparam ENTRY_NUM = 8;
    localparam ALLOC_MAX = 2;
    localparam FREE_MAX = 2;
    localparam ADDR_WIDTH = $clog2(ENTRY_NUM);
    localparam COUNT_WIDTH = $clog2(ENTRY_NUM + 1);

    reg clk;
    reg rst_n;
    reg i_flush;
    reg [ALLOC_MAX-1:0] i_alloc_req;
    wire [ALLOC_MAX-1:0] o_alloc_valid;
    wire [ADDR_WIDTH*ALLOC_MAX-1:0] o_alloc_addrs;
    reg [FREE_MAX-1:0] i_free_valid;
    reg [ADDR_WIDTH*FREE_MAX-1:0] i_free_addrs;
    wire [FREE_MAX-1:0] o_free_success;
    wire [COUNT_WIDTH-1:0] o_free_count;
    wire [ENTRY_NUM-1:0] o_free_bitmap;
    wire o_empty;
    wire o_full;

    FreeList #(
        .ENTRY_NUM(ENTRY_NUM),
        .ALLOC_MAX_NUM(ALLOC_MAX),
        .FREE_MAX_NUM(FREE_MAX)
    ) dut (
        .clk(clk),
        .rst_n(rst_n),
        .i_flush(i_flush),
        .i_alloc_req(i_alloc_req),
        .o_alloc_valid(o_alloc_valid),
        .o_alloc_addrs(o_alloc_addrs),
        .i_free_valid(i_free_valid),
        .i_free_addrs(i_free_addrs),
        .o_free_success(o_free_success),
        .o_free_count(o_free_count),
        .o_free_bitmap(o_free_bitmap),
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

    function [ADDR_WIDTH-1:0] alloc_addr;
        input integer lane;
        begin
            alloc_addr = o_alloc_addrs[(lane+1)*ADDR_WIDTH-1 -: ADDR_WIDTH];
        end
    endfunction

    initial begin
        rst_n = 1'b0;
        i_flush = 1'b0;
        i_alloc_req = {ALLOC_MAX{1'b0}};
        i_free_valid = {FREE_MAX{1'b0}};
        i_free_addrs = {ADDR_WIDTH*FREE_MAX{1'b0}};
        repeat (2) tick();
        rst_n = 1'b1;
        tick();

        check(o_full, "freelist should reset full");
        check(!o_empty, "freelist should not reset empty");
        check(o_free_count == ENTRY_NUM[COUNT_WIDTH-1:0], "free_count should reset to ENTRY_NUM");
        check(o_free_bitmap == {ENTRY_NUM{1'b1}}, "all entries should reset free");

        i_alloc_req = 2'b11;
        #1;
        check(o_alloc_valid == 2'b11, "two allocations should be valid after reset");
        check(alloc_addr(0) == 0, "first allocated address should be 0");
        check(alloc_addr(1) == 1, "second allocated address should be 1");
        tick();
        i_alloc_req = 2'b00;
        #1;
        check(o_free_count == 6, "allocating two entries should decrement free_count");
        check(!o_free_bitmap[0] && !o_free_bitmap[1], "allocated entries should become busy");

        i_free_valid = 2'b01;
        i_free_addrs = {3'd0, 3'd0};
        #1;
        check(o_free_success == 2'b01, "freeing allocated entry 0 should succeed");
        tick();
        i_free_valid = 2'b00;
        #1;
        check(o_free_count == 7, "freeing one entry should increment free_count");
        check(o_free_bitmap[0], "freed entry should become available");

        i_free_valid = 2'b11;
        i_free_addrs = {3'd0, 3'd0};
        #1;
        check(o_free_success == 2'b00, "double free of already-free entry should fail");
        tick();
        i_free_valid = 2'b00;
        #1;
        check(o_free_count == 7, "failed double free should not change free_count");

        i_alloc_req = 2'b11;
        i_free_valid = 2'b01;
        i_free_addrs = {3'd0, 3'd1};
        #1;
        check(o_free_success == 2'b01, "freeing busy entry 1 should succeed while allocating");
        check(o_alloc_valid == 2'b11, "alloc should still grant two lanes with same-cycle free");
        tick();
        i_alloc_req = 2'b00;
        i_free_valid = 2'b00;
        #1;
        check(o_free_count == 6, "two allocs and one free should net decrement free_count by one");

        i_flush = 1'b1;
        tick();
        i_flush = 1'b0;
        #1;
        check(o_full, "flush should restore full freelist");
        check(o_free_count == ENTRY_NUM[COUNT_WIDTH-1:0], "flush should restore free_count");

        $display("FreeList_iverilog_tb PASS");
        $finish;
    end
endmodule
