`timescale 1ns / 1ps

module d2(
    input clk,
    input rst, // Active LOW
    input [3:0] call_btn, // Active LOW buttons
    output [3:0] pending,
    output UP1, DW1, ST1,
    output UP2, DW2, ST2,

    // NEW: Floor LEDs
    output [3:0] lift1_led,
    output [3:0] lift2_led
);

// PARAMETERS
parameter MOVE_MAX = 26'd8_000_000;
parameter DOOR_MAX = 26'd16_000_000;

// INPUT CONDITIONING
wire [3:0] call = ~call_btn;
wire rst_active = ~rst;

// DISTANCE FUNCTION

function [1:0] dist;
    input [1:0] a;
    input [1:0] b;
    begin
        dist = (a >= b) ? (a - b) : (b - a);
    end
endfunction

// REGISTERS
reg [3:0] req, r1, r2;
reg [1:0] cf1, cf2;
reg dir1, dir2;
reg dwell1, dwell2;

// DISPATCHER
integer i;
reg [3:0] to_r1, to_r2;

always @(*) begin
    to_r1 = 4'b0;
    to_r2 = 4'b0;
    for (i = 0; i < 4; i = i + 1) begin
        if (req[i]) begin
            if (dist(cf1, i[1:0]) < dist(cf2, i[1:0]))
            to_r1[i] = 1'b1;
            else if (dist(cf1, i[1:0]) > dist(cf2, i[1:0]))
            to_r2[i] = 1'b1;
            else begin
                if (i < 2) to_r1[i] = 1'b1;
                else to_r2[i] = 1'b1;
            end
        end
    end
end

// SERVED SIGNALS
reg [25:0] door_cnt1, door_cnt2;
wire [3:0] served1 = (dwell1 && (door_cnt1 == DOOR_MAX - 1)) ? (4'b0001 << cf1) : 4'b0;
wire [3:0] served2 = (dwell2 && (door_cnt2 == DOOR_MAX - 1)) ? (4'b0001 << cf2) : 4'b0;

// REQUEST LOGIC

always @(posedge clk) begin
    if (rst_active) begin
        req <= 0;
        r1 <= 0;
        r2 <= 0;
    end else begin
        req <= (req | (call & ~r1 & ~r2)) & ~to_r1 & ~to_r2;
        r1 <= (r1 | to_r1) & ~served1;
        r2 <= (r2 | to_r2) & ~served2;
    end
end

// ABOVE / BELOW
wire r1_above = (cf1 < 3) ? |(r1 >> (cf1 + 1)) : 1'b0;
wire r1_below = (cf1 > 0) ? |(r1 & ((4'b0001 << cf1) - 1)) : 1'b0;
wire r2_above = (cf2 < 3) ? |(r2 >> (cf2 + 1)) : 1'b0;
wire r2_below = (cf2 > 0) ? |(r2 & ((4'b0001 << cf2) - 1)) : 1'b0;

// LIFT 1 CONTROL
reg [25:0] move_cnt1;
reg move_tick1;

always @(posedge clk) begin
    if (rst_active)
    dir1 <= 1;
    else if (!dwell1) begin
        if ( dir1 && !r1_above && r1_below) dir1 <= 0;
        else if (!dir1 && !r1_below && r1_above) dir1 <= 1;
    end
end

// LIFT 1 CONTROL

always @(posedge clk) begin
    if (rst_active || dwell1 || r1[cf1] || (r1 == 0)) begin
        move_cnt1 <= 0;
        move_tick1 <= 0;
    end else if (move_cnt1 == MOVE_MAX - 1) begin
        move_cnt1 <= 0;
        move_tick1 <= 1;
    end else begin
        move_cnt1 <= move_cnt1 + 1;
        move_tick1 <= 0;
    end
end

always @(posedge clk) begin
    if (rst_active) begin
        cf1 <= 0;
        dwell1 <= 0;
        door_cnt1 <= 0;
    end else if (dwell1) begin
        if (door_cnt1 == DOOR_MAX - 1) begin
            dwell1 <= 0;
            door_cnt1 <= 0;
        end else begin
            door_cnt1 <= door_cnt1 + 1;
        end
    end else if (r1[cf1]) begin
        dwell1 <= 1;
    end else if (move_tick1) begin
        if ( dir1 && r1_above && cf1 < 3) cf1 <= cf1 + 1;
        else if (!dir1 && r1_below && cf1 > 0) cf1 <= cf1 - 1;
    end
end

// LIFT 2 CONTROL
reg [25:0] move_cnt2;
reg move_tick2;

always @(posedge clk) begin
    if (rst_active)
    dir2 <= 1;
    else if (!dwell2) begin
        if ( dir2 && !r2_above && r2_below) dir2 <= 0;
        else if (!dir2 && !r2_below && r2_above) dir2 <= 1;
    end
end

always @(posedge clk) begin
    if (rst_active || dwell2 || r2[cf2] || (r2 == 0)) begin
        move_cnt2 <= 0;
        move_tick2 <= 0;
    end else if (move_cnt2 == MOVE_MAX - 1) begin
        move_cnt2 <= 0;
        move_tick2 <= 1;
    end else begin
        move_cnt2 <= move_cnt2 + 1;
        move_tick2 <= 0;
    end
end

always @(posedge clk) begin
    if (rst_active) begin
        cf2 <= 0;
        dwell2 <= 0;
        door_cnt2 <= 0;
    end else if (dwell2) begin
        if (door_cnt2 == DOOR_MAX - 1) begin
            dwell2 <= 0;
            door_cnt2 <= 0;
        end else begin
            door_cnt2 <= door_cnt2 + 1;
        end
    end else if (r2[cf2]) begin
        dwell2 <= 1;
    end else if (move_tick2) begin
        if ( dir2 && r2_above && cf2 < 3) cf2 <= cf2 + 1;
        else if (!dir2 && r2_below && cf2 > 0) cf2 <= cf2 - 1;
    end
end

// OUTPUTS
assign UP1 = !dwell1 && dir1 && r1_above;
assign DW1 = !dwell1 && !dir1 && r1_below;
assign ST1 = dwell1;
assign UP2 = !dwell2 && dir2 && r2_above;
assign DW2 = !dwell2 && !dir2 && r2_below;
assign ST2 = dwell2;
assign pending = req | r1 | r2;

// FLOOR LED OUTPUTS (NEW)
assign lift1_led = (4'b0001 << cf1);
assign lift2_led = (4'b0001 << cf2);

endmodule
