`timescale 1ns/1ps
module PipeDCacheDataPath_iverilog_tb;
    reg clk;
    reg rst_n;
    reg i_flush;

    reg         i_access_cache_req;
    reg         i_access_cache_we;
    reg [31:0]  i_access_addr;
    reg [31:0]  i_store_wdata;
    reg [3:0]   i_store_wstrb;
    reg         i_uncache;
    wire        o_accept_req_ready;
    reg         i_access_cache_rdata_ready;
    wire        o_cache_rdata_valid;
    wire [31:0] o_cache_rdata;
    wire        o_store_finish_valid;

    wire        o_mem_we;
    wire [3:0]  o_mem_wstrb;
    wire [31:0] o_mem_waddr;
    wire [31:0] o_mem_wdata;
    wire        o_mem_wdata_valid;
    reg         i_mem_wdata_ready;
    reg         i_mem_bvalid;
    wire        o_mem_bready;
    wire        o_mem_re;
    wire [31:0] o_mem_raddr;
    reg         i_mem_raddr_ready;
    reg         i_mem_rdata_valid;
    wire        o_mem_rdata_ready;
    reg [31:0]  i_mem_rdata;

    integer wait_count;

    PipeDCacheDataPath dut(
        .clk(clk),
        .rst_n(rst_n),
        .i_flush(i_flush),
        .i_access_cache_req(i_access_cache_req),
        .i_access_cache_we(i_access_cache_we),
        .i_access_addr(i_access_addr),
        .i_store_wdata(i_store_wdata),
        .i_store_wstrb(i_store_wstrb),
        .i_uncache(i_uncache),
        .o_accept_req_ready(o_accept_req_ready),
        .i_access_cache_rdata_ready(i_access_cache_rdata_ready),
        .o_cache_rdata_valid(o_cache_rdata_valid),
        .o_cache_rdata(o_cache_rdata),
        .o_store_finish_valid(o_store_finish_valid),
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
                $fatal(1);
            end
        end
    endtask

    task clear_bus;
        begin
            i_mem_wdata_ready = 1'b0;
            i_mem_bvalid = 1'b0;
            i_mem_raddr_ready = 1'b0;
            i_mem_rdata_valid = 1'b0;
            i_mem_rdata = 32'd0;
        end
    endtask

    task send_req;
        input we;
        input uncache;
        input [31:0] addr;
        input [31:0] wdata;
        input [3:0] wstrb;
        begin
            check(o_accept_req_ready, "dcache should be ready before sending request");
            i_access_cache_we  = we;
            i_uncache          = uncache;
            i_access_addr      = addr;
            i_store_wdata      = wdata;
            i_store_wstrb      = wstrb;
            i_access_cache_req = 1'b1;
            wait_clk();
            i_access_cache_req = 1'b0;
        end
    endtask

    task wait_ar;
        input [31:0] addr;
        begin
            wait_count = 0;
            while((!o_mem_re) && wait_count < 16)begin
                wait_clk();
                wait_count = wait_count+1;
            end
            check(o_mem_re, "expected dram read req");
            check(o_mem_raddr == addr, "unexpected read addr");
            i_mem_raddr_ready = 1'b1;
            wait_clk();
            i_mem_raddr_ready = 1'b0;
            wait_clk();
        end
    endtask

    task wait_ar_delay;
        input [31:0] addr;
        input integer delay_cycle;
        begin
            wait_count = 0;
            while((!o_mem_re) && wait_count < 16)begin
                wait_clk();
                wait_count = wait_count+1;
            end
            check(o_mem_re, "expected delayed dram read req");
            check(o_mem_raddr == addr, "unexpected delayed read addr");
            repeat(delay_cycle)begin
                check(o_mem_re, "read req should hold during backpressure");
                wait_clk();
            end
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
            i_mem_rdata  = data;
            i_mem_rdata_valid = 1'b1;
            wait_clk();
            i_mem_rdata_valid = 1'b0;
            i_mem_rdata  = 32'd0;
            wait_clk();
        end
    endtask

    task send_r_delay;
        input [31:0] data;
        input integer delay_cycle;
        begin
            repeat(delay_cycle)begin
                check(o_mem_rdata_ready, "rdata ready should hold while data is delayed");
                wait_clk();
            end
            send_r(data);
        end
    endtask

    task accept_load_return;
        input [31:0] data;
        begin
            $display("wait load return expect=%h time=%0t", data, $time);
            wait_count = 0;
            while((!o_cache_rdata_valid) && wait_count < 16)begin
                wait_clk();
                wait_count = wait_count+1;
            end
            check(o_cache_rdata_valid, "expected load return valid");
            check(o_cache_rdata == data, "unexpected load return data");
            i_access_cache_rdata_ready = 1'b1;
            wait_clk();
            i_access_cache_rdata_ready = 1'b0;
            wait_clk();
        end
    endtask

    task accept_store_return;
        begin
            $display("wait store return time=%0t", $time);
            wait_count = 0;
            while((!o_store_finish_valid) && wait_count < 16)begin
                wait_clk();
                wait_count = wait_count+1;
            end
            check(o_store_finish_valid, "expected store finish valid");
            i_access_cache_rdata_ready = 1'b1;
            wait_clk();
            i_access_cache_rdata_ready = 1'b0;
            wait_clk();
        end
    endtask

    task accept_w;
        input [31:0] addr;
        input [31:0] data;
        input [3:0] wstrb;
        begin
            wait_count = 0;
            while((!o_mem_wdata_valid) && wait_count < 16)begin
                wait_clk();
                wait_count = wait_count+1;
            end
            check(o_mem_wdata_valid, "expected write valid");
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

    task accept_w_delay;
        input [31:0] addr;
        input [31:0] data;
        input [3:0] wstrb;
        input integer delay_cycle;
        begin
            wait_count = 0;
            while((!o_mem_wdata_valid) && wait_count < 16)begin
                wait_clk();
                wait_count = wait_count+1;
            end
            check(o_mem_wdata_valid, "expected delayed write valid");
            check(o_mem_we, "expected delayed write enable");
            check(o_mem_waddr == addr, "unexpected delayed write addr");
            check(o_mem_wdata == data, "unexpected delayed write data");
            check(o_mem_wstrb == wstrb, "unexpected delayed write strb");
            repeat(delay_cycle)begin
                check(o_mem_wdata_valid, "write valid should hold during backpressure");
                wait_clk();
            end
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

    initial begin
        rst_n = 1'b0;
        i_flush = 1'b0;
        i_access_cache_req = 1'b0;
        i_access_cache_we = 1'b0;
        i_access_addr = 32'd0;
        i_store_wdata = 32'd0;
        i_store_wstrb = 4'd0;
        i_uncache = 1'b0;
        i_access_cache_rdata_ready = 1'b0;
        clear_bus();
        repeat(3) wait_clk();
        rst_n = 1'b1;
        wait_clk();

        $display("case refill load");
        send_req(1'b0,1'b0,32'h0000_1000,32'd0,4'd0);
        wait_ar_delay(32'h0000_1000,2);
        wait_ar(32'h0000_1004);
        wait_ar(32'h0000_1008);
        wait_ar(32'h0000_100c);
        send_r_delay(32'h1111_1111,2);
        send_r(32'h2222_2222);
        send_r(32'h3333_3333);
        send_r(32'h4444_4444);
        accept_load_return(32'h1111_1111);

        $display("case pipe hit loads");
        check(o_accept_req_ready, "pipe dcache should accept first hit request");
        i_access_cache_we  = 1'b0;
        i_uncache          = 1'b0;
        i_access_addr      = 32'h0000_1004;
        i_store_wdata      = 32'd0;
        i_store_wstrb      = 4'd0;
        i_access_cache_req = 1'b1;
        wait_clk();
        check(o_accept_req_ready, "pipe dcache should accept second hit while first is in lookup");
        i_access_addr      = 32'h0000_1008;
        wait_clk();
        i_access_cache_req = 1'b0;

        accept_load_return(32'h2222_2222);
        accept_load_return(32'h3333_3333);

        $display("case store hit then load");
        send_req(1'b1,1'b0,32'h0000_1004,32'haaaa_bbbb,4'b1111);
        wait_clk();
        accept_store_return();

        send_req(1'b0,1'b0,32'h0000_1004,32'd0,4'd0);
        wait_clk();
        accept_load_return(32'haaaa_bbbb);

        $display("case masked store hit then load");
        send_req(1'b1,1'b0,32'h0000_1008,32'h00cc_0000,4'b0100);
        wait_clk();
        accept_store_return();

        send_req(1'b0,1'b0,32'h0000_1008,32'd0,4'd0);
        wait_clk();
        accept_load_return(32'h33cc_3333);

        $display("case flush during idle");
        i_flush = 1'b1;
        wait_clk();
        i_flush = 1'b0;
        wait_clk();

        $display("case mmio read");
        send_req(1'b0,1'b1,32'hbfd0_03f8,32'd0,4'd0);
        wait_ar(32'hbfd0_03f8);
        send_r(32'hdead_beef);
        accept_load_return(32'hdead_beef);

        $display("case mmio write");
        send_req(1'b1,1'b1,32'hbfd0_03fc,32'h0000_00a5,4'b0001);
        accept_w_delay(32'hbfd0_03fc,32'h0000_00a5,4'b0001,2);
        send_b();
        accept_store_return();

        $display("PipeDCacheDataPath_iverilog_tb PASS");
        $finish;
    end
endmodule
