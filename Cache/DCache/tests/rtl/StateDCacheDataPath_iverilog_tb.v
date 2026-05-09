`timescale 1ns/1ps
module StateDCacheDataPath_iverilog_tb;
    reg clk;
    reg rst_n;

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

    wire        o_axi_aw_valid;
    reg         i_axi_aw_ready;
    wire [31:0] o_axi_aw_addr;
    wire [7:0]  o_axi_aw_len;
    wire        o_axi_w_valid;
    reg         i_axi_w_ready;
    wire [31:0] o_axi_w_data;
    wire        o_axi_w_last;
    reg         i_axi_b_valid;
    wire        o_axi_b_ready;
    wire        o_axi_ar_valid;
    reg         i_axi_ar_ready;
    wire [31:0] o_axi_ar_addr;
    wire [7:0]  o_axi_ar_len;
    reg         i_axi_r_valid;
    wire        o_axi_r_ready;
    reg [31:0]  i_axi_r_data;
    reg         i_axi_r_last;

    integer w_count;
    integer wait_count;

    StateDCacheDataPath dut(
        .clk(clk),
        .rst_n(rst_n),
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
        .o_axi_aw_valid(o_axi_aw_valid),
        .i_axi_aw_ready(i_axi_aw_ready),
        .o_axi_aw_addr(o_axi_aw_addr),
        .o_axi_aw_len(o_axi_aw_len),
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

    task clear_bus;
        begin
            i_axi_aw_ready = 1'b0;
            i_axi_w_ready  = 1'b0;
            i_axi_b_valid  = 1'b0;
            i_axi_ar_ready = 1'b0;
            i_axi_r_valid  = 1'b0;
            i_axi_r_data   = 32'd0;
            i_axi_r_last   = 1'b0;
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

    task accept_ar;
        input [31:0] addr;
        input [7:0] len;
        begin
            wait_count = 0;
            while((!o_axi_ar_valid) && wait_count < 16)begin
                wait_clk();
                wait_count = wait_count+1;
            end
            check(o_axi_ar_valid, "expected ar valid");
            check(o_axi_ar_addr == addr, "unexpected ar addr");
            check(o_axi_ar_len == len, "unexpected ar len");
            i_axi_ar_ready = 1'b1;
            wait_clk();
            i_axi_ar_ready = 1'b0;
            wait_clk();
        end
    endtask

    task accept_ar_delay;
        input [31:0] addr;
        input [7:0] len;
        input integer delay_cycle;
        begin
            wait_count = 0;
            while((!o_axi_ar_valid) && wait_count < 16)begin
                wait_clk();
                wait_count = wait_count+1;
            end
            check(o_axi_ar_valid, "expected delayed ar valid");
            check(o_axi_ar_addr == addr, "unexpected delayed ar addr");
            check(o_axi_ar_len == len, "unexpected delayed ar len");
            repeat(delay_cycle)begin
                check(o_axi_ar_valid, "ar valid should hold during backpressure");
                wait_clk();
            end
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
            i_axi_r_data  = data;
            i_axi_r_last  = last;
            i_axi_r_valid = 1'b1;
            wait_clk();
            i_axi_r_valid = 1'b0;
            i_axi_r_last  = 1'b0;
            i_axi_r_data  = 32'd0;
        end
    endtask

    task send_r_delay;
        input [31:0] data;
        input last;
        input integer delay_cycle;
        begin
            repeat(delay_cycle)begin
                check(o_axi_r_ready, "r ready should hold while data is delayed");
                wait_clk();
            end
            send_r(data,last);
        end
    endtask

    task accept_aw;
        input [31:0] addr;
        input [7:0] len;
        begin
            wait_count = 0;
            while((!o_axi_aw_valid) && wait_count < 16)begin
                wait_clk();
                wait_count = wait_count+1;
            end
            check(o_axi_aw_valid, "expected aw valid");
            check(o_axi_aw_addr == addr, "unexpected aw addr");
            check(o_axi_aw_len == len, "unexpected aw len");
            i_axi_aw_ready = 1'b1;
            wait_clk();
            i_axi_aw_ready = 1'b0;
            wait_clk();
        end
    endtask

    task accept_w_block;
        input [31:0] data0;
        input [31:0] data1;
        input [31:0] data2;
        input [31:0] data3;
        begin
            w_count = 0;
            i_axi_w_ready = 1'b1;
            while(w_count < 4)begin
                wait_count = 0;
                while((!o_axi_w_valid) && wait_count < 16)begin
                    wait_clk();
                    wait_count = wait_count+1;
                end
                check(o_axi_w_valid, "expected w valid");
                if(w_count == 0) check(o_axi_w_data == data0, "unexpected w beat0");
                if(w_count == 1) check(o_axi_w_data == data1, "unexpected w beat1");
                if(w_count == 2) check(o_axi_w_data == data2, "unexpected w beat2");
                if(w_count == 3) check(o_axi_w_data == data3, "unexpected w beat3");
                check(o_axi_w_last == (w_count==3), "unexpected w last");
                wait_clk();
                w_count = w_count+1;
            end
            i_axi_w_ready = 1'b0;
            wait_clk();
        end
    endtask

    task accept_w_block_delay;
        input [31:0] data0;
        input [31:0] data1;
        input [31:0] data2;
        input [31:0] data3;
        input integer delay_cycle;
        begin
            w_count = 0;
            while(w_count < 4)begin
                wait_count = 0;
                while((!o_axi_w_valid) && wait_count < 16)begin
                    wait_clk();
                    wait_count = wait_count+1;
                end
                check(o_axi_w_valid, "expected delayed w valid");
                if(w_count == 0) check(o_axi_w_data == data0, "unexpected delayed w beat0");
                if(w_count == 1) check(o_axi_w_data == data1, "unexpected delayed w beat1");
                if(w_count == 2) check(o_axi_w_data == data2, "unexpected delayed w beat2");
                if(w_count == 3) check(o_axi_w_data == data3, "unexpected delayed w beat3");
                check(o_axi_w_last == (w_count==3), "unexpected delayed w last");
                repeat(delay_cycle)begin
                    check(o_axi_w_valid, "w valid should hold during backpressure");
                    wait_clk();
                end
                i_axi_w_ready = 1'b1;
                wait_clk();
                i_axi_w_ready = 1'b0;
                wait_clk();
                w_count = w_count+1;
            end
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

    task accept_load_return;
        input [31:0] data;
        begin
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
            check(o_store_finish_valid, "expected store finish valid");
            wait_clk();
        end
    endtask

    initial begin
        rst_n = 1'b0;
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

        send_req(1'b0,1'b0,32'h0000_1004,32'd0,4'd0);
        accept_ar_delay(32'h0000_1000,8'd3,2);
        send_r_delay(32'h1111_1111,1'b0,2);
        send_r(32'h2222_2222,1'b0);
        send_r(32'h3333_3333,1'b0);
        send_r(32'h4444_4444,1'b1);
        wait_clk();
        accept_load_return(32'h2222_2222);

        send_req(1'b1,1'b0,32'h0000_1004,32'haaaa_bbbb,4'b1111);
        wait_clk();
        accept_store_return();

        send_req(1'b0,1'b0,32'h0000_1004,32'd0,4'd0);
        wait_clk();
        accept_load_return(32'haaaa_bbbb);

        send_req(1'b1,1'b0,32'h0000_1008,32'h00cc_0000,4'b0100);
        wait_clk();
        accept_store_return();

        send_req(1'b0,1'b0,32'h0000_1008,32'd0,4'd0);
        wait_clk();
        accept_load_return(32'h33cc_3333);

        send_req(1'b0,1'b0,32'h0000_2000,32'd0,4'd0);
        accept_aw(32'h0000_1000,8'd3);
        accept_w_block_delay(32'h1111_1111,32'haaaa_bbbb,32'h33cc_3333,32'h4444_4444,1);
        send_b();
        accept_ar(32'h0000_2000,8'd3);
        send_r(32'h5555_5555,1'b0);
        send_r(32'h6666_6666,1'b0);
        send_r(32'h7777_7777,1'b0);
        send_r(32'h8888_8888,1'b1);
        wait_clk();
        accept_load_return(32'h5555_5555);

        send_req(1'b0,1'b1,32'hbfd0_03f8,32'd0,4'd0);
        accept_ar(32'hbfd0_03f8,8'd0);
        send_r(32'hdead_beef,1'b1);
        wait_clk();
        accept_load_return(32'hdead_beef);

        send_req(1'b1,1'b1,32'hbfd0_03fc,32'h0000_00a5,4'b0001);
        accept_aw(32'hbfd0_03fc,8'd0);
        wait_count = 0;
        while((!o_axi_w_valid) && wait_count < 16)begin
            wait_clk();
            wait_count = wait_count+1;
        end
        check(o_axi_w_valid, "expected mmio w valid");
        check(o_axi_w_data == 32'h0000_00a5, "unexpected mmio w data");
        check(o_axi_w_last, "mmio w should be last");
        i_axi_w_ready = 1'b1;
        wait_clk();
        i_axi_w_ready = 1'b0;
        send_b();
        accept_store_return();

        $display("StateDCacheDataPath_iverilog_tb PASS");
        $finish;
    end
endmodule
