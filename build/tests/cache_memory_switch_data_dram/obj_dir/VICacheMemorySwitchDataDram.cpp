// Verilated -*- C++ -*-
// DESCRIPTION: Verilator output: Design implementation internals
// See VICacheMemorySwitchDataDram.h for the primary calling header

#include "VICacheMemorySwitchDataDram.h"
#include "VICacheMemorySwitchDataDram__Syms.h"

//==========

void VICacheMemorySwitchDataDram::eval_step() {
    VL_DEBUG_IF(VL_DBG_MSGF("+++++TOP Evaluate VICacheMemorySwitchDataDram::eval\n"); );
    VICacheMemorySwitchDataDram__Syms* __restrict vlSymsp = this->__VlSymsp;  // Setup global symbol table
    VICacheMemorySwitchDataDram* const __restrict vlTOPp VL_ATTR_UNUSED = vlSymsp->TOPp;
#ifdef VL_DEBUG
    // Debug assertions
    _eval_debug_assertions();
#endif  // VL_DEBUG
    // Initialize
    if (VL_UNLIKELY(!vlSymsp->__Vm_didInit)) _eval_initial_loop(vlSymsp);
    // Evaluate till stable
    int __VclockLoop = 0;
    QData __Vchange = 1;
    do {
        VL_DEBUG_IF(VL_DBG_MSGF("+ Clock loop\n"););
        _eval(vlSymsp);
        if (VL_UNLIKELY(++__VclockLoop > 100)) {
            // About to fail, so enable debug to see what's not settling.
            // Note you must run make with OPT=-DVL_DEBUG for debug prints.
            int __Vsaved_debug = Verilated::debug();
            Verilated::debug(1);
            __Vchange = _change_request(vlSymsp);
            Verilated::debug(__Vsaved_debug);
            VL_FATAL_MT("/home/zzq/code/Nagi/cores/rtlCore/rtl/rtlCore/laMyCPU/unit/Cache/CacheUnit/MemmoryCacheSwitchData/Icache/ICacheMemorySwitchDataDram.v", 52, "",
                "Verilated model didn't converge\n"
                "- See DIDNOTCONVERGE in the Verilator manual");
        } else {
            __Vchange = _change_request(vlSymsp);
        }
    } while (VL_UNLIKELY(__Vchange));
}

void VICacheMemorySwitchDataDram::_eval_initial_loop(VICacheMemorySwitchDataDram__Syms* __restrict vlSymsp) {
    vlSymsp->__Vm_didInit = true;
    _eval_initial(vlSymsp);
    // Evaluate till stable
    int __VclockLoop = 0;
    QData __Vchange = 1;
    do {
        _eval_settle(vlSymsp);
        _eval(vlSymsp);
        if (VL_UNLIKELY(++__VclockLoop > 100)) {
            // About to fail, so enable debug to see what's not settling.
            // Note you must run make with OPT=-DVL_DEBUG for debug prints.
            int __Vsaved_debug = Verilated::debug();
            Verilated::debug(1);
            __Vchange = _change_request(vlSymsp);
            Verilated::debug(__Vsaved_debug);
            VL_FATAL_MT("/home/zzq/code/Nagi/cores/rtlCore/rtl/rtlCore/laMyCPU/unit/Cache/CacheUnit/MemmoryCacheSwitchData/Icache/ICacheMemorySwitchDataDram.v", 52, "",
                "Verilated model didn't DC converge\n"
                "- See DIDNOTCONVERGE in the Verilator manual");
        } else {
            __Vchange = _change_request(vlSymsp);
        }
    } while (VL_UNLIKELY(__Vchange));
}

