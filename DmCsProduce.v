
/*
*作�?�：zzq
*创建时间�?2025-01-21
*email:3486829357@qq.com
*github:yunzhong8
*输入�?
*输出�?
*模块功能�?
*
*/
/*************\
bug:
\*************/
/*
DmCsProduce #(parameter XLen=32,parameter ByteNum=4)DmCsProduce_item(

    .i_mem_rwaddr        (i_mem_rwaddr       ),
    .i_dm_rdata_byte_src (i_dm_rdata_byte_src),
    .o_mem_w_cs          (o_mem_w_cs        )
);
*/
module DmCsProduce #(parameter XLen=32,parameter ByteNum=4)(

    input  wire   [XLen-1:0]i_mem_rwaddr       ,
    input  wire   [1:0]i_dm_rdata_byte_src     ,
    output wire   [ByteNum-1:0]o_mem_w_cs  
);

/***************************************input variable define(输入变量定义)**************************************/

/***************************************output variable define(输出变量定义)**************************************/

/***************************************parameter define(常量定义)**************************************/
localparam ZeroWord32B = {XLen{1'b0}};
localparam ReadWord    = 2'b10;
localparam Byte        = 2'b00;//字节0扩展
localparam HalfWord    = 2'b01;//半字0扩展
/***************************************inner variable define(内部变量定义)**************************************/
reg [ByteNum-1:0]mem_w_cs;
wire [1:0] mem_rwaddr_low2;
wire [2:0] dm_rdata_src;
/****************************************input decode(输入解码)***************************************/

assign dm_rdata_src = i_dm_rdata_byte_src ;
/****************************************output code(输出解码)***************************************/

/*******************************complete logical function (逻辑功能实现)*******************************/
assign mem_rwaddr_low2 = i_mem_rwaddr[1:0];
   
    always @(*)begin
            case(dm_rdata_src)
                ReadWord :begin//�?
                    mem_w_cs = 4'b1111 ;
                end
                HalfWord:begin//半字0扩展
                    case(mem_rwaddr_low2[1])
                        1'b0:begin
                            mem_w_cs = 4'b1100;
                        end
                        default:begin
                            mem_w_cs = 4'b0011;
                        end
                    endcase    
                end

                Byte:begin//字节0扩展
                    case(mem_rwaddr_low2)
                        2'b00:begin
                            mem_w_cs = 4'b0001;
                        end
                        2'b01:begin
                            mem_w_cs = 4'b0010;
                        end
                        2'b10:begin
                            mem_w_cs = 4'b0100;
                        end
                        default:begin
                            mem_w_cs = 4'b1000;
                        end
                    endcase
                end default:begin
                           mem_w_cs = 4'b0000;
                end
            endcase
        end
assign o_mem_w_cs =  mem_w_cs;
endmodule
