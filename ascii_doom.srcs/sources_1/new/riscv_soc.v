module riscv_soc(
    input clk,
    input uart_rx,
    output tx,
    output [2:0] debug
);

    // CPU signals
    wire        mem_valid;
    wire        mem_instr;
    wire        mem_ready;
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [3:0]  mem_wstrb;
    wire [31:0] mem_rdata;

    // Memory
    reg [31:0] memory_0, memory_1, memory_2;
    reg [31:0] mem_rdata_reg;
    
    // UART
    reg [7:0] uart_tx_data;
    reg uart_tx_start;
    wire uart_tx_busy;

    // SIMPLEST POSSIBLE PROGRAM
    initial begin
        memory_0 = 32'h10000537; // lui a0, 0x10000000
        memory_1 = 32'h02100593; // addi a1, zero, 33 ('!')
        memory_2 = 32'h00b50023; // sb a1, 0(a0)
    end

    // Reset
    reg [15:0] reset_counter = 0;
    wire resetn = (reset_counter == 16'hFFFF);
    always @(posedge clk) begin
        if (!resetn) reset_counter <= reset_counter + 1;
    end

    // CPU
    picorv32 cpu (
        .clk(clk), .resetn(resetn),
        .mem_valid(mem_valid), .mem_instr(mem_instr),
        .mem_ready(mem_ready), .mem_addr(mem_addr),
        .mem_wdata(mem_wdata), .mem_wstrb(mem_wstrb),
        .mem_rdata(mem_rdata)
    );

    // Memory access - ONLY ONE DRIVER
    always @(posedge clk) begin
        uart_tx_start <= 1'b0;
        
        if (mem_valid && resetn) begin
            // Memory read
            if (mem_addr[31:12] == 20'h00000) begin
                case (mem_addr[11:2])
                    10'd0: mem_rdata_reg <= memory_0;
                    10'd1: mem_rdata_reg <= memory_1;
                    10'd2: mem_rdata_reg <= memory_2;
                    default: mem_rdata_reg <= 32'h00000000;
                endcase
            end
            // UART write
            else if (mem_addr == 32'h10000000 && mem_wstrb != 0) begin
                uart_tx_data <= mem_wdata[7:0];
                uart_tx_start <= 1'b1;
            end
        end
    end

    assign mem_rdata = mem_rdata_reg;
    assign mem_ready = 1'b1;

    // UART
    uart_tx uart_tx_inst (
        .clk(clk), .send(uart_tx_start),
        .data(uart_tx_data), .tx(tx), .busy(uart_tx_busy)
    );

    assign debug = reset_counter[15:13];

endmodule