VL_INLINE_OPT void VICacheMemorySwitchDataDram::_sequent__TOP__1(VICacheMemorySwitchDataDram__Syms* __restrict vlSymsp) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    VICacheMemorySwitchDataDram::_sequent__TOP__1\n"); );
    VICacheMemorySwitchDataDram* const __restrict vlTOPp VL_ATTR_UNUSED = vlSymsp->TOPp;
    // Body
    if (vlTOPp->rst_n) {
        if (((IData)(vlTOPp->ICacheMemorySwitchDataDram__DOT__accept_data_fire) 
             & ((IData)(vlTOPp->ICacheMemorySwitchDataDram__DOT__log2nDecoder_item__DOT__decoded) 
                >> 3U))) {
            vlTOPp->ICacheMemorySwitchDataDram__DOT____Vcellout__genblk1__BRA__3__KET____DOT__RDataRegItem__dout 
                = vlTOPp->i_axi_ret_data;
        }
    } else {
        vlTOPp->ICacheMemorySwitchDataDram__DOT____Vcellout__genblk1__BRA__3__KET____DOT__RDataRegItem__dout = 0U;
    }
    if (vlTOPp->rst_n) {
        if (((IData)(vlTOPp->ICacheMemorySwitchDataDram__DOT__accept_data_fire) 
             & ((IData)(vlTOPp->ICacheMemorySwitchDataDram__DOT__log2nDecoder_item__DOT__decoded) 
                >> 2U))) {
            vlTOPp->ICacheMemorySwitchDataDram__DOT____Vcellout__genblk1__BRA__2__KET____DOT__RDataRegItem__dout 
                = vlTOPp->i_axi_ret_data;
        }
    } else {
        vlTOPp->ICacheMemorySwitchDataDram__DOT____Vcellout__genblk1__BRA__2__KET____DOT__RDataRegItem__dout = 0U;
    }
    if (vlTOPp->rst_n) {
        if (((IData)(vlTOPp->ICacheMemorySwitchDataDram__DOT__accept_data_fire) 
             & ((IData)(vlTOPp->ICacheMemorySwitchDataDram__DOT__log2nDecoder_item__DOT__decoded) 
                >> 1U))) {
            vlTOPp->ICacheMemorySwitchDataDram__DOT____Vcellout__genblk1__BRA__1__KET____DOT__RDataRegItem__dout 
                = vlTOPp->i_axi_ret_data;
        }
    } else {
        vlTOPp->ICacheMemorySwitchDataDram__DOT____Vcellout__genblk1__BRA__1__KET____DOT__RDataRegItem__dout = 0U;
    }
    if (vlTOPp->rst_n) {
        if (((IData)(vlTOPp->ICacheMemorySwitchDataDram__DOT__accept_data_fire) 
             & (IData)(vlTOPp->ICacheMemorySwitchDataDram__DOT__log2nDecoder_item__DOT__decoded))) {
            vlTOPp->ICacheMemorySwitchDataDram__DOT____Vcellout__genblk1__BRA__0__KET____DOT__RDataRegItem__dout 
                = vlTOPp->i_axi_ret_data;
        }
    } else {
        vlTOPp->ICacheMemorySwitchDataDram__DOT____Vcellout__genblk1__BRA__0__KET____DOT__RDataRegItem__dout = 0U;
    }
    if (vlTOPp->rst_n) {
        if (((1U == (IData)(vlTOPp->ICacheMemorySwitchDataDram__DOT__r_cs)) 
             & (IData)(vlTOPp->i_re))) {
            vlTOPp->ICacheMemorySwitchDataDram__DOT__raddr 
                = vlTOPp->i_raddr;
        }
    } else {
        vlTOPp->ICacheMemorySwitchDataDram__DOT__raddr = 0U;
    }
    vlTOPp->ICacheMemorySwitchDataDram__DOT__send_addr_counter__DOT__counter 
        = ((1U & ((~ (IData)(vlTOPp->rst_n)) | ((4U 
                                                 == (IData)(vlTOPp->ICacheMemorySwitchDataDram__DOT__r_cs)) 
                                                & (IData)(vlTOPp->i_receive_rdata_ready))))
            ? 0U : (3U & (((IData)(vlTOPp->ICacheMemorySwitchDataDram__DOT__send_addr_fire) 
                           & (~ (IData)(vlTOPp->ICacheMemorySwitchDataDram__DOT__send_addr_done)))
                           ? ((3U == (IData)(vlTOPp->ICacheMemorySwitchDataDram__DOT__send_addr_counter__DOT__counter))
                               ? 0U : ((IData)(1U) 
                                       + (IData)(vlTOPp->ICacheMemorySwitchDataDram__DOT__send_addr_counter__DOT__counter)))
                           : (IData)(vlTOPp->ICacheMemorySwitchDataDram__DOT__send_addr_counter__DOT__counter))));
    if (vlTOPp->rst_n) {
        if (((4U == (IData)(vlTOPp->ICacheMemorySwitchDataDram__DOT__r_cs)) 
             & (IData)(vlTOPp->i_receive_rdata_ready))) {
            vlTOPp->ICacheMemorySwitchDataDram__DOT__send_addr_finish = 0U;
        } else {
            if (vlTOPp->ICacheMemorySwitchDataDram__DOT__send_addr_done) {
                vlTOPp->ICacheMemorySwitchDataDram__DOT__send_addr_finish = 1U;
            }
        }
    } else {
        vlTOPp->ICacheMemorySwitchDataDram__DOT__send_addr_finish = 0U;
    }
    vlTOPp->ICacheMemorySwitchDataDram__DOT__accept_data_counter__DOT__counter 
        = ((1U & ((~ (IData)(vlTOPp->rst_n)) | ((4U 
                                                 == (IData)(vlTOPp->ICacheMemorySwitchDataDram__DOT__r_cs)) 
                                                & (IData)(vlTOPp->i_receive_rdata_ready))))
            ? 0U : (3U & (((IData)(vlTOPp->ICacheMemorySwitchDataDram__DOT__accept_data_fire) 
                           & (~ (IData)(vlTOPp->ICacheMemorySwitchDataDram__DOT__accept_data_done)))
                           ? ((3U == (IData)(vlTOPp->ICacheMemorySwitchDataDram__DOT__accept_data_counter__DOT__counter))
                               ? 0U : ((IData)(1U) 
                                       + (IData)(vlTOPp->ICacheMemorySwitchDataDram__DOT__accept_data_counter__DOT__counter)))
                           : (IData)(vlTOPp->ICacheMemorySwitchDataDram__DOT__accept_data_counter__DOT__counter))));
    vlTOPp->ICacheMemorySwitchDataDram__DOT__save_data[3U] 
        = vlTOPp->ICacheMemorySwitchDataDram__DOT____Vcellout__genblk1__BRA__3__KET____DOT__RDataRegItem__dout;
    vlTOPp->ICacheMemorySwitchDataDram__DOT__save_data[2U] 
        = vlTOPp->ICacheMemorySwitchDataDram__DOT____Vcellout__genblk1__BRA__2__KET____DOT__RDataRegItem__dout;
    vlTOPp->ICacheMemorySwitchDataDram__DOT__save_data[1U] 
        = vlTOPp->ICacheMemorySwitchDataDram__DOT____Vcellout__genblk1__BRA__1__KET____DOT__RDataRegItem__dout;
    vlTOPp->ICacheMemorySwitchDataDram__DOT__save_data[0U] 
        = vlTOPp->ICacheMemorySwitchDataDram__DOT____Vcellout__genblk1__BRA__0__KET____DOT__RDataRegItem__dout;
    vlTOPp->o_axi_rd_addr = ((0xfffffff0U & vlTOPp->ICacheMemorySwitchDataDram__DOT__raddr) 
                             | ((IData)(vlTOPp->ICacheMemorySwitchDataDram__DOT__send_addr_counter__DOT__counter) 
                                << 2U));
    vlTOPp->ICacheMemorySwitchDataDram__DOT__log2nDecoder_item__DOT__decoded = 0U;
    vlTOPp->ICacheMemorySwitchDataDram__DOT__log2nDecoder_item__DOT__decoded 
        = ((IData)(vlTOPp->ICacheMemorySwitchDataDram__DOT__log2nDecoder_item__DOT__decoded) 
           | ((IData)(1U) << (IData)(vlTOPp->ICacheMemorySwitchDataDram__DOT__accept_data_counter__DOT__counter)));
    vlTOPp->ICacheMemorySwitchDataDram__DOT__r_cs = 
        ((IData)(vlTOPp->rst_n) ? (IData)(vlTOPp->ICacheMemorySwitchDataDram__DOT__r_ns)
          : 1U);
    vlTOPp->o_mem_block_rdata[0U] = vlTOPp->ICacheMemorySwitchDataDram__DOT__save_data
        [0U];
    vlTOPp->o_mem_block_rdata[1U] = vlTOPp->ICacheMemorySwitchDataDram__DOT__save_data
        [1U];
    vlTOPp->o_mem_block_rdata[2U] = vlTOPp->ICacheMemorySwitchDataDram__DOT__save_data
        [2U];
    vlTOPp->o_mem_block_rdata[3U] = vlTOPp->ICacheMemorySwitchDataDram__DOT__save_data
        [3U];
    vlTOPp->o_ready = (1U == (IData)(vlTOPp->ICacheMemorySwitchDataDram__DOT__r_cs));
    vlTOPp->o_mem_block_rdata_valid = (4U == (IData)(vlTOPp->ICacheMemorySwitchDataDram__DOT__r_cs));
    vlTOPp->o_axi_rd_req = ((2U == (IData)(vlTOPp->ICacheMemorySwitchDataDram__DOT__r_cs)) 
                            & (~ (IData)(vlTOPp->ICacheMemorySwitchDataDram__DOT__send_addr_finish)));
    vlTOPp->o_axi_ret_ready = (2U == (IData)(vlTOPp->ICacheMemorySwitchDataDram__DOT__r_cs));
}

