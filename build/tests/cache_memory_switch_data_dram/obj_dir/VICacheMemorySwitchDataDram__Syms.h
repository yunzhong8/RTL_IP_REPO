// Verilated -*- C++ -*-
// DESCRIPTION: Verilator output: Symbol table internal header
//
// Internal details; most calling programs do not need this header,
// unless using verilator public meta comments.

#ifndef _VICACHEMEMORYSWITCHDATADRAM__SYMS_H_
#define _VICACHEMEMORYSWITCHDATADRAM__SYMS_H_  // guard

#include "verilated.h"

// INCLUDE MODULE CLASSES
#include "VICacheMemorySwitchDataDram.h"

// SYMS CLASS
class VICacheMemorySwitchDataDram__Syms : public VerilatedSyms {
  public:
    
    // LOCAL STATE
    const char* __Vm_namep;
    bool __Vm_didInit;
    
    // SUBCELL STATE
    VICacheMemorySwitchDataDram*   TOPp;
    
    // CREATORS
    VICacheMemorySwitchDataDram__Syms(VICacheMemorySwitchDataDram* topp, const char* namep);
    ~VICacheMemorySwitchDataDram__Syms() {}
    
    // METHODS
    inline const char* name() { return __Vm_namep; }
    
} VL_ATTR_ALIGNED(VL_CACHE_LINE_BYTES);

#endif  // guard
