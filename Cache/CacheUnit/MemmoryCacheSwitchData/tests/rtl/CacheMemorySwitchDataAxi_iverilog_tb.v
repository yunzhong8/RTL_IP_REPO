`timescale 1ns/1ps
module CacheMemorySwitchDataAxi_iverilog_tb;
    localparam DataElemLen = 32;
    localparam DataNumLen  = 4;
    localparam AddrLen     = 32;

    reg clk;
    reg rst_n;

    reg                     i_re;
    reg  [AddrLen-1:0]      i_raddr;
    wire                    o_ready;

    wire                    o_axi_ar_valid;
    reg                     i_axi_ar_ready;
    wire [AddrLen-1:0]      o_axi_ar_addr;
    wire [7:0]              o_axi_ar_len;

    reg                     i_axi_r_valid;
    wire                    o_axi_r_ready;
    reg  [DataElemLen-1:0]  i_axi_r_data;
    reg                     i_axi_r_last;

    wire                    o_mem_block_rdata_valid;
    wire [DataElemLen*DataNumLen-1:0] o_mem_block_rdata;
    reg                     i_receive_rdata_ready;

    reg [DataElemLen*DataNumLen-1:0] expect_block;
    integer ar_fire_count;

    ICacheMemorySwitchDataAxi #(
        .DataElemLen(DataElemLen),
        .DataNumLen (DataNumLen),
        .AddrLen    (AddrLen)
    )dut(
        .clk                    (clk),
        .rst_n                  (rst_n),

        .i_re                   (i_re),
        .i_raddr                (i_raddr),
        .o_ready                (o_ready),

        .o_axi_ar_valid         (o_axi_ar_valid),
        .i_axi_ar_ready         (i_axi_ar_ready),
        .o_axi_ar_addr          (o_axi_ar_addr),
        .o_axi_ar_len           (o_axi_ar_len),

        .i_axi_r_valid          (i_axi_r_valid),
        .o_axi_r_ready          (o_axi_r_ready),
        .i_axi_r_data           (i_axi_r_data),
        .i_axi_r_last           (i_axi_r_last),

        .o_mem_block_rdata_valid(o_mem_block_rdata_valid),
        .o_mem_block_rdata      (o_mem_block_rdata),
        .i_receive_rdata_ready  (i_receive_rdata_ready)
    );

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    task wait_clk;
        begin
            @(posedge clk);
            #1;
        end
    endtask

    task check;
        input cond;
        input [1023:0] msg;
        begin
            if(!cond)begin
                $display("FAIL: %0s", msg);
                $finish;
            end
        end
    endtask

    task send_r_data;
        input [DataElemLen-1:0] data;
        input last;
        begin
            check(o_axi_r_ready, "dut should be ready when test sends r data");
            i_axi_r_data  = data;
            i_axi_r_last  = last;
            i_axi_r_valid = 1'b1;
            wait_clk();
            i_axi_r_valid = 1'b0;
            i_axi_r_last  = 1'b0;
            i_axi_r_data  = {DataElemLen{1'b0}};
        end
    endtask

    always @(posedge clk)begin
        if(rst_n & o_axi_ar_valid & i_axi_ar_ready)begin
            ar_fire_count = ar_fire_count+1;
        end
    end

    initial begin
        rst_n                 = 1'b0;
        i_re                  = 1'b0;
        i_raddr               = {AddrLen{1'b0}};
        i_axi_ar_ready        = 1'b0;
        i_axi_r_valid         = 1'b0;
        i_axi_r_data          = {DataElemLen{1'b0}};
        i_axi_r_last          = 1'b0;
        i_receive_rdata_ready = 1'b0;
        ar_fire_count         = 0;
        expect_block          = {32'h4444_4444,32'h3333_3333,32'h2222_2222,32'h1111_1111};

        repeat(2) wait_clk();
        rst_n = 1'b1;
        wait_clk();

        check(o_ready, "dut should be ready after reset");
        i_raddr = 32'h0000_100c;
        i_re    = 1'b1;
        wait_clk();
        i_re    = 1'b0;

        check(!o_ready, "dut should leave idle after request");
        check(o_axi_ar_valid, "dut should issue one axi ar request");
        check(o_axi_ar_addr == 32'h0000_1000, "ar addr should be block base");
        check(o_axi_ar_len == 8'd3, "ar len should request four 32-bit beats");

        repeat(3) begin
            i_axi_ar_ready = 1'b0;
            wait_clk();
            check(o_axi_ar_valid, "ar valid should hold while ar ready is low");
            check(o_axi_ar_addr == 32'h0000_1000, "ar addr should hold while waiting");
            check(o_axi_ar_len == 8'd3, "ar len should hold while waiting");
        end

        i_axi_ar_ready = 1'b1;
        wait_clk();
        i_axi_ar_ready = 1'b0;
        wait_clk();
        check(ar_fire_count == 1, "axi burst should use exactly one ar handshake");
        check(!o_axi_ar_valid, "ar valid should drop after burst request handshake");
        check(o_axi_r_ready, "dut should accept r channel after ar handshake");

        repeat(2) wait_clk();
        send_r_data(32'h1111_1111, 1'b0);
        repeat(3) wait_clk();
        send_r_data(32'h2222_2222, 1'b0);
        wait_clk();
        send_r_data(32'h3333_3333, 1'b0);
        repeat(2) wait_clk();
        send_r_data(32'h4444_4444, 1'b1);
        wait_clk();

        check(o_mem_block_rdata_valid, "block data should become valid after burst r last");
        check(o_mem_block_rdata == expect_block, "block data order should match returned burst beats");
        check(!o_ready, "dut should wait for receiver ready while block valid");

        repeat(2) wait_clk();
        check(o_mem_block_rdata_valid, "block valid should hold until receiver is ready");
        i_receive_rdata_ready = 1'b1;
        wait_clk();
        i_receive_rdata_ready = 1'b0;
        wait_clk();
        check(o_ready, "dut should return to idle after receiver handshake");

        $display("CacheMemorySwitchDataAxi_iverilog_tb PASS");
        $finish;
    end
endmodule
