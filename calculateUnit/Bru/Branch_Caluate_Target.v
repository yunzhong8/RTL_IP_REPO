/*
*作者：zzq
*创建时间：2023-03-31
*email:3486829357@qq.com
*github:yunzhong8
*输入：
*输出：
*模块功能：reg类型在if中要更新
*模块考虑到未来要改为乱序执行，所以本模块设置成可以独立出去的模块
*/
/*************\
bug:

\*************/
/*
Branch_Caluate_Target#(parameter XLen=32
) Branch_Caluate_Target_item(
      //当前指令pc
      .i_pc(),
      .i_inst(),
  
      //寄存器1的值
      .i_regs_rdata1(), 

      //跳转地址选择信号             
      .i_jmp_base_addr_src(),
      .i_jmp_offs_addr_src(),
      //跳转转地址  
      .o_jmp_addr() 
);


*/
module Branch_Caluate_Target#(parameter XLen=32
)(
      //当前指令pc
      input wire [XLen-1:0]                    i_pc,
      input wire [XLen-1:0]                    i_inst,
  
      //寄存器1的值
      input wire [XLen-1:0]               i_regs_rdata1, 

      //跳转地址选择信号             
      input wire i_jmp_base_addr_src,
      input wire i_jmp_offs_addr_src,
      //跳转转地址  
      output wire [XLen-1:0]                    o_jmp_addr
     
     
     
     
    );
/***************************************input variable define(输入变量定义)**************************************/

/***************************************output variable define(输出变量定义)**************************************/ 
 
  
 
/***************************************inner variable define(内部变量定义)**************************************/
  //jmp信号
    reg jmp_flag;      
//分支预测
    localparam RstEnable   = 1'b0;
    localparam WriteEnable = 1'b1;
   
    wire [XLen-1:0] jmp_base_addr,jmp_offs_addr;
    wire [15:0]imm16;
    wire [25:0]imm26;
/****************************************input decode(输入解码)***************************************/

/****************************************output code(输出解码)***************************************/

   assign imm16 = i_inst[25:10];
   assign imm26={i_inst[9:0],i_inst[25:10]};
   
   assign jmp_base_addr = i_jmp_base_addr_src ? i_regs_rdata1: i_pc;
   assign jmp_offs_addr = i_jmp_offs_addr_src ? { {4{imm26[25]}},imm26,2'h0 } : { {14{imm16[15]}},imm16,2'h0 };
/*******************************complete logical function (逻辑功能实现)*******************************/
                      
assign o_jmp_addr    = jmp_base_addr + jmp_offs_addr;


endmodule
