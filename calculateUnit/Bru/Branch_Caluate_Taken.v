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
Branch_Caluate_Taken#(parameter XLen=32
)Branch_Caluate_Taken_Item(
      .rst_n(),
      //当前指令pc

      //B类跳转指令的类型
      .i_spIdBtype(),//分支指令类型
      //直接跳转指令信号
      .i_spIdJmp(),//直接跳转地址

      //寄存器1的值
      .i_regs_rdata1(),   
      //寄存器2的地址       
      .i_regs_rdata2(),   
   
      //是否更新跳转地址的使能信
      .o_jmp_en()
    );
\*************/
module Branch_Caluate_Taken#(parameter XLen=32
)(
      input wire rst_n,
      //当前指令pc

      //B类跳转指令的类型
      input wire [2:0]              i_spIdBtype,//分支指令类型
      //直接跳转指令信号
      input wire                    i_spIdJmp,//直接跳转地址

      //寄存器1的值
      input wire [XLen-1:0]               i_regs_rdata1,   
      //寄存器2的地址       
      input wire [XLen-1:0]               i_regs_rdata2,   
   
      //是否更新跳转地址的使能信
      output wire                               o_jmp_en
   
    );
/***************************************input variable define(输入变量定义)**************************************/

/***************************************output variable define(输出变量定义)**************************************/ 
 
  
 
/***************************************inner variable define(内部变量定义)**************************************/
  //jmp信号
    reg jmp_flag;      
//分支预测
    localparam RstEnable   = 1'b0;
    localparam WriteEnable = 1'b1;
   
/****************************************input decode(输入解码)***************************************/
   localparam BTypeBeq  = 3'b100;
   localparam BTypeBne  = 3'b010;
   localparam BTypeBlt  = 3'b110;
   localparam BTypeBge  = 3'b001;
   localparam BTypeBltu = 3'b101;
   localparam BTypeBgeu = 3'b011;
/****************************************output code(输出解码)***************************************/


/*******************************complete logical function (逻辑功能实现)*******************************/
 //判断是否跳转
        always @(*)begin
            if(rst_n == RstEnable)begin
                jmp_flag = 1'b0;
            end else if (i_spIdJmp == 1'b1)begin//无条件跳转
                jmp_flag = 1'b1;
            end else begin
                case(i_spIdBtype)
                     BTypeBeq:begin
                        jmp_flag = i_regs_rdata1 == i_regs_rdata2?1'b1:1'b0;
                     end
                     BTypeBne:begin
                        jmp_flag = i_regs_rdata1 != i_regs_rdata2?1'b1:1'b0;
                     end
                     BTypeBlt:begin
                        jmp_flag = $signed(i_regs_rdata1) <$signed(i_regs_rdata2)?1'b1:1'b0;
                      end
                    BTypeBge:begin
                        jmp_flag = $signed(i_regs_rdata1) <$signed(i_regs_rdata2)?1'b0:1'b1;
                      end
                    BTypeBltu:begin
                        jmp_flag = $unsigned(i_regs_rdata1) <$unsigned(i_regs_rdata2)?1'b1:1'b0;
                      end
                    BTypeBgeu:begin
                        jmp_flag = $unsigned(i_regs_rdata1) <$unsigned(i_regs_rdata2)?1'b0:1'b1;
                      end
                      default: jmp_flag = 1'b0;  
                endcase
            end
        end
 
 


//分支预测更新
assign o_jmp_en     = jmp_flag ;
                      

endmodule
