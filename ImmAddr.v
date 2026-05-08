/*
*作者：zzq
*创建时间：2025-01-27
*email:3486829357@qq.com
*github:yunzhong8
*输入：
*输出：
*模块功能：
*
*/
/*************\
bug:
\*************/
//`include xxx.h
module ImmAddr #(parameter  XLen=32,
                 parameter  RegsAddrLen = 5)(
    input  wire  [XLen-1:0] i_inst      ,
    //控制信号
    input  wire   i_sign_en              ,
    input  wire   [1:0]i_imm_src             ,
//    input  wire   i_rs1_src             ,
    input  wire   i_rs2_src             ,
    input  wire  [1:0]i_rd_src              ,
    //数据
    output wire   [RegsAddrLen-1:0]o_rs1_addr ,
    output wire   [RegsAddrLen-1:0]o_rs2_addr ,
    output wire   [RegsAddrLen-1:0]o_rd_addr  ,
    output wire   [XLen-1:0] o_imm
);

/***************************************input variable define(输入变量定义)**************************************/

/***************************************output variable define(输出变量定义)**************************************/

/***************************************parameter define(常量定义)**************************************/

/***************************************inner variable define(内部变量定义)**************************************/
     wire   [RegsAddrLen-1:0]     rj               ;
     wire   [RegsAddrLen-1:0]     rk               ;
     wire   [RegsAddrLen-1:0]     rd               ;
    
     wire   [4:0]     imm5             ;
     wire   [11:0]    imm12            ;
     wire   [15:0]    imm16            ;
     wire   [19:0]    imm20            ;
     
     wire   [25:0]    imm26            ;
     
     wire   [XLen-1:0]    sign_ext_imm5    ;
     wire   [XLen-1:0]    sign_ext_imm12   ;
     wire   [XLen-1:0]    sign_ext_imm16   ;
     wire   [XLen-1:0]    sign_ext_imm20   ;
     wire   [XLen-1:0]    sign_ext_imm26   ;
     reg    [XLen-1:0]    sign_imm         ;
     
     wire   [XLen-1:0]    zero_ext_imm5    ;
     wire   [XLen-1:0]    zero_ext_imm12   ;
     wire   [XLen-1:0]    zero_ext_imm16   ;
     wire   [XLen-1:0]    zero_ext_imm20   ;
     wire   [XLen-1:0]    zero_ext_imm26   ;
     reg    [XLen-1:0]    zero_imm         ;

     wire   [$clog2(XLen):0] shmat;     
     reg [RegsAddrLen-1:0]rd_addr;
     
/****************************************input decode(输入解码)***************************************/
localparam SelImm5 =2'd0;
localparam SelImm12=2'd1;
localparam SelImm16=2'd2;
localparam SelImm20=2'd3;
//localparam SelImm26=2'd3;

localparam SelWaddrRd = 2'd0;
localparam SelWaddrRj = 2'd1;
localparam SelWaddr1  = 2'd2;

/****************************************output code(输出解码)***************************************/

/*******************************complete logical function (逻辑功能实现)*******************************/
     assign rk = i_inst[14:10] ;
     assign rj = i_inst[9:5]   ;
     assign rd = i_inst[4:0]   ;

     assign imm5  = rk;
     assign imm12 = i_inst[21:10] ;  //21-10=11+1=12
     assign imm16 = i_inst[25:10];
     assign imm20 = i_inst[24:5];
     assign imm26={i_inst[9:0],i_inst[25:10]};

     signExtension#(5,32) signExtension_item5(
        .i_data(imm5),
        .o_data(sign_ext_imm5)
     );
     signExtension#(12,32) signExtension_item12(
        .i_data(imm12),
        .o_data(sign_ext_imm12)
     );
     signExtension#(16,32) signExtension_item16(
        .i_data(imm16),
        .o_data(sign_ext_imm16)
     );
     signExtension#(20,32) signExtension_item20(
        .i_data(imm20),
        .o_data(sign_ext_imm20)
     );
     signExtension#(26,32) signExtension_item26(
        .i_data(imm26),
        .o_data(sign_ext_imm26)
     );
    //  assign sign_ext_imm12 = {{20{imm12[11]}},imm12};
    //  assign sign_ext_imm16 = {{16{imm16[15]}},imm16};
    //  assign sign_ext_imm20 = {{12{imm20[19]}},imm20};
    //  assign sign_ext_imm26 = {{6{imm26[25]}},imm26};
     
     assign zero_ext_imm5 =  {27'h0,imm5}  ;
     assign zero_ext_imm12 = {20'h0_0000,imm12};
     assign zero_ext_imm16 = {16'h0000,imm16};
     assign zero_ext_imm20 = {12'h000,imm20};
     assign zero_ext_imm26 = {6'd0,imm26};



    always @(*) begin
        case(i_imm_src)
            SelImm5  : sign_imm  = sign_ext_imm5;
            SelImm12 : sign_imm  = sign_ext_imm12;
            SelImm16 : sign_imm  = sign_ext_imm16;
            SelImm20 : sign_imm  = sign_ext_imm20;
//            SelImm26 : sign_imm  = sign_ext_imm26;
            default  : sign_imm  = 0;
        endcase
    end
    always  @(*) begin
        case(i_imm_src)
            SelImm5  : zero_imm  = zero_ext_imm5;
            SelImm12 : zero_imm  = zero_ext_imm12;
            SelImm16 : zero_imm  = zero_ext_imm16;
            SelImm20 : zero_imm  = zero_ext_imm20;
//            SelImm26 : zero_imm  = zero_ext_imm26;
            default  : zero_imm  = 0;
         endcase
    end
    
    always  @(*) begin
        case(i_rd_src)
            SelWaddrRd  : rd_addr  = rd;
            SelWaddrRj  : rd_addr  = rk;
//            SelImm16 : zero_imm  = zero_ext_imm16;
            SelWaddr1   : rd_addr  = 5'd1;
            default:      rd_addr  = 5'd0;
         endcase
    end
    
   
    assign o_imm      = i_sign_en ? sign_imm : zero_imm;

    assign o_rs1_addr = rj;
    assign o_rs2_addr = i_rs2_src ? rd :rk;
    assign o_rd_addr = rd_addr;
   
  
endmodule
