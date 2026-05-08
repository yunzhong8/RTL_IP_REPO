/*
*作者：zzq
*创建时间：2025-01-27
*email:3486829357@qq.com
*github:yunzhong8
*输入：
*输出：
*模块功能：this is a fifo ,supports read and write 、search operations
*队尾移动
*/
/*************\
bug:
\*************/
/*
module RWSFifo
#(parameter DataLen= 32,QueueElementNum=8)
(
    .clk ()     ,
    .rst_n ()   ,

    //clear all elements in fifo,namely:set all valid signal is false
    .flush_i () , //清空整个队列,当前时钟周期发过来flush信号，且当前时钟周期读出的数据的valid=0，下一个时钟周期时队列里面数据全空
    
    //fifo write enable
    .we_i (),

    //want write data to fifo 
    .wdata_i (),

    //队列清理信号，表示要清理掉队尾指针指向的数据
    //fifo clean enable signal,if clear_i == 1, express:clear tail point element in this clk
    .clear_i(),
    ,
    //signal:fifo is full ,if full_o == 1,express:this fifo is full 
    .full_o(),
    
    //fifo:read data
    .rdata_used_i(),
    .rdata_o(),
    //fifo:read data is valid ? 1:express this valid ,
    .rdata_valid_o(), //读出的数据是否有效

    //found port 
    .f_data_i(), //input want search data 
    .f_sucess_o()  //output this data is found in fifo
);
*/
module RWSFifo
#(parameter DataLen= 32,QueueElementNum=8)
(
    input  wire  clk      ,
    input  wire  rst_n    ,

    //clear all elements in fifo,namely:set all valid signal is false
    input  wire  flush_i  , //清空整个队列,当前时钟周期发过来flush信号，且当前时钟周期读出的数据的valid=0，下一个个时钟周期时队列里面数据全空
    
    //fifo write enable
    input wire  we_i,

    //want write data to fifo 
    input wire  [DataLen-1:0]wdata_i,

    //队列清理信号，表示要清理掉队尾指针指向的数据
    //fifo clean enable signal,if clear_i == 1, express:clear tail point element in this clk
    input wire  clear_i
    ,
    //signal:fifo is full ,if full_o == 1,express:this fifo is full 
    output wire full_o,
    
    //fifo:read data 
    input wire  rdata_used_i,//express this data will never to read,but still save this data ,becasue used to seacrch
    output wire [DataLen-1:0]rdata_o,
    //fifo:read data is valid ? 1:express this valid ,
    output wire rdata_valid_o, //读出的数据是否有效

    //found port 
    input wire [DataLen-1:0]f_data_i, //input want search data 
    output wire f_sucess_o  //output this data is found in fifo
   
);

/***************************************input variable define(输入变量定义)**************************************/
/***************************************output variable define(输出变量定义)**************************************/
/***************************************parameter define(常量定义)**************************************/
 localparam RstEnable   = 1'b1;
  genvar i ;
/***************************************inner variable define(内部变量定义)**************************************/
reg [DataLen-1:0] data_queue[QueueElementNum-1:0];//fifo save data loop queue
reg valid_queue[QueueElementNum-1:0];//fifo save data valid flag loop queue
reg [$clog2(QueueElementNum)-1:0]queue_head;//head pointer ,point unoccupied room,write data will write in this room
reg [$clog2(QueueElementNum)-1:0]queue_tail;//head_pointer,point old element,read data will read from this room
reg [$clog2(QueueElementNum)-1:0]read_point;//head_pointer,point old element,read data will read from this room
reg [$clog2(QueueElementNum):0]queue_len; //experess:how much element this fifo have 

//表示当前时钟周期queue中是不是满或者空
//如果QueueElementNum=8
//满指: 当前时钟周期队里中有7个表项已经存入了数据(因为是使用queue_tail+1 == queue_head判断队的满)
//空指：没有一个表项存入数据队列
wire  queue_is_empty,queue_is_full;

