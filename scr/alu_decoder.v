`timescale 1ns/1ps

module alu_decoder(
    input [1:0] ALUOp,
    input [2:0] funct3,
    input [6:0] funct7,
    input [6:0] opcode,
    output reg [3:0] ALUControl
);
    /*
    ALUControl encoding:
    0000: ADD
    0001: SUB
    0010: AND
    0011: OR
    0100: XOR
    0101: SLL (Shift Left Logical)
    0110: SRL (Shift Right Logical)
    0111: SRA (Shift Right Arithmetic)
    1000: SLT (Set Less Than signed)
    1001: SLTU (Set Less Than Unsigned)
    */
    
    always @(*) begin
        case(ALUOp)
            // ================================================================
            // ALUOp = 00: ADD (for LOAD/STORE/ADDI/AUIPC/LUI)
            // ================================================================
            2'b00: begin
                ALUControl = 4'b0000;  // ADD
            end
            
            // ================================================================
            // ALUOp = 01: BRANCH operations
            // Use SUB/SLT/SLTU and let branch_logic decide taken/not taken
            // ================================================================
            2'b01: begin
                case(funct3)
                    3'b000: ALUControl = 4'b0001;  // BEQ:  SUB (Zero if equal)
                    3'b001: ALUControl = 4'b0001;  // BNE:  SUB (Zero if equal)
                    3'b100: ALUControl = 4'b1000;  // BLT:  SLT (result=1 if <)
                    3'b101: ALUControl = 4'b1000;  // BGE:  SLT (result=1 if <)
                    3'b110: ALUControl = 4'b1001;  // BLTU: SLTU (result=1 if <)
                    3'b111: ALUControl = 4'b1001;  // BGEU: SLTU (result=1 if <)
                    default: ALUControl = 4'b0001; // Default to SUB
                endcase
            end
            
            // ================================================================
            // ALUOp = 10: R-type operations
            // ================================================================
            2'b10: begin
                case(funct3)
                    3'b000: begin
                        if (funct7[5])
                            ALUControl = 4'b0001;  // SUB
                        else
                            ALUControl = 4'b0000;  // ADD
                    end
                    3'b001: ALUControl = 4'b0101;  // SLL
                    3'b010: ALUControl = 4'b1000;  // SLT
                    3'b011: ALUControl = 4'b1001;  // SLTU
                    3'b100: ALUControl = 4'b0100;  // XOR
                    3'b101: begin
                        if (funct7[5])
                            ALUControl = 4'b0111;  // SRA
                        else
                            ALUControl = 4'b0110;  // SRL
                    end
                    3'b110: ALUControl = 4'b0011;  // OR
                    3'b111: ALUControl = 4'b0010;  // AND
                    default: ALUControl = 4'b0000;
                endcase
            end
            
            // ================================================================
            // ALUOp = 11: I-type ALU operations
            // ================================================================
            2'b11: begin
                case(funct3)
                    3'b000: ALUControl = 4'b0000;  // ADDI
                    3'b001: ALUControl = 4'b0101;  // SLLI
                    3'b010: ALUControl = 4'b1000;  // SLTI
                    3'b011: ALUControl = 4'b1001;  // SLTIU
                    3'b100: ALUControl = 4'b0100;  // XORI
                    3'b101: begin
                        if (funct7[5])
                            ALUControl = 4'b0111;  // SRAI
                        else
                            ALUControl = 4'b0110;  // SRLI
                    end
                    3'b110: ALUControl = 4'b0011;  // ORI
                    3'b111: ALUControl = 4'b0010;  // ANDI
                    default: ALUControl = 4'b0000;
                endcase
            end
            
            default: ALUControl = 4'b0000;
        endcase
    end
endmodule