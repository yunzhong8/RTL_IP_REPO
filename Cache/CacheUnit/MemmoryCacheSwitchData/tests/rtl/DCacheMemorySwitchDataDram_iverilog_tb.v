`timescale 1ns/1ps
module DCacheMemorySwitchDataDram_iverilog_tb;
    localparam DataElemLen = 32;
    localparam DataNumLen  = 4;
    localparam AddrLen     = 32;

    reg clk;
    reg rst_n;
    reg i_flush;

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
    wire                        o_mem_we;
    wire [3:0]                  o_mem_wstrb;
    wire [AddrLen-1:0]          o_mem_waddr;
    wire [DataElemLen-1:0]      o_mem_wdata;
    wire                        o_mem_wdata_valid;
    reg                         i_mem_wdata_ready;
    reg                         i_mem_bvalid;
    wire                        o_mem_bready;
    wire                        o_mem_re;
    wire [AddrLen-1:0]          o_mem_raddr;
    reg                         i_mem_raddr_ready;
    reg                         i_mem_rdata_valid;
    wire                        o_mem_rdata_ready;
    reg  [DataElemLen-1:0]      i_mem_rdata;

    DCacheMemorySwitchDataDram #(
        .DataElemLen(DataElemLen),
        .DataNumLen (DataNumLen),
        .AddrLen    (AddrLen)
    )dut(
        .clk(clk),
        .rst_n(rst_n),
        .i_flush(i_flush),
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
        .o_mem_we(o_mem_we),
        .o_mem_wstrb(o_mem_wstrb),
        .o_mem_waddr(o_mem_waddr),
        .o_mem_wdata(o_mem_wdata),
        .o_mem_wdata_valid(o_mem_wdata_valid),
        .i_mem_wdata_ready(i_mem_wdata_ready),
        .i_mem_bvalid(i_mem_bvalid),
        .o_mem_bready(o_mem_bready),
        .o_mem_re(o_mem_re),
        .o_mem_raddr(o_mem_raddr),
        .i_mem_raddr_ready(i_mem_raddr_ready),
        .i_mem_rdata_valid(i_mem_rdata_valid),
        .o_mem_rdata_ready(o_mem_rdata_ready),
        .i_mem_rdata(i_mem_rdata)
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
            i_mem_wdata_ready = 1'b0;
            i_mem_bvalid = 1'b0;
            i_mem_raddr_ready = 1'b0;
            i_mem_rdata_valid = 1'b0;
            i_mem_rdata = 32'd0;
            i_flush = 1'b0;
        end
    endtask

    task accept_w;
        input [31:0] addr;
        input [31:0] data;
        input [3:0] wstrb;
        begin
            check(o_mem_wdata_valid, "expected write data valid");
            check(o_mem_we, "expected write enable");
            check(o_mem_waddr == addr, "unexpected write addr");
            check(o_mem_wdata == data, "unexpected write data");
            check(o_mem_wstrb == wstrb, "unexpected write strb");
            i_mem_wdata_ready = 1'b1;
            wait_clk();
            i_mem_wdata_ready = 1'b0;
            wait_clk();
        end
    endtask

    task send_b;
        begin
            check(o_mem_bready, "expected b ready");
            i_mem_bvalid = 1'b1;
            wait_clk();
            i_mem_bvalid = 1'b0;
            wait_clk();
        end
    endtask

    task accept_ar;
        input [31:0] addr;
        begin
            check(o_mem_re, "expected read request");
            check(o_mem_raddr == addr, "unexpected read addr");
            i_mem_raddr_ready = 1'b1;
            wait_clk();
            i_mem_raddr_ready = 1'b0;
            wait_clk();
        end
    endtask

    task send_r;
        input [31:0] data;
        begin
            check(o_mem_rdata_ready, "expected rdata ready");
            i_mem_rdata = data;
            i_mem_rdata_valid = 1'b1;
            wait_clk();
            i_mem_rdata_valid = 1'b0;
            i_mem_rdata = 32'd0;
            wait_clk();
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
        check(o_mem_wdata_valid, "writeback should start with first data valid");
        check(o_mem_waddr == 32'h0000_1000, "writeback should use block base");
        repeat(2) begin
            i_mem_wdata_ready = 1'b0;
            wait_clk();
            check(o_mem_wdata_valid, "write valid should hold while dram is not ready");
            check(o_mem_waddr == 32'h0000_1000, "write addr should hold while dram is not ready");
        end
        accept_w(32'h0000_1000,32'haaaa_0000,4'b1111);
        accept_w(32'h0000_1004,32'hbbbb_1111,4'b1111);
        accept_w(32'h0000_1008,32'hcccc_2222,4'b1111);
        accept_w(32'h0000_100c,32'hdddd_3333,4'b1111);
        send_b();
        accept_ar(32'h0000_2000);
        accept_ar(32'h0000_2004);
        accept_ar(32'h0000_2008);
        accept_ar(32'h0000_200c);
        repeat(2) wait_clk();
        send_r(32'h1111_1111);
        repeat(2) wait_clk();
        send_r(32'h2222_2222);
        send_r(32'h3333_3333);
        send_r(32'h4444_4444);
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
        accept_ar(32'hbfd0_03f8);
        send_r(32'hdead_beef);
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
        accept_w(32'hbfd0_03fc,32'h1234_5678,4'b0010);
        send_b();
        check(o_mmio_data_valid, "expected mmio store finish");
        i_mmio_data_ready = 1'b1;
        wait_clk();

        $display("DCacheMemorySwitchDataDram_iverilog_tb PASS");
        $finish;
    end
endmodule
