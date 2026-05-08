// Verilated -*- C++ -*-
// DESCRIPTION: Verilator output: Primary design header
//
// This header should be included by all source files instantiating the design.
// The class here is then constructed to instantiate the design.
// See the Verilator manual for examples.

#ifndef _VICACHEMEMORYSWITCHDATADRAM_H_
#define _VICACHEMEMORYSWITCHDATADRAM_H_  // guard

#include "verilated.h"

//==========

class VICacheMemorySwitchDataDram__Syms;

//----------

VL_MODULE(VICacheMemorySwitchDataDram) {
  public:
    
    // PORTS
    // The application code writes and reads these signals to
    // propagate new values into/out from the Verilated model.
    VL_IN8(clk,0,0);
    VL_IN8(rst_n,0,0);
    VL_IN8(i_re,0,0);
    VL_OUT8(o_ready,0,0);
    VL_OUT8(o_axi_rd_req,0,0);
    VL_IN8(i_axi_rd_ready,0,0);
    VL_IN8(i_axi_ret_valid,0,0);
    VL_OUT8(o_axi_ret_ready,0,0);
    VL_OUT8(o_mem_block_rdata_valid,0,0);
    VL_IN8(i_receive_rdata_ready,0,0);
    VL_IN(i_raddr,31,0);
    VL_OUT(o_axi_rd_addr,31,0);
    VL_IN(i_axi_ret_data,31,0);
    VL_OUTW(o_mem_block_rdata,127,0,4);
    
    // LOCAL SIGNALS
    // Internals; generally not touched by application code
    CData/*2:0*/ ICacheMemorySwitchDataDram__DOT__r_cs;
    CData/*2:0*/ ICacheMemorySwitchDataDram__DOT__r_ns;
    CData/*0:0*/ ICacheMemorySwitchDataDram__DOT__send_addr_fire;
    CData/*0:0*/ ICacheMemorySwitchDataDram__DOT__accept_data_fire;
    CData/*0:0*/ ICacheMemorySwitchDataDram__DOT__send_addr_done;
    CData/*0:0*/ ICacheMemorySwitchDataDram__DOT__accept_data_done;
    CData/*0:0*/ ICacheMemorySwitchDataDram__DOT__send_addr_finish;
    CData/*1:0*/ ICacheMemorySwitchDataDram__DOT__send_addr_counter__DOT__counter;
    CData/*1:0*/ ICacheMemorySwitchDataDram__DOT__accept_data_counter__DOT__counter;
    CData/*3:0*/ ICacheMemorySwitchDataDram__DOT__log2nDecoder_item__DOT__decoded;
    IData/*31:0*/ ICacheMemorySwitchDataDram__DOT__raddr;
    IData/*31:0*/ ICacheMemorySwitchDataDram__DOT__save_data[4];
    
    // LOCAL VARIABLES
    // Internals; generally not touched by application code
    CData/*0:0*/ __Vclklast__TOP__clk;
    IData/*31:0*/ ICacheMemorySwitchDataDram__DOT____Vcellout__genblk1__BRA__0__KET____DOT__RDataRegItem__dout;
    IData/*31:0*/ ICacheMemorySwitchDataDram__DOT____Vcellout__genblk1__BRA__1__KET____DOT__RDataRegItem__dout;
    IData/*31:0*/ ICacheMemorySwitchDataDram__DOT____Vcellout__genblk1__BRA__2__KET____DOT__RDataRegItem__dout;
    IData/*31:0*/ ICacheMemorySwitchDataDram__DOT____Vcellout__genblk1__BRA__3__KET____DOT__RDataRegItem__dout;
    
    // INTERNAL VARIABLES
    // Internals; generally not touched by application code
    VICacheMemorySwitchDataDram__Syms* __VlSymsp;  // Symbol table
    
    // CONSTRUCTORS
  private:
    VL_UNCOPYABLE(VICacheMemorySwitchDataDram);  ///< Copying not allowed
  public:
    /// Construct the model; called by application code
    /// The special name  may be used to make a wrapper with a
    /// single model invisible with respect to DPI scope names.
    VICacheMemorySwitchDataDram(const char* name = "TOP");
    /// Destroy the model; called (often implicitly) by application code
    ~VICacheMemorySwitchDataDram();
    
    // API METHODS
    /// Evaluate the model.  Application must call when inputs change.
    void eval() { eval_step(); }
    /// Evaluate when calling multiple units/models per time step.
    void eval_step();
    /// Evaluate at end of a timestep for tracing, when using eval_step().
    /// Application must call after all eval() and before time changes.
    void eval_end_step() {}
    /// Simulation complete, run final blocks.  Application must call on completion.
    void final();
    
    // INTERNAL METHODS
  private:
    static void _eval_initial_loop(VICacheMemorySwitchDataDram__Syms* __restrict vlSymsp);
  public:
    void __Vconfigure(VICacheMemorySwitchDataDram__Syms* symsp, bool first);
  private:
    static QData _change_request(VICacheMemorySwitchDataDram__Syms* __restrict vlSymsp);
    static QData _change_request_1(VICacheMemorySwitchDataDram__Syms* __restrict vlSymsp);
  public:
    static void _combo__TOP__3(VICacheMemorySwitchDataDram__Syms* __restrict vlSymsp);
  private:
    void _ctor_var_reset() VL_ATTR_COLD;
  public:
    static void _eval(VICacheMemorySwitchDataDram__Syms* __restrict vlSymsp);
  private:
#ifdef VL_DEBUG
    void _eval_debug_assertions();
#endif  // VL_DEBUG
  public:
    static void _eval_initial(VICacheMemorySwitchDataDram__Syms* __restrict vlSymsp) VL_ATTR_COLD;
    static void _eval_settle(VICacheMemorySwitchDataDram__Syms* __restrict vlSymsp) VL_ATTR_COLD;
    static void _sequent__TOP__1(VICacheMemorySwitchDataDram__Syms* __restrict vlSymsp);
    static void _settle__TOP__2(VICacheMemorySwitchDataDram__Syms* __restrict vlSymsp) VL_ATTR_COLD;
} VL_ATTR_ALIGNED(VL_CACHE_LINE_BYTES);

//----------


#endif  // guard
