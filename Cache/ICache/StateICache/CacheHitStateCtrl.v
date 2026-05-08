/*
*作者：zzq
*创建时间：2025-01-27
*email:3486829357@qq.com
*github:yunzhong8
*输入：
*输出：
*模块功能：
* 这里实现的是一个cache命中时候的状态机控制的Cache
  *对miss处理状态机的结果返回定义：要求返回数据和finishi信号，而且这个数据最好是从一个寄存器出来的，中间不要进过组合逻辑，因为这个还要传给cpu，经过太多组合逻辑关于太慢的
关于和CPU的握手:如果cpu接收数据没有ready的话，Cache状态机会卡住知道CPU将数据接收完成
*/
/*************\
bug:
\*************/
/*
CacheHitStateCtrl  #(
    parameter XLen=32,
    parameter CacheLineDepth = 256,
    parameter CacheLineDataLen=128,
    parameter CacheWayNum=2
 )CacheHitStateCtrl_Item(
    .clk      (),
    .rst_n    (),

    //CPU交互信号
    .i_re     (),
    .i_offset ()           ,//pc[3:0]
    .i_index  ()           ,//pc[11:4]
    .i_tag    ()           ,//p_pc[31:12]
    .o_addr_ok ()           ,//输出已经接收地址ok

    //CPU数据握手信号
    .o_rdata_ok ()   ,//输出数据准备好啦
    .o_rdata    (),//输出查找到的数据

    //cache表查找接口
    .o_cache_re     (),
    .o_cache_raddr  (),
    .i_cache_rtags  (),
    .i_cache_rvalids (),
    .i_cache_rdatas (),

    //触发未命中的状态机接口
    .o_is_miss         (),//输出是否命中的信号
    .i_handled_miss    (), //表示处理好miss了
    .i_miss_return_data()

       
);

*/
//`include xxx.h
module CacheHitStateCtrl  #(
    parameter XLen=32,
    parameter CacheLineDepth = 256,
    parameter CacheLineDataLen=128,
    parameter CacheWayNum=2
 )(
    clk      ,
    rst_n    ,

    //CPU交互信号
    i_re,
    i_offset            ,//pc[3:0]
    i_index             ,//pc[11:4]
    i_tag               ,//p_pc[31:12]
    o_addr_ok            ,//输出已经接收地址ok

    //CPU数据握手信号
    o_rdata_ok    ,//输出数据准备好啦
    o_rdata,//输出查找到的数据
    i_access_cache_rdata_ready,

    //cache表查找接口
    o_cache_re,
    o_cache_raddr,
    i_cache_rtags,
    i_cache_rvalids,
    i_cache_rdatas,

    //触发未命中的状态机接口
    i_not_hit_ready,
    o_is_miss,//输出是否命中的信号
    o_miss_addr,
    i_handled_miss, //表示处理好miss了
    i_miss_return_data
    
       
);

