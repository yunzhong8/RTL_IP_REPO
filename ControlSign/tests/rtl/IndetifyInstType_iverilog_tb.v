`timescale 1ns/1ps

module IndetifyInstType_iverilog_tb;
    localparam INST_LEN = 32;
    localparam INST_NUM = 46;
    localparam FU_TYPE_WIDTH = 2;
    localparam FU_TYPE_MEM = 2'd0;
    localparam FU_TYPE_ALU = 2'd1;
    localparam FU_TYPE_MDU = 2'd2;
    localparam FU_TYPE_BRU = 2'd3;

    reg [INST_LEN-1:0] i_inst;
    wire [INST_NUM-1:0] o_inst_type;
    wire [FU_TYPE_WIDTH-1:0] o_inst_fu_type;

    IndetifyInstType #(
        .InstLen(INST_LEN),
        .InstNum(INST_NUM),
        .FuTypeWidth(FU_TYPE_WIDTH),
        .FuTypeMem(FU_TYPE_MEM),
        .FuTypeAlu(FU_TYPE_ALU),
        .FuTypeMdu(FU_TYPE_MDU),
        .FuTypeBru(FU_TYPE_BRU)
    ) dut (
        .i_inst(i_inst),
        .o_inst_type(o_inst_type),
        .o_inst_fu_type(o_inst_fu_type)
    );

    task check_fu_type;
        input [31:0] inst;
        input [FU_TYPE_WIDTH-1:0] expect_type;
        input [255:0] msg;
        begin
            i_inst = inst;
            #1;
            if (o_inst_fu_type !== expect_type) begin
                $display("FAIL: %0s expected=%0d actual=%0d", msg, expect_type, o_inst_fu_type);
                $finish;
            end
        end
    endtask

    initial begin
        check_fu_type({10'b0010100010, 22'b0}, FU_TYPE_MEM, "ld.w should be MEM");
        check_fu_type({10'b0010100110, 22'b0}, FU_TYPE_MEM, "st.w should be MEM");
        check_fu_type({17'b00000000000111000, 15'b0}, FU_TYPE_MDU, "mul.w should be MDU");
        check_fu_type({17'b00000000001000010, 15'b0}, FU_TYPE_MDU, "div.wu should be MDU");
        check_fu_type({6'b010110, 26'b0}, FU_TYPE_BRU, "beq should be BRU");
        check_fu_type({6'b010011, 26'b0}, FU_TYPE_BRU, "jirl should be BRU");
        check_fu_type({17'b00000000000100000, 15'b0}, FU_TYPE_ALU, "add.w should be ALU");
        check_fu_type({10'b0000001010, 22'b0}, FU_TYPE_ALU, "addi.w should be ALU");

        $display("PASS");
        $finish;
    end
endmodule
