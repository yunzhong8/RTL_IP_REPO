  /*
  
    PipleLineBms  #(
    parameter DataLen=128
    parameter BmNum=1
 ) PipleLineBms_Item(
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



module PipleLineBms  #(
    parameter DataLen=128,
    parameter BmNum=1
 )(
    clk      ,
    rst_n    ,
    i_init_value,   

    //和上一级的握手
    i_pre_to_now_valid, //前一级是不是要写入一个有效数据                                                                                        
    i_pre_to_data, //上一级传入的数据                

    //和下一级（组合逻辑模块）进行握手                                                                              
    i_now_allowin,   //本级是不是允许输入一个数据                                                                                                                                                                                                             
    o_now_valid,//输出缓存中是否由一个有效数据   
    o_now_data       

    //冲刷信号                                                                                                                                                
//    input wire i_flush,   //是否要将缓存中的数据清空                                                                 
                                               
        
);
/***************************************parameter define(常量定义)**************************************/
genvar gen_i;
localparam RstEnable=1'b0;
localparam Zero={DataLen{1'b0}};

/***************************************input variable define(输入变量定义)**************************************/
    input  wire  clk      ;
    input  wire  rst_n    ;
    input  wire  [DataLen*BmNum-1:0]i_init_value;   

    //和上一级的握手
    input  wire  [BmNum-1:0]         i_pre_to_now_valid; //前一级是不是要写入一个有效数据                                                                                        
    input  wire  [DataLen*BmNum-1:0] i_pre_to_data; //上一级传入的数据                

    //和下一级（组合逻辑模块）进行握手                                                                              
    input wire                        i_now_allowin;   //本级是不是允许输入一个数据                                                                                                                                                                                                             
    output wire   [BmNum-1:0]         o_now_valid;//输出缓存中是否由一个有效数据   
    output wire   [DataLen*BmNum-1:0] o_now_data ;      

    //冲刷信号                                                                                                                                                
//    input wire i_flush,   //是否要将缓存中的数据清空               
/***************************************output variable define(输出变量定义)**************************************/


/***************************************inner variable define(内部变量定义)**************************************/
wire[DataLen-1:0] pre_to_data[BmNum-1:0];
wire[DataLen-1:0] now_data[BmNum-1:0];
/****************************************input decode(输入解码)***************************************/
generate
    for(gen_i=0;gen_i<BmNum;gen_i=gen_i+1)begin
        assign pre_to_data[gen_i] = i_pre_to_data[(gen_i+1)*DataLen:gen_i*DataLen];
    end
endgenerate



/****************************************output code(输出解码)***************************************/
generate
    for(gen_i=0;gen_i<BmNum;gen_i=gen_i+1)begin
        assign o_now_data[(gen_i+1)*DataLen:gen_i*DataLen] = now_data[gen_i];
    end
endgenerate



/*******************************complete logical function (逻辑功能实现)*******************************/
generate
    for(gen_i=0;gen_i<BmNum;gen_i=gen_i+1)begin
        PipleLineBm  #(
            DataLen
        ) PipleLineBmItem(
            .clk          (clk),
            .rst_n        (rst_n),
            .i_init_value (i_init_value),

            //和上一级的握手                           
            .i_pre_to_now_valid (i_pre_to_now_valid[i]), //前一级是不是要写入一个有效数据                                                   
            .i_pre_to_data      (pre_to_data[i]), //上一级传入的数据  

            //和下一级（组合逻辑模块）进行握手                                                                           
            .i_now_allowin (i_now_allowin),//处理当前缓存的组合逻辑的任务是否完成，是不是允许输入一个数据                                                                                                                                                                                                                  
            .o_now_valid   (o_now_valid[i]),//当前缓存中是否有一个有效数据  
            .o_now_data    (now_data[i])                                                                                                                  
            //冲刷信号                                                                                                                                                
            //.input wire i_flush (),   //是否要将缓存中的数据清空                                                                                                                                                                                             

        );
    end

endgenerate
   
     
    
endmodule
