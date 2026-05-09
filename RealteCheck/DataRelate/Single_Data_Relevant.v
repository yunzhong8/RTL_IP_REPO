
/*
 Data_Relevant #(parameter  RegsAddrLen=5,
         parameter  RegsDataLen =32,
         parameter  WriteNum = 4
)Data_Relevant_Item(
    i_regs_wmsg_array(),
    i_regs_rmsg(),
     
    o_rectify_data()
);
  */
module Data_Relevant #(parameter  RegsAddrLen=5,
         parameter  RegsDataLen =32,
         parameter  WriteNum = 4
)(
     input wire [(RegsAddrLen+RegsDataLen+2)*WriteNum-1:0] i_regs_wmsg_array,
     input wire [RegsAddrLen+RegsDataLen+1-1:0] i_regs_rmsg,
     
     output wire [RegsDataLen:0] o_rectify_data
    );

/***************************************input variable define(输入变量定义)**************************************/
    wire [WriteNum-1:0] regs_we;
    wire [WriteNum-1:0] regs_wdata_ready;
    wire [RegsAddrLen-1:0] regs_waddr[WriteNum-1:0];
    wire [RegsDataLen-1:0] regs_wdata[WriteNum-1:0];

    // 正常寄存器组读出数据和读地址
    wire [RegsAddrLen-1:0]  i_regs_raddr;
    wire [RegsDataLen-1:0]  i_regs_rdata;
    wire                    i_regs_rdata_re;

/***************************************output variable define(输出变量定义)**************************************/
    wire o_regs_rdata_ready;
    wire [RegsDataLen-1:0] o_regs_rdata;

/***************************************inner variable define(内部变量定义)**************************************/
    reg relate_hit;
    integer j;

    localparam WriteEnable=1'b1;
    localparam ZeroAddr={RegsAddrLen{1'b0}};

/****************************************input decode(输入解码)***************************************/
    genvar i;
    generate
        for(i=0;i<WriteNum;i=i+1)begin: regs_decode
            assign {regs_we[i],regs_wdata_ready[i],regs_waddr[i],regs_wdata[i]} =
                i_regs_wmsg_array[(i+1)*(RegsAddrLen+RegsDataLen+2)-1:i*(RegsAddrLen+RegsDataLen+2)];
        end
    endgenerate

    assign {i_regs_rdata_re,i_regs_raddr,i_regs_rdata} = i_regs_rmsg;

/****************************************output code(输出解码)***************************************/
    assign o_rectify_data = {o_regs_rdata_ready,o_regs_rdata};

/*******************************complete logical function (逻辑功能实现)*******************************/
    reg o_regs_rdata_ready_reg;
    reg [RegsDataLen-1:0] o_regs_rdata_reg;

    assign o_regs_rdata_ready = o_regs_rdata_ready_reg;
    assign o_regs_rdata = o_regs_rdata_reg;

    always @(*)begin
        o_regs_rdata_ready_reg = 1'b1;
        o_regs_rdata_reg = i_regs_rdata;
        relate_hit = 1'b0;
        for(j=0;j<WriteNum;j=j+1)begin
            if((~relate_hit)&&i_regs_rdata_re&&(regs_waddr[j] == i_regs_raddr)&&
               (regs_we[j] == WriteEnable)&&(regs_waddr[j] != ZeroAddr))begin
                o_regs_rdata_ready_reg = regs_wdata_ready[j];
                o_regs_rdata_reg = regs_wdata[j];
                relate_hit = 1'b1;
            end
        end
    end

endmodule
