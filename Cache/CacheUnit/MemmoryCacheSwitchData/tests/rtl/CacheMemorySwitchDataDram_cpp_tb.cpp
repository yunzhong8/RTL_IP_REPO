#include "VICacheMemorySwitchDataDram.h"
#include "verilated.h"

#include <array>
#include <cstdint>
#include <cstdio>
#include <cstdlib>

static vluint64_t main_time = 0;

double sc_time_stamp()
{
    return main_time;
}

static void fail(const char *msg)
{
    std::fprintf(stderr, "FAIL: %s\n", msg);
    std::exit(1);
}

static void check(bool cond, const char *msg)
{
    if(!cond) {
        fail(msg);
    }
}

static void eval(VICacheMemorySwitchDataDram &top)
{
    top.eval();
    main_time++;
}

static void tick(VICacheMemorySwitchDataDram &top)
{
    top.clk = 0;
    eval(top);
    top.clk = 1;
    eval(top);
    top.clk = 0;
    eval(top);
}

static void tick_addr(VICacheMemorySwitchDataDram &top,
                      const std::array<uint32_t, 4> &expect_addr,
                      int &addr_index)
{
    top.clk = 0;
    eval(top);

    if(top.rst_n && top.o_axi_rd_req && top.i_axi_rd_ready) {
        if(addr_index >= 4) {
            fail("too many read address handshakes");
        }
        if(top.o_axi_rd_addr != expect_addr[addr_index]) {
            std::fprintf(stderr,
                         "FAIL: addr[%d] expected %08x got %08x\n",
                         addr_index,
                         expect_addr[addr_index],
                         top.o_axi_rd_addr);
            std::exit(1);
        }
        addr_index++;
    }

    top.clk = 1;
    eval(top);
    top.clk = 0;
    eval(top);
}

static void send_ret_data(VICacheMemorySwitchDataDram &top, uint32_t data)
{
    check(top.o_axi_ret_ready, "dut should be ready when test sends return data");
    top.i_axi_ret_data = data;
    top.i_axi_ret_valid = 1;
    tick(top);
    top.i_axi_ret_valid = 0;
    top.i_axi_ret_data = 0;
    eval(top);
}

int main(int argc, char **argv)
{
    Verilated::commandArgs(argc, argv);
    VICacheMemorySwitchDataDram top;

    const std::array<uint32_t, 4> expect_addr = {
        0x00001000u,
        0x00001004u,
        0x00001008u,
        0x0000100cu,
    };
    const std::array<uint32_t, 4> expect_data = {
        0x11111111u,
        0x22222222u,
        0x33333333u,
        0x44444444u,
    };

    top.clk = 0;
    top.rst_n = 0;
    top.i_re = 0;
    top.i_raddr = 0;
    top.i_axi_rd_ready = 0;
    top.i_axi_ret_valid = 0;
    top.i_axi_ret_data = 0;
    top.i_receive_rdata_ready = 0;

    tick(top);
    tick(top);
    top.rst_n = 1;
    tick(top);

    check(top.o_ready, "dut should be ready after reset");

    top.i_raddr = 0x0000100cu;
    top.i_re = 1;
    tick(top);
    top.i_re = 0;
    eval(top);

    check(!top.o_ready, "dut should not accept a second request during access");
    check(top.o_axi_rd_req, "dut should request first dram word");
    check(top.o_axi_rd_addr == 0x00001000u, "first request should use block base address");

    int addr_index = 0;
    for(int i = 0; i < 3; i++) {
        top.i_axi_rd_ready = 0;
        tick_addr(top, expect_addr, addr_index);
        check(top.o_axi_rd_req, "request must stay valid while dram is not ready");
        check(top.o_axi_rd_addr == 0x00001000u, "address must not advance before ready handshake");
    }

    top.i_axi_rd_ready = 1;
    tick_addr(top, expect_addr, addr_index);
    tick_addr(top, expect_addr, addr_index);
    top.i_axi_rd_ready = 0;
    tick_addr(top, expect_addr, addr_index);
    check(top.o_axi_rd_req, "request must wait at third address when dram stalls again");
    check(top.o_axi_rd_addr == 0x00001008u, "address should hold at third word during stall");

    top.i_axi_rd_ready = 1;
    for(int timeout = 0; addr_index < 4; timeout++) {
        if(timeout > 16) {
            fail("read address handshakes timeout");
        }
        tick_addr(top, expect_addr, addr_index);
    }
    top.i_axi_rd_ready = 0;
    tick(top);
    check(!top.o_axi_rd_req, "dut should stop issuing addresses after one block");

    tick(top);
    tick(top);
    send_ret_data(top, expect_data[0]);
    tick(top);
    tick(top);
    tick(top);
    send_ret_data(top, expect_data[1]);
    tick(top);
    send_ret_data(top, expect_data[2]);
    tick(top);
    tick(top);
    send_ret_data(top, expect_data[3]);
    tick(top);

    check(top.o_mem_block_rdata_valid, "block data should become valid after four return beats");
    check(top.o_mem_block_rdata[0] == expect_data[0], "block word0 should match first returned dram word");
    check(top.o_mem_block_rdata[1] == expect_data[1], "block word1 should match second returned dram word");
    check(top.o_mem_block_rdata[2] == expect_data[2], "block word2 should match third returned dram word");
    check(top.o_mem_block_rdata[3] == expect_data[3], "block word3 should match fourth returned dram word");
    check(!top.o_ready, "dut should wait for receiver ready while block valid");

    tick(top);
    tick(top);
    check(top.o_mem_block_rdata_valid, "block valid should hold until receiver is ready");
    top.i_receive_rdata_ready = 1;
    tick(top);
    top.i_receive_rdata_ready = 0;
    tick(top);
    check(top.o_ready, "dut should return to idle after receiver handshake");

    std::puts("CacheMemorySwitchDataDram_tb PASS");
    top.final();
    return 0;
}
