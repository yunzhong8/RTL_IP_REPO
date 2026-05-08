/*
*作者：zzq
*创建时间：2023-03-31
*email:3486829357@qq.com
*github:yunzhong8
*输入：
*输出：
*模块功能：实现7一个队列,这是一个只支持一个写，一个读队列
问题：队列的的关键元素是什么，我需要根据这个这元素设置输入输出
*队尾移动
lunch允许输入
    
lunch:发射了两条指令,则移动两个
lunch:发射了两条空指令,则不移动
lunch:发射了一条指令,则移动一个
队头移动
当前阶段允许输入
输入两条有效指令则队头移动2
输入一条有效指令则队头移动1
输入0条有效指令,则不移动
*/
/*************\
bug:
\*************/
//`include "DefineModuleBus.h"
`include "define.v"
module CacheRdataQueue
#(parameter DataLen= 31)
(
    input  wire  clk      ,
    input  wire  rst_n    ,
    
    //队列写使能
    input wire  we_i,
    //队列写数据
    input wire  [299:0]wdata_i,
    
    input wire update_en_i,//更新使能
    input wire update_way_i,//更新的way
    input wire [149:0]updata_data_i,
    //队列读出数据被使用完了
    input wire  used_i,
    //队列满信号
    output wire full_o,
    //队列读数据
    output wire [299:0]rdata_o,
    output wire rdata_valid_o 
   
);

/***************************************input variable define(输入变量定义)**************************************/
/***************************************output variable define(输出变量定义)**************************************/
/***************************************parameter define(常量定义)**************************************/

/***************************************inner variable define(内部变量定义)**************************************/
//队列空间设置为8
reg [DataLen:0] data0_queue[7:0];
reg [DataLen:0] data1_queue[7:0];
reg valid_queue[7:0];
reg [2:0]queue_head;
reg [2:0]queue_tail;
reg [3:0]queue_len;

/****************************************input decode(输入解码)***************************************/
/****************************************output code(输出解码)***************************************/
/*******************************complete logical function (逻辑功能实现)*******************************/
//队头
//上级流水输入一次写对头就+1
//当前队列允许输入
//规定前一级发过来的数据,如果有效则line1必定有效,line2不清楚
always@(posedge clk)begin
    if(rst_n == `RstEnable)begin
        queue_head<=4'd0;
    end else if(we_i)begin 
        queue_head <= queue_head +4'd1;
    end else begin
        queue_head <= queue_head;
    end
end

//队尾
//如果组合逻辑allowin则队尾部移动2个
//如果是当发射则队尾移动一个单位
always@(posedge clk)begin
    if(rst_n == `RstEnable)begin
        queue_tail<=4'd0;   
    end else if(used_i)begin 
        queue_tail <= queue_tail +4'd1;
    end else begin
        queue_tail <= queue_tail;
    end
end
//队列
//如果冲刷信号来的时候,队列数据全部无效,队列valid也全部无效
generate 
    genvar i ;
    //更新第0路
    for(i=0;i<8;i=i+1) begin : data_loop
        always@(posedge clk)begin
            if(rst_n == `RstEnable)begin
                data0_queue[i]<= 0;
            end else if(i==queue_head & we_i)begin 
                data0_queue[i]  <=wdata_i[149:0];
            end else if(used_i & i==queue_tail)begin
                 data0_queue[i]  <=0;
            end else if(~update_way_i & update_en_i& & i==queue_tail)begin
                 data0_queue[i] <= updata_data_i;
            end else begin
                data0_queue[i] <= data0_queue[i];
            end
        end
        
        //更新第一路
         always@(posedge clk)begin
            if(rst_n == `RstEnable)begin
                data1_queue[i]<= 0;
            end else if(i==queue_head & we_i)begin 
                data1_queue[i]  <=wdata_i[299:150];
            end else if(used_i & i==queue_tail)begin
                 data1_queue[i]  <=0;
            end else if( update_en_i& update_way_i & i==queue_tail)begin
                 data1_queue[i] <= updata_data_i;
            end else begin
                data1_queue[i] <= data1_queue[i];
            end
        end
        
        always@(posedge clk)begin
            if(rst_n == `RstEnable )begin
                valid_queue[i]<= 1'd0;
            end else if(i==queue_head &we_i)begin  
                valid_queue[i]  <= 1'b1;
               //清空尾指令输出过的数据
            end else if(used_i & i==queue_tail)begin
                valid_queue[i]  <= 1'b0;
            end else begin
                valid_queue[i] <= valid_queue[i];
            end
        end 
  end 
endgenerate 
assign rdata_valid_o = valid_queue[queue_tail];
assign rdata_o       = {data1_queue[queue_tail],data0_queue[queue_tail]};

always@(posedge clk )begin
    if(rst_n == `RstEnable)begin
        queue_len <= 4'd0;
    end else if(we_i&~used_i)begin
        queue_len<=queue_len + 4'd1;
    end else if(~we_i&used_i)begin
        queue_len<=queue_len - 4'd1;
    end else if(we_i&used_i) begin
        queue_len<=queue_len;
    end 
end 
//两种情况
assign full_o = (queue_tail+1 == queue_head) ? 1'b0:1'b1;

endmodule
