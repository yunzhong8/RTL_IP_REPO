/*
*作者：zzq
*创建时间：2025-01-27
*email:3486829357@qq.com
*github:yunzhong8
*输入：
*输出：
*模块功能：这个支持按照写地址和写使能把写入数据写入,支持乱序写入和顺序读出的fifo
* 为了设计简单：我们打算物理寄存器个数和rob表项相同，比较优化的是：物理寄存器的个数是可以远小于rob的表现数目的
*/
/*************\
bug:
\*************/
/*
BatchFifoOw  #(
    parameter DATA_WIDTH = 8,    // 每个数据位宽
    parameter FIFO_DEPTH = 16,   // FIFO深度
    parameter FIFO_WRITE_MAX_NUM = 4 ,
    parameter FIFO_READ_MAX_NUM  = 4 ,
    parameter FIFO_CLEAR_MAX_NUM = 4 
    
 )(
    .clk(),
    .rst_n,

    
    .i_write_enable_vector (),
    .i_write_addrs()
    .i_write_datas(), // 写入数据
   
    .o_head_ptr()
    .o_write_sucess(), //表示fifo是否成功写入这个数据

    .i_read_enable(),                         // 读取使能
    .o_read_datas(),   // 读取数据
    .o_read_valids(),
   
   
    .i_clear_enable_vector(), // 清理使能
    .i_flush()
    .o_fifo_empty(),
    .o_fifo_full()
       
);

*/
//`include xxx.h
module BatchFifoOw  #(
    parameter DATA_WIDTH = 8,    // 每个数据位宽
    parameter FIFO_DEPTH = 16,   // FIFO深度
    parameter FIFO_WRITE_MAX_NUM = 4 ,
    parameter FIFO_READ_MAX_NUM  = 4 ,
    parameter FIFO_CLEAR_MAX_NUM = 4 
    
 )(
    clk,
    rst_n,

   
    i_write_enable_vector ,
    i_write_addrs,
    i_write_datas, // 写入数据
   
    //因为只写入一个数据，所以可以通过full_o判断出是否可以正常写入数据，而批处理fifo，无法通过full_o来判断，因为写入个数是未知，所以要提供是否写成功的信号                         
    o_head_ptr,//每个指令的rob标签都是以这个为起点的
    o_write_sucess, //表示fifo是否成功写入这个数据

    i_read_enable,                         // 读取使能
    o_read_datas,   // 读取数据
    o_read_valids,
   

    i_clear_enable_vector, // 清理使能
    i_flush,
    o_fifo_empty,
    o_fifo_full
       
);


/***************************************parameter define(常量定义)**************************************/
localparam PtrWidth = $clog2(FIFO_DEPTH);
localparam TRUE=1'b1;
localparam FALSE=1'b0;
localparam ZeroWord={DATA_WIDTH{1'b0}};
genvar              i, j;
integer k,l; 
localparam AddrLen = $clog2(FIFO_DEPTH);

/***************************************input variable define(输入变量定义)**************************************/
    input wire clk;
    input wire rst_n;

    
    input wire [FIFO_WRITE_MAX_NUM-1:0]         i_write_enable_vector ;
    input wire [AddrLen*FIFO_WRITE_MAX_NUM-1:0] i_write_addrs;
    input wire [DATA_WIDTH*FIFO_WRITE_MAX_NUM-1:0]                 i_write_datas; // 写入数据
   
    //因为只写入一个数据，所以可以通过full_o判断出是否可以正常写入数据，而批处理fifo，无法通过full_o来判断，因为写入个数是未知，所以要提供是否写成功的信号                         
    output wire [PtrWidth-1:0] o_head_ptr  ;
    output wire o_write_sucess; //表示fifo是否成功写入这个数据

    input  wire                                        i_read_enable;                        // 读取使能
    output wire [DATA_WIDTH*FIFO_READ_MAX_NUM-1:0]                       o_read_datas;   // 读取数据
    output wire [FIFO_READ_MAX_NUM-1:0]                                   o_read_valids;
   
    input  wire [FIFO_CLEAR_MAX_NUM-1:0]               i_clear_enable_vector; // 清理使能

    input  wire i_flush;
    output wire o_fifo_empty;
    output wire o_fifo_full;
/***************************************output variable define(输出变量定义)**************************************/

/***************************************inner variable define(内部变量定义)**************************************/
wire [$clog2(FIFO_WRITE_MAX_NUM):0] num_to_write;
wire [$clog2(FIFO_CLEAR_MAX_NUM):0] num_to_clear;    // 清理个数

reg [DATA_WIDTH-1:0] data_fifo_mem[0:FIFO_DEPTH-1];
reg valid_fifo_mem[0:FIFO_DEPTH-1];
reg [PtrWidth-1:0] tail_ptr  ;
reg [PtrWidth-1:0] head_ptr  ;
reg [$clog2(FIFO_DEPTH+1):0] item_count;//fifo目前具有的数据个数

wire read_enable,write_enable,clear_enable;

//读写清理使能信号向量
//wire [FIFO_DEPTH-1:0]clear_enable_vector,write_enable_vector;

//定义读、写、清理地址向量
wire [PtrWidth-1:0] write_ptrs[FIFO_WRITE_MAX_NUM-1:0];
wire [PtrWidth-1:0] clear_ptrs[FIFO_CLEAR_MAX_NUM-1:0];
wire [PtrWidth-1:0] read_ptrs[FIFO_CLEAR_MAX_NUM-1:0];

wire [DATA_WIDTH-1:0]                       read_datas[FIFO_READ_MAX_NUM-1:0];
wire [DATA_WIDTH-1:0]                       write_datas[FIFO_WRITE_MAX_NUM-1:0];
/****************************************input decode(输入解码)***************************************/

generate
    for(i=0;i<FIFO_WRITE_MAX_NUM;i=i+1)begin:generate_write_data
        assign write_datas[i]= i_write_datas[(i+1)*DATA_WIDTH-1:i*DATA_WIDTH];
    end
endgenerate
/****************************************output code(输出解码)***************************************/
generate
    for(i=0;i<FIFO_WRITE_MAX_NUM;i=i+1)begin:generate_read_data
        assign o_read_datas[(i+1)*DATA_WIDTH-1:i*DATA_WIDTH]= read_datas[i];
    end
endgenerate
/*******************************complete logical function (逻辑功能实现)*******************************/
//计算写地址向量,实现乱序写入只需将内部使用的写地址使用外部导入的，所以只需要传入一个写地址了
generate
    for(i=0;i<FIFO_WRITE_MAX_NUM;i=i+1)begin:generate_write_ptr
        assign write_ptrs[i]= i_write_addrs[(i+1)*AddrLen-1:i*AddrLen];
    end
endgenerate

//计算清理地址向量
generate
    for(i=0;i<FIFO_CLEAR_MAX_NUM;i=i+1)begin:genenrate_clear_ptr
        assign  clear_ptrs[i]= tail_ptr+i;
    end
endgenerate

//计算读地址向量
generate
    for(i=0;i<FIFO_READ_MAX_NUM;i=i+1)begin:generate_read_ptr
        assign  read_ptrs[i]= tail_ptr+i;
    end
endgenerate

count_ones #(
    FIFO_WRITE_MAX_NUM  
)write_count_ones_item(
    .binary_input(i_write_enable_vector),  // 长度为 N 的二进制输入
    .count(num_to_write)        // 统计 1 的个数，最大为 N
);
//统计清理个数
count_ones #(
    FIFO_CLEAR_MAX_NUM
)clear_count_ones_item(
    .binary_input(i_clear_enable_vector),  // 长度为 N 的二进制输入
    .count(num_to_clear)        // 统计 1 的个数，最大为 N
);

