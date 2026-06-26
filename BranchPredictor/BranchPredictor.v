/*
 * Parameterized set-associative branch predictor.
 *
 * Each entry keeps BTB target and 2-bit BHT counter under the same tag/way so
 * direction and target cannot hit different aliased branches.
 */
module BranchPredictor #(
    parameter PC_WIDTH = 32,
    parameter READ_PORTS = 4,
    parameter SET_NUM = 64,
    parameter WAY_NUM = 2,
    parameter TAG_WIDTH = 16,
    parameter TARGET_WIDTH = 32,
    parameter BHT_WIDTH = 2
) (
    input  wire clk,
    input  wire rst_n,

    input  wire [READ_PORTS-1:0] read_valid,
    input  wire [READ_PORTS*PC_WIDTH-1:0] read_pc,
    output reg  [READ_PORTS-1:0] hit,
    output reg  [READ_PORTS*TARGET_WIDTH-1:0] target,
    output reg  [READ_PORTS*BHT_WIDTH-1:0] counter,
    output wire [READ_PORTS-1:0] predict_taken,

    input  wire update_valid,
    input  wire [PC_WIDTH-1:0] update_pc,
    input  wire update_taken,
    input  wire [PC_WIDTH-1:0] update_target
);

    localparam SET_WIDTH = $clog2(SET_NUM);
    localparam WAY_WIDTH = (WAY_NUM <= 1) ? 1 : $clog2(WAY_NUM);
    localparam DEFAULT_COUNTER = {{(BHT_WIDTH-1){1'b0}}, 1'b1};

    reg valid_array [0:SET_NUM-1][0:WAY_NUM-1];
    reg [TAG_WIDTH-1:0] tag_array [0:SET_NUM-1][0:WAY_NUM-1];
    reg [TARGET_WIDTH-1:0] target_array [0:SET_NUM-1][0:WAY_NUM-1];
    reg [BHT_WIDTH-1:0] counter_array [0:SET_NUM-1][0:WAY_NUM-1];
    reg [WAY_WIDTH-1:0] victim_way [0:SET_NUM-1];

    integer reset_set;
    integer reset_way;
    integer read_lane;
    integer read_way;
    integer update_way;
    integer victim_way_int;
    integer hit_way_int;
    reg update_hit;
    reg [WAY_WIDTH-1:0] update_hit_way;
    reg [WAY_WIDTH-1:0] update_victim_way;
    reg [BHT_WIDTH-1:0] update_counter_next;

    wire [PC_WIDTH-1:0] update_pc_word = update_pc >> 2;
    wire [SET_WIDTH-1:0] update_set = update_pc_word[SET_WIDTH-1:0];
    wire [TAG_WIDTH-1:0] update_tag =
        update_pc_word[SET_WIDTH +: TAG_WIDTH];

    function [SET_WIDTH-1:0] pc_set;
        input [PC_WIDTH-1:0] pc;
        reg [PC_WIDTH-1:0] pc_word;
        begin
            pc_word = pc >> 2;
            pc_set = pc_word[SET_WIDTH-1:0];
        end
    endfunction

    function [TAG_WIDTH-1:0] pc_tag;
        input [PC_WIDTH-1:0] pc;
        reg [PC_WIDTH-1:0] pc_word;
        begin
            pc_word = pc >> 2;
            pc_tag = pc_word[SET_WIDTH +: TAG_WIDTH];
        end
    endfunction

    function [BHT_WIDTH-1:0] counter_update;
        input [BHT_WIDTH-1:0] old_counter;
        input taken;
        begin
            if (taken) begin
                counter_update = (&old_counter) ? old_counter : old_counter + {{(BHT_WIDTH-1){1'b0}}, 1'b1};
            end else begin
                counter_update = (old_counter == {BHT_WIDTH{1'b0}}) ? old_counter :
                                 old_counter - {{(BHT_WIDTH-1){1'b0}}, 1'b1};
            end
        end
    endfunction

    genvar predict_lane;
    generate
        for (predict_lane = 0; predict_lane < READ_PORTS; predict_lane = predict_lane + 1) begin : PredictTakenGenerate
            assign predict_taken[predict_lane] =
                hit[predict_lane] &
                counter[predict_lane*BHT_WIDTH + BHT_WIDTH - 1];
        end
    endgenerate

    always @(*) begin
        hit = {READ_PORTS{1'b0}};
        target = {READ_PORTS*TARGET_WIDTH{1'b0}};
        counter = {READ_PORTS{DEFAULT_COUNTER}};

        for (read_lane = 0; read_lane < READ_PORTS; read_lane = read_lane + 1) begin
            hit_way_int = 0;
            for (read_way = 0; read_way < WAY_NUM; read_way = read_way + 1) begin
                if (read_valid[read_lane] &&
                    valid_array[pc_set(read_pc[read_lane*PC_WIDTH +: PC_WIDTH])][read_way] &&
                    (tag_array[pc_set(read_pc[read_lane*PC_WIDTH +: PC_WIDTH])][read_way] ==
                     pc_tag(read_pc[read_lane*PC_WIDTH +: PC_WIDTH])) &&
                    !hit[read_lane]) begin
                    hit[read_lane] = 1'b1;
                    hit_way_int = read_way;
                end
            end

            if (hit[read_lane]) begin
                target[read_lane*TARGET_WIDTH +: TARGET_WIDTH] =
                    target_array[pc_set(read_pc[read_lane*PC_WIDTH +: PC_WIDTH])][hit_way_int];
                counter[read_lane*BHT_WIDTH +: BHT_WIDTH] =
                    counter_array[pc_set(read_pc[read_lane*PC_WIDTH +: PC_WIDTH])][hit_way_int];
            end
        end
    end

    always @(*) begin
        update_hit = 1'b0;
        update_hit_way = {WAY_WIDTH{1'b0}};
        update_victim_way = victim_way[update_set];
        update_counter_next = counter_update(DEFAULT_COUNTER, update_taken);

        for (update_way = 0; update_way < WAY_NUM; update_way = update_way + 1) begin
            if (valid_array[update_set][update_way] &&
                tag_array[update_set][update_way] == update_tag &&
                !update_hit) begin
                update_hit = 1'b1;
                update_hit_way = update_way[WAY_WIDTH-1:0];
                update_counter_next =
                    counter_update(counter_array[update_set][update_way], update_taken);
            end
        end
    end

    always @(posedge clk) begin
        if (!rst_n) begin
            for (reset_set = 0; reset_set < SET_NUM; reset_set = reset_set + 1) begin
                victim_way[reset_set] <= {WAY_WIDTH{1'b0}};
                for (reset_way = 0; reset_way < WAY_NUM; reset_way = reset_way + 1) begin
                    valid_array[reset_set][reset_way] <= 1'b0;
                    tag_array[reset_set][reset_way] <= {TAG_WIDTH{1'b0}};
                    target_array[reset_set][reset_way] <= {TARGET_WIDTH{1'b0}};
                    counter_array[reset_set][reset_way] <= DEFAULT_COUNTER;
                end
            end
        end else if (update_valid) begin
            victim_way_int = update_victim_way;
            if (update_hit) begin
                tag_array[update_set][update_hit_way] <= update_tag;
                target_array[update_set][update_hit_way] <= update_target[TARGET_WIDTH-1:0];
                counter_array[update_set][update_hit_way] <= update_counter_next;
            end else begin
                valid_array[update_set][victim_way_int] <= 1'b1;
                tag_array[update_set][victim_way_int] <= update_tag;
                target_array[update_set][victim_way_int] <= update_target[TARGET_WIDTH-1:0];
                counter_array[update_set][victim_way_int] <= update_counter_next;
                if (WAY_NUM > 1) begin
                    victim_way[update_set] <= (victim_way[update_set] == WAY_NUM - 1) ?
                                              {WAY_WIDTH{1'b0}} :
                                              victim_way[update_set] + {{(WAY_WIDTH-1){1'b0}}, 1'b1};
                end
            end
        end
    end

endmodule
