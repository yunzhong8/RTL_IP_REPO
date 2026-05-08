 //功能：这是一个支持N读M写的寄存器堆，支持写优先,如果多个写端口写入同一个地址，则采用序号最大的写入
 //读写出现相关的时候，则采用比自己小的序号的最大的写端口作为读出值
 //这个使用同一个组的指令访问同一个寄存器堆，因为同一个组的指令会出现RAW相关，所以要检查该读的端口之前的W端口是否存在相关，相关则返回出去
 //RAW相关只会存在自己之前的写请求
 /*
 
 Reg_FileRnWm#(
      parameter RegsNum=32,
      parameter RegDataLen=32,
      parameter RegReadPortNum=4,
      parameter RegWritePortNum=2
)Reg_FileRnWm_item(
               .rst_n(),
               .clk(),
               //输入
               
               .read_ibus(),
               .write_ibus(),
               
               .to_diff_obus(),
               .read_obus()    
                   
);
 
 */
module Reg_FileRnWmSameGroup#(
      parameter RegsNum=32,
      parameter RegDataLen=32,
      parameter RegReadPortNum=4,
      parameter RegWritePortNum=2
)(
               rst_n,
               clk,
               //输入
               
               read_ibus,
               write_ibus,
               
               to_diff_obus,
               read_obus    
                   
);

 
 
 /***************************************parameter define(常量定义)**************************************/
 parameter RegsAddrLen = $clog2(RegsNum);
 parameter RstEnable = 1'b0;
 parameter WriteEnable = 1'b1;
 parameter ReadEnable =1'b1;
 parameter ZeroAddr = {RegsAddrLen{1'b0}};
 parameter ZeroData = {RegDataLen{1'b0}};

 parameter RegsReadIbusLen = (1+RegsAddrLen)*RegReadPortNum;
 parameter RegsWriteBusLen = (1+RegsAddrLen+RegDataLen)*RegWritePortNum;
 parameter RegsReadObusLen = RegDataLen*RegReadPortNum;
 parameter RegsToDiffBusLen = RegDataLen*RegsNum;

 integer int_wi,int_ri,int_i;
 genvar ri,wi,gen_i;
 /***************************************input variable define(输入变量定义)**************************************/
   input wire                           rst_n;
   input wire                           clk;
   input wire  [RegsReadIbusLen-1:0] read_ibus;
   input wire  [RegsWriteBusLen-1:0] write_ibus;
               
   output wire    [RegsToDiffBusLen-1:0]   to_diff_obus;

   output wire [RegsReadObusLen-1:0] read_obus    ;
        

     wire [RegReadPortNum-1:0]            i_re;
     wire [RegsAddrLen*RegReadPortNum-1:0]     i_raddrs;
     wire  [RegDataLen*RegReadPortNum-1:0]      o_rdatas;

      wire [RegWritePortNum-1:0]  i_we;
      wire [RegsAddrLen*RegWritePortNum-1:0]  i_waddrs;
      wire  [RegDataLen*RegWritePortNum-1:0]  i_wdatas;

      
/***************************************output variable define(输出变量定义)**************************************/
//输出     
       

/***************************************inner variable define(内部变量定义)**************************************/
//存储器组变量定义
	reg[RegDataLen-1:0]Regs[0:RegsNum-1];
	
     wire [RegReadPortNum-1:0]            re;
     wire [RegsAddrLen-1:0]     raddrs[RegReadPortNum-1:0];
     reg  [RegDataLen-1:0]      rdatas[RegReadPortNum-1:0];

      wire [RegWritePortNum-1:0]  we;
      wire [RegsAddrLen-1:0]  waddrs[RegWritePortNum-1:0];
      wire  [RegDataLen-1:0]  wdatas[RegWritePortNum-1:0];

      wire  [RegReadPortNum-1:0]r_w_relate_matrix [RegWritePortNum-1:0];
      wire  [RegReadPortNum-1:0]r_w_realte_vector;


/****************************************input decode(输入解码)***************************************/
assign {i_re,i_raddrs} = read_ibus;
assign {i_we,i_waddrs,i_wdatas} = write_ibus;
/****************************************output code(输出解码)***************************************/
generate
      for(wi=0;wi<RegWritePortNum;wi=wi+1)begin
            assign o_rdatas[(wi+1)*RegDataLen-1:wi*RegDataLen]=rdatas[wi];
      end
endgenerate
assign read_obus = o_rdatas;
/*******************************complete logical function (逻辑功能实现)*******************************/
generate 
      for(wi=0;wi<RegWritePortNum;wi=wi+1)begin
           assign we[wi]=i_we[wi]&(waddrs[wi]!=ZeroAddr);
           assign waddrs[wi] = i_waddrs[(wi+1)*RegsAddrLen-1:wi*RegsAddrLen];
           assign wdatas[wi] = i_wdatas[(wi+1)*RegDataLen-1:wi*RegDataLen];
      end
endgenerate
generate 
      for(ri=0;ri<RegReadPortNum;ri=ri+1)begin
           assign raddrs[ri] = i_raddrs[(ri+1)*RegsAddrLen-1:ri*RegsAddrLen];
      end
endgenerate
//两个读端口和一个写端口是一组的，读端口只会和比自己小写端口的写地址检查相关性，所以使用wi<ri/2来进行控制
//计算读端口和所有比自己小的写端口的的相关性，1表示相关
generate
      for(ri=0;ri<RegReadPortNum;ri=ri+1 )begin
            for(wi=0;wi<RegWritePortNum;wi=wi+1)begin
                   assign r_w_relate_matrix[ri][wi]=re[ri]&we[wi]&(raddrs[ri]==waddrs[wi])& (wi < ri / 2)?1'b1:1'b0;
            end
           
      end
endgenerate

//计算读端口i和比自己序号小的写端口是否存在相关，1表示该读端口和前面的某个写端口相关
generate
      for(ri=0;ri<RegReadPortNum;ri=ri+1 )begin
            assign r_w_realte_vector[ri] = |r_w_relate_matrix[ri];
           
      end
endgenerate

 always @(posedge clk) begin
        if(rst_n==RstEnable)begin
            for(int_i=0;int_i<RegsNum;int_i=int_i+1)begin
                  Regs[int_i] = ZeroData;
            end
        end else begin//系统正常执行
            //写端口存在相关，则选择序号最大的写端口的数据写入
            for(int_wi =0;int_wi <RegWritePortNum;int_wi=int_wi+1)begin
                  Regs[waddrs[int_wi]] <= wdatas[int_wi];
            end
         end
    end
 
 //$$$$$$$$$$$$$$$（端口读操作模块）$$0$$$$$$$$$$$$$$$$// 
 generate
      for(ri =0;ri<RegReadPortNum;ri=ri+1)begin:read_handle
            always @(*)begin
            if(rst_n == RstEnable)begin//复位
                  rdatas[ri] = ZeroData;
            end else if(raddrs[ri]==ZeroAddr) begin//如果读入的是$0寄存器
                  rdatas[ri] =ZeroData;       
            end else if(|r_w_realte_vector)begin
                  for(int_wi=0;int_wi<RegWritePortNum;int_wi=wi+1)begin
                        if(r_w_relate_matrix[ri][int_wi])begin
                               rdatas[ri]=wdatas[int_wi];
                        end
                        
                  end
            end else begin //读
                  rdatas[ri] =Regs[raddrs[ri]];
            end               
      end  
 end
 endgenerate
 

 generate
    for (gen_i = 0; gen_i < RegsNum; gen_i = gen_i + 1) begin : DIFF_BUS
        assign to_diff_obus[gen_i*RegDataLen +: RegDataLen] = Regs[gen_i];
    end
endgenerate

endmodule
 

