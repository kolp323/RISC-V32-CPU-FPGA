`timescale 10 ns / 1 ns

`define DATA_WIDTH 32
`define SHOP_WIDTH 2

module shifter (
	input  [`DATA_WIDTH - 1:0] A,
	input  [              4:0] B,
	input  [              1:0] Shiftop,
	output [`DATA_WIDTH - 1:0] Result
);
	// TODO: Please add your logic code here

	//operations_params
	localparam SLL = `SHOP_WIDTH'b00; // left shift
	localparam SRA = `SHOP_WIDTH'b11; // arithmetic right shift
	localparam SRL = `SHOP_WIDTH'b10; // logical right shift

	wire op_sll, op_sra, op_srl;
	assign op_sll = (Shiftop === SLL);
	assign op_sra = (Shiftop === SRA);
	assign op_srl = (Shiftop === SRL);

	//转换为有符号数
	wire signed [`DATA_WIDTH - 1:0] A_signed;
	assign A_signed = A;

	assign Result =   {`DATA_WIDTH{op_sll}} & $signed(A_signed  << B)
			| {`DATA_WIDTH{op_sra}} & $signed(A_signed >>> B) // $signed()强制按有符号数处理
			| {`DATA_WIDTH{op_srl}} & $signed(A_signed  >> B);
endmodule