/***************************************parameter define(常量定义)**************************************/
  localparam StateValueLen      = 4; 
  localparam ERROR              = 4'b0000;
  localparam RIDLE              = 4'b0001;//0 Cache查找状态机是空闲的，动作是：保存访问地址  状态切换：接受到了读请求则切换到下一个状态
  //localparam READ               = 2'b01;//1 查找CacheTable，动作是：查找cacheTable，然后将数据保存的寄存器中 状态切换:完成一个时钟周期访问cacheTable切换到下一个状态
  localparam LOOKUP             = 4'b0010;//2 比较读出数据是否命中，动作：检查是不是命中，命中返回数据给CPU， 状态转移：命中则转移到空闲态，没有命中则进入等待处理未命中状态
  localparam HANDLE_NO_HIT      = 4'b0100;//3 等待处理not_hit的状态机完成任务
  localparam WAIT_CPU_ACCEPT    = 4'b1000;


  localparam CacheIndexLen = $clog2(CacheLineDepth);
  localparam OffsetLen = $clog2(CacheLineDataLen/8);
  localparam TagLen = XLen-CacheIndexLen-OffsetLen;
  localparam WayIdLen = $clog2(CacheWayNum);

  localparam ZeroWord = {CacheLineDataLen{1'b0}};

/***************************************input variable define(输入变量定义)**************************************/
    input  wire  clk      ;
    input  wire  rst_n    ;

    //CPU交互信号
    input  wire                i_re;
    input  wire [OffsetLen-1:0]     i_offset            ;//pc[3:0]
    input  wire [CacheIndexLen-1:0]      i_index        ;//pc[11:4]
    input  wire [TagLen-1:0]        i_tag               ;//p_pc[31:12]
    output wire                         o_addr_ok       ;//输出已经接收地址ok

    //CPU数据握手信号
    output wire                         o_rdata_ok    ;//输出数据准备好啦
    output wire      [CacheLineDataLen-1:0]  o_rdata;//输出查找到的数据
    input  wire i_access_cache_rdata_ready;//外部CPU不一定能接收我这个data


    //cache表查找接口
    output wire o_cache_re;
    output wire [CacheIndexLen-1:0]o_cache_raddr;
    input  wire [TagLen*CacheWayNum-1:0]i_cache_rtags;
    input  wire [CacheWayNum-1:0]i_cache_rvalids;
    input  wire [CacheLineDataLen*CacheWayNum-1:0]i_cache_rdatas;

    //触发未命中的状态机接口
    input  wire                         i_not_hit_ready;
    output wire                         o_is_miss;//输出是否命中的信号
    output wire  [XLen-1:0]             o_miss_addr;
    input  wire                         i_handled_miss; //表示处理好miss了
    input  wire   [CacheLineDataLen-1:0]    i_miss_return_data;
/***************************************output variable define(输出变量定义)**************************************/


/***************************************inner variable define(内部变量定义)**************************************/
wire  [CacheLineDataLen-1:0] cache_rdatas[CacheWayNum-1:0];
wire  [TagLen-1:0]cache_rtags[CacheWayNum-1:0];

reg   [StateValueLen-1:0] r_cs;//cs表示当前状态
reg   [StateValueLen-1:0] r_ns;//表示下一个状态

//记录当前态的next状态
wire [StateValueLen-1:0] cs_eq_ridle_ns,cs_eq_lookup_ns,cs_eq_handle_no_hit_ns,cs_eq_wait_cpu_accept_ns;
//记录当前是状态
wire cs_eq_ridle,cs_eq_lookup,cs_eq_handle_no_hit,cs_eq_wait_cpu_accept;

wire [CacheIndexLen-1:0]index;   //表示正在Cache访问的指令的index
wire [OffsetLen-1:0]offset; //表示正在Cache访问的指令的offset
wire [TagLen-1:0]tag;
//保存index和offset的写使能信号
wire offset_index_reg_we;

//缓存回填数据
wire save_return_data_en;
wire [CacheLineDataLen-1:0]wait_return_data,return_data;

//保存命中的wayid
wire [WayIdLen-1:0]hit_way_id;
wire cache_hit;//记录cache是否命中

wire cache_can_accept_read;//表示cache可接受读

//cache访问数据准备好有两种可能：1.cache_hit,2.cache_handled_miss
wire cache_hit_data_ok,cache_hanled_miss_data_ok;
/****************************************input decode(输入解码)***************************************/
genvar i;
generate
    for(i=0;i<CacheWayNum;i=i+1)begin:transform_dia
        assign cache_rdatas[i] = i_cache_rdatas[CacheLineDataLen*(i+1)-1:CacheLineDataLen*i];
        assign cache_rtags[i]  = i_cache_rtags[TagLen*(i+1)-1:TagLen*i];
    end
endgenerate

/****************************************output code(输出解码)***************************************/

/*******************************complete logical function (逻辑功能实现)*******************************/
//计算当前是什么状态
assign cs_eq_ridle           = r_cs==RIDLE;
assign cs_eq_lookup          = r_cs==LOOKUP;
assign cs_eq_handle_no_hit   = r_cs== HANDLE_NO_HIT;
assign cs_eq_wait_cpu_accept = r_cs == WAIT_CPU_ACCEPT;  

//计算next 状态
always @(*)begin
    case(r_cs)
        RIDLE:begin
            r_ns = i_re ? LOOKUP:RIDLE;
        end
        LOOKUP:begin
            if(cache_hit)begin
                r_ns = i_access_cache_rdata_ready ? (i_re?LOOKUP:RIDLE) : WAIT_CPU_ACCEPT;
            end else if(i_not_hit_ready)begin
                r_ns = HANDLE_NO_HIT;
            end else begin
                r_ns = LOOKUP;
            end
        end
        HANDLE_NO_HIT:begin
            if(i_handled_miss)begin
                r_ns = i_access_cache_rdata_ready ? RIDLE : WAIT_CPU_ACCEPT;
            end else begin
                r_ns = HANDLE_NO_HIT;
            end
        end
        WAIT_CPU_ACCEPT:begin
            r_ns = i_access_cache_rdata_ready ? RIDLE : WAIT_CPU_ACCEPT;
        end
        default:begin
            r_ns = RIDLE;
        end
    endcase
end

//主状态转移
    always @(posedge clk)begin
       if(~rst_n)begin
           r_cs <= RIDLE;
       end else begin
           r_cs <= r_ns;
       end
    end    

//****************在输出信号在不同状态下的行为（状态动作）*****************//  


//有1.当前来了空闲态
//2.当前是lookup状态并且命中
assign cache_can_accept_read = cs_eq_ridle  ||(cs_eq_lookup&cache_hit&i_access_cache_rdata_ready);

//保存外部传入的offset,index
//只有cache接受访问才暂存当前访问的指令的offset和index
assign offset_index_reg_we = cache_can_accept_read;
Reg #(XLen) OffsetIndexReg(
    .clk    (clk)    ,
    .rst_n  (rst_n)  ,
    .init_data(0),
    .en     (offset_index_reg_we),
    .din    ({i_tag,i_index,i_offset})   ,
    .dout   ({tag,index,offset}) 
);

assign save_return_data_en = (cs_eq_lookup&cache_hit&~i_access_cache_rdata_ready)|
                                    (cs_eq_handle_no_hit&i_handled_miss&~i_access_cache_rdata_ready);
assign wait_return_data = (cs_eq_lookup&cache_hit&~i_access_cache_rdata_ready) ? cache_rdatas[hit_way_id] : i_miss_return_data;
Reg #(CacheLineDataLen) ReturnDataReg(
    .clk    (clk)    ,
    .rst_n  (rst_n)  ,
    .init_data(ZeroWord),
    .en     (save_return_data_en),
    .din    (wait_return_data)   ,
    .dout   (return_data) 
);




