/*
*作者：zzq
*创建时间：2023-03-31
*email:3486829357@qq.com
*github:yunzhong8
*输入：
*输出：
*模块功能：
*
*/
/*************\
\*************/

module Data_RelevantTMP #(parameter  RegsAddrLen=5,
         parameter  RegsDataLen =32
)(
	     input wire [RegsAddrLen+RegsDataLen+1:0] i_ex_to_bus,
	     input wire [RegsAddrLen+RegsDataLen+1:0] i_mem_to_bus,
	     input wire [RegsAddrLen+RegsDataLen:0] i_wb_to_bus,
	     input wire [RegsAddrLen+RegsDataLen+1-1:0] i_regs_rmsg,
     
     output wire [RegsDataLen:0]o_rectify_data
    );
/***************************************input variable define(输入变量定义)**************************************/
//执行阶段寄存器组信息
         wire                    i_exe_regs_we;//标记该指令是否要操作寄存器堆
         wire                    i_exe_regs_wdata_ready;//标记写回数据这个阶段是否计算出来来
         wire [RegsAddrLen-1:0]  i_exe_regs_waddr;
         wire [RegsDataLen-1:0]  i_exe_regs_wdata;

    //存储阶段寄存器组信息
        wire                    i_mem_regs_we;
	        wire                    i_mem_regs_wdata_ready;
	        wire[RegsAddrLen-1:0]   i_mem_regs_waddr;
	        wire[RegsDataLen-1:0]   i_mem_regs_wdata;

    //写回阶段寄存器组信息
        wire                    i_wb_regs_we;
        wire[RegsAddrLen-1:0]   i_wb_regs_waddr;
        wire[RegsDataLen-1:0]   i_wb_regs_wdata;
        
    
    //正常寄存器组读出数据和读地址
         wire [RegsAddrLen-1:0]    i_regs_raddr;
         wire [RegsDataLen-1:0]    i_regs_rdata;
         wire                      i_regs_rdata_re;
         
         
/***************************************output variable define(输出变量定义)**************************************/ 
  wire o_regs_rdata_ready;
  wire [RegsDataLen-1:0]    o_regs_rdata;
/***************************************inner variable define(内部变量定义)**************************************/
wire regs_exe_relate;
wire regs_mem_relate;
wire regs_wb_relate;

localparam WriteEnable=1'b1;
localparam ZeroAddr={RegsAddrLen{1'b0}};
/****************************************input decode(输入解码)***************************************/
  assign{i_exe_regs_we, i_exe_regs_wdata_ready,i_exe_regs_waddr,i_exe_regs_wdata} = i_ex_to_bus;   

  assign{i_mem_regs_we,i_mem_regs_wdata_ready,i_mem_regs_waddr,i_mem_regs_wdata} = i_mem_to_bus;
  assign{i_wb_regs_we,i_wb_regs_waddr,i_wb_regs_wdata} = i_wb_to_bus;

  assign{i_regs_rdata_re,i_regs_raddr,i_regs_rdata} = i_regs_rmsg;

/****************************************output code(输出解码)***************************************/
   assign o_rectify_data={o_regs_rdata_ready,o_regs_rdata};
/*******************************complete logical function (逻辑功能实现)*******************************/


assign regs_exe_relate = i_regs_rdata_re && (i_exe_regs_waddr == i_regs_raddr) &&  (i_exe_regs_we == WriteEnable) &&  (i_exe_regs_waddr !=  ZeroAddr)  ;
assign regs_mem_relate = i_regs_rdata_re &&  (i_mem_regs_waddr == i_regs_raddr) &&  (i_mem_regs_we == WriteEnable) &&  (i_mem_regs_waddr !=  ZeroAddr)  ;
assign regs_wb_relate  = i_regs_rdata_re &&  (i_wb_regs_waddr == i_regs_raddr) &&  (i_wb_regs_we == WriteEnable) &&  (i_wb_regs_waddr !=  ZeroAddr)  ;


//这里判断ready是由优先级的，必须先判断ex的是否相关：因为可能出现：ex，mem两个阶段的指令都出现相关请问应该选择哪个？
assign o_regs_rdata_ready = regs_exe_relate ? i_exe_regs_wdata_ready :
                            regs_mem_relate ? i_mem_regs_wdata_ready :
                            regs_wb_relate  ? WriteEnable :1;

assign o_regs_rdata = regs_exe_relate ? i_exe_regs_wdata :
                      regs_mem_relate ? i_mem_regs_wdata :
                      regs_wb_relate  ? i_wb_regs_wdata :i_regs_rdata;
endmodule