VL_INLINE_OPT void VICacheMemorySwitchDataDram::_combo__TOP__3(VICacheMemorySwitchDataDram__Syms* __restrict vlSymsp) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    VICacheMemorySwitchDataDram::_combo__TOP__3\n"); );
    VICacheMemorySwitchDataDram* const __restrict vlTOPp VL_ATTR_UNUSED = vlSymsp->TOPp;
    // Body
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

void VICacheMemorySwitchDataDram::_eval(VICacheMemorySwitchDataDram__Syms* __restrict vlSymsp) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    VICacheMemorySwitchDataDram::_eval\n"); );
    VICacheMemorySwitchDataDram* const __restrict vlTOPp VL_ATTR_UNUSED = vlSymsp->TOPp;
    // Body
    if (((IData)(vlTOPp->clk) & (~ (IData)(vlTOPp->__Vclklast__TOP__clk)))) {
        vlTOPp->_sequent__TOP__1(vlSymsp);
    }
    vlTOPp->_combo__TOP__3(vlSymsp);
    // Final
    vlTOPp->__Vclklast__TOP__clk = vlTOPp->clk;
}

VL_INLINE_OPT QData VICacheMemorySwitchDataDram::_change_request(VICacheMemorySwitchDataDram__Syms* __restrict vlSymsp) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    VICacheMemorySwitchDataDram::_change_request\n"); );
    VICacheMemorySwitchDataDram* const __restrict vlTOPp VL_ATTR_UNUSED = vlSymsp->TOPp;
    // Body
    return (vlTOPp->_change_request_1(vlSymsp));
}

