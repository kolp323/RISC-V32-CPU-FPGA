`timescale 10ns / 1ns

module EXU (
        // input rst,
        // input clk,

        input   [31:0]  src_A, src_B,
        input   [ 3:0]  op,

        output  [31:0]  result
);
        // alu
        wire    [31:0]  alu_A, alu_B;
        wire    [ 2:0]  ALUop;
        wire    [31:0]  alu_result;

        // shifter
        wire    [31:0]  shifter_A;
        wire    [ 4:0]  shifter_B;
        wire    [ 1:0]  Shiftop;
        wire    [31:0]  shifter_result;
        wire    [31:0]  final_result;
        
       	alu alu_inst(
		.A	 (alu_A	    ),
		.B	 (alu_B	    ),
		.ALUop	 (ALUop     ),
		.Overflow(	    ),
		.CarryOut(	    ),
		.Zero	 (          ),
		.Result	 (alu_result)
	);

	shifter shifter_inst(
		.A	(shifter_A	),
		.B	(shifter_B	),
		.Shiftop(Shiftop	),
		.Result	(shifter_result	)
	);

        assign alu_A = src_A;
        assign alu_B = src_B;
        assign ALUop = op[2:0];

        assign shifter_A = src_A;
        assign shifter_B = src_B[4:0];
        assign Shiftop   =    op[1:0];

        assign result = op[3] ? alu_result : shifter_result;
endmodule