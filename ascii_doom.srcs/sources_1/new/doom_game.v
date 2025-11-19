module doom_game(
    input clk,
    input [7:0] keyboard_input,
    input input_valid,
    output reg [7:0] video_output,
    output reg video_valid,
    output reg [3:0] player_state
);

    // Game parameters
    reg [7:0] player_x = 8'd10;
    reg [7:0] player_y = 8'd10;
    reg [7:0] player_angle = 8'd0; // 0-255 for 360 degrees
    
    // Map (simple 16x16 grid)
    reg [7:0] game_map [0:15][0:15];
    
    // Initialize the map
    initial begin
        // Create simple walls around edges
        for (integer i = 0; i < 16; i = i + 1) begin
            for (integer j = 0; j < 16; j = j + 1) begin
                if (i == 0 || i == 15 || j == 0 || j == 15)
                    game_map[i][j] <= "#"; // Wall
                else
                    game_map[i][j] <= " "; // Empty space
            end
        end
        
        // Add some internal walls
        game_map[5][5] <= "#";
        game_map[5][6] <= "#";
        game_map[5][7] <= "#";
        game_map[8][10] <= "#";
        game_map[9][10] <= "#";
        game_map[10][10] <= "#";
    end

    // Handle keyboard input
    always @(posedge clk) begin
        if (input_valid) begin
            case (keyboard_input)
                "w", "W": begin // Move forward
                    player_x <= player_x + 1;
                end
                "s", "S": begin // Move backward
                    player_x <= player_x - 1;
                end
                "a", "A": begin // Strafe left
                    player_y <= player_y - 1;
                end
                "d", "D": begin // Strafe right  
                    player_y <= player_y + 1;
                end
                "q", "Q": begin // Turn left
                    player_angle <= player_angle - 8'd16;
                end
                "e", "E": begin // Turn right
                    player_angle <= player_angle + 8'd16;
                end
            endcase
        end
    end

    // Simple raycasting for first-person view
    task draw_frame;
        integer ray;
        begin
            // Clear screen
            send_control_sequence("2J"); // Clear screen
            
            // Draw status bar
            send_string("HEALTH: 100%   AMMO: 50");
            send_newline();
            send_newline();
            
            // Draw 16 rays (columns)
            for (ray = 0; ray < 16; ray = ray + 1) begin
                draw_ray_column(ray);
                send_newline();
            end
        end
    endtask

    // Draw one column of the first-person view
    task draw_ray_column;
        input integer ray_num;
        integer distance, height, i;
        begin
            // Simple raycasting - calculate distance to wall
            distance = 8 - (ray_num / 2);
            height = 16 - distance;
            
            // Draw ceiling
            for (i = 0; i < (16 - height)/2; i = i + 1) begin
                send_char(" ");
            end
            
            // Draw wall
            for (i = 0; i < height; i = i + 1) begin
                if (distance < 2)
                    send_char("#"); // Close wall
                else if (distance < 4)  
                    send_char("|"); // Medium wall
                else
                    send_char(":"); // Far wall
            end
            
            // Draw floor
            for (i = 0; i < (16 - height)/2; i = i + 1) begin
                send_char(".");
            end
        end
    endtask

    // Helper tasks for output
    task send_char;
        input [7:0] char;
        begin
            video_output <= char;
            video_valid <= 1;
            @(posedge clk);
            video_valid <= 0;
        end
    endtask

    task send_string;
        input [8*20-1:0] str;
        integer i;
        begin
            for (i = 0; i < 20; i = i + 1) begin
                if (str[i*8 +: 8] != 0) begin
                    send_char(str[i*8 +: 8]);
                end
            end
        end
    endtask

    task send_control_sequence;
        input [8*10-1:0] seq;
        begin
            send_char(8'h1B); // ESC
            send_char("[");
            send_string(seq);
        end
    endtask

    task send_newline;
        begin
            send_char(8'h0D); // CR
            send_char(8'h0A); // LF
        end
    endtask

endmodule