//只有cache接受访问，cpu发过来的地址才能被接收成功则返回addr_ok
assign o_addr_ok = cache_can_accept_read&i_re ;

//检查是否命中
CacheHitCheck  #(
 CacheWayNum,TagLen
 )CacheHitCheckItem(
    .i_tag(tag),
    .i_cache_tags(i_cache_rtags),
    .i_valids(i_cache_rvalids),

    .o_hit_way(hit_way_id),
    .o_hit(cache_hit)   
);


assign cache_hit_data_ok         = cs_eq_lookup & cache_hit;
assign cache_hanled_miss_data_ok = cs_eq_handle_no_hit&i_handled_miss;
assign o_rdata_ok = cache_hanled_miss_data_ok|cache_hit_data_ok|cs_eq_wait_cpu_accept;

//这个是一个通用设计，所设计直接能返回指定offset的位置数据，太难了，这里选择直接返回一个cacheline，如何截取代码自己进行
assign o_rdata = cs_eq_wait_cpu_accept ? return_data:(
                                            cache_hit_data_ok ? cache_rdatas[hit_way_id] :(
                                                                 cache_hanled_miss_data_ok ? i_miss_return_data :ZeroWord
                                                               )
                                        ) ; 
            

assign o_is_miss = cs_eq_lookup & ~cache_hit & i_not_hit_ready;//
assign o_miss_addr = {tag,index,offset};
    
endmodule
