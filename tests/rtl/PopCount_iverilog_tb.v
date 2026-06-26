`timescale 1ns/1ps

module PopCount_iverilog_tb;
    reg [1:0] bits2;
    wire [1:0] count2;
    reg [5:0] bits6;
    wire [2:0] count6;

    PopCount #(
        .WIDTH(2)
    ) pop2 (
        .i_bits(bits2),
        .o_count(count2)
    );

    PopCount #(
        .WIDTH(6)
    ) pop6 (
        .i_bits(bits6),
        .o_count(count6)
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
        bits2 = 2'b00; #1; check(count2 == 2'd0, "2-bit zero count");
        bits2 = 2'b01; #1; check(count2 == 2'd1, "2-bit one count lane0");
        bits2 = 2'b10; #1; check(count2 == 2'd1, "2-bit one count lane1");
        bits2 = 2'b11; #1; check(count2 == 2'd2, "2-bit two count");

        bits6 = 6'b000000; #1; check(count6 == 3'd0, "6-bit zero count");
        bits6 = 6'b101010; #1; check(count6 == 3'd3, "6-bit alternating count");
        bits6 = 6'b111111; #1; check(count6 == 3'd6, "6-bit full count");

        $display("PASS");
        $finish;
    end
endmodule
