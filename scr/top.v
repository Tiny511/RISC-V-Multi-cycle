`timescale 1ns/1ps

module riscv_multicycle(
    input clk,
    input reset,
    output wire done
);
    // Control signals
    wire PCWrite, Branch, MemWrite, IRWrite, RegWrite;
    wire IorD, MemtoReg, RegDst;
    wire [1:0] ALUOp, ALUSrcA, ALUSrcB, PCSrc;
    wire [3:0] ALUControl;
    wire [2:0] ImmSrc;
    wire [1:0] ByteEn;
    wire SignExt;
    wire IsJALR;
    
    // Datapath signals
    wire [6:0] opcode;
    wire [2:0] funct3;
    wire [6:0] funct7;
    wire Zero;
    
    assign done = 1'b0;
    
    // ========================================================================
    // Control Unit
    // ========================================================================
    control_unit cu(
        .clk(clk),
        .reset(reset),
        .opcode(opcode),
        .funct3(funct3),
        .funct7(funct7),
        .Zero(Zero),
        // Control outputs
        .PCWrite(PCWrite),
        .Branch(Branch),
        .MemWrite(MemWrite),
        .IRWrite(IRWrite),
        .RegWrite(RegWrite),
        .IorD(IorD),
        .MemtoReg(MemtoReg),
        .RegDst(RegDst),
        .ALUOp(ALUOp),
        .ALUSrcA(ALUSrcA),
        .ALUSrcB(ALUSrcB),
        .PCSrc(PCSrc),
        .ImmSrc(ImmSrc),
        .ByteEn(ByteEn),
        .SignExt(SignExt),
        .IsJALR(IsJALR)
    );
    
    // ========================================================================
    // ALU Decoder
    // ========================================================================
    alu_decoder alu_dec(
        .ALUOp(ALUOp),
        .funct3(funct3),
        .funct7(funct7),
        .opcode(opcode),
        .ALUControl(ALUControl)
    );
    
    // ========================================================================
    // PC Enable Logic with Branch Decision
    // ========================================================================
    wire PCEn;
    wire branch_taken;
    
    // Branch logic determines if branch should be taken
    branch_logic branch_unit(
        .Branch(Branch),
        .funct3(funct3),
        .Zero(Zero),
        .branch_taken(branch_taken)
    );
    
    assign PCEn = PCWrite | branch_taken;
    
    // ========================================================================
    // Datapath
    // ========================================================================
    datapath dp(
        .clk(clk),
        .reset(reset),
        .PCEn(PCEn),
        .IorD(IorD),
        .MemWrite(MemWrite),
        .IRWrite(IRWrite),
        .RegWrite(RegWrite),
        .MemtoReg(MemtoReg),
        .RegDst(RegDst),
        .ALUSrcA(ALUSrcA),
        .ALUSrcB(ALUSrcB),
        .PCSrc(PCSrc),
        .ALUControl(ALUControl),
        .ImmSrc(ImmSrc),
        .ByteEn(ByteEn),
        .SignExt(SignExt),
        .IsJALR(IsJALR),
        // Outputs back to control
        .opcode(opcode),
        .funct3(funct3),
        .funct7(funct7),
        .Zero(Zero)
    );
    
endmodule

// ============================================================================
// Branch Logic Module - FIXED VERSION
// Handles all RISC-V branch conditions correctly
// ============================================================================
module branch_logic(
    input Branch,
    input [2:0] funct3,
    input Zero,
    output reg branch_taken
);
    /*
    Branch conditions mapping:
    - BEQ/BNE use SUB operation:
        BEQ (000): take if Zero=1 (equal → result=0)
        BNE (001): take if Zero=0 (not equal → result≠0)
    
    - BLT/BGE/BLTU/BGEU use SLT/SLTU operation:
        Result = 1 if rs1 < rs2, else 0
        BLT  (100): take if result=1 (Zero=0)
        BGE  (101): take if result=0 (Zero=1)
        BLTU (110): take if result=1 (Zero=0)
        BGEU (111): take if result=0 (Zero=1)
    */
    
    always @(*) begin
        if (Branch) begin
            case(funct3)
                3'b000: branch_taken = Zero;      // BEQ: take if equal (Zero=1)
                3'b001: branch_taken = ~Zero;     // BNE: take if not equal (Zero=0)
                3'b100: branch_taken = ~Zero;     // BLT: take if less than (result=1, Zero=0)
                3'b101: branch_taken = Zero;      // BGE: take if greater/equal (result=0, Zero=1)
                3'b110: branch_taken = ~Zero;     // BLTU: take if less than unsigned (result=1, Zero=0)
                3'b111: branch_taken = Zero;      // BGEU: take if greater/equal unsigned (result=0, Zero=1)
                default: branch_taken = 1'b0;
            endcase
        end else begin
            branch_taken = 1'b0;
        end
    end
endmodule