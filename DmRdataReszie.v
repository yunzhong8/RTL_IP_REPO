/*
*作者：zzq
*创建时间：2025-01-21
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
module DmRdataReszie #(parameter XLen=32)(

    input  wire   [XLen-1:0]i_mem_rwaddr       ,
    input  wire   [XLen-1:0]i_mem_rdata       ,
    input  wire   [1:0]i_dm_rdata_byte_src        ,
    input  wire    i_sign_ext_en,
    output wire   [XLen-1:0]o_mem_rdata  
);

/***************************************input variable define(输入变量定义)**************************************/

/***************************************output variable define(输出变量定义)**************************************/

/***************************************parameter define(常量定义)**************************************/
localparam ZeroWord32B = {XLen{1'b0}};
localparam ReadWord               = 3'b010;
localparam ReadZeroExtendByte     = 3'b000;//字节0扩展
localparam ReadZeroExtendHalfWord = 3'b001;//半字0扩展
localparam ReadSignExtendByte     = 3'b100;//字节符号扩展
localparam ReadSignExtendHalfWord = 3'b101;//半字符号扩展
/***************************************inner variable define(内部变量定义)**************************************/
reg [XLen-1:0]mem_rdata;
wire [1:0] mem_rwaddr_low2;
wire [2:0] dm_rdata_src;
/****************************************input decode(输入解码)***************************************/

assign dm_rdata_src = {i_sign_ext_en,i_dm_rdata_byte_src };
/****************************************output code(输出解码)***************************************/

/*******************************complete logical function (逻辑功能实现)*******************************/
assign mem_rwaddr_low2 = i_mem_rwaddr[1:0];
   
    always @(*)begin
            case(dm_rdata_src)
                ReadWord :begin//字
                    mem_rdata = i_mem_rdata ;
                end
                ReadZeroExtendHalfWord:begin//半字0扩展
                    case(mem_rwaddr_low2[1])
                        1'b0:begin
                            mem_rdata = {16'd0,i_mem_rdata[15:0]};
                        end
                        default:begin
                            mem_rdata = {16'd0,i_mem_rdata[31:16]};
                        end
                    endcase    
                end
                ReadSignExtendHalfWord:begin//半字符号扩展
                    case(mem_rwaddr_low2[1])
                        1'b0:begin
                            mem_rdata = {{16{i_mem_rdata[15]}},i_mem_rdata[15:0]};
                        end
                        1'b1:begin
                            mem_rdata = { {16{i_mem_rdata[31]}},i_mem_rdata[31:16] };
                        end
                        default:begin
                            mem_rdata = ZeroWord32B;
                        end
                    endcase
                end
                ReadZeroExtendByte:begin//字节0扩展
                    case(mem_rwaddr_low2)
                        2'b00:begin
                            mem_rdata = {24'd0,i_mem_rdata[7:0]};
                        end
                        2'b01:begin
                            mem_rdata = {24'd0,i_mem_rdata[15:8]};
                        end
                        2'b10:begin
                            mem_rdata = {24'd0,i_mem_rdata[23:16]};
                        end
                        default:begin
                            mem_rdata = {24'd0,i_mem_rdata[31:24]};
                        end
                    endcase
                end
                ReadSignExtendByte:begin//字节符号扩展
                    case(mem_rwaddr_low2)
                        2'b00:begin
                            mem_rdata = { {24{i_mem_rdata[7]}},i_mem_rdata[7:0] };
                        end
                        2'b01:begin
                            mem_rdata = { {24{i_mem_rdata[15]}},i_mem_rdata[15:8]};
                        end
                        2'b10:begin
                            mem_rdata = {{24{i_mem_rdata[23]}},i_mem_rdata[23:16]};
                        end
                        default:begin
                            mem_rdata = {{24{i_mem_rdata[31]}},i_mem_rdata[31:24]};
                        end
                    endcase
                end default:begin
                            mem_rdata = ZeroWord32B;
                end
            endcase
        end
assign o_mem_rdata =  mem_rdata;
endmodule
