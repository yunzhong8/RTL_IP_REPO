/*
*作者：zzq
*创建时间：2025-01-27
*email:3486829357@qq.com
*github:yunzhong8
*输入：
*输出：
*模块功能：这个模块实现根据age_matrix和ready信号，valid信号。查找出最QUEUE_READ_MAX_NUM个old且是ready和valid的表项
* 
*/
/*************\
bug:
\*************/
//`include xxx.h
module Batcharbitration  #(
    parameter QUEUE_LEN=128,
    parameter QUEUE_PUSH_MAX_NUM = 4 ,
    parameter QUEUE_READ_MAX_NUM  = 4 ,
    parameter QUEUE_POP_MAX_NUM = 4 
 )(
    input  wire  clk      ,
    input  wire  rst_n    ,

    //年龄矩阵更新
    //入队
    input  wire [QUEUE_POP_MAX_NUM-1:0]i_push_en, 
    input  wire [$clog2(QUEUE_LEN)*QUEUE_PUSH_MAX_NUM:0] i_push_ptr,//入队指针
    input  wire [QUEUE_LEN-1:0] i_queue_entry_valids,

    //出队
    input wire  [QUEUE_POP_MAX_NUM-1:0]i_pop_en,
    input wire  [$clog2(QUEUE_LEN)*QUEUE_POP_MAX_NUM:0]i_pop_ptr,

    //查找最old的ready，valid表项
    input  wire [QUEUE_LEN-1:0] i_ready_to_go,//表项是准备ready go
    output wire o_oldest_found,
    output wire [QUEUE_LEN*QUEUE_READ_MAX_NUM-1:0]o_oldest_index,
       
);
/***************************************parameter define(常量定义)**************************************/
localparam TRUE=1'b1;
localparam FALSE=1'b0;
localparam PTR_VALUE_LEN=$clog2(QUEUE_LEN)+1;
/***************************************input variable define(输入变量定义)**************************************/

/***************************************output variable define(输出变量定义)**************************************/



/***************************************inner variable define(内部变量定义)**************************************/
reg [QUEUE_LEN-1:0] age_matrix[QUEUE_LEN-1:0];
reg [QUEUE_LEN-1:0] than_ready_i_old;

//
reg oldest_found;
reg [QUEUE_LEN-1:0]oldest_index;

//出队的指针列表
wire [PTR_VALUE_LEN-1:0] push_ptrs[QUEUE_PUSH_MAX_NUM-1:0];
wire [PTR_VALUE_LEN-1:0] pop_ptrs[QUEUE_POP_MAX_NUM-1:0];

//读操作列表
wire [QUEUE_LEN*QUEUE_READ_MAX_NUM-1:0] oldest_indexs;

/****************************************input decode(输入解码)***************************************/
generate
    for(gen_i=0;gen_i<QUEUE_PUSH_MAX_NUM;gen_i=gen_i+1)begin
        push_ptrs[gen_i]=i_push_ptr[(gen_i+1)*PTR_VALUE_LEN-1:gen_i*PTR_VALUE_LEN];
    end
endgenerate

generate
    for(gen_i=0;gen_i<QUEUE_POP_MAX_NUM;gen_i=gen_i+1)begin
        pop_ptrs[gen_i]=i_pop_ptr[(gen_i+1)*PTR_VALUE_LEN-1:gen_i*PTR_VALUE_LEN];
    end
endgenerate


generate
    for(gen_i=0;gen_i<QUEUE_READ_MAX_NUM;gen_i=gen_i+1)begin
         o_oldest_index[(gen_i+1)*PTR_VALUE_LEN-1:gen_i*PTR_VALUE_LEN] = oldest_indexs[gen_i] ;
    end 
endgenerate


/****************************************output code(输出解码)***************************************/

/*******************************complete logical function (逻辑功能实现)*******************************/
//检查ready的表项，是否有比其更old的表项
always @(*) begin
    integer row;//行标
    integer col;//列表
    integer older_num;
    than_ready_i_old=0;
    
    for(row=0;row<QUEUE_LEN;row=row+1)begin
       if( i_ready_to_go[row])begin//查找是否有ready的表项
            than_ready_i_old=0;
            for(col=0;col<QUEUE_LEN;col=col+1)begin
                //遍历是否存在已经ready的指令，并且比row更加older的指令
                if(row!=col && ~(age_matrix[row][col] && i_ready_to_go[col])begin
                    than_ready_i_old[row][than_ready_i_old]=TRUE;//有四个比其old的哪个这个就不是要读出的指令
                    than_ready_i_old=than_ready_i_old+1;
                    // break;//找到一个就可以退出了，毕竟我们至少想看看有没有比如row更加old的存在就行，不关心有多少个
                end
            end
       end
    
    end
end

//查找最old的
always @(*)begin
    integer i;
    for(i=0;i<QUEUE_LEN;i=i+1)begin
        //如果没有比i更加older，并且i是ready则这条指令就是ready的指令中最old
        if(~(|than_ready_i_old[i])&&i_ready_to_go[i])begin
            oldest_indexs[i] = TRUE;
            oldest_found    = TRUE;
        end
    end
    
end


//使用入队信息更新age_matrix
always @(posedge clk )begin
    integer i;
    integer j;

    //复位时候设置age-matrix初始化
    if(!rst_n)begin
        for(i=0;i<QUEUE_LEN;i=i+1)begin
            for(j=0;j<QUEUE_LEN;j=j+1)begin
                age_matrix[i][j] <= FALSE;
            end
        end
    end else begin

        //指令队列有入队使能
        for(j=0;j<QUEUE_PUSH_MAX_NUM;j=j+1)begin
            if(i_push_en[j])begin
                for(i=0;i<QUEUE_LEN;i=i+1)begin
                    if(i!=enq_ptr)begin
                        if( i_queue_entry_valids[i])begin
                            age_matrix[i][i_push_ptr[j]] <= TRUE;//age(i)>age(i_push_ptr)
                            age_matrix[i_push_ptr[j]][i] <= FALSE;//age(i_push_ptr)<age(i)
                        end else begin//如果这表项无效则设置年龄信息为0
                            age_matrix[i][i_push_ptr[j]] <= FALSE;//
                            age_matrix[i_push_ptr[j]][i] <= FALSE;
                        end
                    end
                end
            end
        end
        

        //清理出队的entry的年龄信息
        for(j=0;j<QUEUE_POP_MAX_NUM;j=j+1)begin
            if(i_pop_en[j])begin
                for(i=0;i<QUEUE_LEN;i=i+1)begin
                    for(j=0;j<QUEUE_LEN;j=j+1)begin
                        age_matrix[i][i_pop_ptr[j]] <= FALSE;
                        age_matrix[i_pop_ptr[j]][i] <= FALSE;
                    end
                end
            end
        end
    end
end
     
    
endmodule
