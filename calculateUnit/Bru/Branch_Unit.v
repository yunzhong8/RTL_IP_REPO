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
module Branch_Unit#(parameter XLen=32
)(
      input wire rst_n,
      //当前指令pc
      input wire [XLen-1:0]                    i_pc,
      input wire [XLen-1:0]                    i_inst,
      //B类跳转指令的类型
      input wire [2:0]              i_spIdBtype,//分支指令类型
      //直接跳转指令信号
      input wire                    i_spIdJmp,//直接跳转地址
      //寄存器1的值
      input wire [XLen-1:0]               i_regs_rdata1,   
      //寄存器2的地址       
      input wire [XLen-1:0]               i_regs_rdata2,   
      //跳转地址选择信号             
      input wire i_jmp_base_addr_src,
      input wire i_jmp_offs_addr_src,
      
      //是否更新跳转地址的使能信
      output wire                               o_jmp_en, 
      //跳转转地址  
      output wire [XLen-1:0]                    o_jmp_addr
     
     
     
     
    );
/***************************************input variable define(输入变量定义)**************************************/

/***************************************output variable define(输出变量定义)**************************************/ 
 
  
 
/***************************************inner variable define(内部变量定义)**************************************/
/****************************************input decode(输入解码)***************************************/
/****************************************output code(输出解码)***************************************/

/*******************************complete logical function (逻辑功能实现)*******************************/
//caculate next pc of inst taken 
 Branch_Caluate_Target#(
   XLen
) Branch_Caluate_Target_item(
      //当前指令pc
      .i_pc(i_pc),
      .i_inst(i_inst),
  
      //寄存器1的值
      .i_regs_rdata1(i_regs_rdata1), 

      //跳转地址选择信号             
      .i_jmp_base_addr_src(i_jmp_base_addr_src),
      .i_jmp_offs_addr_src(i_jmp_offs_addr_src),
      //跳转转地址  
      .o_jmp_addr(o_jmp_addr) 
);

//caculate inst is taken?
Branch_Caluate_Taken#(
  XLen
)Branch_Caluate_Taken_Item(
      .rst_n(rst_n),
      //当前指令pc

      //B类跳转指令的类型
      .i_spIdBtype(i_spIdBtype),//分支指令类型
      //直接跳转指令信号
      .i_spIdJmp(i_spIdJmp),//直接跳转地址

      //寄存器1的值
      .i_regs_rdata1(i_regs_rdata1),   
      //寄存器2的地址       
      .i_regs_rdata2(i_regs_rdata2),   
   
      //是否更新跳转地址的使能信
      .o_jmp_en(o_jmp_en)
    );


endmodule
