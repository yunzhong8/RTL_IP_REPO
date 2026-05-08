  /*
  
    PipleLineBm  #(
    parameter DataLen=128
 ) PipleLineBmItem(
    .clk          (),
    .rst_n        (),
    .i_init_value (),

    //和上一级的握手                           
    .i_pre_to_now_valid (), //前一级是不是要写入一个有效数据                                                   
    .i_pre_to_data      (), //上一级传入的数据  

    //和下一级（组合逻辑模块）进行握手                                                                           
    .i_now_allowin (),//处理当前缓存的组合逻辑的任务是否完成，是不是允许输入一个数据                                                                                                                                                                                                                  
    .o_now_valid   (),//当前缓存中是否有一个有效数据  
    .o_now_data    ()                                                                                                                  
    //冲刷信号                                                                                                                                                
    //.input wire i_flush (),   //是否要将缓存中的数据清空                                                                                                                                                                                             

 );
 
 */



module PipleLineBm  #(
    parameter DataLen=128
 )(
    input  wire  clk      ,
    input  wire  rst_n    ,
    input  wire  [DataLen-1:0]i_init_value,   

    //和上一级的握手
    input  wire  i_pre_to_now_valid, //前一级是不是要写入一个有效数据                                                                                        
    input  wire  [DataLen-1:0] i_pre_to_data, //上一级传入的数据                

    //和下一级（组合逻辑模块）进行握手                                                                              
    input wire                  i_now_allowin,   //本级是不是允许输入一个数据                                                                                                                                                                                                             
    output wire                 o_now_valid,//输出缓存中是否由一个有效数据   
    output wire   [DataLen-1:0] o_now_data,       

    //冲刷信号                                                                                                                                                
    input wire i_flush   //是否要将缓存中的数据清空                                                                 
                                               
        
);

/***************************************input variable define(输入变量定义)**************************************/

/***************************************output variable define(输出变量定义)**************************************/

/***************************************parameter define(常量定义)**************************************/

/***************************************inner variable define(内部变量定义)**************************************/
localparam RstEnable=1'b0;
localparam Zero={DataLen{1'b0}};
/****************************************input decode(输入解码)***************************************/


/****************************************output code(输出解码)***************************************/
reg  [DataLen-1:0]dataReg;
reg  validReg;
wire valid_data_we = i_pre_to_now_valid&i_now_allowin;
/*******************************complete logical function (逻辑功能实现)*******************************/

always@(posedge clk)begin
    if(rst_n == RstEnable)begin
         dataReg <= i_init_value;
    end else if(valid_data_we) begin//if id阶段完成计算即allowIn=1,并且if阶段打算流入数据即valid=1，则在时钟上升沿时候写入数据
        dataReg <= i_pre_to_data;
    end else begin//暂停流水
        dataReg <= dataReg;
        end
end

 always@(posedge clk)begin
        if(rst_n == RstEnable  ||i_flush)begin
            validReg <= 1'b0;
        end else if(i_now_allowin)begin
            validReg <= i_pre_to_now_valid;
        end else begin
            validReg <= validReg;
        end
 end

assign o_now_valid = validReg;
assign o_now_data  = dataReg;
     
    
endmodule
