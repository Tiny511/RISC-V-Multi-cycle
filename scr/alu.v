`timescale 1ns/1ps

module alu (
    input wire [31:0] SrcA,       // Source A
    input wire [31:0] SrcB,       // Source B
    input wire [3:0] ALUControl,  // ALU control signal
    output reg [31:0] ALUResult,  // ALU result
    output wire Zero              // Zero flag (for branches)
);
    // Signed versions for signed comparisons
    wire signed [31:0] SrcA_signed = SrcA;
    wire signed [31:0] SrcB_signed = SrcB;
    
    always @(*) begin
        case (ALUControl)
            4'b0000: ALUResult = SrcA + SrcB;                    // ADD
            4'b0001: ALUResult = SrcA - SrcB;                    // SUB
            4'b0010: ALUResult = SrcA & SrcB;                    // AND
            4'b0011: ALUResult = SrcA | SrcB;                    // OR
            4'b0100: ALUResult = SrcA ^ SrcB;                    // XOR
            4'b0101: ALUResult = SrcA << SrcB[4:0];              // SLL (Shift Left Logical)
            4'b0110: ALUResult = SrcA >> SrcB[4:0];              // SRL (Shift Right Logical)
            4'b0111: ALUResult = SrcA_signed >>> SrcB[4:0];      // SRA (Arithmetic Shift Right)
            4'b1000: ALUResult = (SrcA_signed < SrcB_signed) ? 32'b1 : 32'b0;  // SLT (Set Less Than signed)
            4'b1001: ALUResult = (SrcA < SrcB) ? 32'b1 : 32'b0;  // SLTU (Set Less Than Unsigned)
            default: ALUResult = 32'b0;
        endcase
    end
    
    // Zero flag: set when ALUResult is zero
    // Used by branch_logic to determine branch conditions
    assign Zero = (ALUResult == 32'b0);
endmodule