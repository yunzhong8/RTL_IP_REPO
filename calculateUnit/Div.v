/*
*作者：
*创建时间：
*email:
*github:
*输入：
*clk:除法器的时钟
*rst_n:复位信号，低电频表示复位
*y:被除数，位宽[31:0]
*x:除数,位宽[31:0]
*div:1表示除法，0表示取模
*div_signed:1表示有符号运算，0表示无符号运算
*输出：
*q：商，位宽[31:0],
*r: 余数，位宽[31:0]
*finished:除法完成信号，1表示完成，0表示还未完成
*模块功能：
*q=signed(y)/signed(x),q=unsigned(y)/unsigned(x),r=signed(y)%signed(x),r=unsigned(y)%unsigned(x)
*默认：一个数如果定义为有符号数，则该数是补码形式，在不使用$signed()情况下所有数都是无符号数，eg:$signed(4'hf)表示-1,4‘hf表示15
*/
/*************\
bug:
1. 负数转原码错误
2. 求出的结果要转为补码形式，我没有转所以错误
3. +0补码：0000_0000,-0补码：8000_0000，规定计算机中0的补码只能是0000_00000
\*************/
module Div #(parameter AluOperLen=32)(
    input  wire  clk      ,
    input  wire  rst_n    ,

    input  wire  div_en_i,//除法使能
    input  wire  div_signed_i   ,//有无符号除
    input  wire [AluOperLen-1:0]  divisor_i      ,//除数
    input  wire [AluOperLen-1:0]  dividend_i     ,//被除数

    output wire [31:0]  quotient_o        ,//商 [63:32]
    output wire [31:0]  remainder_o      ,//余数[31:0]
    output reg   finished_o
);



/***************************************parameter define(常量定义)**************************************/
localparam RstEnable=1'b0;
localparam DivIdle  = 2'd0;
localparam DivShift = 2'd1;
localparam DivSub   = 2'd2;
localparam DivCommit= 2'd3;
/***************************************inner variable define(内部变量定义)**************************************/
wire [AluOperLen-1:0]unsign_divisor,unsign_dividend;//无符号形式
wire divisor_sign ,dividend_sign;
wire quotient_sign,remainder_sign;
reg quotient_sign_reg,remainder_sign_reg;
reg div_signed_reg;
reg [5:0]count;//计数器
reg [1:0]div_state;
//运算过程中的商和余数  
reg [31:0]process_quotient ;
reg [31:0]process_remainder;
reg [31:0]process_divisor;
reg [63:0]shift_divisor;
reg [32:0]sub_result;
reg sub_ge;
reg [31:0]quotient_reg;
reg [31:0]remainder_reg;


//除数扩展
wire [32:0]sub_result_next;
wire sub_ge_next;
wire [31:0]commit_quotient;
wire [31:0]commit_remainder;
wire [31:0]negative_commit_quotient;
wire [31:0]negative_commit_remainder;
wire [31:0]final_quotient;
wire [31:0]final_remainder;



