
/*
 Data_Relevant #(parameter  RegsAddrLen=5,
         parameter  RegsDataLen =32,
         parameter  WriteNum = 4 // 支持n个i_regs_wmsg_array输入
)Data_Relevant_Item(
    i_regs_wmsg_array(), // 支持n个输入
    i_regs_rmsg(),
     
    o_rectify_data()
);
  */
module Data_Relevant #(parameter  RegsAddrLen=5,
         parameter  RegsDataLen =32,
         parameter  WriteNum = 4 // 支持n个i_regs_wmsg_array输入
)(
     input wire [(RegsAddrLen+RegsDataLen+1)*WriteNum:0] i_regs_wmsg_array , // 支持n个输入
     input wire [RegsAddrLen+RegsDataLen+1-1:0] i_regs_rmsg,
     
     output wire [RegsDataLen:0] o_rectify_data
    );

/***************************************input variable define(输入变量定义)**************************************/
    // 执行阶段寄存器组信息，扩展为支持n个i_regs_wmsg_array
    wire [WriteNum-1:0] regs_we;               // 标记每个指令是否操作寄存器堆
    wire [WriteNum-1:0] regs_wdata_ready;      // 标记每个阶段是否计算出写回数据
    wire [WriteNum-1:0]regs_waddr[RegsAddrLen-1:0] ;   // 每个指令的写地址
    wire [WriteNum-1:0] regs_wdata[RegsDataLen-1:0];   // 每个指令的写数据

    // 正常寄存器组读出数据和读地址
    wire [RegsAddrLen-1:0]    i_regs_raddr;
    wire [RegsDataLen-1:0]    i_regs_rdata;
    wire                      i_regs_rdata_re;
         
/***************************************output variable define(输出变量定义)**************************************/
    wire o_regs_rdata_ready;
    wire [RegsDataLen-1:0]    o_regs_rdata;

/***************************************inner variable define(内部变量定义)**************************************/
    wire [WriteNum-1:0] regs_relate; // 扩展为n个相关信号

    localparam WriteEnable=1'b1;
    localparam ZeroAddr={RegsAddrLen{1'b0}};

/****************************************input decode(输入解码)***************************************/
    // 解码多个i_regs_wmsg_array输入
    genvar i;
    generate
        for(i = 0; i < WriteNum; i = i + 1) begin : regs_decode
            assign {regs_we[i], regs_wdata_ready[i], regs_waddr[i], regs_wdata[i]} = i_regs_wmsg_array[i];
        end
    endgenerate

    assign {i_regs_rdata_re, i_regs_raddr, i_regs_rdata} = i_regs_rmsg;

/****************************************output code(输出解码)***************************************/
    assign o_rectify_data = {o_regs_rdata_ready, o_regs_rdata};

/*******************************complete logical function (逻辑功能实现)*******************************/

// 生成多个与执行阶段相关的信号
generate
    for(i = 0; i < WriteNum; i = i + 1) begin : regs_relate_gen
        assign regs_relate[i] = i_regs_rdata_re && (regs_waddr[i] == i_regs_raddr) && (regs_we[i] == WriteEnable) && (regs_waddr[i] != ZeroAddr);
    end
endgenerate

// 使用generate选择第一个相关的信号
genvar j;
generate
    for(j = 0; j < WriteNum; j = j + 1) begin : select_ready
        assign o_regs_rdata_ready = (regs_relate[j]) ? regs_wdata_ready[j] : o_regs_rdata_ready;
    end
endgenerate

generate
    for(j = 0; j < WriteNum; j = j + 1) begin : select_data
        assign o_regs_rdata = (regs_relate[j]) ? regs_wdata[j] : o_regs_rdata;
    end
endgenerate

endmodule
