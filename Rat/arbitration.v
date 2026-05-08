/*
*作者：zzq
*创建时间：2025-01-27
*email:3486829357@qq.com
*github:yunzhong8
*输入：
*输出：
*模块功能：这个模块实现根据age_matrix和ready信号，valid信号。查找出最old且是ready和valid的一个表项
* 
*/
/*************\
bug:
\*************/
//`include xxx.h
module arbitration  #(
    parameter QUEUE_LEN=128
 )(
    input  wire  clk      ,
    input  wire  rst_n    ,

    //年龄矩阵更新
    //入队
    input  wire [QUEUE_LEN-1:0]i_push_en, 
    input  wire [$clog2(QUEUE_LEN):0] i_push_ptr,//入队指针
    input  wire [QUEUE_LEN-1:0] i_queue_entry_valids,

    //出队
    input wire  [QUEUE_LEN-1:0]i_pop_en,
    input wire  [$clog2(QUEUE_LEN):0]i_pop_ptr,

    //查找最old的ready，valid表项
    input  wire [QUEUE_LEN-1:0] i_ready_to_go,//表项是准备readygod
    output wire o_oldest_found,
    output wire [QUEUE_LEN-1:0]o_oldest_index,
       
);
/***************************************parameter define(常量定义)**************************************/
localparam TRUE=1'b1;
localparam FALSE=1'b0;
/***************************************input variable define(输入变量定义)**************************************/

/***************************************output variable define(输出变量定义)**************************************/



/***************************************inner variable define(内部变量定义)**************************************/
reg [QUEUE_LEN-1:0]age_matrix[QUEUE_LEN-1:0];
reg [QUEUE_LEN-1:0] than_ready_i_old;

//
reg oldest_found;
reg [QUEUE_LEN-1:0]oldest_index;

/****************************************input decode(输入解码)***************************************/


/****************************************output code(输出解码)***************************************/

/*******************************complete logical function (逻辑功能实现)*******************************/
//检查ready的表项，是否有比其更old的表项
always @(*) begin
    integer row;//行标
    integer col;//列表
    than_ready_i_old=0;
    for(row=0;row<QUEUE_LEN;row=row+1)begin
       if( i_ready_to_go[row])begin//查找是否有ready的表项
            for(col=0;col<QUEUE_LEN;col=col+1)begin
                //遍历是否存在已经ready的指令，并且比row更加older的指令
                if(row!=col && ~(age_matrix[row][col] && i_ready_to_go[col])begin
                    than_ready_i_old[row]=TRUE;
                    break;//找到一个就可以退出了，毕竟我们至少想看看有没有比如row更加old的存在就行，不关心有多少个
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
        if(~than_ready_i_old[i]&&i_ready_to_go[i])begin
            oldest_index[i] = TRUE;
            oldest_found    = TRUE;
        end
    end
    
end
assign o_oldest_index = oldest_index;

//使用入队信息更新age_matrix
always @(posedge clk )begin
    integer i;
    integer j;

    //复位时候设置age-matrix初始化
    if(!rst_n)begin
        for(i=0;i<QUEUE_LEN;i=i+1)begin
            for(j=0;j<QUEUE_LEN;j=j+1)begin
                age_matrix <= FALSE;
            end
        end
    end else begin
        //指令队列有入队使能
        if(i_push_en)begin
            for(i=0;i<QUEUE_LEN;i=i+1)begin
                if(i!=enq_ptr)begin
                    if( i_queue_entry_valids[i])begin
                        age_matrix[i][i_push_ptr] <= TRUE;//age(i)>age(i_push_ptr)
                        age_matrix[i_push_ptr][i] <= FALSE;//age(i_push_ptr)<age(i)
                    end else begin//如果这表项无效则设置年龄信息为0
                        age_matrix[i][i_push_ptr] <= FALSE;//
                        age_matrix[i_push_ptr][i] <= FALSE;
                    end
                end
            end
        end

        //清理出队的entry的年龄信息
        if(i_pop_en)begin
            for(i=0;i<QUEUE_LEN;i=i+1)begin
                for(i=0;i<QUEUE_LEN;i=i+1)begin
                    age_matrix[i][i_pop_ptr] <= FALSE;
                    age_matrix[i_pop_ptr][i] <= FALSE;
                end
            end
        end
    end
end
     
    
endmodule
