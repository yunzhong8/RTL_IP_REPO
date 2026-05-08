`timescale 1ns/1ps
module DCacheMemorySwitchDataAxiV2_iverilog_tb;
    localparam DataElemLen = 32;
    localparam DataNumLen  = 4;
    localparam AddrLen     = 32;

    reg clk;
    reg rst_n;

    reg                         i_miss_req;
    reg                         i_miss_writeback_en;
    reg  [AddrLen-1:0]          i_miss_raddr;
    reg  [AddrLen-1:0]          i_miss_waddr;
    reg  [DataElemLen*DataNumLen-1:0] i_miss_wdata;
    wire                        o_miss_ready;
    wire                        o_miss_rdata_valid;
    wire [DataElemLen*DataNumLen-1:0] o_miss_rdata;
    reg                         i_miss_rdata_ready;

    reg                         i_mmio_req;
    reg                         i_mmio_we;
    reg  [AddrLen-1:0]          i_mmio_addr;
    reg  [DataElemLen-1:0]      i_mmio_wdata;
    reg  [3:0]                  i_mmio_wstrb;
    wire                        o_mmio_ready;
    wire                        o_mmio_data_valid;
    wire [DataElemLen-1:0]      o_mmio_rdata;
    reg                         i_mmio_data_ready;

    wire                        o_axi_aw_valid;
    reg                         i_axi_aw_ready;
    wire [AddrLen-1:0]          o_axi_aw_addr;
    wire [7:0]                  o_axi_aw_len;
    wire [3:0]                  o_axi_aw_wstrb;
    wire                        o_axi_w_valid;
    reg                         i_axi_w_ready;
    wire [DataElemLen-1:0]      o_axi_w_data;
    wire                        o_axi_w_last;
    reg                         i_axi_b_valid;
    wire                        o_axi_b_ready;

    wire                        o_axi_ar_valid;
    reg                         i_axi_ar_ready;
    wire [AddrLen-1:0]          o_axi_ar_addr;
    wire [7:0]                  o_axi_ar_len;
    reg                         i_axi_r_valid;
    wire                        o_axi_r_ready;
    reg  [DataElemLen-1:0]      i_axi_r_data;
    reg                         i_axi_r_last;

    DCacheMemorySwitchDataAxiV2 #(
        .DataElemLen(DataElemLen),
        .DataNumLen (DataNumLen),
        .AddrLen    (AddrLen)
    )dut(
        .clk(clk),
        .rst_n(rst_n),
        .i_miss_req(i_miss_req),
        .i_miss_writeback_en(i_miss_writeback_en),
        .i_miss_raddr(i_miss_raddr),
        .i_miss_waddr(i_miss_waddr),
        .i_miss_wdata(i_miss_wdata),
        .o_miss_ready(o_miss_ready),
        .o_miss_rdata_valid(o_miss_rdata_valid),
        .o_miss_rdata(o_miss_rdata),
        .i_miss_rdata_ready(i_miss_rdata_ready),
        .i_mmio_req(i_mmio_req),
        .i_mmio_we(i_mmio_we),
        .i_mmio_addr(i_mmio_addr),
        .i_mmio_wdata(i_mmio_wdata),
        .i_mmio_wstrb(i_mmio_wstrb),
        .o_mmio_ready(o_mmio_ready),
        .o_mmio_data_valid(o_mmio_data_valid),
        .o_mmio_rdata(o_mmio_rdata),
        .i_mmio_data_ready(i_mmio_data_ready),
        .o_axi_aw_valid(o_axi_aw_valid),
        .i_axi_aw_ready(i_axi_aw_ready),
        .o_axi_aw_addr(o_axi_aw_addr),
        .o_axi_aw_len(o_axi_aw_len),
        .o_axi_aw_wstrb(o_axi_aw_wstrb),
        .o_axi_w_valid(o_axi_w_valid),
        .i_axi_w_ready(i_axi_w_ready),
        .o_axi_w_data(o_axi_w_data),
        .o_axi_w_last(o_axi_w_last),
        .i_axi_b_valid(i_axi_b_valid),
        .o_axi_b_ready(o_axi_b_ready),
        .o_axi_ar_valid(o_axi_ar_valid),
        .i_axi_ar_ready(i_axi_ar_ready),
        .o_axi_ar_addr(o_axi_ar_addr),
        .o_axi_ar_len(o_axi_ar_len),
        .i_axi_r_valid(i_axi_r_valid),
        .o_axi_r_ready(o_axi_r_ready),
        .i_axi_r_data(i_axi_r_data),
        .i_axi_r_last(i_axi_r_last)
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

    task clear_inputs;
        begin
            i_miss_req = 1'b0;
            i_miss_writeback_en = 1'b0;
            i_miss_raddr = 32'd0;
            i_miss_waddr = 32'd0;
            i_miss_wdata = 128'd0;
            i_miss_rdata_ready = 1'b0;
            i_mmio_req = 1'b0;
            i_mmio_we = 1'b0;
            i_mmio_addr = 32'd0;
            i_mmio_wdata = 32'd0;
            i_mmio_wstrb = 4'd0;
            i_mmio_data_ready = 1'b0;
            i_axi_aw_ready = 1'b0;
            i_axi_w_ready = 1'b0;
            i_axi_b_valid = 1'b0;
            i_axi_ar_ready = 1'b0;
            i_axi_r_valid = 1'b0;
            i_axi_r_data = 32'd0;
            i_axi_r_last = 1'b0;
        end
    endtask

    task accept_aw;
        input [31:0] addr;
        input [7:0] len;
        input [3:0] wstrb;
        begin
            check(o_axi_aw_valid, "expected aw valid");
            check(o_axi_aw_addr == addr, "unexpected aw addr");
            check(o_axi_aw_len == len, "unexpected aw len");
            check(o_axi_aw_wstrb == wstrb, "unexpected aw wstrb");
            i_axi_aw_ready = 1'b1;
            wait_clk();
            i_axi_aw_ready = 1'b0;
            wait_clk();
        end
    endtask

    task accept_w;
        input [31:0] data;
        input last;
        begin
            check(o_axi_w_valid, "expected w valid");
            check(o_axi_w_data == data, "unexpected w data");
            check(o_axi_w_last == last, "unexpected w last");
            i_axi_w_ready = 1'b1;
            wait_clk();
            i_axi_w_ready = 1'b0;
            wait_clk();
        end
    endtask

    task send_b;
        begin
            check(o_axi_b_ready, "expected b ready");
            i_axi_b_valid = 1'b1;
            wait_clk();
            i_axi_b_valid = 1'b0;
            wait_clk();
        end
    endtask

    task accept_ar;
        input [31:0] addr;
        input [7:0] len;
        begin
            check(o_axi_ar_valid, "expected ar valid");
            check(o_axi_ar_addr == addr, "unexpected ar addr");
            check(o_axi_ar_len == len, "unexpected ar len");
            i_axi_ar_ready = 1'b1;
            wait_clk();
            i_axi_ar_ready = 1'b0;
            wait_clk();
        end
    endtask

    task send_r;
        input [31:0] data;
        input last;
        begin
            check(o_axi_r_ready, "expected r ready");
            i_axi_r_data = data;
            i_axi_r_last = last;
            i_axi_r_valid = 1'b1;
            wait_clk();
            i_axi_r_valid = 1'b0;
            i_axi_r_last = 1'b0;
            i_axi_r_data = 32'd0;
        end
    endtask

    initial begin
        rst_n = 1'b0;
        clear_inputs();
        repeat(3) wait_clk();
        rst_n = 1'b1;
        wait_clk();

        check(o_miss_ready, "miss side should be ready after reset");
        check(o_mmio_ready, "mmio side should be ready after reset");

        i_miss_writeback_en = 1'b1;
        i_miss_raddr = 32'h0000_200c;
        i_miss_waddr = 32'h0000_1008;
        i_miss_wdata = {32'hdddd_3333,32'hcccc_2222,32'hbbbb_1111,32'haaaa_0000};
        i_miss_req = 1'b1;
        wait_clk();
        i_miss_req = 1'b0;
        accept_aw(32'h0000_1000,8'd3,4'b1111);
        accept_w(32'haaaa_0000,1'b0);
        accept_w(32'hbbbb_1111,1'b0);
        accept_w(32'hcccc_2222,1'b0);
        accept_w(32'hdddd_3333,1'b1);
        send_b();
        accept_ar(32'h0000_2000,8'd3);
        send_r(32'h1111_1111,1'b0);
        send_r(32'h2222_2222,1'b0);
        send_r(32'h3333_3333,1'b0);
        send_r(32'h4444_4444,1'b1);
        wait_clk();
        check(o_miss_rdata_valid, "expected miss block valid");
        check(o_miss_rdata == {32'h4444_4444,32'h3333_3333,32'h2222_2222,32'h1111_1111}, "unexpected miss block data");
        i_miss_rdata_ready = 1'b1;
        wait_clk();
        i_miss_rdata_ready = 1'b0;
        wait_clk();

        i_mmio_addr = 32'hbfd0_03f8;
        i_mmio_req = 1'b1;
        i_mmio_we = 1'b0;
        wait_clk();
        i_mmio_req = 1'b0;
        accept_ar(32'hbfd0_03f8,8'd0);
        send_r(32'hdead_beef,1'b1);
        wait_clk();
        check(o_mmio_data_valid, "expected mmio load valid");
        check(o_mmio_rdata == 32'hdead_beef, "unexpected mmio load data");
        i_mmio_data_ready = 1'b1;
        wait_clk();
        i_mmio_data_ready = 1'b0;
        wait_clk();

        i_mmio_addr = 32'hbfd0_03fc;
        i_mmio_wdata = 32'h1234_5678;
        i_mmio_wstrb = 4'b0010;
        i_mmio_we = 1'b1;
        i_mmio_req = 1'b1;
        wait_clk();
        i_mmio_req = 1'b0;
        accept_aw(32'hbfd0_03fc,8'd0,4'b0010);
        accept_w(32'h1234_5678,1'b1);
        send_b();
        check(o_mmio_data_valid, "expected mmio store finish");
        i_mmio_data_ready = 1'b1;
        wait_clk();

        $display("DCacheMemorySwitchDataAxiV2_iverilog_tb PASS");
        $finish;
    end
endmodule
