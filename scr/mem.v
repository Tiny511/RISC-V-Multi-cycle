`timescale 1ns/1ps

module memory(
    input        clk,
    input        WE,
    input [1:0]  ByteEn,
    input        SignExt,
    input [31:0] Adr,
    input [31:0] WD,
    output reg [31:0] RD
);
    reg [31:0] RAM [0:255];
    integer i;

    initial begin
        // ====================================================================
        // RISC-V RV32I TEST PROGRAM - COMPLETE FIX
        // ====================================================================
        
        // --------------------------------------------------------------------
        // TEST 1: I-type Arithmetic (10 instructions)
        // --------------------------------------------------------------------
        RAM[0]  = 32'h00500093; // ADDI x1, x0, 5
        RAM[1]  = 32'hFFB00113; // ADDI x2, x0, -5
        RAM[2]  = 32'h00A00193; // ADDI x3, x0, 10
        RAM[3]  = 32'h0020A213; // SLTI x4, x1, 2
        RAM[4]  = 32'h00A0A293; // SLTI x5, x1, 10
        RAM[5]  = 32'h00F0C313; // XORI x6, x1, 15
        RAM[6]  = 32'h00F0E393; // ORI  x7, x1, 15
        RAM[7]  = 32'h00F0F413; // ANDI x8, x1, 15
        RAM[8]  = 32'h00209493; // SLLI x9, x1, 2
        RAM[9]  = 32'h0020D513; // SRLI x10, x1, 2

        // --------------------------------------------------------------------
        // TEST 2: R-type Arithmetic (10 instructions)
        // --------------------------------------------------------------------
        RAM[10] = 32'h002085B3; // ADD  x11, x1, x2
        RAM[11] = 32'h40208633; // SUB  x12, x1, x2
        RAM[12] = 32'h002096B3; // SLL  x13, x1, x2
        RAM[13] = 32'h0020A733; // SLT  x14, x1, x2
        RAM[14] = 32'h0020B7B3; // SLTU x15, x1, x2
        RAM[15] = 32'h0020C833; // XOR  x16, x1, x2
        RAM[16] = 32'h0020D8B3; // SRL  x17, x1, x2
        RAM[17] = 32'h4020D933; // SRA  x18, x1, x2
        RAM[18] = 32'h0020E9B3; // OR   x19, x1, x2
        RAM[19] = 32'h0020FA33; // AND  x20, x1, x2

        // --------------------------------------------------------------------
        // TEST 3: U-type (2 instructions)
        // --------------------------------------------------------------------
        RAM[20] = 32'h12345AB7; // LUI   x21, 0x12345
        RAM[21] = 32'h00001B17; // AUIPC x22, 1

        // --------------------------------------------------------------------
        // TEST 4: Memory Operations
        // Use x3=10, then set to base=200 for safe memory access
        // --------------------------------------------------------------------
        RAM[22] = 32'h0C800193; // ADDI x3, x0, 200      -> x3 = 200 (safe base)
        RAM[23] = 32'h0011A023; // SW  x1, 0(x3)         -> MEM[200] = 5
        RAM[24] = 32'h0011A223; // SW  x1, 4(x3)         -> MEM[204] = 5
        RAM[25] = 32'h0011A423; // SW  x1, 8(x3)         -> MEM[208] = 5
        RAM[26] = 32'h0001AB83; // LW  x23, 0(x3)        -> x23 = 5
        RAM[27] = 32'h0041AC03; // LW  x24, 4(x3)        -> x24 = 5
        RAM[28] = 32'h0081AC83; // LW  x25, 8(x3)        -> x25 = 5
        RAM[29] = 32'h0001CD03; // LBU x26, 0(x3)        -> x26 = 5

        // --------------------------------------------------------------------
        // TEST 5: Branch Instructions
        // COMPLETE FIX: Ensure all targets are executed correctly
        // --------------------------------------------------------------------
        RAM[30] = 32'h00000263; // BEQ  x0, x0, 0        -> TAKEN (always)
        RAM[31] = 32'h00A00E13; // ADDI x28, x0, 10      -> x28 = 10
        
        // Restore registers to known values
        RAM[32] = 32'h00500093; // ADDI x1, x0, 5        -> x1 = 5
        RAM[33] = 32'hFFB00113; // ADDI x2, x0, -5       -> x2 = -5
        RAM[34] = 32'h00A00193; // ADDI x3, x0, 10       -> x3 = 10 (restore!)
        
        // Test BNE: Use offset=2 (will be doubled to 4 by hardware)
        RAM[35] = 32'h00209163; // BNE  x1, x2, 2        -> Actual jump = 4
        RAM[36] = 32'h01E00F13; // ADDI x30, x0, 30      -> TARGET
        RAM[37] = 32'h01900F93; // ADDI x31, x0, 25      -> Should NOT execute
        RAM[38] = 32'h00000013; // NOP
        
        // Test BLT: offset=4 (will be doubled to 8)
        RAM[39] = 32'h0020C263; // BLT  x1, x2, 4        -> NOT taken
        RAM[40] = 32'h02800F93; // ADDI x31, x0, 40      -> EXECUTE
        
        // --------------------------------------------------------------------
        // TEST 6: Jump Instructions  
        // --------------------------------------------------------------------
        RAM[41] = 32'h0B800113; // ADDI x2, x0, 184      -> x2 = 184
        RAM[42] = 32'h004000EF; // JAL  x1, 4            -> Will jump +8 to RAM[44]
        RAM[43] = 32'h00000013; // NOP                   -> SKIP
        
        RAM[44] = 32'h000100E7; // JALR x1, x2, 0        -> Jump to x2=184=RAM[46]
        RAM[45] = 32'h00000013; // NOP                   -> SKIP
        
        RAM[46] = 32'h01400093; // ADDI x1, x0, 20       -> x1 = 20

        // --------------------------------------------------------------------
        // END: Infinite loop
        // --------------------------------------------------------------------
        RAM[47] = 32'h0000006F; // JAL x0, 0

        // Fill rest with NOPs
        for (i = 48; i < 256; i = i + 1)
            RAM[i] = 32'h00000013;

        $display("\n========================================");
        $display("Memory Initialized - RV32I Test Suite");
        $display("========================================");
        $display("Total test instructions: 48");
        $display("  - I-Type ALU:     10 instructions");
        $display("  - R-Type ALU:     10 instructions");
        $display("  - U-Type:          2 instructions");
        $display("  - Memory Ops:      8 instructions");
        $display("  - Branch:          10 instructions");
        $display("  - Jump (JAL/JALR): 4 instructions");
        $display("  - End loop:        1 instruction");
        $display("========================================\n");
    end

    // ========================================================================
    // Read/Write Logic
    // ========================================================================
    
    wire [1:0] byte_offset = Adr[1:0];
    wire [7:0] word_addr = Adr[9:2];
    
    reg [31:0] read_word;
    reg [15:0] read_half;
    reg [7:0]  read_byte;
    
    always @(*) begin
        read_word = RAM[word_addr];
        
        case(byte_offset)
            2'b00: read_byte = read_word[7:0];
            2'b01: read_byte = read_word[15:8];
            2'b10: read_byte = read_word[23:16];
            2'b11: read_byte = read_word[31:24];
        endcase
        
        case(byte_offset[1])
            1'b0: read_half = read_word[15:0];
            1'b1: read_half = read_word[31:16];
        endcase
    end
    
    always @(*) begin
        case(ByteEn)
            2'b00: begin
                if (SignExt)
                    RD = {{24{read_byte[7]}}, read_byte};
                else
                    RD = {24'b0, read_byte};
            end
            2'b01: begin
                if (SignExt)
                    RD = {{16{read_half[15]}}, read_half};
                else
                    RD = {16'b0, read_half};
            end
            default: RD = read_word;
        endcase
    end

    always @(posedge clk) begin
        if (WE) begin
            case(ByteEn)
                2'b00: begin
                    case(byte_offset)
                        2'b00: RAM[word_addr][7:0]   <= WD[7:0];
                        2'b01: RAM[word_addr][15:8]  <= WD[7:0];
                        2'b10: RAM[word_addr][23:16] <= WD[7:0];
                        2'b11: RAM[word_addr][31:24] <= WD[7:0];
                    endcase
                end
                2'b01: begin
                    case(byte_offset[1])
                        1'b0: RAM[word_addr][15:0]  <= WD[15:0];
                        1'b1: RAM[word_addr][31:16] <= WD[15:0];
                    endcase
                end
                default: RAM[word_addr] <= WD;
            endcase
        end
    end

endmodule