`timescale 1ns / 1ps

module register_file(
    input clk,
    input WE3,
    input [4:0] A1, A2, A3,
    input [31:0] WD3,
    output [31:0] RD1, RD2
);
    reg [31:0] registers [0:31];
    
    // Initialize ALL registers to 0
    integer i;
    initial begin
        for (i = 0; i < 32; i = i + 1) begin
            registers[i] = 32'h00000000;
        end
    end
    
    // Asynchronous read (combinational)
    assign RD1 = (A1 == 0) ? 32'h00000000 : registers[A1];
    assign RD2 = (A2 == 0) ? 32'h00000000 : registers[A2];
    
    // Synchronous write
    always @(posedge clk) begin
        if (WE3 && A3 != 0)
            registers[A3] <= WD3;
    end
endmodule