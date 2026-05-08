/*
*作者：zzq
*创建时间：2025-01-27
*email:3486829357@qq.com
*github:yunzhong8
*输入：
*输出：
*模块功能：要求输入的wdata必须是连续的不能是中间间隔的，这样会出现错误
* 这个实现的是n个顺序写入和m个乱序读出的，k个乱序删除fifo
*/
/*************\
bug:
\*************/
/*
BatchFIFO  #(
    parameter DATA_LEN = 8,    // 每个数据位宽
    parameter FIFO_DEPTH = 16,   // FIFO深度
    parameter FIFO_WRITE_MAX_NUM = 4 ,
    parameter FIFO_READ_MAX_NUM  = 4 ,
    parameter FIFO_CLEAR_MAX_NUM = 4 
    
 )(
    .clk(),
    .rst_n,

    
    .i_write_enable_vector (), 
    .i_write_datas(), // 写入数据
   
    .o_write_sucess(), //表示fifo是否成功写入这个数据

    .i_read_enable(),                         // 读取使能
    .o_read_datas(),   // 读取数据
    .o_read_valids(),
   
    .i_clear_enable_vector(), // 清理使能

    .o_fifo_empty(),
    .o_fifo_full()
       
);

*/
//`include xxx.h
module BatchFifoOr  #(
    parameter DATA_LEN = 8,    // 每个数据位宽
    parameter FIFO_DEPTH = 16,   // FIFO深度
    parameter FIFO_WRITE_MAX_NUM = 4 ,//由rename支持最大译码多少条指令决定
    parameter FIFO_READ_MAX_NUM  = 4 ,//该队列最大发射数目决定
    parameter FIFO_CLEAR_MAX_NUM = 4 ,//由该队列支持最大发射成功个数决定

    parameter FIFO_LOGIC_UPDATE_MAX_NUM = 4,//逻辑地址更新最大个数,由retire的最大指令个数决定
    parameter FIFO_PHY_UPDATE_MAX_NUM = 4 //物理地址更新最大个数，由commit的最大指令个数决定
    
 )(
    input wire clk,
    input wire rst_n,

    //队列写入
    //写入寄存器逻辑地址
    input wire [DATA_LEN*FIFO_WRITE_MAX_NUM-1:0]        i_write_logic0_addrs, // 写入数据
    input wire [FIFO_WRITE_MAX_NUM-1:0]                 i_write_logic0_addrs_ready,

    input wire [DATA_LEN*FIFO_WRITE_MAX_NUM-1:0]        i_write_logic1_addrs, // 写入数据
    input wire [FIFO_WRITE_MAX_NUM-1:0]                 i_write_logic1_addrs_ready,
    input wire [FIFO_WRITE_MAX_NUM-1:0]                 i_write_logic_addrs_enable_vector ,
    

    //写入寄存器的物理地址
    input wire [DATA_LEN*FIFO_WRITE_MAX_NUM-1:0]        i_write_phy0_addrs, // 写入数据
    input wire [FIFO_WRITE_MAX_NUM-1:0]                 i_write_phy0_addrs_ready, // 写入数据

    input wire [DATA_LEN*FIFO_WRITE_MAX_NUM-1:0]        i_write_phy1_addrs, // 写入数据
    input wire [FIFO_WRITE_MAX_NUM-1:0]                 i_write_phy1_addrs_ready, // 写入数据

    input wire [FIFO_WRITE_MAX_NUM-1:0]                 i_write_phy_addrs_enable_vector ,

    //因为只写入一个数据，所以可以通过full_o判断出是否可以正常写入数据，而批处理fifo，无法通过full_o来判断，因为写入个数是未知，所以要提供是否写成功的信号                         
    output wire o_write_sucess, //表示fifo是否成功写入这个数据

    //队列读
    input  wire                                        i_read_enable,  // 读取使能
    input  wire [DATA_LEN*FIFO_READ_MAX_NUM-1:0]       i_read_addrs,
    //读出数据
    //读出逻辑地址
    output wire [DATA_LEN*FIFO_READ_MAX_NUM-1:0]       o_read_logic0_addrs,   // 读取数据
    output wire [FIFO_READ_MAX_NUM-1:0]                o_read_logic0_ready,   // 读取数据

    output wire [DATA_LEN*FIFO_READ_MAX_NUM-1:0]       o_read_logic1_addrs,   // 读取数据
    output wire [FIFO_READ_MAX_NUM-1:0]                o_read_logic1_ready,   // 读取数据
    
    //读出物理地址
    output wire [DATA_LEN*FIFO_READ_MAX_NUM-1:0]       o_read_phy0_addrs,   // 读取数据
    output wire [FIFO_READ_MAX_NUM-1:0]                o_read_phy0_ready,   // 读取数据

    output wire [DATA_LEN*FIFO_READ_MAX_NUM-1:0]       o_read_phy1_addrs,   // 读取数据
    output wire [FIFO_READ_MAX_NUM-1:0]                o_read_phy1_ready,   // 读取数据

    output wire [FIFO_READ_MAX_NUM-1:0]                o_read_valids,
   
    //队列清理读出数据
    input  wire [FIFO_CLEAR_MAX_NUM-1:0]               i_clear_enable_vector, // 清理使能
    input  wire [FIFO_CLEAR_MAX_NUM*DATA_LEN-1:0]      i_clear_addrs,

    //更新队列数据(逻辑地址)
    input wire [FIFO_PHY_UPDATE_MAX_NUM-1:0]           i_logic_update_en,
    input wire [FIFO_PHY_UPDATE_MAX_NUM*DATA_LEN-1:0]  i_update_logic_addrs,
    

    //更新队列数据(物理地址)
    input wire [FIFO_PHY_UPDATE_MAX_NUM-1:0]i_phy_update_en,
    input wire [FIFO_PHY_UPDATE_MAX_NUM*DATA_LEN-1:0]i_update_phy_addrs,

    //队列信息
    input  wire i_flush,
    output wire o_fifo_empty,
    output wire o_fifo_full
       
);
/***************************************parameter define(常量定义)**************************************/
localparam PtrWidth = $clog2(FIFO_DEPTH);
localparam TRUE=1'b1;
localparam FALSE=1'b0;
localparam ZeroWord={DATA_LEN{1'b0}};
localparam ADDR_LEN=5;
genvar              i, j;
integer k,l; 
integer int_fifo_index;
genvar gen_fifo_index;
/***************************************input variable define(输入变量定义)**************************************/

/***************************************output variable define(输出变量定义)**************************************/

/***************************************inner variable define(内部变量定义)**************************************/
wire [$clog2(FIFO_WRITE_MAX_NUM):0] num_to_write;
wire [$clog2(FIFO_CLEAR_MAX_NUM):0] num_to_clear;    // 清理个数


//逻辑地址表
reg [ADDR_LEN-1:0]  logic_addr_fifo[0:FIFO_DEPTH-1];

reg [1:0]logic_ready_fifo[0:FIFO_DEPTH-1];
reg [1:0]next_logic_ready_fifo[0:FIFO_DEPTH-1];

//物理地址表
reg [ADDR_LEN-1:0] phy_addr_fifo[0:FIFO_DEPTH-1];


reg  [1:0]phy_ready_fifo[0:FIFO_DEPTH-1];
reg [1:0]next_phy_ready_fifo[0:FIFO_DEPTH-1];

//valid表
reg valid_fifo_mem[0:FIFO_DEPTH-1];
wire [0:FIFO_DEPTH-1]next_valid_fifo_mem;
//ready表
reg    ready_fifo[0:FIFO_DEPTH-1];
reg    next_ready_fifo[0:FIFO_DEPTH-1];
//发射之后各个表项的新地址
wire[PtrWidth-1:0] item_new_addrs[0:FIFO_DEPTH-1];

//表项计数
wire [$clog2(FIFO_DEPTH+1):0] pop_item_count;
reg [$clog2(FIFO_DEPTH+1):0] item_count;//fifo目前具有的数据个数
reg [$clog2(FIFO_DEPTH+1):0] next_item_count  ;

//使能信号
wire read_enable,write_enable,clear_enable;

//读写清理使能信号向量
//wire [FIFO_DEPTH-1:0]clear_enable_vector,write_enable_vector;

//定义读、写、清理地址向量
wire [PtrWidth-1:0] write_ptrs[FIFO_WRITE_MAX_NUM-1:0];
wire [PtrWidth-1:0] clear_ptrs[FIFO_CLEAR_MAX_NUM-1:0];
wire [PtrWidth-1:0] read_ptrs[FIFO_CLEAR_MAX_NUM-1:0];

//多维度输入变量
//读出数据
wire [DATA_LEN-1:0]                       read_datas[FIFO_READ_MAX_NUM-1:0];

//写入数据
wire [DATA_LEN-1:0]                       write_logcal_addr_datas[FIFO_WRITE_MAX_NUM-1:0][1:0];
wire [1:0]                                write_logcal_ready_datas[FIFO_WRITE_MAX_NUM-1:0];

wire [DATA_LEN-1:0]                       write_phy_addr_datas   [FIFO_WRITE_MAX_NUM-1:0][1:0];
wire [1:0]                                write_phy_ready_datas[FIFO_WRITE_MAX_NUM-1:0];
//更新数据
wire [DATA_LEN-1:0]update_phy_addrs[FIFO_PHY_UPDATE_MAX_NUM-1:0];
wire [DATA_LEN-1:0]update_logic_addrs[FIFO_PHY_UPDATE_MAX_NUM-1:0];
/****************************************input decode(输入解码)***************************************/

//将地址展开成二维数组
generate
    for(gen_fifo_index=0;gen_fifo_index<FIFO_WRITE_MAX_NUM;gen_fifo_index=gen_fifo_index+1)begin:generate_write_data
        
            assign write_logcal_addr_datas[gen_fifo_index][0] = i_write_logic0_addrs[(gen_fifo_index+1)*DATA_LEN-1:gen_fifo_index*DATA_LEN];
            assign write_phy_addr_datas[gen_fifo_index][0]    = i_write_phy0_addrs[(gen_fifo_index+1)*DATA_LEN-1:gen_fifo_index*DATA_LEN];

            assign write_logcal_addr_datas[gen_fifo_index][1] = i_write_logic1_addrs[(gen_fifo_index+1)*DATA_LEN-1:gen_fifo_index*DATA_LEN];
            assign write_phy_addr_datas[gen_fifo_index][1]    = i_write_phy1_addrs[(gen_fifo_index+1)*DATA_LEN-1:gen_fifo_index*DATA_LEN];

            assign write_logcal_ready_datas[gen_fifo_index][0]= i_write_logic0_addrs_ready[(gen_fifo_index+1)*DATA_LEN-1:gen_fifo_index*DATA_LEN];
            assign write_phy_ready_datas[gen_fifo_index][0]   = i_write_phy0_addrs_ready[(gen_fifo_index+1)*DATA_LEN-1:gen_fifo_index*DATA_LEN];

            assign write_logcal_ready_datas[gen_fifo_index][1]= i_write_logic1_addrs_ready[(gen_fifo_index+1)*DATA_LEN-1:gen_fifo_index*DATA_LEN];
            assign write_phy_ready_datas[gen_fifo_index][1]   = i_write_phy1_addrs_ready[(gen_fifo_index+1)*DATA_LEN-1:gen_fifo_index*DATA_LEN];
    end
endgenerate

//将更新逻辑地址数据展开成二维数组
generate
    for(gen_fifo_index=0;gen_fifo_index<FIFO_LOGIC_UPDATE_MAX_NUM;gen_fifo_index=gen_fifo_index+1)begin:generate_update_logic_data
        assign update_logic_addrs[gen_fifo_index] = i_update_logic_addrs[(gen_fifo_index+1)*DATA_LEN-1:gen_fifo_index*DATA_LEN];
    end
endgenerate

//将更新的物理地址数据展开成二维数组
generate
    for(gen_fifo_index=0;gen_fifo_index<FIFO_PHY_UPDATE_MAX_NUM;gen_fifo_index=gen_fifo_index+1)begin:generate_update_phy_data
        assign update_phy_addrs[gen_fifo_index] = i_update_phy_addrs[(gen_fifo_index+1)*DATA_LEN-1:gen_fifo_index*DATA_LEN];
    end
endgenerate


//计算清理地址向量
generate
    for(i=0;i<FIFO_CLEAR_MAX_NUM;i=i+1)begin:genenrate_clear_ptr
        assign  clear_ptrs[i]=i_clear_addrs[(i+1)*ADDR_LEN-1:i*ADDR_LEN];
    end
endgenerate

//计算读地址向量
generate
    for(i=0;i<FIFO_READ_MAX_NUM;i=i+1)begin:generate_read_ptr
        assign  read_ptrs[i]= i_read_addrs[(i+1)*ADDR_LEN-1:i*ADDR_LEN];
    end
endgenerate

/****************************************output code(输出解码)***************************************/

/*******************************complete logical function (逻辑功能实现)*******************************/
//计算写地址向量 
assign pop_item_count  = item_count - num_to_clear;
always @(*) begin
    if(~rst_n)begin
        next_item_count <= 0;
    end else if (clear_enable & ~write_enable) begin
        next_item_count <= item_count - num_to_clear;
    end else if (~clear_enable & write_enable)begin
        next_item_count <= item_count + num_to_write;
    end else if (clear_enable & write_enable)begin
        next_item_count <= item_count - num_to_clear +num_to_write;
    end else begin
        next_item_count <=  item_count ;
    end
end

generate
    for(i=0;i<FIFO_WRITE_MAX_NUM;i=i+1)begin:generate_write_ptr
        assign write_ptrs[i]= pop_item_count+i;
    end
endgenerate



//统计写的个数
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



/***********************************计算每个表项的新数据***************************************/
//要计算next是因为，这个是会被update进行更新的
//计算logical的next的ready信号
always @(*)begin:next_logical_ready_caculate
    for(int_fifo_index=0;int_fifo_index<FIFO_DEPTH;int_fifo_index=int_fifo_index+1)begin//fifo的index
        //将fifo表项和更新列表中的所有表项进行比对，如果存在一个相同则设置其ready
        for(k=0;k<FIFO_LOGIC_UPDATE_MAX_NUM;k=k+1)begin

                //更新逻辑地址，使用writeback的信号来更新
                //如果第k个更新信息有效且更新地址和fifo中保存的地址相同则标记其ready
                if(i_logic_update_en[k]&&(logic_addr_fifo[int_fifo_index][0])==update_logic_addrs[k])begin
                    next_logic_ready_fifo[int_fifo_index][0]=TRUE;
                end else begin
                    next_logic_ready_fifo[int_fifo_index][0]=logic_ready_fifo[int_fifo_index][0];
                end

                if(i_logic_update_en[k]&&(logic_addr_fifo[int_fifo_index][1])==update_logic_addrs[k])begin
                    next_logic_ready_fifo[int_fifo_index][1]=TRUE;
                end else begin
                    next_logic_ready_fifo[int_fifo_index][1]=logic_ready_fifo[int_fifo_index][1];
                end
        end   
    end
end

//计算phy的next的ready信号
always @(*)begin:next_phy_ready_caculate
    integer n;
    for(int_fifo_index=0;int_fifo_index<FIFO_DEPTH;int_fifo_index=int_fifo_index+1)begin//fifo的index
        for(n=0;n<FIFO_PHY_UPDATE_MAX_NUM;n=n+1)begin//更新信息的index
            //跟新物理地址ready,commit阶段forward的ready信号来更新
            if(i_phy_update_en[n]&&(phy_addr_fifo[int_fifo_index][0]==update_phy_addrs[n]))begin
                next_phy_ready_fifo[int_fifo_index][0]=TRUE;
            end else begin
                 next_phy_ready_fifo[int_fifo_index][0]= phy_ready_fifo[int_fifo_index][0];
            end

            if(i_phy_update_en[n]&&(phy_addr_fifo[int_fifo_index][1]==update_phy_addrs[n]))begin
                next_phy_ready_fifo[int_fifo_index][1]=TRUE;
            end else begin
                 next_phy_ready_fifo[int_fifo_index][1]= phy_ready_fifo[int_fifo_index][1];
            end
        end   
    end
end

//计算总体的ready
always @(*)begin:next_ready_caculate
    for(int_fifo_index=0;int_fifo_index<FIFO_DEPTH;int_fifo_index=int_fifo_index+1)begin//fifo的index
            next_ready_fifo[int_fifo_index]=(phy_ready_fifo[int_fifo_index][0]&logic_ready_fifo[int_fifo_index][0])&(phy_ready_fifo[int_fifo_index][1]&logic_ready_fifo[int_fifo_index][1]);
    end
end

//计算clear后的valid队列值
generate
    for(gen_fifo_index=0;gen_fifo_index<FIFO_DEPTH;gen_fifo_index=gen_fifo_index+1)begin
        for(i=0;i<FIFO_CLEAR_MAX_NUM;i=i+1)begin
            assign  next_valid_fifo_mem[gen_fifo_index] = clear_ptrs[i]==gen_fifo_index ? FALSE:valid_fifo_mem[gen_fifo_index];
        end
    end
endgenerate

/*****************************计算发射之后每个数据在队列中的新地址***********************************/
generate
    for(gen_fifo_index=0;gen_fifo_index<FIFO_DEPTH;gen_fifo_index=gen_fifo_index+1)begin
        count_preN_ones #(
            FIFO_DEPTH  // 默认长度为32，可以根据需要修改
        )count_ones_item(
            .n(gen_fifo_index),
            .binary_input( next_valid_fifo_mem),  // 长度为 N 的二进制输入
            .count(item_new_addrs[gen_fifo_index])        // 统计 1 的个数，最大为 N
        );
    end
endgenerate

/****************************************更新队列（使用新地址）*************************************/
//更新寄存器逻辑地址队列
always @(posedge clk)begin:update_logical_message
          //初始化寄存器读写地址
          if(~rst_n|i_flush)begin
                for(int_fifo_index=0;int_fifo_index<FIFO_DEPTH;int_fifo_index=int_fifo_index+1)begin
                    for(l=0;l<2;l=l+1)begin
                        logic_addr_fifo[int_fifo_index][l] <= 0;
                        logic_ready_fifo[int_fifo_index][l] <= 0;
                    end
                end
          end else begin
                //移动旧数据
                for(int_fifo_index=0; int_fifo_index<FIFO_WRITE_MAX_NUM; int_fifo_index=int_fifo_index+1)begin
                     for(l=0;l<2;l=l+1)begin
                        if( next_valid_fifo_mem[int_fifo_index])begin//有效的旧数据才会被移动
                            logic_addr_fifo [item_new_addrs[int_fifo_index]][l] <= logic_addr_fifo[int_fifo_index][l];
                            logic_ready_fifo[item_new_addrs[int_fifo_index]][l] <= next_logic_ready_fifo[int_fifo_index][l];
                        end
                     end
                end

                //使用写使能将新数据写入logical队列
                 for(k=0;k<FIFO_WRITE_MAX_NUM;k=k+1)begin
                    for(l=0;l<2;l=l+1)begin
                        logic_addr_fifo[write_ptrs[k]][l]  <= write_logcal_addr_datas[k][l];
                        logic_ready_fifo[write_ptrs[k]][l] <= write_logcal_ready_datas[k][l];
                    end
            end
        end
end

//更新物理地址寄存器队列
always @(posedge clk)begin:update_phy_message
          //初始化寄存器读写地址
          if(~rst_n|i_flush)begin
                for(int_fifo_index=0;int_fifo_index<FIFO_DEPTH;int_fifo_index=int_fifo_index+1)begin
                    for(l=0;l<2;l=l+1)begin
                         phy_addr_fifo[int_fifo_index][l] <= 0;
                         phy_ready_fifo[int_fifo_index][l] <=0;
                    end
                end
          end else begin
            
              //移动旧数据
                 for(int_fifo_index=0; int_fifo_index<FIFO_WRITE_MAX_NUM; int_fifo_index=int_fifo_index+1)begin
                     for(l=0;l<2;l=l+1)begin
                        if( next_valid_fifo_mem[int_fifo_index])begin
                            phy_addr_fifo[item_new_addrs[int_fifo_index]][l]  <= phy_addr_fifo[int_fifo_index][l];
                             //这里的ready信号为什么要用next——ready呢，因为ready信号是会被update修改的
                            phy_ready_fifo[item_new_addrs[int_fifo_index]][l] <= next_phy_ready_fifo[int_fifo_index][l];
                        end
                     end
                end

                //使用写使能将新数据写入phy队列
                for(k=0;k<FIFO_WRITE_MAX_NUM;k=k+1)begin
                    for(l=0;l<2;l=l+1)begin
                         phy_addr_fifo[write_ptrs[k]][l] <= write_phy_addr_datas[k][l];
                        phy_ready_fifo[write_ptrs[k]][l] <= write_phy_ready_datas[k][l];
                    end
                end
          end
end


//更新ready信号
always @(posedge clk)begin:change_data
         for(int_fifo_index=0;int_fifo_index<FIFO_DEPTH;int_fifo_index=int_fifo_index+1)begin
            if(~rst_n|i_flush)begin
                ready_fifo[int_fifo_index] = FALSE;
            end else begin
                ready_fifo[int_fifo_index] <= next_ready_fifo[int_fifo_index];
            end
         end 
end

//更新操作有效信号
always @(posedge clk)begin:change_valid
    if(~rst_n|i_flush)begin
        for(int_fifo_index=0;int_fifo_index<FIFO_DEPTH;int_fifo_index=int_fifo_index+1)begin
            valid_fifo_mem[int_fifo_index] <=FALSE;
        end
    end else begin
        //将根据next_count将其全部赋值为1，其他赋值成0
        for(int_fifo_index=0;int_fifo_index<FIFO_DEPTH;int_fifo_index=int_fifo_index+1)begin
            if(int_fifo_index<next_item_count)begin
                valid_fifo_mem[int_fifo_index] <= TRUE;
            end else begin
                valid_fifo_mem[int_fifo_index] <= FALSE;
            end
        end
    end
end

//读出数据
generate
    for(i=0;i<FIFO_READ_MAX_NUM;i=i+1)begin :read_data
       assign o_read_logic0_addrs[(i+1)*DATA_LEN-1:i*DATA_LEN]    = logic_addr_fifo[read_ptrs[i]][0];
       assign o_read_logic1_addrs[(i+1)*DATA_LEN-1:i*DATA_LEN]    = logic_addr_fifo[read_ptrs[i]][1];

       assign o_read_logic0_ready[i]    = logic_ready_fifo[read_ptrs[i]][0];
       assign o_read_logic0_ready[i]    = logic_ready_fifo[read_ptrs[i]][1];

       assign o_read_valids[i] = valid_fifo_mem[read_ptrs[i]];
    end
endgenerate    
    
//做了防呆处理：读有效是在：请求读出个数不超过当前队列元素个数才有效
assign  write_enable = |i_write_enable_vector && ((item_count + num_to_write) <= FIFO_DEPTH) ;
// 清理数目
assign  clear_enable = |i_clear_enable_vector && (item_count >= num_to_clear) ;


// fifo长度
always @(posedge clk or posedge rst_n) begin
    if (~rst_n |i_flush) begin
        item_count <= 0;
    end else  begin
        item_count <=  next_item_count  ;
    end
end

assign o_fifo_empty   = (item_count == 0);
assign o_fifo_full    = (item_count == FIFO_DEPTH);
assign o_write_sucess = (item_count + num_to_write) <= FIFO_DEPTH;
     
    
endmodule
