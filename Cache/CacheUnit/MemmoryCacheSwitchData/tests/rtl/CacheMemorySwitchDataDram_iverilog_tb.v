`timescale 1ns/1ps
module CacheMemorySwitchDataDram_iverilog_tb;
    localparam DataElemLen = 32;
    localparam DataNumLen  = 4;
    localparam AddrLen     = 32;

    reg clk;
    reg rst_n;

    reg                     i_re;
    reg  [AddrLen-1:0]      i_raddr;
    wire                    o_ready;

    wire                    o_axi_rd_req;
    reg                     i_axi_rd_ready;
    wire [AddrLen-1:0]      o_axi_rd_addr;
    reg                     i_axi_ret_valid;
    wire                    o_axi_ret_ready;
    reg  [DataElemLen-1:0]  i_axi_ret_data;

    wire                    o_mem_block_rdata_valid;
    wire [DataElemLen*DataNumLen-1:0] o_mem_block_rdata;
    reg                     i_receive_rdata_ready;

    reg [AddrLen-1:0] expect_addr[0:DataNumLen-1];
    reg [DataElemLen*DataNumLen-1:0] expect_block;
    integer addr_index;
    integer timeout_count;

    ICacheMemorySwitchDataDram #(
        .DataElemLen(DataElemLen),
        .DataNumLen (DataNumLen),
        .AddrLen    (AddrLen)
    )dut(
        .clk                    (clk),
        .rst_n                  (rst_n),

        .i_re                   (i_re),
        .i_raddr                (i_raddr),
        .o_ready                (o_ready),

        .o_axi_rd_req           (o_axi_rd_req),
        .i_axi_rd_ready         (i_axi_rd_ready),
        .o_axi_rd_addr          (o_axi_rd_addr),
        .i_axi_ret_valid        (i_axi_ret_valid),
        .o_axi_ret_ready        (o_axi_ret_ready),
        .i_axi_ret_data         (i_axi_ret_data),

        .o_mem_block_rdata_valid(o_mem_block_rdata_valid),
        .o_mem_block_rdata      (o_mem_block_rdata),
        .i_receive_rdata_ready  (i_receive_rdata_ready)
    );

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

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

    task wait_clk;
        begin
            @(posedge clk);
            #1;
        end
    endtask

    task send_ret_data;
        input [DataElemLen-1:0] data;
        begin
            check(o_axi_ret_ready, "dut should be ready when test sends return data");
            i_axi_ret_data  = data;
            i_axi_ret_valid = 1'b1;
            wait_clk();
            i_axi_ret_valid = 1'b0;
            i_axi_ret_data  = {DataElemLen{1'b0}};
        end
    endtask

    always @(posedge clk)begin
        if(rst_n & o_axi_rd_req & i_axi_rd_ready)begin
            if(addr_index >= DataNumLen)begin
                $display("FAIL: too many read address handshakes");
                $finish;
            end
            if(o_axi_rd_addr !== expect_addr[addr_index])begin
                $display("FAIL: addr[%0d] expected %h got %h", addr_index, expect_addr[addr_index], o_axi_rd_addr);
                $finish;
            end
            addr_index = addr_index+1;
        end
    end

    initial begin
        rst_n                 = 1'b0;
        i_re                  = 1'b0;
        i_raddr               = {AddrLen{1'b0}};
        i_axi_rd_ready        = 1'b0;
        i_axi_ret_valid       = 1'b0;
        i_axi_ret_data        = {DataElemLen{1'b0}};
        i_receive_rdata_ready = 1'b0;
        addr_index            = 0;
        timeout_count         = 0;

        expect_addr[0] = 32'h0000_1000;
        expect_addr[1] = 32'h0000_1004;
        expect_addr[2] = 32'h0000_1008;
        expect_addr[3] = 32'h0000_100c;
        expect_block = {32'h4444_4444,32'h3333_3333,32'h2222_2222,32'h1111_1111};

        repeat(2) wait_clk();
        rst_n = 1'b1;
        wait_clk();

        check(o_ready, "dut should be ready after reset");
        i_raddr = 32'h0000_100c;
        i_re    = 1'b1;
        wait_clk();
        i_re    = 1'b0;

        check(!o_ready, "dut should not accept a second request during access");
        check(o_axi_rd_req, "dut should request first dram word");
        check(o_axi_rd_addr == 32'h0000_1000, "first request should use block base address");

        repeat(3) begin
            i_axi_rd_ready = 1'b0;
            wait_clk();
            check(o_axi_rd_req, "request must stay valid while dram is not ready");
            check(o_axi_rd_addr == 32'h0000_1000, "address must not advance before ready handshake");
        end

        i_axi_rd_ready = 1'b1;
        wait_clk();
        wait_clk();
        i_axi_rd_ready = 1'b0;
        wait_clk();
        check(o_axi_rd_req, "request must wait at third address when dram stalls again");
        check(o_axi_rd_addr == 32'h0000_1008, "address should hold at third word during stall");
        i_axi_rd_ready = 1'b1;

        while(addr_index < DataNumLen)begin
            wait_clk();
            timeout_count = timeout_count+1;
            if(timeout_count > 16)begin
                $display("FAIL: read address handshakes timeout");
                $finish;
            end
        end
        i_axi_rd_ready = 1'b0;
        wait_clk();
        check(!o_axi_rd_req, "dut should stop issuing addresses after one block");

        repeat(2) wait_clk();
        send_ret_data(32'h1111_1111);
        repeat(3) wait_clk();
        send_ret_data(32'h2222_2222);
        wait_clk();
        send_ret_data(32'h3333_3333);
        repeat(2) wait_clk();
        send_ret_data(32'h4444_4444);
        wait_clk();

        check(o_mem_block_rdata_valid, "block data should become valid after four return beats");
        check(o_mem_block_rdata == expect_block, "block data order should match returned dram words");
        check(!o_ready, "dut should wait for receiver ready while block valid");

        repeat(2) wait_clk();
        check(o_mem_block_rdata_valid, "block valid should hold until receiver is ready");
        i_receive_rdata_ready = 1'b1;
        wait_clk();
        i_receive_rdata_ready = 1'b0;
        wait_clk();
        check(o_ready, "dut should return to idle after receiver handshake");

        $display("CacheMemorySwitchDataDram_iverilog_tb PASS");
        $finish;
    end
endmodule
