`timescale 1ns/1ps

module tb_riscv_multicycle;
    // Testbench signals
    reg clk;
    reg reset;
    wire done;

    // Instantiate the processor
    riscv_multicycle uut (
        .clk(clk),
        .reset(reset),
        .done(done)
    );

    // Clock generation - 10ns period (100MHz)
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // Variables for monitoring
    integer i;
    integer instr_count;
    integer cycle_count;
    reg [31:0] prev_pc;

    // Instruction decoder task
    task decode_instruction;
        input [31:0] instr;
        input [31:0] pc;
        reg [6:0] opcode;
        reg [4:0] rd, rs1, rs2;
        reg [2:0] funct3;
        reg [6:0] funct7;
        reg [31:0] imm;
        begin
            opcode = instr[6:0];
            rd = instr[11:7];
            rs1 = instr[19:15];
            rs2 = instr[24:20];
            funct3 = instr[14:12];
            funct7 = instr[31:25];

            $write("  [%3d] PC=0x%h: 0x%h  ", instr_count, pc, instr);

            case(opcode)
                7'b0000011: begin // I-Type Load
                    imm = {{20{instr[31]}}, instr[31:20]};
                    case(funct3)
                        3'b000: $display("lb x%0d, %0d(x%0d)", rd, $signed(imm), rs1);
                        3'b001: $display("lh x%0d, %0d(x%0d)", rd, $signed(imm), rs1);
                        3'b010: $display("lw x%0d, %0d(x%0d)", rd, $signed(imm), rs1);
                        3'b100: $display("lbu x%0d, %0d(x%0d)", rd, $signed(imm), rs1);
                        3'b101: $display("lhu x%0d, %0d(x%0d)", rd, $signed(imm), rs1);
                        default: $display("unknown load type");
                    endcase
                end
                7'b0100011: begin // S-Type Store
                    imm = {{20{instr[31]}}, instr[31:25], instr[11:7]};
                    case(funct3)
                        3'b000: $display("sb x%0d, %0d(x%0d)", rs2, $signed(imm), rs1);
                        3'b001: $display("sh x%0d, %0d(x%0d)", rs2, $signed(imm), rs1);
                        3'b010: $display("sw x%0d, %0d(x%0d)", rs2, $signed(imm), rs1);
                        default: $display("unknown store type");
                    endcase
                end
                7'b1100011: begin // B-Type Branch
                    imm = {{19{instr[31]}}, instr[31], instr[7], instr[30:25], instr[11:8], 1'b0};
                    case(funct3)
                        3'b000: $display("beq x%0d, x%0d, %0d", rs1, rs2, $signed(imm));
                        3'b001: $display("bne x%0d, x%0d, %0d", rs1, rs2, $signed(imm));
                        3'b100: $display("blt x%0d, x%0d, %0d", rs1, rs2, $signed(imm));
                        3'b101: $display("bge x%0d, x%0d, %0d", rs1, rs2, $signed(imm));
                        3'b110: $display("bltu x%0d, x%0d, %0d", rs1, rs2, $signed(imm));
                        3'b111: $display("bgeu x%0d, x%0d, %0d", rs1, rs2, $signed(imm));
                        default: $display("unknown branch type");
                    endcase
                end
                7'b0110011: begin // R-Type Arithmetic
                    case(funct3)
                        3'b000: case(funct7)
                                    7'b0000000: $display("add x%0d, x%0d, x%0d", rd, rs1, rs2);
                                    7'b0100000: $display("sub x%0d, x%0d, x%0d", rd, rs1, rs2);
                                    default: $display("unknown R-type (add/sub)");
                                 endcase
                        3'b001: $display("sll x%0d, x%0d, x%0d", rd, rs1, rs2);
                        3'b010: $display("slt x%0d, x%0d, x%0d", rd, rs1, rs2);
                        3'b011: $display("sltu x%0d, x%0d, x%0d", rd, rs1, rs2);
                        3'b100: $display("xor x%0d, x%0d, x%0d", rd, rs1, rs2);
                        3'b101: case(funct7)
                                    7'b0000000: $display("srl x%0d, x%0d, x%0d", rd, rs1, rs2);
                                    7'b0100000: $display("sra x%0d, x%0d, x%0d", rd, rs1, rs2);
                                    default: $display("unknown shift right");
                                 endcase
                        3'b110: $display("or x%0d, x%0d, x%0d", rd, rs1, rs2);
                        3'b111: $display("and x%0d, x%0d, x%0d", rd, rs1, rs2);
                        default: $display("unknown R-type operation");
                    endcase
                end
                7'b0010011: begin // I-Type Arithmetic
                    imm = {{20{instr[31]}}, instr[31:20]};
                    case(funct3)
                        3'b000: $display("addi x%0d, x%0d, %0d", rd, rs1, $signed(imm));
                        3'b010: $display("slti x%0d, x%0d, %0d", rd, rs1, $signed(imm));
                        3'b011: $display("sltiu x%0d, x%0d, %0d", rd, rs1, imm);
                        3'b100: $display("xori x%0d, x%0d, 0x%h", rd, rs1, imm);
                        3'b110: $display("ori x%0d, x%0d, 0x%h", rd, rs1, imm);
                        3'b111: $display("andi x%0d, x%0d, 0x%h", rd, rs1, imm);
                        3'b001: $display("slli x%0d, x%0d, %0d", rd, rs1, instr[24:20]);
                        3'b101: begin
                            if(funct7[5])
                                $display("srai x%0d, x%0d, %0d", rd, rs1, instr[24:20]);
                            else
                                $display("srli x%0d, x%0d, %0d", rd, rs1, instr[24:20]);
                        end
                        default: $display("unknown I-type operation");
                    endcase
                end
                7'b1101111: begin // J-Type Jump
                    imm = {{12{instr[31]}}, instr[19:12], instr[20], instr[30:21], 1'b0};
                    $display("jal x%0d, %0d", rd, $signed(imm));
                end
                7'b1100111: begin // I-Type Jump and Link Register
                    imm = {{20{instr[31]}}, instr[31:20]};
                    $display("jalr x%0d, x%0d, %0d", rd, rs1, $signed(imm));
                end
                7'b0110111: begin // U-Type LUI
                    imm = {instr[31:12], 12'b0};
                    $display("lui x%0d, 0x%h", rd, imm[31:12]);
                end
                7'b0010111: begin // U-Type AUIPC
                    imm = {instr[31:12], 12'b0};
                    $display("auipc x%0d, 0x%h", rd, imm[31:12]);
                end
                default: begin
                    $display("UNKNOWN OPCODE: 0x%h", opcode);
                end
            endcase
        end
    endtask

    // Simulation start
    initial begin
        // Initialize waveform dump
        $dumpfile("riscv_multicycle_tb.vcd");
        $dumpvars(0, tb_riscv_multicycle);

        // Dump all registers
        for (i = 0; i < 32; i = i + 1) begin
            $dumpvars(0, uut.dp.rf.registers[i]);
        end
        
        // Dump important datapath signals
        $dumpvars(0, uut.dp.PC);
        $dumpvars(0, uut.dp.Instr);
        $dumpvars(0, uut.dp.Adr);
        $dumpvars(0, uut.dp.MemData);
        $dumpvars(0, uut.dp.ALUResult);
        $dumpvars(0, uut.dp.ALUOut);
        $dumpvars(0, uut.dp.Result);
        $dumpvars(0, uut.dp.SrcA);
        $dumpvars(0, uut.dp.SrcB);
        $dumpvars(0, uut.dp.PCPlus4);
        $dumpvars(0, uut.cu.state);
        $dumpvars(0, uut.PCEn);

        // Print header
        $display("\n========================================");
        $display("RISC-V RV32I Multicycle Processor Test");
        $display("========================================\n");

        // Reset sequence
        instr_count = 0;
        cycle_count = 0;
        prev_pc = 32'hFFFFFFFF;

        $display("Starting reset sequence...");
        reset = 1;
        #25;  // Hold reset for 2.5 cycles
        reset = 0;  // Release reset
        $display("Reset released, starting execution...\n");

        // Run for enough cycles to execute all instructions
        #5000;

        // Print final register state
        $display("\n========================================");
        $display("Final Register File:");
        $display("========================================");
        $display("x0  (zero) = 0x%08h", uut.dp.rf.registers[0]);
        for (i = 1; i < 32; i = i + 1) begin
            if (uut.dp.rf.registers[i] != 0)
                $display("x%-2d        = 0x%08h (%0d)", i, uut.dp.rf.registers[i], $signed(uut.dp.rf.registers[i]));
        end

        // Verification
        $display("\n========================================");
        $display("Verification:");
        $display("========================================");
        
        // Test I-type results (after all tests complete)
        if (uut.dp.rf.registers[1] == 32'h00000014)
            $display("[PASS] x1 = 20 (Final value after JALR test)");
        else
            $display("[FAIL] x1 = 0x%h (expected 20 after JALR)", uut.dp.rf.registers[1]);
            
        if (uut.dp.rf.registers[2] == 32'h000000B8)
            $display("[PASS] x2 = 184 (Final value for JALR address)");
        else
            $display("[FAIL] x2 = 0x%h (expected 184)", uut.dp.rf.registers[2]);
            
        if (uut.dp.rf.registers[3] == 32'h0000000A)
            $display("[PASS] x3 = 10 (ADDI x3,x0,10)");
        else
            $display("[FAIL] x3 = 0x%h (expected 10)", uut.dp.rf.registers[3]);
            
        // Test R-type results
        if (uut.dp.rf.registers[11] == 32'h00000000)
            $display("[PASS] x11 = 0 (ADD: 5 + (-5) = 0)");
        else
            $display("[FAIL] x11 = 0x%h (expected 0)", uut.dp.rf.registers[11]);
            
        if (uut.dp.rf.registers[12] == 32'h0000000A)
            $display("[PASS] x12 = 10 (SUB: 5 - (-5) = 10)");
        else
            $display("[FAIL] x12 = 0x%h (expected 10)", uut.dp.rf.registers[12]);
            
        if (uut.dp.rf.registers[19] == 32'hFFFFFFFF)
            $display("[PASS] x19 = 0xFFFFFFFF (OR: 5 | -5)");
        else
            $display("[FAIL] x19 = 0x%h (expected 0xFFFFFFFF)", uut.dp.rf.registers[19]);
            
        // Test U-type results
        if (uut.dp.rf.registers[21] == 32'h12345000)
            $display("[PASS] x21 = 0x12345000 (LUI)");
        else
            $display("[FAIL] x21 = 0x%h (expected 0x12345000)", uut.dp.rf.registers[21]);
            
        // Test Load/Store results
        if (uut.dp.rf.registers[23] == 32'h00000005)
            $display("[PASS] x23 = 5 (LW from memory)");
        else
            $display("[FAIL] x23 = 0x%h (expected 5)", uut.dp.rf.registers[23]);
            
        // Test Branch results
        if (uut.dp.rf.registers[28] == 32'h0000000A)
            $display("[PASS] x28 = 10 (BEQ not taken, instruction executed)");
        else
            $display("[FAIL] x28 = 0x%h (expected 10)", uut.dp.rf.registers[28]);
            
        if (uut.dp.rf.registers[30] == 32'h0000001E)
            $display("[PASS] x30 = 30 (BLT not taken, instruction executed)");
        else
            $display("[FAIL] x30 = 0x%h (expected 30)", uut.dp.rf.registers[30]);
            
        if (uut.dp.rf.registers[31] == 32'h00000028)
            $display("[PASS] x31 = 40 (BGE taken, target executed)");
        else
            $display("[FAIL] x31 = 0x%h (expected 40)", uut.dp.rf.registers[31]);

        // Output statistics
        $display("\n========================================");
        $display("Statistics:");
        $display("========================================");
        $display("Total instructions executed: %0d", instr_count);
        $display("Total cycles: %0d", cycle_count);
        if (instr_count > 0)
            $display("Average CPI: %.2f", $itor(cycle_count) / $itor(instr_count));
        $display("========================================\n");

        $finish;
    end

    // Monitor instruction fetches and cycle count  
    always @(posedge clk) begin
        if (!reset) begin
            cycle_count = cycle_count + 1;

            // Detect when new instruction is fetched
            // Use PC from beginning of FETCH cycle (before it gets updated)
            if (uut.cu.IRWrite) begin
                instr_count = instr_count + 1;
                // PC has already been updated by +4, so subtract 4 to get original address
                decode_instruction(uut.dp.MemData, uut.dp.PC - 32'd4);
            end
        end
    end

    // Monitor register writes
    always @(posedge clk) begin
        if (!reset && uut.cu.RegWrite && uut.dp.WriteReg != 0) begin
            $display("        └─> x%0d = 0x%08h (%0d)", 
                     uut.dp.WriteReg, uut.dp.WriteData, $signed(uut.dp.WriteData));
        end
    end

    // Monitor branches and jumps
    always @(posedge clk) begin
        if (!reset) begin
            // Use branch_taken signal from branch_logic for accurate monitoring
            if (uut.branch_taken) begin
                $display("        └─> BRANCH TAKEN to 0x%h", uut.dp.ALUOut);
            end
            if (uut.cu.state == 4'd11) begin // S11_JAL
                $display("        └─> JAL to 0x%h", uut.dp.ALUOut);
            end
            if (uut.cu.state == 4'd13) begin // S13_JALR_JUMP
                $display("        └─> JALR to 0x%h", uut.dp.ALUOut);
            end
        end
    end

    // Timeout watchdog
    initial begin
        #10000;
        $display("\n[WARNING] Simulation timeout - may be stuck in infinite loop");
        $finish;
    end

endmodule