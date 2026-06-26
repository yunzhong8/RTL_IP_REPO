`timescale 1ns/1ps

module PipeTypeAllocate_iverilog_tb;
    localparam PIPE_NUM = 4;
    localparam REQ_NUM = 2;
    localparam TYPE_WIDTH = 2;
    localparam PIPE_INDEX_WIDTH = $clog2(PIPE_NUM);

    localparam TYPE_MEM = 2'd0;
    localparam TYPE_ALU = 2'd1;
    localparam TYPE_BRU = 2'd2;

    reg [TYPE_WIDTH*PIPE_NUM-1:0] i_pipe_type_vec;
    reg [PIPE_NUM-1:0] i_pipe_ready_vec;
    reg [TYPE_WIDTH*REQ_NUM-1:0] i_req_type_vec;
    reg [REQ_NUM-1:0] i_req_valid_vec;
    wire [REQ_NUM-1:0] o_req_can_use_vec;
    wire [PIPE_INDEX_WIDTH*REQ_NUM-1:0] o_req_pipe_index_vec;
    wire [PIPE_NUM-1:0] o_pipe_used_vec;
    wire o_all_req_can_use;

    PipeTypeAllocate #(
        .PIPE_NUM(PIPE_NUM),
        .REQ_NUM(REQ_NUM),
        .TYPE_WIDTH(TYPE_WIDTH)
    ) dut (
        .i_pipe_type_vec(i_pipe_type_vec),
        .i_pipe_ready_vec(i_pipe_ready_vec),
        .i_req_type_vec(i_req_type_vec),
        .i_req_valid_vec(i_req_valid_vec),
        .o_req_can_use_vec(o_req_can_use_vec),
        .o_req_pipe_index_vec(o_req_pipe_index_vec),
        .o_pipe_used_vec(o_pipe_used_vec),
        .o_all_req_can_use(o_all_req_can_use)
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
        // pipe0=mem, pipe1=alu, pipe2=alu, pipe3=bru
        i_pipe_type_vec = {TYPE_BRU, TYPE_ALU, TYPE_ALU, TYPE_MEM};
        i_pipe_ready_vec = 4'b1111;
        i_req_valid_vec = 2'b11;

        i_req_type_vec = {TYPE_ALU, TYPE_ALU};
        #1;
        check(o_req_can_use_vec == 2'b11, "two ALU requests should both be accepted");
        check(o_req_pipe_index_vec[PIPE_INDEX_WIDTH-1:0] == 2'd1, "request 0 should use first ALU pipe");
        check(o_req_pipe_index_vec[2*PIPE_INDEX_WIDTH-1:PIPE_INDEX_WIDTH] == 2'd2, "request 1 should use second ALU pipe");
        check(o_pipe_used_vec == 4'b0110, "both ALU pipes should be marked used");
        check(o_all_req_can_use, "all valid requests should be accepted");

        i_pipe_ready_vec = 4'b1011; // pipe2 not ready
        #1;
        check(o_req_can_use_vec == 2'b01, "only one ALU request should be accepted when one ALU pipe is ready");
        check(!o_all_req_can_use, "all_req_can_use should drop when one valid request cannot allocate");

        i_pipe_ready_vec = 4'b1111;
        i_req_type_vec = {TYPE_BRU, TYPE_MEM};
        #1;
        check(o_req_can_use_vec == 2'b11, "MEM and BRU requests should be accepted");
        check(o_req_pipe_index_vec[PIPE_INDEX_WIDTH-1:0] == 2'd0, "MEM request should use pipe0");
        check(o_req_pipe_index_vec[2*PIPE_INDEX_WIDTH-1:PIPE_INDEX_WIDTH] == 2'd3, "BRU request should use pipe3");

        i_req_valid_vec = 2'b01;
        i_req_type_vec = {TYPE_ALU, TYPE_BRU};
        #1;
        check(o_req_can_use_vec == 2'b01, "invalid request lane should not allocate");
        check(o_pipe_used_vec == 4'b1000, "only valid BRU request should use pipe3");
        check(o_all_req_can_use, "invalid request lane should not make all_req_can_use fail");

        $display("PASS");
        $finish;
    end
endmodule