VL_INLINE_OPT QData VICacheMemorySwitchDataDram::_change_request_1(VICacheMemorySwitchDataDram__Syms* __restrict vlSymsp) {
    VL_DEBUG_IF(VL_DBG_MSGF("+    VICacheMemorySwitchDataDram::_change_request_1\n"); );
    VICacheMemorySwitchDataDram* const __restrict vlTOPp VL_ATTR_UNUSED = vlSymsp->TOPp;
    // Body
    // Change detection
    QData __req = false;  // Logically a bool
    return __req;
}

#ifdef VL_DEBUG
void VICacheMemorySwitchDataDram::_eval_debug_assertions() {
    VL_DEBUG_IF(VL_DBG_MSGF("+    VICacheMemorySwitchDataDram::_eval_debug_assertions\n"); );
    // Body
    if (VL_UNLIKELY((clk & 0xfeU))) {
        Verilated::overWidthError("clk");}
    if (VL_UNLIKELY((rst_n & 0xfeU))) {
        Verilated::overWidthError("rst_n");}
    if (VL_UNLIKELY((i_re & 0xfeU))) {
        Verilated::overWidthError("i_re");}
    if (VL_UNLIKELY((i_axi_rd_ready & 0xfeU))) {
        Verilated::overWidthError("i_axi_rd_ready");}
    if (VL_UNLIKELY((i_axi_ret_valid & 0xfeU))) {
        Verilated::overWidthError("i_axi_ret_valid");}
    if (VL_UNLIKELY((i_receive_rdata_ready & 0xfeU))) {
        Verilated::overWidthError("i_receive_rdata_ready");}
}
#endif  // VL_DEBUG
