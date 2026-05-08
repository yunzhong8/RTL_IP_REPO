/*
*作者：zzq
*创建时间：2025-01-27
*email:3486829357@qq.com
*github:yunzhong8
*输入：
*输出：
*模块功能：
* // Instantiation example:
// mor1kx_dcache_lru
//  (.WAY_NUM(4))
// u_lru(.i_current_age_vector  (i_current_age_vector_history[((WAY_NUM*(WAY_NUM-1))>>1)-1:0])),
//       .o_update_age_vector   (o_update_age_vectord_history[((WAY_NUM*(WAY_NUM-1))>>1)-1:0])),
//       .i_i_access   (i_access[WAY_NUM-1:0]),
//       .o_o_lru_pre_oldest  (o_lru_pre_oldest[WAY_NUM-1:0]),
//       .o_o_lru_post_oldest (o_lru_post_oldest[WAY_NUM-1:0]));

*/
/*************\
bug:时间的东南
\*************/
//`include xxx.h
module Lru  #(
    parameter WAY_NUM=2
 )(
    // Outputs
   o_update_age_vector, o_lru_pre_oldest, o_lru_post_oldest,
   // Inputs
   i_current_age_vector , i_access
       
);
/***************************************parameter define(常量定义)**************************************/
 // 年龄矩阵的有效信息位宽 需要bit数目：WAY_NUM*( WAY_NUM-1) >> 1  -->  wayNum*wayNum/2-wayNum
 //除2：是因为只保存上三角，-wayNum是因为不保存上三角的主对角线
   localparam AGE_MESSAGE_WIDTH =  WAY_NUM*( WAY_NUM-1) >> 1;
   
   integer              i, j;
   integer             row,col;
   integer              offset;
/***************************************input variable define(输入变量定义)**************************************/
   input [AGE_MESSAGE_WIDTH-1:0]        i_current_age_vector;//当前保存年龄信息的向量信息
   input [WAY_NUM-1:0]      i_access;//对n个way访问的one-hot，如果访问i则i_access[i]=1;
   
/***************************************output variable define(输出变量定义)**************************************/

output reg [AGE_MESSAGE_WIDTH-1:0]   o_update_age_vector;
output reg [WAY_NUM-1:0] o_lru_pre_oldest;
output reg [WAY_NUM-1:0] o_lru_post_oldest;//年龄矩阵更新后，使用one-hot形式表示出最old的，if i是最old则o_lru_post_oldest[i]=1,

/***************************************inner variable define(内部变量定义)**************************************/
  reg [WAY_NUM-1:0]        age_matrix [0:WAY_NUM-1];
/****************************************input decode(输入解码)***************************************/


/****************************************output code(输出解码)***************************************/

/*******************************complete logical function (逻辑功能实现)*******************************/

//将age向量转换成age矩阵
   always @(*) begin : comb
      // The offset is used to transfer the flat history vector into
      // the upper half of the
      offset = 0;

      // 1. Fill the matrix (age_matrix) with the values. The entry (i,i) is
      //    statically one.
      for (row = 0; row < WAY_NUM; row = row + 1) begin
         age_matrix[row][row] = 1'b1;//这段代码保证了年龄矩阵不用初始化为特殊值就可以实现年龄矩阵的结构，年龄的矩阵的的寄存器堆完全可以初始化为0

         for (col = row + 1; col < WAY_NUM; col = col + 1) begin
            age_matrix[row][col] = i_current_age_vector[offset+col-row-1];
         end
         for (col= 0; col < row; col = col + 1) begin
            age_matrix[row][col] = !age_matrix[col][row];
         end

         offset = offset + WAY_NUM - row - 1;
      end 

      
     //获取更新前的最old的one_hot,o_lru_pre_oldest[i]==1，则i就是最old
      for (row = 0; row < WAY_NUM; row = row + 1) begin
         o_lru_pre_oldest[row] = &age_matrix[row];
      end

      //根据访问，然后更新年龄矩阵
      for (row = 0; row < WAY_NUM; row = row + 1) begin
         if (i_access[row]) begin
            for (col = 0; col < WAY_NUM; col = col + 1) begin
               if (row != col) begin
                  age_matrix[row][col] = 1'b0;
               end
            end
            for (col = 0; col < WAY_NUM; col = col + 1) begin
               if (row != col) begin
                  age_matrix[col][row] = 1'b1;
               end
            end
         end
      end 

      //年龄信息的更新信息
      offset = 0;
      for (row = 0; row < WAY_NUM; row = row + 1) begin
         for (col = row + 1; col < WAY_NUM; col = col + 1) begin
            o_update_age_vector[offset+col-row-1] = age_matrix[row][col];
         end
         offset = offset + WAY_NUM - col - 1;
      end

      //更新完年龄矩阵后选择出old的信息
      for (row = 0; row < WAY_NUM; row = row + 1) begin
         o_lru_post_oldest[row] = &age_matrix[row];
      end

   end

/*---------------Formal Checking----------------*/

`ifdef FORMAL

   always @(*) begin
      assert (WAY_NUM > 1);
`ifdef LRU
      assume ($onehot0(i_access));
`endif
      assert ($onehot(o_lru_pre_oldest));
      assert ($onehot(o_lru_post_oldest));
   end

`endif




     
    
endmodule
