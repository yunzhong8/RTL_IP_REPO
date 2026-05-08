// Verilated -*- C++ -*-
// DESCRIPTION: Verilator output: Design implementation internals
// See VICacheMemorySwitchDataDram.h for the primary calling header

#include "VICacheMemorySwitchDataDram.h"
#include "VICacheMemorySwitchDataDram__Syms.h"

//==========

VL_CTOR_IMP(VICacheMemorySwitchDataDram) {
    VICacheMemorySwitchDataDram__Syms* __restrict vlSymsp = __VlSymsp = new VICacheMemorySwitchDataDram__Syms(this, name());
    VICacheMemorySwitchDataDram* const __restrict vlTOPp VL_ATTR_UNUSED = vlSymsp->TOPp;
    // Reset internal values
    
    // Reset structure values
    _ctor_var_reset();
}

void VICacheMemorySwitchDataDram::__Vconfigure(VICacheMemorySwitchDataDram__Syms* vlSymsp, bool first) {
    if (false && first) {}  // Prevent unused
    this->__VlSymsp = vlSymsp;
    if (false && this->__VlSymsp) {}  // Prevent unused
    Verilated::timeunit(-12);
    Verilated::timeprecision(-12);
}

VICacheMemorySwitchDataDram::~VICacheMemorySwitchDataDram() {
    VL_DO_CLEAR(delete __VlSymsp, __VlSymsp = NULL);
}

