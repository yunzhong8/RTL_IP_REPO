`timescale 1ns/1ps
`include "DefineAluOp.vh"

module ArithLogicUnit_iverilog_tb;
    reg clk;
    reg rst_n;
    reg i_valid;
    reg i_flush;
    reg [31:0] i_x;
    reg [31:0] i_y;
    reg [4:0] i_aluop;
    wire o_ready;
    wire [31:0] o_alu_rl;
    wire [31:0] o_alu_rh;

    Arith_Logic_Unit #(`AluOperLen,`AluOpLen) dut(
        .clk(clk),
        .rst_n(rst_n),
        .i_valid(i_valid),
        .i_flush(i_flush),
        .i_x(i_x),
        .i_y(i_y),
        .i_aluop(i_aluop),
        .o_ready(o_ready),
        .o_alu_rl(o_alu_rl),
        .o_alu_rh(o_alu_rh)
    );

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    task check_comb;
        input [4:0] op;
        input [31:0] x;
        input [31:0] y;
        input [31:0] expect_data;
    begin
        @(negedge clk);
        i_valid = 1'b1;
        i_aluop = op;
        i_x = x;
        i_y = y;
        #1;
        if(!o_ready || o_alu_rl!==expect_data)begin
            $display("FAIL comb op=%0d x=%h y=%h got=%h ready=%b expect=%h",
                     op,x,y,o_alu_rl,o_ready,expect_data);
            $fatal;
        end
        @(negedge clk);
        i_valid = 1'b0;
    end
    endtask

    task check_wait;
        input [4:0] op;
        input [31:0] x;
        input [31:0] y;
        input [31:0] expect_data;
        integer timeout;
    begin
        @(negedge clk);
        i_valid = 1'b1;
        i_aluop = op;
        i_x = x;
        i_y = y;
        @(negedge clk);
        i_valid = 1'b0;
        timeout = 100;
        while(!o_ready && timeout>0)begin
            @(negedge clk);
            timeout = timeout-1;
        end
        if(timeout==0 || o_alu_rl!==expect_data)begin
            $display("FAIL wait op=%0d x=%h y=%h got=%h ready=%b expect=%h",
                     op,x,y,o_alu_rl,o_ready,expect_data);
            $fatal;
        end
    end
    endtask

    task check_flush_mul;
    begin
        @(negedge clk);
        i_valid = 1'b1;
        i_flush = 1'b0;
        i_aluop = `MulAluOp;
        i_x = 32'h0000_0007;
        i_y = 32'h0000_0009;
        @(negedge clk);
        i_valid = 1'b0;
        i_flush = 1'b1;
        @(negedge clk);
        i_flush = 1'b0;
        i_valid = 1'b1;
        i_aluop = `AddAluOp;
        i_x = 32'h0000_0001;
        i_y = 32'h0000_0002;
        #1;
        if(!o_ready || o_alu_rl!==32'h0000_0003)begin
            $display("FAIL flush mul got=%h ready=%b",o_alu_rl,o_ready);
            $fatal;
        end
        @(negedge clk);
        i_valid = 1'b0;
    end
    endtask

    initial begin
        rst_n = 1'b0;
        i_valid = 1'b0;
        i_flush = 1'b0;
        i_x = 32'b0;
        i_y = 32'b0;
        i_aluop = `AddAluOp;
        repeat(5) @(negedge clk);
        rst_n = 1'b1;

        check_comb(`AddAluOp,32'h0000_0011,32'h0000_0022,32'h0000_0033);
        check_comb(`SubAluOp,32'h0000_0011,32'h0000_0022,32'hffff_ffef);
        check_comb(`AndAluOp,32'hf0f0_55aa,32'h0ff0_ffff,32'h00f0_55aa);
        check_wait(`MulAluOp,32'h0000_0007,32'h0000_0009,32'h0000_003f);
        check_wait(`MulhAluOp,32'hffff_ffff,32'h0000_0002,32'hffff_ffff);
        check_wait(`MuluAluOp,32'hffff_ffff,32'h0000_0002,32'hffff_fffe);
        check_wait(`MulhuAluOp,32'hffff_ffff,32'h0000_0002,32'h0000_0001);
        check_wait(`DivAluOp,32'hffff_fff4,32'h0000_0003,32'hffff_fffc);
        check_wait(`ModAluOp,32'hffff_fff4,32'h0000_0003,32'h0000_0000);
        check_wait(`DivuAluOp,32'h0000_0014,32'h0000_0006,32'h0000_0003);
        check_wait(`ModuAluOp,32'h0000_0014,32'h0000_0006,32'h0000_0002);
        check_flush_mul();

        $display("ArithLogicUnit_iverilog_tb PASS");
        $finish;
    end
endmodule
