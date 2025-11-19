module picorv32_wrapper(
    input clk,
    input resetn,
    output tx,
    input uart_rx,
    output [7:0] debug_leds
);

    // Simple test - bypass CPU and just send "HELLO" repeatedly
    reg [23:0] counter = 0;
    reg [2:0] state = 0;
    reg tx_send = 0;
    reg [7:0] tx_data = 0;
    wire tx_busy;
    
    // Send "HELLO" message
    always @(posedge clk) begin
        tx_send <= 0;
        counter <= counter + 1;
        
        if (counter == 24'd1000000 && !tx_busy) begin
            counter <= 0;
            case (state)
                0: begin tx_data <= "H"; tx_send <= 1; state <= 1; end
                1: begin tx_data <= "E"; tx_send <= 1; state <= 2; end
                2: begin tx_data <= "L"; tx_send <= 1; state <= 3; end
                3: begin tx_data <= "L"; tx_send <= 1; state <= 4; end
                4: begin tx_data <= "O"; tx_send <= 1; state <= 5; end
                5: begin tx_data <= " "; tx_send <= 1; state <= 6; end
                6: begin tx_data <= "R"; tx_send <= 1; state <= 7; end
                7: begin tx_data <= "I"; tx_send <= 1; state <= 8; end
                8: begin tx_data <= "S"; tx_send <= 1; state <= 9; end
                9: begin tx_data <= "C"; tx_send <= 1; state <= 10; end
                10: begin tx_data <= "-"; tx_send <= 1; state <= 11; end
                11: begin tx_data <= "V"; tx_send <= 1; state <= 12; end
                12: begin tx_data <= 8'h0D; tx_send <= 1; state <= 13; end
                13: begin tx_data <= 8'h0A; tx_send <= 1; state <= 0; end
            endcase
        end
    end

    uart_tx uart_tx_inst (
        .clk(clk),
        .send(tx_send),
        .data(tx_data),
        .tx(tx),
        .busy(tx_busy)
    );

    // Debug LEDs
    assign debug_leds = counter[23:16];

endmodule