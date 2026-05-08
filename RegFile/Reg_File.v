/*功能：寄存器组，可以实现两个端口同时读，一个端口写，
1. 读写同时进行，读出的数据将是待写入的数据（即写优先）
2. 读是当前时钟周期发出地址则当前时钟周期会返回对应地址的数据
3. 初始化后是全0
4. 实现0号寄存器是无法写入的
5. 复位采用低电平复位，写和读都是高电平有效，写寄存器是上升边沿出发
*/
module Reg_File#(
    parameter RegsDataLen=32,
    parameter RegsNum=32
)(
input wire                          rst_n,
input wire                          clk,
//输入
    //读端口1 
        input  wire                          i_re1           , //1号端口读使能信号 
        input  wire [$clog2(RegsNum)-1:0]    i_raddr1        ,// 1号端口读地址 
    //读端口2
        input  wire                          i_re2           , //2号端口读使能信号 
        input  wire [$clog2(RegsNum)-1:0]        i_raddr2       ,// 2号端口读地址 
    //写端口 
        input  wire                         i_we           ,//写使能信号
        input  wire [$clog2(RegsNum)-1:0]   i_waddr         , //写地址
        input  wire [RegsDataLen-1:0]       i_wdata         ,//写数据
    
//输出
        output wire [RegsDataLen-1:0]        o_rdata1       , // 1号端口读数据 
        output wire [RegsDataLen-1:0]        o_rdata2         // 2号端口读数据 
    );

 //*******************************************Define Inner Variable（定义内部变量）***********************************************//
	//存储器组变量定义
	reg[RegsDataLen-1:0]Regs[0:RegsNum-1];
	integer i;	
	
    localparam RstEnable   = 1'b0;
    localparam WriteEnable = 1'b1;
    localparam ReadEnable  = 1'b1;
    localparam RegsAddrLen = $clog2(RegsNum);
    localparam ZeroWord    = {RegsDataLen{1'b0}};
    
//    localparam ZeroWord    = 0;//RegsDataLen'd0;
    
    wire write_relate_read1,write_relate_read2,we_valid;
    reg [RegsDataLen-1:0] rdata2,rdata1;
 //*******************************************loginc Implementation（程序逻辑实现）***********************************************//
 assign write_relate_read1 = (i_raddr1==i_waddr)&&(i_we== WriteEnable)&&(i_re1 == ReadEnable);
 assign write_relate_read2 = (i_raddr2==i_waddr)&&(i_we== WriteEnable)&&(i_re2 == ReadEnable);
 assign we_valid = (i_we==  WriteEnable )&& ( i_waddr != 0);
 
 //写操作 
 always @(posedge clk) begin
        if(rst_n == RstEnable)begin
            for(i=0;i<RegsNum;i=i+1) Regs[i] = ZeroWord;
        end else begin//系统正常执行
                if( we_valid )begin//如果写入信号有效且写入的不是$0寄存器
                        Regs[i_waddr] <= i_wdata;
                end 
        end  
  end

 //端口1读操作 	
 always @(*)begin
        if(rst_n == RstEnable)begin//复位
            rdata1<= ZeroWord;
        end else if( i_raddr1== 0) begin//如果读入的是$0寄存器
            rdata1<= ZeroWord;       
        end else  if(  write_relate_read1  )begin //如果写有效，读有效，则读出数据是待写入口的数据
            rdata1<=i_wdata;
        end else begin //读
            rdata1<=Regs[i_raddr1];
        end                 
 end
  
 //端口2读操作 
 always @(*)begin
        if(rst_n == RstEnable )begin//复位
            rdata2<= ZeroWord; 
       end else  if( i_raddr2== 0)begin//如果读入的是$0寄存器
            rdata2<= ZeroWord;
       end else  if(write_relate_read2)begin//如果写有效，读有效，则读出数据是待写入口的数据
            rdata2<=i_wdata;
       end else begin //读
            rdata2<=Regs[i_raddr2];
       end
 end
 assign o_rdata1 = i_re1 ? rdata1 : ZeroWord;
 assign o_rdata2 = i_re2 ? rdata2 : ZeroWord;
 
endmodule
