`timescale 1ns/1ps
module DCacheMemorySwitchDataAxi_iverilog_tb;
    localparam DataElemLen = 32;
    localparam DataNumLen  = 4;
    localparam AddrLen     = 32;

    reg clk;
    reg rst_n;

    reg                     i_re;
    reg                     i_writeback_en;
    reg  [AddrLen-1:0]      i_raddr;
    reg  [AddrLen-1:0]      i_waddr;
    reg  [DataElemLen*DataNumLen-1:0] i_wdata;
    wire                    o_ready;

    wire                    o_axi_aw_valid;
    reg                     i_axi_aw_ready;
    wire [AddrLen-1:0]      o_axi_aw_addr;
    wire [7:0]              o_axi_aw_len;

    wire                    o_axi_w_valid;
    reg                     i_axi_w_ready;
    wire [DataElemLen-1:0]  o_axi_w_data;
    wire                    o_axi_w_last;

    reg                     i_axi_b_valid;
    wire                    o_axi_b_ready;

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

    reg [DataElemLen*DataNumLen-1:0] expect_rblock0;
    reg [DataElemLen*DataNumLen-1:0] expect_rblock1;
    reg [DataElemLen-1:0] expect_wbeat[0:DataNumLen-1];
    integer aw_fire_count;
    integer ar_fire_count;
    integer w_fire_count;
    integer loop_count;

    DCacheMemorySwitchDataAxi #(
        .DataElemLen(DataElemLen),
        .DataNumLen (DataNumLen),
        .AddrLen    (AddrLen)
    )dut(
        .clk                    (clk),
        .rst_n                  (rst_n),

        .i_re                   (i_re),
        .i_writeback_en         (i_writeback_en),
        .i_raddr                (i_raddr),
        .i_waddr                (i_waddr),
        .i_wdata                (i_wdata),
        .o_ready                (o_ready),

        .o_axi_aw_valid         (o_axi_aw_valid),
        .i_axi_aw_ready         (i_axi_aw_ready),
        .o_axi_aw_addr          (o_axi_aw_addr),
        .o_axi_aw_len           (o_axi_aw_len),

        .o_axi_w_valid          (o_axi_w_valid),
        .i_axi_w_ready          (i_axi_w_ready),
        .o_axi_w_data           (o_axi_w_data),
        .o_axi_w_last           (o_axi_w_last),

        .i_axi_b_valid          (i_axi_b_valid),
        .o_axi_b_ready          (o_axi_b_ready),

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
        if(rst_n & o_axi_aw_valid & i_axi_aw_ready)begin
            aw_fire_count = aw_fire_count+1;
        end
        if(rst_n & o_axi_ar_valid & i_axi_ar_ready)begin
            ar_fire_count = ar_fire_count+1;
        end
        if(rst_n & o_axi_w_valid & i_axi_w_ready)begin
            if(w_fire_count >= DataNumLen)begin
                $display("FAIL: too many write data beats");
                $finish;
            end
            if(o_axi_w_data !== expect_wbeat[w_fire_count])begin
                $display("FAIL: w beat[%0d] expected %h got %h", w_fire_count, expect_wbeat[w_fire_count], o_axi_w_data);
                $finish;
            end
            if(o_axi_w_last !== (w_fire_count == DataNumLen-1))begin
                $display("FAIL: wrong w_last at beat %0d", w_fire_count);
                $finish;
            end
            w_fire_count = w_fire_count+1;
        end
    end

    task reset_inputs;
        begin
            i_re                  = 1'b0;
            i_writeback_en        = 1'b0;
            i_raddr               = {AddrLen{1'b0}};
            i_waddr               = {AddrLen{1'b0}};
            i_wdata               = {DataElemLen*DataNumLen{1'b0}};
            i_axi_aw_ready        = 1'b0;
            i_axi_w_ready         = 1'b0;
            i_axi_b_valid         = 1'b0;
            i_axi_ar_ready        = 1'b0;
            i_axi_r_valid         = 1'b0;
            i_axi_r_data          = {DataElemLen{1'b0}};
            i_axi_r_last          = 1'b0;
            i_receive_rdata_ready = 1'b0;
        end
    endtask

    initial begin
        rst_n          = 1'b0;
        aw_fire_count  = 0;
        ar_fire_count  = 0;
        w_fire_count   = 0;
        loop_count     = 0;
        expect_wbeat[0] = 32'haaaa_0000;
        expect_wbeat[1] = 32'hbbbb_1111;
        expect_wbeat[2] = 32'hcccc_2222;
        expect_wbeat[3] = 32'hdddd_3333;
        expect_rblock0  = {32'h4444_4444,32'h3333_3333,32'h2222_2222,32'h1111_1111};
        expect_rblock1  = {32'h8888_8888,32'h7777_7777,32'h6666_6666,32'h5555_5555};
        reset_inputs();

        repeat(2) wait_clk();
        rst_n = 1'b1;
        wait_clk();

        check(o_ready, "dut should be ready after reset");

        i_writeback_en = 1'b1;
        i_raddr        = 32'h0000_200c;
        i_waddr        = 32'h0000_1008;
        i_wdata        = {32'hdddd_3333,32'hcccc_2222,32'hbbbb_1111,32'haaaa_0000};
        i_re           = 1'b1;
        wait_clk();
        i_re           = 1'b0;

        check(!o_ready, "dut should leave idle after dcache request");
        check(o_axi_aw_valid, "writeback request should start with aw valid");
        check(o_axi_aw_addr == 32'h0000_1000, "aw addr should be writeback block base");
        check(o_axi_aw_len == 8'd3, "aw len should request four write beats");
        check(!o_axi_ar_valid, "read request must not start before writeback finishes");

        repeat(2) begin
            wait_clk();
            check(o_axi_aw_valid, "aw valid should hold while aw ready is low");
        end

        i_axi_aw_ready = 1'b1;
        wait_clk();
        i_axi_aw_ready = 1'b0;
        wait_clk();
        check(aw_fire_count == 1, "writeback should use one aw handshake");

        i_axi_w_ready = 1'b1;
        while(w_fire_count < DataNumLen)begin
            wait_clk();
            loop_count = loop_count+1;
            if(loop_count > 16)begin
                $display("FAIL: write data timeout");
                $finish;
            end
        end
        i_axi_w_ready = 1'b0;
        wait_clk();
        check(o_axi_b_ready, "dut should wait for b response after aw and w beats");
        check(!o_axi_ar_valid, "read request must wait for b response");

        i_axi_b_valid = 1'b1;
        wait_clk();
        i_axi_b_valid = 1'b0;
        wait_clk();
        check(o_axi_ar_valid, "read request should start after writeback b response");
        check(o_axi_ar_addr == 32'h0000_2000, "ar addr should be read block base after writeback");
        check(o_axi_ar_len == 8'd3, "ar len should request four read beats");

        i_axi_ar_ready = 1'b1;
        wait_clk();
        i_axi_ar_ready = 1'b0;
        wait_clk();
        check(ar_fire_count == 1, "read should use one ar handshake");

        send_r_data(32'h1111_1111, 1'b0);
        repeat(2) wait_clk();
        send_r_data(32'h2222_2222, 1'b0);
        wait_clk();
        send_r_data(32'h3333_3333, 1'b0);
        repeat(2) wait_clk();
        send_r_data(32'h4444_4444, 1'b1);
        wait_clk();
        check(o_mem_block_rdata_valid, "read block should become valid after r last");
        check(o_mem_block_rdata == expect_rblock0, "read block should match returned beats");
        i_receive_rdata_ready = 1'b1;
        wait_clk();
        i_receive_rdata_ready = 1'b0;
        wait_clk();
        check(o_ready, "dut should return ready after first request");

        aw_fire_count = 0;
        ar_fire_count = 0;
        w_fire_count  = 0;
        loop_count    = 0;
        i_writeback_en = 1'b0;
        i_raddr        = 32'h0000_3004;
        i_waddr        = 32'h0000_9000;
        i_wdata        = {32'h1234_5678,32'h2345_6789,32'h3456_789a,32'h4567_89ab};
        i_re           = 1'b1;
        wait_clk();
        i_re           = 1'b0;
        wait_clk();
        check(!o_axi_aw_valid, "writeback disabled must not issue aw");
        check(!o_axi_w_valid, "writeback disabled must not issue w");
        check(o_axi_ar_valid, "writeback disabled should go directly to read");
        check(o_axi_ar_addr == 32'h0000_3000, "direct read ar addr should be block base");

        i_axi_ar_ready = 1'b1;
        wait_clk();
        i_axi_ar_ready = 1'b0;
        wait_clk();
        check(ar_fire_count == 1, "direct read should use one ar handshake");
        check(aw_fire_count == 0, "direct read should not use aw handshake");
        check(w_fire_count == 0, "direct read should not use w handshake");

        send_r_data(32'h5555_5555, 1'b0);
        send_r_data(32'h6666_6666, 1'b0);
        send_r_data(32'h7777_7777, 1'b0);
        send_r_data(32'h8888_8888, 1'b1);
        wait_clk();
        check(o_mem_block_rdata_valid, "direct read block should become valid");
        check(o_mem_block_rdata == expect_rblock1, "direct read block should match returned beats");

        $display("DCacheMemorySwitchDataAxi_iverilog_tb PASS");
        $finish;
    end
endmodule
