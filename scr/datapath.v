`timescale 1ns/1ps

module datapath(
    input clk,
    input reset,
    // Control signals
    input PCEn,
    input IorD,
    input MemWrite,
    input IRWrite,
    input RegWrite,
    input MemtoReg,
    input RegDst,
    input [1:0] ALUSrcA,
    input [1:0] ALUSrcB,
    input [1:0] PCSrc,
    input [3:0] ALUControl,
    input [2:0] ImmSrc,
    input [1:0] ByteEn,
    input SignExt,
    input IsJALR,
    // Outputs to control
    output [6:0] opcode,
    output [2:0] funct3,
    output [6:0] funct7,
    output Zero
);
    // ========================================================================
    // Internal wires
    // ========================================================================
    wire [31:0] PC;
    wire [31:0] OldPC;          // <--- [NEW] FIX: PC of current instruction
    wire [31:0] Adr, MemData;
    wire [31:0] Instr;
    wire [31:0] Data;
    wire [31:0] RD1, RD2, A, B;
    wire [31:0] SignImm;
    wire [31:0] SrcA, SrcB;
    wire [31:0] ALUResult, ALUOut;
    wire [31:0] Result;
    wire [31:0] PCPlus4;
    wire [4:0] WriteReg;
    wire [31:0] WriteData;
    
    // ========================================================================
    // Extract instruction fields - OUTPUTS
    // ========================================================================
    assign opcode = Instr[6:0];
    assign funct3 = Instr[14:12];
    assign funct7 = Instr[31:25];
    
    // ========================================================================
    // PC Register
    // ========================================================================
    register pc_reg(
        .clk(clk),
        .reset(reset),
        .en(PCEn),
        .d(Result),
        .q(PC)
    );
    
    // ========================================================================
    // OldPC Register - [NEW] FIX
    // Captures PC when IR is written (Fetch stage)
    // Used for calculating Branch/JAL targets correctly
    // ========================================================================
    register oldpc_reg(
        .clk(clk),
        .reset(reset),
        .en(IRWrite), // Updates at same time as IR
        .d(PC),       // Save the current PC (before +4)
        .q(OldPC)
    );

    // ========================================================================
    // PC + 4 Register 
    // Stores PC+4 for JAL/JALR return address
    // ========================================================================
    wire [31:0] PCPlus4_next;
    assign PCPlus4_next = PC + 32'd4;
    
    register pcplus4_reg(
        .clk(clk),
        .reset(reset),
        .en(PCEn),
        .d(PCPlus4_next),
        .q(PCPlus4)
    );
    
    // ========================================================================
    // Address Mux (IorD)
    // ========================================================================
    mux2 #(32) addr_mux(
        .d0(PC),
        .d1(ALUOut),
        .s(IorD),
        .y(Adr)
    );
    
    // ========================================================================
    // Memory (Instruction/Data)
    // ========================================================================
    memory mem(
        .clk(clk),
        .WE(MemWrite),
        .ByteEn(ByteEn),
        .SignExt(SignExt),
        .Adr(Adr),
        .WD(B),
        .RD(MemData)
    );
    
    // ========================================================================
    // Instruction Register
    // ========================================================================
    register instr_reg(
        .clk(clk),
        .reset(reset),
        .en(IRWrite),
        .d(MemData),
        .q(Instr)
    );
    
    // ========================================================================
    // Data Register
    // ========================================================================
    register data_reg(
        .clk(clk),
        .reset(reset),
        .en(1'b1),
        .d(MemData),
        .q(Data)
    );
    
    // ========================================================================
    // Register Address 
    // ========================================================================
    assign WriteReg = Instr[11:7];
    
    // ========================================================================
    // Write Data Selection 
    // ========================================================================
    mux4 #(32) writedata_mux(
        .d0(ALUOut),    // 00: ALU result
        .d1(Data),      // 01: Memory data
        .d2(PCPlus4),   // 10: PC+4 for JAL/JALR
        .d3(32'b0),     // 11: unused
        .s({IsJALR, MemtoReg}),
        .y(WriteData)
    );
    
    // ========================================================================
    // Register File
    // ========================================================================
    register_file rf(
        .clk(clk),
        .WE3(RegWrite),
        .A1(Instr[19:15]),  // rs1
        .A2(Instr[24:20]),  // rs2
        .A3(WriteReg),
        .WD3(WriteData),
        .RD1(RD1),
        .RD2(RD2)
    );
    
    // ========================================================================
    // Register A and B
    // ========================================================================
    register reg_a(
        .clk(clk),
        .reset(reset),
        .en(1'b1),
        .d(RD1),
        .q(A)
    );
    
    register reg_b(
        .clk(clk),
        .reset(reset),
        .en(1'b1),
        .d(RD2),
        .q(B)
    );
    
    // ========================================================================
    // Immediate Generator
    // ========================================================================
    imm_gen sign_ext(
        .instr(Instr[31:7]),
        .immsrc(ImmSrc),
        .immext(SignImm)
    );
    
    // ========================================================================
    // ALU Source A Mux - [MODIFIED] FIX
    // 00: PC (Fetch)
    // 01: A (rs1)
    // 10: OldPC (Target calculation for JAL, Branch, AUIPC)
    // 11: 0 (LUI)
    // ========================================================================
    mux4 #(32) srcA_mux(
        .d0(PC),
        .d1(A),
        .d2(OldPC),   // <--- FIX: Input 2 is now OldPC
        .d3(32'b0),   // <--- FIX: Input 3 is 0 (for LUI)
        .s(ALUSrcA),
        .y(SrcA)
    );
    
    // ========================================================================
    // ALU Source B Mux
    // 00: B (rs2), 01: 4, 10: SignImm
    // ========================================================================
    mux4 #(32) srcB_mux(
        .d0(B),
        .d1(32'd4),
        .d2(SignImm),
        .d3(32'b0),
        .s(ALUSrcB),
        .y(SrcB)
    );
    
    // ========================================================================
    // ALU
    // ========================================================================
    alu main_alu(
        .SrcA(SrcA),
        .SrcB(SrcB),
        .ALUControl(ALUControl),
        .ALUResult(ALUResult),
        .Zero(Zero)
    );
    
    // ========================================================================
    // ALU Out Register
    // ========================================================================
    register aluout_reg(
        .clk(clk),
        .reset(reset),
        .en(1'b1),
        .d(ALUResult),
        .q(ALUOut)
    );
    
    // ========================================================================
    // PC Source Mux
    // ========================================================================
    mux4 #(32) pcsrc_mux(
        .d0(ALUResult),
        .d1(ALUOut),
        .d2(32'b0),
        .d3(32'b0),
        .s(PCSrc),
        .y(Result)
    );
    
endmodule