`timescale 1ns/1ps

module AddrVecBMatch_iverilog_tb;
    localparam ADDR_WIDTH = 5;
    localparam ADDR_NUM = 4;
    localparam INDEX_WIDTH = $clog2(ADDR_NUM);

    reg [ADDR_WIDTH*ADDR_NUM-1:0] i_addr_vec;
    reg [ADDR_NUM-1:0] i_addr_vec_en;
    reg [ADDR_WIDTH-1:0] i_addr_b;
    reg i_addr_b_en;
    wire o_match;
    wire [ADDR_NUM-1:0] o_match_vec;
    wire [INDEX_WIDTH-1:0] o_match_index;

    AddrVecBMatch #(
        .ADDR_WIDTH(ADDR_WIDTH),
        .ADDR_NUM(ADDR_NUM)
    ) dut (
        .i_addr_vec(i_addr_vec),
        .i_addr_vec_en(i_addr_vec_en),
        .i_addr_b(i_addr_b),
        .i_addr_b_en(i_addr_b_en),
        .o_match(o_match),
        .o_match_vec(o_match_vec),
        .o_match_index(o_match_index)
    );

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

    initial begin
        i_addr_vec = {5'd3, 5'd2, 5'd1, 5'd0};
        i_addr_vec_en = 4'b1111;
        i_addr_b = 5'd4;
        i_addr_b_en = 1'b1;
        #1;
        check(!o_match, "no lane should match addr 4");
        check(o_match_vec == 4'b0000, "match vector should be zero when no lane matches");

        i_addr_b = 5'd2;
        #1;
        check(o_match, "lane should match addr 2");
        check(o_match_vec == 4'b0100, "lane 2 should match addr 2");
        check(o_match_index == 2'd2, "match index should point to lane 2");

        i_addr_vec = {5'd2, 5'd9, 5'd2, 5'd7};
        i_addr_b = 5'd2;
        #1;
        check(o_match_vec == 4'b1010, "multiple matching lanes should all be reported");
        check(o_match_index == 2'd1, "match index should choose the lowest matching lane");

        i_addr_vec_en = 4'b1000;
        #1;
        check(o_match_vec == 4'b1000, "disabled matching lanes should be ignored");
        check(o_match_index == 2'd3, "index should move to enabled matching lane");

        i_addr_b_en = 1'b0;
        #1;
        check(!o_match, "disabled B address should suppress matches");
        check(o_match_vec == 4'b0000, "disabled B address should clear match vector");

        $display("PASS");
        $finish;
    end
endmodule
