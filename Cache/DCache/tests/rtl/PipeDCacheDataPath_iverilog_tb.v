`timescale 1ns/1ps
module PipeDCacheDataPath_iverilog_tb;
    reg clk;
    reg rst_n;
    reg i_flush;
    wire o_flush_downstream;

    reg         i_access_cache_req;
    reg         i_access_cache_we;
    reg [4:0]   i_access_rollback_tag;
    reg         i_access_flushable;
    reg [31:0]  i_access_addr;
    reg [31:0]  i_store_wdata;
    reg [3:0]   i_store_wstrb;
    reg         i_uncache;
    wire        o_accept_req_ready;
    reg         i_access_cache_rdata_ready;
    wire        o_cache_rdata_valid;
    wire [31:0] o_cache_rdata;
    wire [4:0]  o_cache_rdata_rollback_tag;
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

    PipeDCacheDataPath #(
        .CacheWayNum(4)
    ) dut(
        .clk(clk),
        .rst_n(rst_n),
        .i_flush(i_flush),
        .i_flush_rollback_tag(5'b0),
        .o_flush_downstream(o_flush_downstream),
        .i_access_cache_req(i_access_cache_req),
        .i_access_cache_we(i_access_cache_we),
        .i_access_rollback_tag(i_access_rollback_tag),
        .i_access_flushable(i_access_flushable),
        .i_access_addr(i_access_addr),
        .i_store_wdata(i_store_wdata),
        .i_store_wstrb(i_store_wstrb),
        .i_uncache(i_uncache),
        .o_accept_req_ready(o_accept_req_ready),
        .i_access_cache_rdata_ready(i_access_cache_rdata_ready),
        .o_cache_rdata_valid(o_cache_rdata_valid),
        .o_cache_rdata(o_cache_rdata),
        .o_cache_rdata_rollback_tag(o_cache_rdata_rollback_tag),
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
            i_access_rollback_tag = 5'd0;
            i_access_flushable = 1'b0;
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

    task refill_load_line;
        input [31:0] addr;
        input [31:0] data0;
        input [31:0] data1;
        input [31:0] data2;
        input [31:0] data3;
        begin
            send_req(1'b0,1'b0,addr,32'd0,4'd0);
            wait_ar({addr[31:4],4'h0});
            wait_ar({addr[31:4],4'h4});
            wait_ar({addr[31:4],4'h8});
            wait_ar({addr[31:4],4'hc});
            send_r(data0);
            send_r(data1);
            send_r(data2);
            send_r(data3);
            accept_load_return(data0);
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

    task accept_store_finish;
        begin
            $display("wait store finish time=%0t", $time);
            wait_count = 0;
            while((!o_store_finish_valid) && wait_count < 16)begin
                wait_clk();
                wait_count = wait_count+1;
            end
            check(o_store_finish_valid, "expected store finish valid");
            check(!o_cache_rdata_valid, "store should not produce load data valid");
            i_access_cache_rdata_ready = 1'b1;
            wait_clk();
            i_access_cache_rdata_ready = 1'b0;
            wait_clk();
        end
    endtask

    task expect_no_dram_read;
        input [1023:0] msg;
        begin
            wait_clk();
            check(!o_mem_re, msg);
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
        i_access_rollback_tag = 5'd0;
        i_access_flushable = 1'b0;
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
        accept_store_finish();

        send_req(1'b0,1'b0,32'h0000_1004,32'd0,4'd0);
        wait_clk();
        accept_load_return(32'haaaa_bbbb);

        $display("case accepted store survives flush");
        send_req(1'b1,1'b0,32'h0000_100c,32'hfeed_c0de,4'b1111);
        i_flush = 1'b1;
        wait_clk();
        i_flush = 1'b0;
        accept_store_finish();

        send_req(1'b0,1'b0,32'h0000_100c,32'd0,4'd0);
        wait_clk();
        accept_load_return(32'hfeed_c0de);

        $display("case masked store hit then load");
        send_req(1'b1,1'b0,32'h0000_1008,32'h00cc_0000,4'b0100);
        wait_clk();
        accept_store_finish();

        send_req(1'b0,1'b0,32'h0000_1008,32'd0,4'd0);
        wait_clk();
        accept_load_return(32'h33cc_3333);

        $display("case same-index source and destination should occupy both ways");
        send_req(1'b0,1'b0,32'h0000_2040,32'd0,4'd0);
        wait_ar(32'h0000_2040);
        wait_ar(32'h0000_2044);
        wait_ar(32'h0000_2048);
        wait_ar(32'h0000_204c);
        send_r(32'h1111_2040);
        send_r(32'h2222_2044);
        send_r(32'h3333_2048);
        send_r(32'h4444_204c);
        accept_load_return(32'h1111_2040);

        send_req(1'b1,1'b0,32'h0000_3040,32'haaaa_3040,4'b1111);
        wait_ar(32'h0000_3040);
        wait_ar(32'h0000_3044);
        wait_ar(32'h0000_3048);
        wait_ar(32'h0000_304c);
        send_r(32'hbbbb_3040);
        send_r(32'hcccc_3044);
        send_r(32'hdddd_3048);
        send_r(32'heeee_304c);
        accept_store_finish();

        send_req(1'b0,1'b0,32'h0000_2044,32'd0,4'd0);
        expect_no_dram_read("same-index source line should still be cached in another way");
        accept_load_return(32'h2222_2044);

        $display("case four same-index lines should occupy four ways");
        refill_load_line(32'h0000_4080,32'h1111_4080,32'h2222_4084,32'h3333_4088,32'h4444_408c);
        refill_load_line(32'h0000_5080,32'h1111_5080,32'h2222_5084,32'h3333_5088,32'h4444_508c);
        refill_load_line(32'h0000_6080,32'h1111_6080,32'h2222_6084,32'h3333_6088,32'h4444_608c);
        refill_load_line(32'h0000_7080,32'h1111_7080,32'h2222_7084,32'h3333_7088,32'h4444_708c);

        send_req(1'b0,1'b0,32'h0000_4084,32'd0,4'd0);
        expect_no_dram_read("first of four same-index lines should still be cached");
        accept_load_return(32'h2222_4084);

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
        accept_store_finish();

        $display("PipeDCacheDataPath_iverilog_tb PASS");
        $finish;
    end
endmodule
