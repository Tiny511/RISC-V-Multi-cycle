`timescale 1ns/1ps

module imm_gen (
    input wire [31:7] instr,
    input wire [2:0] immsrc,
    output reg [31:0] immext
);
    /*
    ImmSrc encoding:
    000: I-type (imm[11:0])
    001: S-type (imm[11:5] + imm[4:0])
    010: B-type (imm[12|10:5] + imm[4:1|11] << 1)
    011: J-type (imm[20|10:1|11|19:12] << 1)
    100: U-type (imm[31:12] << 12)
    */

    always @(*) begin
        case (immsrc)
            3'b000: begin // I-type: imm[11:0] = instr[31:20]
                immext = {{20{instr[31]}}, instr[31:20]};
            end
            
            3'b001: begin // S-type: imm[11:5|4:0] = instr[31:25|11:7]
                immext = {{20{instr[31]}}, instr[31:25], instr[11:7]};
            end
            
            3'b010: begin // B-type: imm[12|10:5|4:1|11] << 1
                immext = {{19{instr[31]}}, instr[31], instr[7], instr[30:25], instr[11:8], 1'b0};
            end
            
            3'b011: begin // J-type: imm[20|10:1|11|19:12] << 1
                immext = {{11{instr[31]}}, instr[31], instr[19:12], instr[20], instr[30:21], 1'b0};
            end
            
            3'b100: begin // U-type: imm[31:12] << 12 (LUI, AUIPC)
                immext = {instr[31:12], 12'b0};
            end
            
            default: begin
                immext = 32'b0;
            end
        endcase
    end
endmodule