/*******************************complete logical function (逻辑功能实现)*******************************/
//将有符号补码转成原码,负数将数值位[30:0]按位取反+1，同时设置符号位=0,原码的符号位=补码的[31]
wire [AluOperLen-1:0]negative_divsor_source_code   = (~divisor_i)+{{(AluOperLen-1){1'b0}},1'b1};
wire [AluOperLen-1:0]negative_dividend_source_code = (~dividend_i)+{{(AluOperLen-1){1'b0}},1'b1} ;
assign unsign_divisor  = div_signed_i ? (divisor_i[31]  ? negative_divsor_source_code   : divisor_i[31:0]) : divisor_i[31:0];
assign unsign_dividend = div_signed_i ? (dividend_i[31] ? negative_dividend_source_code : dividend_i     ) : dividend_i;
//获取除数和被除数符号
assign divisor_sign = divisor_i[31];
assign dividend_sign = dividend_i[31] ;
//计算商和余数的符号
//商的符号等于被除数异或除数，余数符号和被除数相同
assign quotient_sign  =  divisor_sign ^ dividend_sign;
assign remainder_sign = dividend_sign;
assign sub_result_next = {1'b0,process_remainder}-{1'b0,shift_divisor[31:0]};
assign sub_ge_next     = (shift_divisor[63:32]==32'd0)&(~sub_result_next[32]);
assign commit_quotient = process_quotient | (sub_ge ? (32'd1 << count[4:0]) : 32'd0);
assign commit_remainder = sub_ge ? sub_result[31:0] : process_remainder;
assign negative_commit_quotient = (~commit_quotient)+32'd1;
assign negative_commit_remainder = (~commit_remainder)+32'd1;
assign final_quotient = div_signed_reg ? ( quotient_sign_reg && (commit_quotient!=32'd0)   ? negative_commit_quotient  : commit_quotient) : commit_quotient;
assign final_remainder = div_signed_reg ? ( remainder_sign_reg && (commit_remainder!=32'd0) ? negative_commit_remainder : commit_remainder) : commit_remainder;

always @(posedge clk)begin
    if(rst_n == RstEnable)begin
        div_state <= DivIdle;
        count <= 6'd31;
        process_quotient  <= 32'd0;
        process_remainder <= 32'd0;
        process_divisor <= 32'd0;
        shift_divisor <= 64'd0;
        sub_result <= 33'd0;
        sub_ge <= 1'b0;
        quotient_reg <= 32'd0;
        remainder_reg <= 32'd0;
        quotient_sign_reg <= 1'b0;
        remainder_sign_reg <= 1'b0;
        div_signed_reg <= 1'b0;
        finished_o  <= 1'b0;
    end else begin
        finished_o <= 1'b0;
        case(div_state)
            DivIdle:begin
                if(div_en_i)begin
                    count <= 6'd31;
                    process_quotient  <= 32'd0;
                    process_remainder <= unsign_dividend;
                    process_divisor <= unsign_divisor;
                    quotient_sign_reg <= quotient_sign;
                    remainder_sign_reg <= remainder_sign;
                    div_signed_reg <= div_signed_i;
                    div_state <= DivShift;
                end
            end
            DivShift:begin
                shift_divisor <= {32'd0,process_divisor} << count;
                div_state <= DivSub;
            end
            DivSub:begin
                sub_result <= sub_result_next;
                sub_ge <= sub_ge_next;
                div_state <= DivCommit;
            end
            DivCommit:begin
                process_quotient[count] <= sub_ge;
                if(sub_ge)begin
                    process_remainder <= sub_result[31:0];
                end
                if(count==6'd0)begin
                    div_state <= DivIdle;
                    quotient_reg <= final_quotient;
                    remainder_reg <= final_remainder;
                    finished_o <= 1'b1;
                end else begin
                    count <= count-6'd1;
                    div_state <= DivShift;
                end
            end
            default:begin
                div_state <= DivIdle;
            end
        endcase
    end
end

/*
always @(posedge clk)begin
    if(rst_n == RstEnable)begin
        process_quotient  <= 33'd0;
        process_remainder <= 32'd0;
        finished_o  <= 1'b0;
    end else if (count == 6'd31 && div_en_i) begin//被除数和3左移32的除数比较
        if($unsigned(unsign_dividend) < $unsigned(expend_unsign_divisor))begin//被除数 < 左移32的除数
            process_quotient[count] <= 1'b0;//商的第32的权值=0，所以运算过程的商设在为33位，第0位为无效位
            process_remainder       <= unsign_dividend;//被除数值保持不变
            finished_o <= 1'b0;
        end else begin//被除数 >= 左移32的除数  
            process_quotient[count] <= 1'b1;//商的第32的权值=1
            process_remainder       <= unsign_dividend - expend_unsign_divisor ;//被除数值 = 被除数-左移32的除数
            finished_o <= 1'b0;
        end
    end else if(count > 6'd0 && div_en_i && count < 6'd31) begin
        if(process_remainder < expend_unsign_divisor)begin //用减过除数的被除数即余数和扩展的除数比较                 
            process_quotient[count] <= 1'b0;                               
            process_remainder       <= process_remainder;        
            finished_o <= 1'b0;                       
        end else begin                                               
            process_quotient[count] <= 1'b1;                                
            process_remainder       <= process_remainder - expend_unsign_divisor ;   
            finished_o <= 1'b0;   
        end                                                               
    end else if (count == 6'd0 && div_en_i)begin
        if(process_remainder < expend_unsign_divisor)begin                  
            process_quotient[count] <= 1'b0;                               
            process_remainder       <= process_remainder;    
            finished_o <= 1'b1;                           
        end else begin                                               
            process_quotient[count] <= 1'b1;                                
            process_remainder       <= process_remainder - expend_unsign_divisor ;    
            finished_o <= 1'b1;  
        end           
    end else begin
        finished_o <= 1'b0;
    end
end
*/
//将商的绝对值根据符号转为补码形式
assign quotient_o  = quotient_reg;
assign remainder_o = remainder_reg;

endmodule
