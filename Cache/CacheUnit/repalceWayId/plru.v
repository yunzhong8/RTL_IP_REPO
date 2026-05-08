/*
*作者：zzq
*创建时间：2025-01-27
*email:3486829357@qq.com
*github:yunzhong8
*输入：
*输出：
*模块功能：
* 
*/
/*************\
bug:
\*************/
//`include xxx.h
module plru #(
    parameter MessageLen=3,
    parameter WayNum=4
 )(
    input  wire  clk      ,
    input  wire  rst_n    ,

    input  wire [$clog2(WayNum)-1:0] i_access_way_id,
    input  wire [MessageLen-1:0] i_message,
    output  reg [MessageLen-1:0] o_update_message,

    
    output wire [$clog2(WayNum)-1:0] o_repalce_way_id
       
);

/***************************************input variable define(输入变量定义)**************************************/

/***************************************output variable define(输出变量定义)**************************************/

/***************************************para//meter define(常量定义)**************************************/
// genvar i;
integer i,father_tree_point, left_tree_point,right_tree_point;
/***************************************inner variable define(内部变量定义)**************************************/
reg [$clog2(WayNum)-1:0] most_old_way_id;
/****************************************input decode(输入解码)***************************************/

/****************************************output code(输出解码)***************************************/

/*******************************complete logical function (逻辑功能实现)*******************************/

//获取最older的way的id
always @(*) begin
    most_old_way_id[0] = i_message[0];  // Set the first value directly

    for (i = 0; i < WayNum; i = i + 1) begin
        father_tree_point = 2 * i;
        left_tree_point   = 2 * i + 1;
        right_tree_point  = 2 * i + 2;

        // Assign most_old_way_id based on tree structure
        if (i_message[father_tree_point]) begin
            most_old_way_id[i + 1] = i_message[left_tree_point];
        end else begin
            most_old_way_id[i + 1] = i_message[right_tree_point];
        end
    end
end

assign o_repalce_way_id = most_old_way_id;



//更新信息
//将指向要访问的way的路径上的节点赋值成way_id的相反值,其余值保持不变，因为i_access_way_id的i_access_way_id[i]==1表示要访问的节点在右子树上
//二叉树上的节点表示含义是：plru_message[i]==1，表示要替换的节点在右子树上。所以i_access_way_id和plru_message表示二叉树节点含义正好相反
//数组表示的二叉树，根节点是在最低位的，即plur_message[0]表示二叉树的根节点，而i_access_way_id[WayNum-1]才表示对应二叉树的根。
always @(*) begin
    o_update_message[0] = i_message[0];  // Set the first value directly
    o_update_message[0] = ~i_access_way_id[WayNum-1];//i_access_way_id中映射为二叉树的根节点的bit是i_access_way_id[WayNum-1]
    for (i = 0; i < WayNum-1; i = i + 1) begin//i< WayNum-1是因为，是需要使用WayNum-1个父节点信息去更新子节点，因为；最后一个父节点不使用
        left_tree_point   = 2 * i + 1;//第i个父节点对应的左子节点的索引，i_access_way[WayNum-1]为第0个父节点
        right_tree_point  = 2 * i + 2;

        //根据第i父节点的信息跟新子节点,i_access_way_id[WayNum-1-i]表示第i个父节点，其中第0个父节点就是整个二叉树的根节点
        //如果父节点的值是1，表示要访问的节点在右子树上，所有将二叉树右子树的值赋值成对应i_access_way_id位置上的bit值的相反数
        if (i_access_way_id[WayNum-1-i]) begin 
            o_update_message[right_tree_point] = ~i_access_way_id[WayNum-1-i-1];//
        end else begin
            o_update_message[right_tree_point] = i_message[right_tree_point];
        end

        if (i_access_way_id[WayNum-i]) begin
            o_update_message[left_tree_point] = ~i_access_way_id[WayNum-1-i-1];
        end else begin
            o_update_message[left_tree_point] = i_message[left_tree_point];
        end
    end
end   
    
endmodule
