`timescale 1ns / 1ps

module atry(
    input wire clk,
    input wire rst_n,
    input wire btn_G,
    input wire btn_1,
    input wire btn_2,
    input wire btn_3,
    output wire UP,
    output wire DW,
    output wire ST,
    output wire lamp_G,
    output wire lamp_1,
    output wire lamp_2,
    output wire lamp_3,
    output wire LD0,
    output wire LD1,
    output wire LD2,
    output wire LD3
);

// ---- Timing ----
parameter [27:0] MOVE_TICKS = 28'd8_000_000; // 1 second at 8MHz
parameter [27:0] DOOR_TICKS = 28'd16_000_000; // 2 seconds at 8MHz
localparam [27:0] MOVE_TICKS_M1 = MOVE_TICKS - 1;
localparam [27:0] DOOR_TICKS_M1 = DOOR_TICKS - 1;
localparam IDLE = 2'b00;
localparam GO_UP = 2'b01;
localparam GO_DW = 2'b10;
localparam STOP = 2'b11;

reg [1:0] CF;
reg [1:0] state, next_state;

// ---- Clock Divider ----
reg [27:0] move_cnt;
reg move_tick;

always @(posedge clk) begin
    if (!rst_n) begin
        move_cnt <= 0;
        move_tick <= 0;
    end else if (move_cnt == MOVE_TICKS_M1) begin
        move_cnt <= 0;
        move_tick <= 1;
    end else begin
        move_cnt <= move_cnt + 1;
        move_tick <= 0;
    end
end

// ---- Door Counter ----
reg [27:0] door_cnt;
reg door_done;

always @(posedge clk) begin
    if (!rst_n) begin
        door_cnt <= 0;
        door_done <= 0;
    end else if (state == STOP) begin
        if (door_cnt >= DOOR_TICKS_M1) begin
            door_done <= 1;
        end else begin
            door_cnt <= door_cnt + 1;
            door_done <= 0;
        end
    end else begin
        door_cnt <= 0;
        door_done <= 0;
    end
end

// ---- SR Flip-Flops ----
reg FF0, FF1, FF2, FF3;
wire g, f, s, t;
wire btn_G_in = ~btn_G;
wire btn_1_in = ~btn_1;
wire btn_2_in = ~btn_2;
wire btn_3_in = ~btn_3;

always @(posedge clk) begin
    if (!rst_n) begin
        FF0 <= 0; FF1 <= 0;
        FF2 <= 0; FF3 <= 0;
    end else begin
        if (btn_G_in) FF0 <= 1; else if (g) FF0 <= 0;
        if (btn_1_in) FF1 <= 1; else if (f) FF1 <= 0;
        if (btn_2_in) FF2 <= 1; else if (s) FF2 <= 0;
        if (btn_3_in) FF3 <= 1; else if (t) FF3 <= 0;
    end
end
assign lamp_G = FF0;
assign lamp_1 = FF1;
assign lamp_2 = FF2;
assign lamp_3 = FF3;

// ----Priority Encoder ----
wire [1:0] TF;
assign TF = FF3 ? 2'b11 :
FF2 ? 2'b10 :
FF1 ? 2'b01 :
FF0 ? 2'b00 :
CF;

// ---- Comparator ----
wire GO_UP_sig = (TF > CF);
wire GO_DOWN_sig = (TF < CF);
wire DOOR_OPEN = (TF == CF);
wire any_call = FF0 | FF1 | FF2 | FF3;

// ---- FSM ----

always @(*) begin
    case (state)
        IDLE: begin
            if (!any_call) next_state = IDLE;
            else if (GO_UP_sig) next_state = GO_UP;
            else if (GO_DOWN_sig) next_state = GO_DW;
            else next_state = STOP;
        end
        GO_UP: begin
            if (DOOR_OPEN) next_state = STOP;
            else next_state = GO_UP;
        end
        GO_DW: begin
            if (DOOR_OPEN) next_state = STOP;
            else next_state = GO_DW;
        end
        STOP: begin
            if (!door_done) next_state = STOP;
            else if (!any_call) next_state = IDLE;
            else if (GO_UP_sig) next_state = GO_UP;
            else if (GO_DOWN_sig) next_state = GO_DW;
            else next_state = STOP;
        end
        default: next_state = IDLE;
    endcase
end

// FSM updates every clock

always @(posedge clk) begin
    if (!rst_n) state <= IDLE;
    else state <= next_state;
end
assign UP = (state == GO_UP);
assign DW = (state == GO_DW);
assign ST = (state == STOP);

// ---- Floor Movement ----

always @(posedge clk) begin
    if (!rst_n) begin
        CF <= 2'b00;
    end else if (move_tick) begin
        case (state)
            GO_UP: if (CF < 2'b11) CF <= CF + 2'b01;
            GO_DW: if (CF > 2'b00) CF <= CF - 2'b01;
            default: CF <= CF;
        endcase
    end
end

// ---- Arrival Signals ----
assign g = ST & (CF == 2'b00);
assign f = ST & (CF == 2'b01);
assign s = ST & (CF == 2'b10);
assign t = ST & (CF == 2'b11);

// ---- Floor Position Indicators ----
assign LD0 = (CF == 2'b00);
assign LD1 = (CF == 2'b01);
assign LD2 = (CF == 2'b10);
assign LD3 = (CF == 2'b11);

endmodule


