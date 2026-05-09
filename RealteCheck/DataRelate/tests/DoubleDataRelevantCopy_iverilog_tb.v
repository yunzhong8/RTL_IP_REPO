`timescale 1ns/1ps

module DoubleDataRelevantCopy_iverilog_tb;
    localparam RegsAddrLen = 5;
    localparam RegsDataLen = 32;
    localparam RInstNum = 2;
    localparam ReadDataLen = RegsDataLen*2;
    localparam ReadAddrLen = RegsAddrLen*2+2;
    localparam RectifyDataLen = (RegsDataLen+1)*2;

    reg  [RegsAddrLen+RegsDataLen+1:0] i_ex_to_bus;
    reg  [RegsAddrLen+RegsDataLen+1:0] i_mem_to_bus;
    reg  [RegsAddrLen+RegsDataLen:0] i_wb_to_bus;
    reg  [ReadDataLen*RInstNum-1:0] i_regs_rdatas;
    reg  [ReadAddrLen*RInstNum-1:0] i_regs_raddrs;
    wire [RectifyDataLen*RInstNum-1:0] o_rectify_data;

    wire reg0_1_ready;
    wire [31:0] reg0_1_data;
    wire reg0_2_ready;
    wire [31:0] reg0_2_data;
    wire reg1_1_ready;
    wire [31:0] reg1_1_data;
    wire reg1_2_ready;
    wire [31:0] reg1_2_data;

    Double_Data_Relevant #(RegsAddrLen,RegsDataLen) dut(
        .i_ex_to_bus(i_ex_to_bus),
        .i_mem_to_bus(i_mem_to_bus),
        .i_wb_to_bus(i_wb_to_bus),
        .i_regs_rdatas(i_regs_rdatas),
        .i_regs_raddrs(i_regs_raddrs),
        .o_rectify_data(o_rectify_data)
    );

    assign {reg0_1_ready,reg0_1_data,reg0_2_ready,reg0_2_data} =
        o_rectify_data[RectifyDataLen-1:0];
    assign {reg1_1_ready,reg1_1_data,reg1_2_ready,reg1_2_data} =
        o_rectify_data[RectifyDataLen*2-1:RectifyDataLen];

    initial begin
        i_ex_to_bus = {1'b1,1'b1,5'd3,32'h3333_0000};
        i_mem_to_bus = {1'b1,1'b0,5'd7,32'h7777_0000};
        i_wb_to_bus = {1'b1,5'd9,32'h9999_0000};
        i_regs_rdatas = {
            32'haaaa_1111,32'hbbbb_2222,
            32'h1111_1111,32'h2222_2222
        };
        i_regs_raddrs = {
            1'b1,5'd0,1'b1,5'd9,
            1'b1,5'd3,1'b1,5'd7
        };
        #1;
        if(reg0_1_ready!==1'b1 || reg0_1_data!==32'h3333_0000)begin
            $display("FAIL group0 reg1 forward ready=%b data=%h",reg0_1_ready,reg0_1_data);
            $fatal;
        end
        if(reg0_2_ready!==1'b0 || reg0_2_data!==32'h7777_0000)begin
            $display("FAIL group0 reg2 forward ready=%b data=%h",reg0_2_ready,reg0_2_data);
            $fatal;
        end
        if(reg1_1_ready!==1'b1 || reg1_1_data!==32'haaaa_1111)begin
            $display("FAIL group1 zero reg ready=%b data=%h",reg1_1_ready,reg1_1_data);
            $fatal;
        end
        if(reg1_2_ready!==1'b1 || reg1_2_data!==32'h9999_0000)begin
            $display("FAIL group1 wb forward ready=%b data=%h",reg1_2_ready,reg1_2_data);
            $fatal;
        end

        i_regs_raddrs[ReadAddrLen-1:0] = {1'b1,5'd0,1'b1,5'd8};
        #1;
        if(reg0_1_ready!==1'b1 || reg0_1_data!==32'h1111_1111)begin
            $display("FAIL zero reg bypass ready=%b data=%h",reg0_1_ready,reg0_1_data);
            $fatal;
        end
        if(reg0_2_ready!==1'b1 || reg0_2_data!==32'h2222_2222)begin
            $display("FAIL no relate ready=%b data=%h",reg0_2_ready,reg0_2_data);
            $fatal;
        end

        $display("DoubleDataRelevantCopy_iverilog_tb PASS");
        $finish;
    end
endmodule