void VICacheMemorySwitchDataDram::_settle__TOP__2(VICacheMemorySwitchDataDram__Syms* __restrict vlSymsp) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    VICacheMemorySwitchDataDram::_settle__TOP__2\n"); );
    VICacheMemorySwitchDataDram* const __restrict vlTOPp VL_ATTR_UNUSED = vlSymsp->TOPp;
    // Body
    vlTOPp->ICacheMemorySwitchDataDram__DOT__log2nDecoder_item__DOT__decoded = 0U;
    vlTOPp->ICacheMemorySwitchDataDram__DOT__log2nDecoder_item__DOT__decoded 
        = ((IData)(vlTOPp->ICacheMemorySwitchDataDram__DOT__log2nDecoder_item__DOT__decoded) 
           | ((IData)(1U) << (IData)(vlTOPp->ICacheMemorySwitchDataDram__DOT__accept_data_counter__DOT__counter)));
    vlTOPp->o_axi_rd_addr = ((0xfffffff0U & vlTOPp->ICacheMemorySwitchDataDram__DOT__raddr) 
                             | ((IData)(vlTOPp->ICacheMemorySwitchDataDram__DOT__send_addr_counter__DOT__counter) 
                                << 2U));
    vlTOPp->ICacheMemorySwitchDataDram__DOT__save_data[0U] 
        = vlTOPp->ICacheMemorySwitchDataDram__DOT____Vcellout__genblk1__BRA__0__KET____DOT__RDataRegItem__dout;
    vlTOPp->ICacheMemorySwitchDataDram__DOT__save_data[1U] 
        = vlTOPp->ICacheMemorySwitchDataDram__DOT____Vcellout__genblk1__BRA__1__KET____DOT__RDataRegItem__dout;
    vlTOPp->ICacheMemorySwitchDataDram__DOT__save_data[2U] 
        = vlTOPp->ICacheMemorySwitchDataDram__DOT____Vcellout__genblk1__BRA__2__KET____DOT__RDataRegItem__dout;
    vlTOPp->ICacheMemorySwitchDataDram__DOT__save_data[3U] 
        = vlTOPp->ICacheMemorySwitchDataDram__DOT____Vcellout__genblk1__BRA__3__KET____DOT__RDataRegItem__dout;
    vlTOPp->o_ready = (1U == (IData)(vlTOPp->ICacheMemorySwitchDataDram__DOT__r_cs));
    vlTOPp->o_mem_block_rdata_valid = (4U == (IData)(vlTOPp->ICacheMemorySwitchDataDram__DOT__r_cs));
    vlTOPp->o_axi_rd_req = ((2U == (IData)(vlTOPp->ICacheMemorySwitchDataDram__DOT__r_cs)) 
                            & (~ (IData)(vlTOPp->ICacheMemorySwitchDataDram__DOT__send_addr_finish)));
    vlTOPp->o_axi_ret_ready = (2U == (IData)(vlTOPp->ICacheMemorySwitchDataDram__DOT__r_cs));
    vlTOPp->o_mem_block_rdata[0U] = vlTOPp->ICacheMemorySwitchDataDram__DOT__save_data
        [0U];
    vlTOPp->o_mem_block_rdata[1U] = vlTOPp->ICacheMemorySwitchDataDram__DOT__save_data
        [1U];
    vlTOPp->o_mem_block_rdata[2U] = vlTOPp->ICacheMemorySwitchDataDram__DOT__save_data
        [2U];
    vlTOPp->o_mem_block_rdata[3U] = vlTOPp->ICacheMemorySwitchDataDram__DOT__save_data
        [3U];
    vlTOPp->ICacheMemorySwitchDataDram__DOT__send_addr_fire 
        = ((IData)(vlTOPp->o_axi_rd_req) & (IData)(vlTOPp->i_axi_rd_ready));
    vlTOPp->ICacheMemorySwitchDataDram__DOT__accept_data_fire 
        = ((IData)(vlTOPp->i_axi_ret_valid) & (IData)(vlTOPp->o_axi_ret_ready));
    vlTOPp->ICacheMemorySwitchDataDram__DOT__send_addr_done 
        = ((IData)(vlTOPp->ICacheMemorySwitchDataDram__DOT__send_addr_fire) 
           & (3U == (IData)(vlTOPp->ICacheMemorySwitchDataDram__DOT__send_addr_counter__DOT__counter)));
    vlTOPp->ICacheMemorySwitchDataDram__DOT__accept_data_done 
        = ((IData)(vlTOPp->ICacheMemorySwitchDataDram__DOT__accept_data_fire) 
           & (3U == (IData)(vlTOPp->ICacheMemorySwitchDataDram__DOT__accept_data_counter__DOT__counter)));
    vlTOPp->ICacheMemorySwitchDataDram__DOT__r_ns = 
        ((((1U == (IData)(vlTOPp->ICacheMemorySwitchDataDram__DOT__r_cs))
            ? ((IData)(vlTOPp->i_re) ? 2U : 1U) : 0U) 
          | ((2U == (IData)(vlTOPp->ICacheMemorySwitchDataDram__DOT__r_cs))
              ? ((IData)(vlTOPp->ICacheMemorySwitchDataDram__DOT__accept_data_done)
                  ? 4U : 2U) : 0U)) | ((4U == (IData)(vlTOPp->ICacheMemorySwitchDataDram__DOT__r_cs))
                                        ? ((IData)(vlTOPp->i_receive_rdata_ready)
                                            ? 1U : 4U)
                                        : 0U));
}

void VICacheMemorySwitchDataDram::_eval_initial(VICacheMemorySwitchDataDram__Syms* __restrict vlSymsp) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    VICacheMemorySwitchDataDram::_eval_initial\n"); );
    VICacheMemorySwitchDataDram* const __restrict vlTOPp VL_ATTR_UNUSED = vlSymsp->TOPp;
    // Body
    vlTOPp->__Vclklast__TOP__clk = vlTOPp->clk;
}

void VICacheMemorySwitchDataDram::final() {
    VL_DEBUG_IF(VL_DBG_MSGF("+    VICacheMemorySwitchDataDram::final\n"); );
    // Variables
    VICacheMemorySwitchDataDram__Syms* __restrict vlSymsp = this->__VlSymsp;
    VICacheMemorySwitchDataDram* const __restrict vlTOPp VL_ATTR_UNUSED = vlSymsp->TOPp;
}

