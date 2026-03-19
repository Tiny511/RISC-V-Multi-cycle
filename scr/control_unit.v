`timescale 1ns/1ps

module control_unit(
    input clk,
    input reset,
    input [6:0] opcode,
    input [2:0] funct3,
    input [6:0] funct7,
    input Zero,
    
    output reg PCWrite,
    output reg Branch,
    output reg MemWrite,
    output reg IRWrite,
    output reg RegWrite,
    output reg IorD,
    output reg MemtoReg,
    output reg RegDst,
    output reg [1:0] ALUOp,
    output reg [1:0] ALUSrcA,
    output reg [1:0] ALUSrcB,
    output reg [1:0] PCSrc,
    output reg [2:0] ImmSrc,
    output reg [1:0] ByteEn,
    output reg SignExt,
    output reg IsJALR
);

    // ========================================================================
    // State definitions
    // ========================================================================
    localparam S0_FETCH       = 4'd0;
    localparam S1_DECODE      = 4'd1;
    localparam S2_MEMADR      = 4'd2;
    localparam S3_MEMREAD     = 4'd3;
    localparam S4_MEMWB       = 4'd4;
    localparam S5_MEMWRITE    = 4'd5;
    localparam S6_EXECUTER    = 4'd6;
    localparam S7_ALUWB       = 4'd7;
    localparam S8_EXECUTEI    = 4'd8;
    localparam S9_ADDIWB      = 4'd9;
    localparam S10_BRANCH     = 4'd10;
    localparam S11_JAL        = 4'd11;
    localparam S12_JALR_CALC  = 4'd12;
    localparam S13_JALR_JUMP  = 4'd13;
    
    reg [3:0] state, next_state;
    
    // ========================================================================
    // State register
    // ========================================================================
    always @(posedge clk or posedge reset) begin
        if(reset)
            state <= S0_FETCH;
        else
            state <= next_state;
    end
    
    // ========================================================================
    // Next state logic
    // ========================================================================
    always @(*) begin
        case(state)
            S0_FETCH:    next_state = S1_DECODE;
            
            S1_DECODE: begin
                case(opcode)
                    7'b0000011: next_state = S2_MEMADR;      // LOAD
                    7'b0100011: next_state = S2_MEMADR;      // STORE
                    7'b0110011: next_state = S6_EXECUTER;    // R-type
                    7'b0010011: next_state = S8_EXECUTEI;    // I-type ALU
                    7'b1100011: next_state = S10_BRANCH;     // Branch
                    7'b1101111: next_state = S11_JAL;        // JAL
                    7'b1100111: next_state = S12_JALR_CALC;  // JALR
                    7'b0110111: next_state = S8_EXECUTEI;    // LUI
                    7'b0010111: next_state = S8_EXECUTEI;    // AUIPC
                    default:    next_state = S0_FETCH;
                endcase
            end
            
            S2_MEMADR: begin
                if(opcode == 7'b0000011)
                    next_state = S3_MEMREAD;
                else if(opcode == 7'b0100011)
                    next_state = S5_MEMWRITE;
                else
                    next_state = S0_FETCH;
            end
            
            S3_MEMREAD:    next_state = S4_MEMWB;
            S4_MEMWB:      next_state = S0_FETCH;
            S5_MEMWRITE:   next_state = S0_FETCH;
            S6_EXECUTER:   next_state = S7_ALUWB;
            S7_ALUWB:      next_state = S0_FETCH;
            S8_EXECUTEI:   next_state = S9_ADDIWB;
            S9_ADDIWB:     next_state = S0_FETCH;
            S10_BRANCH:    next_state = S0_FETCH;
            S11_JAL:       next_state = S0_FETCH;
            S12_JALR_CALC: next_state = S13_JALR_JUMP;
            S13_JALR_JUMP: next_state = S0_FETCH;
            
            default: next_state = S0_FETCH;
        endcase
    end
    
    // ========================================================================
    // ImmSrc decoding
    // ========================================================================
    always @(*) begin
        case(opcode)
            7'b0000011, 7'b0010011, 7'b1100111: ImmSrc = 3'b000; // I-type
            7'b0100011: ImmSrc = 3'b001; // S-type
            7'b1100011: ImmSrc = 3'b010; // B-type
            7'b1101111: ImmSrc = 3'b011; // J-type
            7'b0110111, 7'b0010111: ImmSrc = 3'b100; // U-type
            default: ImmSrc = 3'b000;
        endcase
    end
    
    // ========================================================================
    // ByteEn and SignExt decoding
    // ========================================================================
    always @(*) begin
        ByteEn = 2'b10;
        SignExt = 1'b0;
        
        if (opcode == 7'b0000011) begin
            case(funct3)
                3'b000: begin ByteEn = 2'b00; SignExt = 1'b1; end  // LB
                3'b001: begin ByteEn = 2'b01; SignExt = 1'b1; end  // LH
                3'b010: begin ByteEn = 2'b10; SignExt = 1'b0; end  // LW
                3'b100: begin ByteEn = 2'b00; SignExt = 1'b0; end  // LBU
                3'b101: begin ByteEn = 2'b01; SignExt = 1'b0; end  // LHU
                default: begin ByteEn = 2'b10; SignExt = 1'b0; end
            endcase
        end
        else if (opcode == 7'b0100011) begin
            case(funct3)
                3'b000: ByteEn = 2'b00;  // SB
                3'b001: ByteEn = 2'b01;  // SH
                3'b010: ByteEn = 2'b10;  // SW
                default: ByteEn = 2'b10;
            endcase
        end
    end
    
    // ========================================================================
    // Control signals output
    // ========================================================================
    always @(*) begin
        // Default values
        PCWrite = 0;
        Branch = 0;
        MemWrite = 0;
        IRWrite = 0;
        RegWrite = 0;
        IorD = 0;
        MemtoReg = 0;
        RegDst = 0;
        ALUOp = 2'b00;
        ALUSrcA = 2'b00;
        ALUSrcB = 2'b00;
        PCSrc = 2'b00;
        IsJALR = 0;
        
        case(state)
            // ================================================================
            // S0: FETCH
            // ================================================================
            S0_FETCH: begin
                IorD = 0;
                ALUSrcA = 2'b00;    // PC
                ALUSrcB = 2'b01;    // 4
                ALUOp = 2'b00;      // Add
                PCWrite = 1;        // Update PC = PC + 4
                IRWrite = 1;        // Also capture OldPC in Datapath
                PCSrc = 2'b00;      // Select ALUResult (PC+4)
            end
            
            // ================================================================
            // S1: DECODE
            // Calculate Branch/Jump Target: OldPC + Imm
            // ================================================================
            S1_DECODE: begin
                ALUSrcA = 2'b10;    // FIX: Use OldPC (Input 2)
                ALUSrcB = 2'b10;    // Imm
                ALUOp = 2'b00;      // Add
            end
            
            // ================================================================
            // S2: MEMADR
            // ================================================================
            S2_MEMADR: begin
                ALUSrcA = 2'b01;    // A (rs1)
                ALUSrcB = 2'b10;    // Imm
                ALUOp = 2'b00;      // Add
            end
            
            // ================================================================
            // S3: MEMREAD
            // ================================================================
            S3_MEMREAD: begin
                IorD = 1;
            end
            
            // ================================================================
            // S4: MEMWB
            // ================================================================
            S4_MEMWB: begin
                RegDst = 0;
                MemtoReg = 1;
                RegWrite = 1;
            end
            
            // ================================================================
            // S5: MEMWRITE
            // ================================================================
            S5_MEMWRITE: begin
                IorD = 1;
                MemWrite = 1;
            end
            
            // ================================================================
            // S6: EXECUTER
            // ================================================================
            S6_EXECUTER: begin
                ALUSrcA = 2'b01;    // A
                ALUSrcB = 2'b00;    // B
                ALUOp = 2'b10;      // R-type func
            end
            
            // ================================================================
            // S7: ALUWB
            // ================================================================
            S7_ALUWB: begin
                RegDst = 1;
                MemtoReg = 0;
                RegWrite = 1;
            end
            
            // ================================================================
            // S8: EXECUTEI
            // ================================================================
            S8_EXECUTEI: begin
                if(opcode == 7'b0110111) begin // LUI
                    ALUSrcA = 2'b11;    // FIX: Use 0 (Input 3)
                    ALUSrcB = 2'b10;    // Imm
                    ALUOp = 2'b00;      // Add (0 + Imm)
                end
                else if(opcode == 7'b0010111) begin // AUIPC
                    ALUSrcA = 2'b10;    // FIX: Use OldPC (Input 2)
                    ALUSrcB = 2'b10;    // Imm
                    ALUOp = 2'b00;      // Add (OldPC + Imm)
                end
                else begin // Standard I-type ALU
                    ALUSrcA = 2'b01;    // A
                    ALUSrcB = 2'b10;    // Imm
                    ALUOp = 2'b11;      // I-type func
                end
            end
            
            // ================================================================
            // S9: ADDIWB
            // ================================================================
            S9_ADDIWB: begin
                RegDst = 0;
                MemtoReg = 0;
                RegWrite = 1;
            end
            
            // ================================================================
            // S10: BRANCH
            // ================================================================
            S10_BRANCH: begin
                ALUSrcA = 2'b01;    // A
                ALUSrcB = 2'b00;    // B
                ALUOp = 2'b01;      // Sub/Compare
                PCSrc = 2'b01;      // Select ALUOut (calculated in S1) as Target
                Branch = 1;         // Enable PC update if Zero is true
            end
            
            // ================================================================
            // S11: JAL
            // ================================================================
            S11_JAL: begin
                PCSrc = 2'b01;      // Select ALUOut (Target calculated in S1)
                PCWrite = 1;
                RegDst = 0;
                RegWrite = 1;       // Write PC+4 to rd
                IsJALR = 1;         // Signal Datapath to select PC+4
            end
            
            // ================================================================
            // S12: JALR_CALC
            // Target = rs1 + Imm
            // ================================================================
            S12_JALR_CALC: begin
                ALUSrcA = 2'b01;    // A (rs1)
                ALUSrcB = 2'b10;    // Imm
                ALUOp = 2'b00;      // Add
            end
            
            // ================================================================
            // S13: JALR_JUMP
            // ================================================================
            S13_JALR_JUMP: begin
                PCSrc = 2'b01;      // Select ALUOut (Target calculated in S12)
                PCWrite = 1;
                RegDst = 0;
                RegWrite = 1;       // Write PC+4 to rd
                IsJALR = 1;
            end
            
            default: begin
                PCWrite = 0;
                // ... all defaults 0
            end
        endcase
    end
endmodule