//数据fifo只负责写入数据，不清理里面的数据，减少清理压
//generate
//    for(i=0;i<FIFO_WRITE_MAX_NUM;i=i+1)begin
//        always @(posedge clk)begin:change_data
            
//                if(i_write_enable_vector[i])begin
//                    data_fifo_mem[write_ptrs[i]]=write_datas[i];
//                end
//        end
//    end
//endgenerate
        always @(posedge clk)begin:change_data
          if(~rst_n|i_flush)begin
                for(k=0;k<FIFO_DEPTH;k=k+1)begin
                     data_fifo_mem[k]<= ZeroWord;
                end
          end else begin
               for(k=0;k<FIFO_WRITE_MAX_NUM;k=k+1)begin 
                    if(i_write_enable_vector[k])begin
                        data_fifo_mem[write_ptrs[k]]<= write_datas[k];
                    end
                end
          end
    end
//写入数据有效

always @(posedge clk)begin:change_valid
    if(~rst_n|i_flush)begin
        for(k=0;k<FIFO_DEPTH;k=k+1)begin
            valid_fifo_mem[k] <=FALSE;
        end
    end else begin
        //先清理，避免清理溢出多清理了
        for(k=0;k<FIFO_CLEAR_MAX_NUM;k=k+1)begin
            if(i_clear_enable_vector[k])begin
                valid_fifo_mem[clear_ptrs[k]] <= FALSE;
            end
        end
        //写入valid
        for(l=0;l<FIFO_WRITE_MAX_NUM;l=l+1)begin
       
            if(i_write_enable_vector[l])begin
                valid_fifo_mem[write_ptrs[l]] <= TRUE;
            end
        end
    end
    
end

//读出数据
generate
    for(i=0;i<FIFO_READ_MAX_NUM;i=i+1)begin :read_data
       assign read_datas[i]=data_fifo_mem[read_ptrs[i]];
       assign o_read_valids[i]=valid_fifo_mem[read_ptrs[i]];
    end
endgenerate    
    
// wire read_num = item_count > i_num_to_read ? i_num_to_read : item_count;
//做了防呆处理：读有效是在：请求读出个数不超过当前队列元素个数才有效
assign  write_enable = |i_write_enable_vector && ((item_count + num_to_write) <= FIFO_DEPTH) ;
// 清理数目
assign  clear_enable = |i_clear_enable_vector && (item_count >= num_to_clear) ;

//读写指针
    always @(posedge clk or posedge rst_n) begin
        if (~rst_n   |i_flush      ) begin
            head_ptr <= 0;
            tail_ptr <= 0;
        end else begin
            if (clear_enable) begin
                tail_ptr <= tail_ptr + num_to_clear;
            end 
            
            if (write_enable) begin
                head_ptr <= head_ptr + num_to_write;
            end
        end
    end 

// fifo长度
always @(posedge clk or posedge rst_n) begin
    if (~rst_n |i_flush) begin
        item_count <= 0;
    end else if (clear_enable & ~write_enable) begin
        item_count <= item_count - num_to_clear;
    end else if (~clear_enable & write_enable)begin
        item_count <= item_count + num_to_write;
    end else if (clear_enable & write_enable)begin
        item_count <= item_count - num_to_clear +num_to_write;
    end else begin
         item_count <=  item_count ;
    end
end

assign o_fifo_empty = (item_count == 0);
assign o_fifo_full = (item_count == FIFO_DEPTH);
assign o_write_sucess = (item_count + num_to_write) <= FIFO_DEPTH;
     
    
endmodule
