`timescale 10 ns / 1 ns

`define DATA_WIDTH 32

module alu(
	input  [`DATA_WIDTH - 1:0]  A,
	input  [`DATA_WIDTH - 1:0]  B,
	input  [              2:0]  ALUop,
	output                      Overflow, // 有符号数加/减的溢出
	output                      CarryOut, // 无符号数加/减的进位/借位
	output                      Zero,
	output [`DATA_WIDTH - 1:0]  Result
);
	// 操作编码
	localparam  SUB = 3'b000; //SUB 000 
	localparam  ADD = 3'b001; //ADD 001
	localparam  SLT = 3'b010; //SLT 010
	localparam SLTU = 3'b011; //SLTU 011
	localparam  XOR = 3'b100; //XOR 100
	localparam   OR = 3'b110; //OR 110
	localparam  AND = 3'b111; //AND 111 


	wire [`DATA_WIDTH - 1:0] A_AND_B, A_OR_B, A_XOR_B, S;  // S为加减法本位结果
	wire 			 op_and, op_or, op_add, op_sub, op_slt, op_xor, op_sltu; //运算操作
	wire 			 sign_A, sign_transB, sign_S;
	wire 			 reverse_sign;
	wire [`DATA_WIDTH - 1:0] trans_B; // 减或比较为B反码，其他为原码
	wire 			 cout; // 加减法进位结果
	wire 			 slt_res, sltu_res; // 比较结果

	//获取操作信号
	assign op_and = (ALUop == AND);
	assign op_or  = (ALUop == OR);
	assign op_xor = (ALUop == XOR);
	assign op_add = (ALUop == ADD);
	assign op_sub = (ALUop == SUB);
	assign op_slt = (ALUop == SLT);
	assign op_sltu = (ALUop == SLTU);

	//获取符号
	assign sign_A = A[`DATA_WIDTH - 1];
	assign sign_transB = trans_B[`DATA_WIDTH - 1];
	assign sign_S = S[`DATA_WIDTH - 1];

	assign reverse_sign = op_sub || op_slt || op_sltu; // 减或比较操作时为1，其余为0
	assign trans_B = B^{`DATA_WIDTH{reverse_sign}}; // 减或比较操作时为B反码，其余为原码

	// AND
	assign A_AND_B = A & B;

	// OR
	assign A_OR_B = A | B;

	// XOR
	assign A_XOR_B = A ^ B;


	// 唯一加法器
	//加法时：reverse_sign = 0，即A + B
	//减法或比较时：reverse_sign = 1，即A + B的补码
	assign {cout, S} = A + trans_B + {31'b0, reverse_sign}; 

	//slt
	//A<B 1; A>=B 0
	//利用A-B的结果，如果S为1，则A<B，否则A>=B；但正数减负数并溢出时S为1，负数减正数溢出时S为0
	assign slt_res = (sign_S != Overflow);

	//sltu
	//A-B借位时（cout = 0），A<B
	assign sltu_res = !cout;

	//输出结果
	// 加法AB同符号且与S符号不同、减法AB异号且S与A异号
	assign Overflow = (sign_A == sign_transB) && (sign_A != sign_S);
	// 加法时cout = 1；减法cout = 0 (因为减法使用的是补码加法，不进位就是借位)
	assign CarryOut = op_add && cout || op_sub && !cout;
	assign Zero = !(|Result);
	assign Result = A_AND_B & {`DATA_WIDTH{op_and}}	  	  |
			A_OR_B  & {`DATA_WIDTH{op_or}}            |
			A_XOR_B & {`DATA_WIDTH{op_xor}}           |
			S       & {`DATA_WIDTH{op_add || op_sub}} |
		      	{31'b0, slt_res} & {`DATA_WIDTH{op_slt }} |
			{31'b0,sltu_res} & {`DATA_WIDTH{op_sltu}};
endmodule