void VICacheMemorySwitchDataDram::_eval_settle(VICacheMemorySwitchDataDram__Syms* __restrict vlSymsp) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    VICacheMemorySwitchDataDram::_eval_settle\n"); );
    VICacheMemorySwitchDataDram* const __restrict vlTOPp VL_ATTR_UNUSED = vlSymsp->TOPp;
    // Body
    vlTOPp->_settle__TOP__2(vlSymsp);
}

void VICacheMemorySwitchDataDram::_ctor_var_reset() {
    VL_DEBUG_IF(VL_DBG_MSGF("+    VICacheMemorySwitchDataDram::_ctor_var_reset\n"); );
    // Body
    clk = VL_RAND_RESET_I(1);
    rst_n = VL_RAND_RESET_I(1);
    i_re = VL_RAND_RESET_I(1);
    i_raddr = VL_RAND_RESET_I(32);
    o_ready = VL_RAND_RESET_I(1);
    o_axi_rd_req = VL_RAND_RESET_I(1);
    i_axi_rd_ready = VL_RAND_RESET_I(1);
    o_axi_rd_addr = VL_RAND_RESET_I(32);
    i_axi_ret_valid = VL_RAND_RESET_I(1);
    o_axi_ret_ready = VL_RAND_RESET_I(1);
    i_axi_ret_data = VL_RAND_RESET_I(32);
    o_mem_block_rdata_valid = VL_RAND_RESET_I(1);
    VL_RAND_RESET_W(128, o_mem_block_rdata);
    i_receive_rdata_ready = VL_RAND_RESET_I(1);
    ICacheMemorySwitchDataDram__DOT__r_cs = VL_RAND_RESET_I(3);
    ICacheMemorySwitchDataDram__DOT__r_ns = VL_RAND_RESET_I(3);
    ICacheMemorySwitchDataDram__DOT__raddr = VL_RAND_RESET_I(32);
    ICacheMemorySwitchDataDram__DOT__send_addr_fire = VL_RAND_RESET_I(1);
    ICacheMemorySwitchDataDram__DOT__accept_data_fire = VL_RAND_RESET_I(1);
    ICacheMemorySwitchDataDram__DOT__send_addr_done = VL_RAND_RESET_I(1);
    ICacheMemorySwitchDataDram__DOT__accept_data_done = VL_RAND_RESET_I(1);
    ICacheMemorySwitchDataDram__DOT__send_addr_finish = VL_RAND_RESET_I(1);
    { int __Vi0=0; for (; __Vi0<4; ++__Vi0) {
            ICacheMemorySwitchDataDram__DOT__save_data[__Vi0] = VL_RAND_RESET_I(32);
    }}
    ICacheMemorySwitchDataDram__DOT____Vcellout__genblk1__BRA__0__KET____DOT__RDataRegItem__dout = VL_RAND_RESET_I(32);
    ICacheMemorySwitchDataDram__DOT____Vcellout__genblk1__BRA__1__KET____DOT__RDataRegItem__dout = VL_RAND_RESET_I(32);
    ICacheMemorySwitchDataDram__DOT____Vcellout__genblk1__BRA__2__KET____DOT__RDataRegItem__dout = VL_RAND_RESET_I(32);
    ICacheMemorySwitchDataDram__DOT____Vcellout__genblk1__BRA__3__KET____DOT__RDataRegItem__dout = VL_RAND_RESET_I(32);
    ICacheMemorySwitchDataDram__DOT__send_addr_counter__DOT__counter = VL_RAND_RESET_I(2);
    ICacheMemorySwitchDataDram__DOT__accept_data_counter__DOT__counter = VL_RAND_RESET_I(2);
    ICacheMemorySwitchDataDram__DOT__log2nDecoder_item__DOT__decoded = VL_RAND_RESET_I(4);
}
