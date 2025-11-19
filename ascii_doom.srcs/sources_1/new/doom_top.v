module doom_top(
    input clk,
    input uart_rx,
    output tx,
    output [2:0] debug
);

    // Game state
    reg [7:0] uart_data;
    reg uart_send = 0;
    wire uart_busy;
    reg [23:0] counter = 0;
    reg [5:0] state = 0;
    
    // Player
    reg [3:0] player_x = 4'd2;
    reg [3:0] player_y = 4'd2;
    reg [7:0] health = 8'd100;
    reg [7:0] score = 0;
    
    // Enemy
    reg [3:0] enemy_x = 4'd5;
    reg [3:0] enemy_y = 4'd3;
    reg enemy_alive = 1;
    
    // Bullet
    reg bullet_active = 0;
    reg [3:0] bullet_x = 0;
    reg [3:0] bullet_y = 0;
    reg bullet_dir = 0; // 0=right, 1=left
    
    // Keyboard input
    wire [7:0] rx_data;
    wire rx_valid;
    
    // Game map
    reg [7:0] game_map [0:63];
    initial begin
        game_map[0]  = "#"; game_map[1]  = "#"; game_map[2]  = "#"; game_map[3]  = "#"; 
        game_map[4]  = "#"; game_map[5]  = "#"; game_map[6]  = "#"; game_map[7]  = "#";
        game_map[8]  = "#"; game_map[9]  = " "; game_map[10] = " "; game_map[11] = " ";
        game_map[12] = " "; game_map[13] = " "; game_map[14] = " "; game_map[15] = "#";
        game_map[16] = "#"; game_map[17] = " "; game_map[18] = "#"; game_map[19] = " ";
        game_map[20] = "#"; game_map[21] = " "; game_map[22] = " "; game_map[23] = "#";
        game_map[24] = "#"; game_map[25] = " "; game_map[26] = "#"; game_map[27] = " ";
        game_map[28] = " "; game_map[29] = " "; game_map[30] = "#"; game_map[31] = "#";
        game_map[32] = "#"; game_map[33] = " "; game_map[34] = " "; game_map[35] = " ";
        game_map[36] = "#"; game_map[37] = " "; game_map[38] = " "; game_map[39] = "#";
        game_map[40] = "#"; game_map[41] = "#"; game_map[42] = "#"; game_map[43] = " ";
        game_map[44] = "#"; game_map[45] = " "; game_map[46] = "#"; game_map[47] = "#";
        game_map[48] = "#"; game_map[49] = " "; game_map[50] = " "; game_map[51] = " ";
        game_map[52] = " "; game_map[53] = " "; game_map[54] = " "; game_map[55] = "#";
        game_map[56] = "#"; game_map[57] = "#"; game_map[58] = "#"; game_map[59] = "#";
        game_map[60] = "#"; game_map[61] = "#"; game_map[62] = "#"; game_map[63] = "#";
    end

    // Game logic clock divider
    reg [31:0] game_logic_counter = 0;
    wire game_logic_tick = (game_logic_counter == 32'd500000);
    
    // Temporary registers for bullet activation
    reg bullet_activate = 0;
    reg bullet_deactivate = 0;
    reg [3:0] new_bullet_x = 0;
    reg [3:0] new_bullet_y = 0;
    reg new_bullet_dir = 0;
    
    always @(posedge clk) begin
        game_logic_counter <= (game_logic_counter == 32'd500000) ? 0 : game_logic_counter + 1;
        
        // Reset temporary signals
        bullet_activate <= 0;
        bullet_deactivate <= 0;
        
        // INPUT PROCESSING - runs immediately on key press
        if (rx_valid) begin
            case (rx_data)
                "w", "W": if (player_y > 1 && game_map[(player_y-1)*8 + player_x] != "#") player_y <= player_y - 1;
                "s", "S": if (player_y < 6 && game_map[(player_y+1)*8 + player_x] != "#") player_y <= player_y + 1;
                "a", "A": if (player_x > 1 && game_map[player_y*8 + player_x-1] != "#") player_x <= player_x - 1;
                "d", "D": if (player_x < 6 && game_map[player_y*8 + player_x+1] != "#") player_x <= player_x + 1;
                " ": begin // SHOOT - only if no active bullet
                    if (!bullet_active) begin
                        bullet_activate <= 1;
                        new_bullet_x <= player_x;
                        new_bullet_y <= player_y;
                        // Determine bullet direction based on last movement
                        if (rx_data == "a" || rx_data == "A") 
                            new_bullet_dir <= 1; // Shoot left
                        else 
                            new_bullet_dir <= 0; // Shoot right
                    end
                end
            endcase
        end
        
        // GAME LOGIC - runs on slower clock
        if (game_logic_tick) begin
            // Activate bullet if requested
            if (bullet_activate && !bullet_active) begin
                bullet_active <= 1;
                bullet_x <= new_bullet_x;
                bullet_y <= new_bullet_y;
                bullet_dir <= new_bullet_dir;
            end
            
            // Bullet movement
            if (bullet_active) begin
                if (bullet_dir == 0) begin
                    bullet_x <= bullet_x + 1; // Move right
                end else begin
                    bullet_x <= bullet_x - 1; // Move left
                end
                
                // Hit detection with enemy
                if (bullet_x == enemy_x && bullet_y == enemy_y && enemy_alive) begin
                    enemy_alive <= 0;
                    bullet_active <= 0;
                    score <= score + 10;
                end
                
                // Bullet hits wall or goes off screen
                if (bullet_x >= 7 || bullet_x <= 0 || game_map[bullet_y*8 + bullet_x] == "#") begin
                    bullet_active <= 0;
                end
            end
            
            // Enemy collision with player
            if (player_x == enemy_x && player_y == enemy_y && enemy_alive) begin
                if (health > 0) health <= health - 1;
            end
            
            // Simple enemy AI (chase player)
            if (enemy_alive) begin
                if (enemy_x < player_x && game_map[enemy_y*8 + enemy_x+1] != "#") 
                    enemy_x <= enemy_x + 1;
                else if (enemy_x > player_x && game_map[enemy_y*8 + enemy_x-1] != "#") 
                    enemy_x <= enemy_x - 1;
                    
                if (enemy_y < player_y && game_map[(enemy_y+1)*8 + enemy_x] != "#") 
                    enemy_y <= enemy_y + 1;
                else if (enemy_y > player_y && game_map[(enemy_y-1)*8 + enemy_x] != "#") 
                    enemy_y <= enemy_y - 1;
            end
        end
    end

    // Game rendering
    reg [3:0] render_x = 0;
    reg [3:0] render_y = 0;
    reg needs_redraw = 1;
    
    // Track previous state for redraw detection
    reg [3:0] prev_player_x = 0;
    reg [3:0] prev_player_y = 0;
    reg prev_bullet_active = 0;
    reg [3:0] prev_bullet_x = 0;
    reg [3:0] prev_bullet_y = 0;
    reg prev_enemy_alive = 0;
    reg [7:0] prev_health = 0;
    reg [7:0] prev_score = 0;
    reg [3:0] prev_enemy_x = 0;
    reg [3:0] prev_enemy_y = 0;
    
    // UART busy signal
    wire uart_tx_busy;
    
    always @(posedge clk) begin
        // Check if game state changed (needs redraw)
        if (player_x != prev_player_x || player_y != prev_player_y || 
            bullet_active != prev_bullet_active || bullet_x != prev_bullet_x || 
            bullet_y != prev_bullet_y || enemy_alive != prev_enemy_alive ||
            health != prev_health || score != prev_score || enemy_x != prev_enemy_x || enemy_y != prev_enemy_y) begin
            needs_redraw <= 1;
            prev_player_x <= player_x;
            prev_player_y <= player_y;
            prev_bullet_active <= bullet_active;
            prev_bullet_x <= bullet_x;
            prev_bullet_y <= bullet_y;
            prev_enemy_alive <= enemy_alive;
            prev_health <= health;
            prev_score <= score;
            prev_enemy_x <= enemy_x;
            prev_enemy_y <= enemy_y;
        end
        
        uart_send <= 0;
        counter <= counter + 1;
        
        // Render when game state changes OR periodically (about 10 FPS)
        if ((counter == 24'd500000 || needs_redraw) && !uart_tx_busy) begin
            counter <= 0;
            needs_redraw <= 0;
            
            case (state)
                // Clear screen and home cursor
                0: begin uart_data <= 8'h1B; uart_send <= 1; state <= 1; end
                1: begin uart_data <= "["; uart_send <= 1; state <= 2; end
                2: begin uart_data <= "2"; uart_send <= 1; state <= 3; end
                3: begin uart_data <= "J"; uart_send <= 1; state <= 4; end
                
                // Draw HUD
                4: begin uart_data <= 8'h1B; uart_send <= 1; state <= 5; end
                5: begin uart_data <= "["; uart_send <= 1; state <= 6; end
                6: begin uart_data <= "H"; uart_send <= 1; state <= 7; end
                7: begin uart_data <= "H"; uart_send <= 1; state <= 8; end
                8: begin uart_data <= ":"; uart_send <= 1; state <= 9; end
                9: begin uart_data <= 8'd48 + health/100; uart_send <= 1; state <= 10; end
                10: begin uart_data <= 8'd48 + (health/10)%10; uart_send <= 1; state <= 11; end
                11: begin uart_data <= 8'd48 + health%10; uart_send <= 1; state <= 12; end
                12: begin uart_data <= " "; uart_send <= 1; state <= 13; end
                13: begin uart_data <= "S"; uart_send <= 1; state <= 14; end
                14: begin uart_data <= ":"; uart_send <= 1; state <= 15; end
                15: begin uart_data <= 8'd48 + score/100; uart_send <= 1; state <= 16; end
                16: begin uart_data <= 8'd48 + (score/10)%10; uart_send <= 1; state <= 17; end
                17: begin uart_data <= 8'd48 + score%10; uart_send <= 1; state <= 18; end
                18: begin uart_data <= 8'h0D; uart_send <= 1; state <= 19; end
                19: begin uart_data <= 8'h0A; uart_send <= 1; state <= 20; end
                
                // Draw game map
                20: begin render_y <= 0; state <= 21; end
                21: begin
                    if (render_y < 8) begin
                        render_x <= 0;
                        state <= 22;
                    end else state <= 27;
                end
                22: begin
                    if (render_x < 8) begin
                        // Determine what to draw at this position
                        if (render_x == player_x && render_y == player_y) begin
                            uart_data <= "@"; // Player
                        end else if (render_x == enemy_x && render_y == enemy_y && enemy_alive) begin
                            uart_data <= "E"; // Enemy
                        end else if (render_x == bullet_x && render_y == bullet_y && bullet_active) begin
                            uart_data <= "*"; // Bullet
                        end else begin
                            uart_data <= game_map[render_y*8 + render_x];
                        end
                        uart_send <= 1;
                        render_x <= render_x + 1;
                        state <= 23;
                    end else state <= 24;
                end
                23: begin state <= 22; end // Wait for UART
                24: begin uart_data <= 8'h0D; uart_send <= 1; state <= 25; end
                25: begin uart_data <= 8'h0A; uart_send <= 1; state <= 26; end
                26: begin render_y <= render_y + 1; state <= 21; end
                27: begin state <= 0; end // Return to start
                default: state <= 0;
            endcase
        end
    end

    // UART instances
    uart_tx uart_tx_inst ( 
        .clk(clk), .send(uart_send), .data(uart_data), .tx(tx), .busy(uart_tx_busy) 
    );
    
    uart_rx uart_rx_inst ( 
        .clk(clk), .rx(uart_rx), .data(rx_data), .valid(rx_valid) 
    );

    assign debug = score[2:0];

endmodule