`timescale 1ns/1ps

module BranchPredictor_iverilog_tb;
    localparam PC_WIDTH = 32;
    localparam READ_PORTS = 4;
    localparam SET_NUM = 4;
    localparam WAY_NUM = 2;
    localparam TAG_WIDTH = 8;
    localparam TARGET_WIDTH = 32;
    localparam BHT_WIDTH = 2;

    reg clk;
    reg rst_n;
    reg [READ_PORTS-1:0] read_valid;
    reg [READ_PORTS*PC_WIDTH-1:0] read_pc;
    wire [READ_PORTS-1:0] hit;
    wire [READ_PORTS*TARGET_WIDTH-1:0] target;
    wire [READ_PORTS*BHT_WIDTH-1:0] counter;
    wire [READ_PORTS-1:0] predict_taken;
    reg update_valid;
    reg [PC_WIDTH-1:0] update_pc;
    reg update_taken;
    reg [PC_WIDTH-1:0] update_target;

    BranchPredictor #(
        .PC_WIDTH(PC_WIDTH),
        .READ_PORTS(READ_PORTS),
        .SET_NUM(SET_NUM),
        .WAY_NUM(WAY_NUM),
        .TAG_WIDTH(TAG_WIDTH),
        .TARGET_WIDTH(TARGET_WIDTH),
        .BHT_WIDTH(BHT_WIDTH)
    ) dut (
        .clk(clk),
        .rst_n(rst_n),
        .read_valid(read_valid),
        .read_pc(read_pc),
        .hit(hit),
        .target(target),
        .counter(counter),
        .predict_taken(predict_taken),
        .update_valid(update_valid),
        .update_pc(update_pc),
        .update_taken(update_taken),
        .update_target(update_target)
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

    function [PC_WIDTH-1:0] lane_target;
        input integer lane;
        begin
            lane_target = target[lane*TARGET_WIDTH +: TARGET_WIDTH];
        end
    endfunction

    function [BHT_WIDTH-1:0] lane_counter;
        input integer lane;
        begin
            lane_counter = counter[lane*BHT_WIDTH +: BHT_WIDTH];
        end
    endfunction

    task set_read_pc;
        input integer lane;
        input [PC_WIDTH-1:0] pc;
        begin
            read_pc[lane*PC_WIDTH +: PC_WIDTH] = pc;
        end
    endtask

    task train;
        input [PC_WIDTH-1:0] pc;
        input taken;
        input [PC_WIDTH-1:0] tgt;
        begin
            update_valid = 1'b1;
            update_pc = pc;
            update_taken = taken;
            update_target = tgt;
            tick();
            update_valid = 1'b0;
            update_taken = 1'b0;
            update_target = {PC_WIDTH{1'b0}};
            #1;
        end
    endtask

    initial begin
        rst_n = 1'b0;
        read_valid = {READ_PORTS{1'b0}};
        read_pc = {READ_PORTS*PC_WIDTH{1'b0}};
        update_valid = 1'b0;
        update_pc = {PC_WIDTH{1'b0}};
        update_taken = 1'b0;
        update_target = {PC_WIDTH{1'b0}};
        repeat (2) tick();
        rst_n = 1'b1;
        tick();

        read_valid = 4'b0001;
        set_read_pc(0, 32'h8000_1000);
        #1;
        check(hit[0] == 1'b0, "reset read should miss");
        check(lane_counter(0) == 2'b01, "miss counter should be weak not taken");
        check(predict_taken[0] == 1'b0, "miss should predict not taken");

        train(32'h8000_1000, 1'b1, 32'h8000_2000);
        read_valid = 4'b0001;
        set_read_pc(0, 32'h8000_1000);
        #1;
        check(hit[0] == 1'b1, "trained pc should hit");
        check(lane_target(0) == 32'h8000_2000, "trained target should read back");
        check(lane_counter(0) == 2'b10, "taken update from weak not taken should become weak taken");
        check(predict_taken[0] == 1'b1, "weak taken should predict taken");

        train(32'h8000_1000, 1'b0, 32'h8000_2004);
        read_valid = 4'b0001;
        set_read_pc(0, 32'h8000_1000);
        #1;
        check(hit[0] == 1'b1, "updated pc should still hit");
        check(lane_target(0) == 32'h8000_2004, "hit update should refresh target");
        check(lane_counter(0) == 2'b01, "not taken should decrement counter");
        check(predict_taken[0] == 1'b0, "weak not taken should not predict taken");

        train(32'h8000_1000, 1'b1, 32'h8000_2000);
        train(32'h8000_1010, 1'b1, 32'h8000_2010);
        read_valid = 4'b0011;
        set_read_pc(0, 32'h8000_1000);
        set_read_pc(1, 32'h8000_1010);
        #1;
        check(hit[1:0] == 2'b11, "two ways in one set should both hit");
        check(lane_target(0) == 32'h8000_2000, "lane0 target should match way0 entry");
        check(lane_target(1) == 32'h8000_2010, "lane1 target should match way1 entry");

        train(32'h8000_1020, 1'b1, 32'h8000_2020);
        read_valid = 4'b0111;
        set_read_pc(0, 32'h8000_1000);
        set_read_pc(1, 32'h8000_1010);
        set_read_pc(2, 32'h8000_1020);
        #1;
        check(hit[2] == 1'b1, "replacement entry should hit");
        check((hit[0] + hit[1] + hit[2]) == 2, "2-way set should keep only two colliding tags");

        train(32'h8000_1004, 1'b1, 32'h8000_3004);
        train(32'h8000_1008, 1'b0, 32'h8000_3008);
        train(32'h8000_100c, 1'b1, 32'h8000_300c);
        read_valid = 4'b1111;
        set_read_pc(0, 32'h8000_1004);
        set_read_pc(1, 32'h8000_1008);
        set_read_pc(2, 32'h8000_100c);
        set_read_pc(3, 32'h8000_1020);
        #1;
        check(hit[0] && hit[1] && hit[2] && hit[3], "all four read ports should return independent hits");
        check(lane_target(0) == 32'h8000_3004, "lane0 multiport target");
        check(lane_target(1) == 32'h8000_3008, "lane1 multiport target");
        check(lane_target(2) == 32'h8000_300c, "lane2 multiport target");
        check(lane_target(3) == 32'h8000_2020, "lane3 multiport target");
        check(predict_taken[0] == 1'b1, "lane0 predicts taken");
        check(predict_taken[1] == 1'b0, "lane1 predicts not taken");
        check(predict_taken[2] == 1'b1, "lane2 predicts taken");
        check(predict_taken[3] == 1'b1, "lane3 predicts taken");

        $display("BranchPredictor_iverilog_tb PASS");
        $finish;
    end
endmodule