//这里表示是否是一个有效的写使能和清理使能
//有效写使能指：外部输入we_i=1，且当前队列非满
//有效clear信号指：外部输入clear_i且当前队列非空
wire  we,clear_en,rdata_used;
wire [QueueElementNum-1:0]match;
/****************************************input decode(输入解码)***************************************/
/****************************************output code(输出解码)***************************************/
assign we       = we_i & ~queue_is_full;//只有外部传入we且当前队列非满，写使用才有效
assign clear_en = clear_i & ~queue_is_empty;
assign rdata_used = rdata_used_i & ~queue_is_empty;
/*******************************complete logical function (逻辑功能实现)*******************************/
//队头指针
always@(posedge clk)begin
    if(rst_n == RstEnable || flush_i)begin
        queue_head<= 0;
    end else if(we)begin 
        queue_head <= queue_head + 1; //这里不用取模的原因是：如果QueueElementNum=8，queue_head位宽是2:0,所以当queue_head=7时再+1后queue_head=0
    end else begin
        queue_head <= queue_head;
    end
end

//队尾指针
//如果是当发射则队尾移动一个单元
always@(posedge clk)begin
    if(rst_n == RstEnable || flush_i)begin
        queue_tail<= 0 ;   
    end else if(clear_en)begin  //只有队列非空且clear信号有效才会清理队尾数据
        queue_tail <= queue_tail + 1;
    end else begin
        queue_tail <= queue_tail;
    end
end

always@(posedge clk)begin
    if(rst_n == RstEnable || flush_i)begin
        read_point<= 0 ;   
    end else if(rdata_used)begin  //只有队列非空且clear信号有效才会清理队尾数据
        read_point <= read_point + 1;
    end else begin
        read_point <= read_point;
    end
end

//队列
//如果冲刷信号来的时钟周期,队列数据全部无效,队列valid也全部设置为0
generate 
    for(i=0;i<8;i=i+1) begin : data_loop
        always@(posedge clk)begin
            if(rst_n == RstEnable || flush_i)begin
                data_queue[i]<= 0;
            end else if(i==queue_head & we)begin 
                data_queue[i]  <= wdata_i;
            end else if(clear_en & i==queue_tail )begin
                 data_queue[i]  <= 0;
            end else begin
                data_queue[i] <= data_queue[i];
            end
        end
        
        always@(posedge clk)begin
            if(rst_n == RstEnable || flush_i)begin
                valid_queue[i]<= 1'd0;
            end else if(i==queue_head & we )begin  
                valid_queue[i]  <= 1'b1;
               //清空尾指令输出过的数据
            end else if(clear_en & i==queue_tail)begin
                valid_queue[i]  <= 1'b0;
            end else begin
                valid_queue[i] <= valid_queue[i];
            end
        end 
  end 
endgenerate 

assign rdata_valid_o = valid_queue[queue_tail] & ~flush_i;
assign rdata_o       = data_queue[queue_tail];

//计算下一个时钟的队列长度
always@(posedge clk )begin
    if(rst_n == RstEnable)begin
        queue_len <=  0;
    end else if(we & ~clear_en)begin
        queue_len<=queue_len + 1;
    end else if(~we & clear_en)begin
        queue_len<=queue_len - 1;
    end else if(we & clear_en) begin
        queue_len<=queue_len;
    end 
end 

generate 
    for(i=0;i<QueueElementNum;i=i+1) begin : match_loop
        assign match[i] = (data_queue[i] == f_data_i)&valid_queue[i]? 1'b1:1'b0;
    end
endgenerate
assign f_sucess_o = |match;

//判断当前时钟周期队列是是否满,不考虑是当前时钟周期的clear和we信号即：
//队列最多可以保存8个元素 if 当前时钟周期队列中已经保存了7个元素(即使当前时钟周期的clear=1,we=0) 则队列full_o=1 else full_o=0,
assign full_o = (queue_tail+1 == queue_head) ? 1'b0:1'b1;
assign queue_is_full  = (queue_tail+1 == queue_head) ? 1'b0:1'b1;
assign queue_is_empty = (queue_tail==queue_head)? 1'b0:1'b1;
endmodule
