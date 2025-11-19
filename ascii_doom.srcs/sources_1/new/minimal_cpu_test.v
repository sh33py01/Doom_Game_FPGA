module minimal_cpu_test(
    input clk,
    input uart_rx,
    output tx,
    output [2:0] debug
);

    reg [31:0] pc = 0;
    reg [7:0] uart_data;
    reg uart_send = 0;
    wire uart_busy;
    reg [23:0] counter = 0;
    reg [3:0] state = 0;
    
    // Convert hex digit to ASCII
    function [7:0] hex_to_ascii;
        input [3:0] hex;
        begin
            hex_to_ascii = (hex < 4'd10) ? (8'd48 + hex) : (8'd55 + hex);
        end
    endfunction
    
    always @(posedge clk) begin
        uart_send <= 0;
        counter <= counter + 1;
        
        if (counter == 24'd1000000 && !uart_busy) begin
            counter <= 0;
            pc <= pc + 4;
            
            case (state)
                0: begin uart_data <= "C"; uart_send <= 1; state <= 1; end
                1: begin uart_data <= "P"; uart_send <= 1; state <= 2; end
                2: begin uart_data <= "U"; uart_send <= 1; state <= 3; end
                3: begin uart_data <= " "; uart_send <= 1; state <= 4; end
                4: begin uart_data <= "P"; uart_send <= 1; state <= 5; end
                5: begin uart_data <= "C"; uart_send <= 1; state <= 6; end
                6: begin uart_data <= ":"; uart_send <= 1; state <= 7; end
                7: begin uart_data <= " "; uart_send <= 1; state <= 8; end
                8: begin uart_data <= "0"; uart_send <= 1; state <= 9; end
                9: begin uart_data <= "x"; uart_send <= 1; state <= 10; end
                10: begin uart_data <= hex_to_ascii(pc[7:4]); uart_send <= 1; state <= 11; end
                11: begin uart_data <= hex_to_ascii(pc[3:0]); uart_send <= 1; state <= 12; end
                12: begin uart_data <= 8'h0D; uart_send <= 1; state <= 13; end
                13: begin uart_data <= 8'h0A; uart_send <= 1; state <= 0; end
            endcase
        end
    end

    uart_tx uart_tx_inst (
        .clk(clk),
        .send(uart_send),
        .data(uart_data),
        .tx(tx),
        .busy(uart_busy)
    );

    assign debug = pc[2:0];

endmodule