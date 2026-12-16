`timescale 1ns / 1ps
module tb;
    reg clk = 0, reset_n = 0;
    reg [3:0] buttons = 4'hf;
    wire [3:0] pending, car1, car2, solo, lamps;
    wire up1, down1, stop1, up2, down2, stop2, up, down, stopped;
    integer errors = 0;
    always #5 clk = ~clk;

    d2 #(.MOVE_MAX(5), .DOOR_MAX(4)) pair(
        clk, reset_n, buttons, pending, up1, down1, stop1,
        up2, down2, stop2, car1, car2);
    atry #(.MOVE_TICKS(5), .DOOR_TICKS(4)) single_car(
        clk, reset_n, buttons[0], buttons[1], buttons[2], buttons[3],
        up, down, stopped, lamps[0], lamps[1], lamps[2], lamps[3],
        solo[0], solo[1], solo[2], solo[3]);

    task check;
        input condition;
        input [511:0] label;
        begin
            if (condition !== 1'b1) begin
                errors = errors + 1;
                $display("FAIL %0s", label);
            end else $display("PASS %0s", label);
        end
    endtask

    task request;
        input [3:0] mask;
        begin
            buttons = ~mask;
            @(negedge clk);
            buttons = 4'hf;
            @(negedge clk);
        end
    endtask

    // Print changes at falling edges, after sequential updates settle.
    reg [17:0] previous = 0;
    wire [17:0] snapshot = {pending, car1, car2, stop1, stop2, solo};
    integer cycle = 0;
    always @(negedge clk) begin
        if (snapshot !== previous)
            $display("cycle %0d | pending %b | car1 %b stop %b | car2 %b stop %b | solo %b",
                     cycle, pending, car1, stop1, car2, stop2, solo);
        previous = snapshot;
        cycle = cycle + 1;
    end

    initial begin
        repeat (2) @(negedge clk);
        check(car1==1 && car2==1 && solo==1 && pending==0 && lamps==0, "Reset to ground");
        reset_n = 1;
        request(4'b1010);
        check(pair.r1==2 && pair.r2==8 && pending==10, "Simultaneous calls and both tie rules");
        check(up && lamps==10 && single_car.TF==3, "Single car selects highest pending floor");
        repeat (7) @(negedge clk);
        check(stop1 && car1==2 && pending[1] && up2, "Car 1 dwells while car 2 moves");
        repeat (5) @(negedge clk);
        check(!pending[1] && pending[3], "Only serviced call clears");
        repeat (32) @(negedge clk);
        check(car1==2 && car2==8 && pending==0, "Dual dispatch completes");
        check(solo==2 && lamps==0 && !up && !down && !stopped, "Single car returns to floor 1");
        request(4'b0001);
        check(pair.r1==1 && pair.r2==0, "Nearest car takes ground call");
        repeat (2) @(negedge clk);
        check(down1 && !up1, "Car 1 reverses");
        repeat (15) @(negedge clk);
        request(4'b0100);
        check(pair.r2==4 && pair.r1==0, "Nearest car takes floor 2");
        reset_n = 0;
        @(negedge clk);
        check(car1==1 && car2==1 && pending==0 && lamps==0 && solo==1, "Reset clears active requests");
        if (errors) begin
            $display("FAILED %0d checks",errors);
            $finish_and_return(1);
        end
        $display("All checks passed");
        $finish;
    end
endmodule

