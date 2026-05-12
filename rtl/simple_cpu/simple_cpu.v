`timescale 10ns / 1ns

`define DATA_WIDTH 32
`define ADDR_WIDTH 5  // 寄存器地址宽度
`define STRB_WIDTH 4

module simple_cpu(
	input             clk,
	input             rst,

	output reg[31:0]     PC,
	input  [31:0]     Instruction,

	output [31:0]     Address,
	output            MemWrite,
	output [31:0]     Write_data,
	output [ 3:0]     Write_strb,

	input  [31:0]     Read_data,
	output            MemRead
);

	// THESE THREE SIGNALS ARE USED IN OUR TESTBENCH
	// PLEASE DO NOT MODIFY SIGNAL NAMES
	// AND PLEASE USE THEM TO CONNECT PORTS
	// OF YOUR INSTANTIATION OF THE REGISTER FILE MODULE
	wire			RF_wen;
	wire [4:0]		RF_waddr;
	wire [31:0]		RF_wdata;

	// TODO: PLEASE ADD YOUR CODE BELOW
	
	// ALUop
	localparam  AND = 3'b000;
	localparam   OR = 3'b001;
	localparam  XOR = 3'b100;
	localparam  NOR = 3'b101;
	localparam  ADD = 3'b010;
	localparam  SUB = 3'b110;
	localparam  SLT = 3'b111;
	localparam SLTU = 3'b011;

	/*======================================================================================================*/
	/*		                            变量声明						 	 */
	/*======================================================================================================*/
	// 指令译码
	wire [5:0]  opcode, funct;
	wire [4:0]  rs, rt, rd, shamt;
	wire [15:0] imm;
	wire [25:0] instr_index;
	wire R_Type, REGIMM, J_Type, I_branch, I_alu, I_read, I_write; 
		wire R_alu, R_shift, R_jump, R_mov; // R_Type
		wire b, h, w, wl, wr 		  ; // I_read、I_write
	wire lui; // 单独处理lui

	// alu
	wire [`DATA_WIDTH - 1:0] imm_sign_ext, imm_zero_ext;
	wire [`DATA_WIDTH - 1:0] alu_A, alu_B, alu_result;
	wire [2:0] 		 ALUop;
	wire 			 Zero;

	// shifter
	wire [`DATA_WIDTH - 1:0] shifter_A, shifter_result;
	wire [`ADDR_WIDTH - 1:0] shifter_B;
	wire [1:0] 		 Shiftop;

	// reg_file
	// wire 			 wen;
	// wire [`ADDR_WIDTH - 1:0] RF_waddr;
	wire [`ADDR_WIDTH - 1:0] RF_raddr1, RF_raddr2;
	// wire [`DATA_WIDTH - 1:0] RF_wdata;
	wire [`DATA_WIDTH - 1:0] RF_rdata1, RF_rdata2;

	// memory
	wire [`DATA_WIDTH - 1:0] aligned_data;
	wire  			 addr_mod0, addr_mod1, addr_mod2, addr_mod3; // 内存读写地址（PC和Address）全部采用4-byte对齐的地址		

	// PC
	wire 				branch_sign; 	// 条件跳转信号 
	wire [`DATA_WIDTH - 1:0]	new_PC; 	// 新的跳转地址
	wire [`DATA_WIDTH - 1:0]	PC_follow;   	// 下一个PC
	wire [`DATA_WIDTH - 1:0]	PC_step;	// 到达下一个PC的步长

	// wire   debug_sign;
	// assign debug_sign = 1'b0;
	/*======================================================================================================*/
	/*		                            模块实例化						 	 */
	/*======================================================================================================*/
	alu alu_inst(
		.A	 (alu_A	    ),
		.B	 (alu_B     ),
		.ALUop	 (ALUop     ),
		// .Overflow(Overflow  ),
		// .CarryOut(CarryOut  ),
		.Zero	 (Zero      ),
		.Result	 (alu_result)
	);

	shifter shifter_inst(
		.A	(shifter_A	),
		.B	(shifter_B	),
		.Shiftop(Shiftop	),
		.Result	(shifter_result	)
	);

	reg_file reg_file_inst(
		.clk	(clk	  ),
		.waddr	(RF_waddr ),
		.raddr1	(RF_raddr1),
		.raddr2	(RF_raddr2),
		.wen	(RF_wen	  ),
		.wdata	(RF_wdata ),
		.rdata1	(RF_rdata1),
		.rdata2	(RF_rdata2)
	);



	/*======================================================================================================*/
	/*		                             指令译码						 	 */
	/*======================================================================================================*/

	/* 解析指令 */
	assign opcode	 	= Instruction[31:26];
	assign rs    		= Instruction[25:21];
	assign rt     		= Instruction[20:16];
	assign rd     		= Instruction[15:11];
	assign shamt  		= Instruction[10: 6];
	assign funct  		= Instruction[ 5: 0];
	assign imm    		= Instruction[15: 0];
	assign instr_index	= Instruction[25: 0];

	/* 产生控制信号 */
	assign R_Type = !(|opcode); // 000000
		assign R_alu   = R_Type && funct[5];
		assign R_shift = R_Type && !funct[5] && !funct[3];
		assign R_jump  = R_Type && ({funct[5:3], funct[1]} == 4'b0010);
		assign R_mov   = R_Type && ({funct[5:3], funct[1]} == 4'b0011);
	assign REGIMM   =  !(|opcode[5:1])  && opcode[0]; // 000001
	assign J_Type   = (!(|opcode[5:2])) && opcode[1]; // 00001x
	assign I_branch = (!(|opcode[5:3])) && opcode[2]; // 0001xx
	assign I_alu    = (!(|opcode[5:4])) && opcode[3]; // 001xxx
		assign lui = (&opcode[3:0]); 	   // 001111
	assign I_read   = opcode[5] && !opcode[3]; // 100xxx
	assign I_write  = opcode[5] &&  opcode[3]; // 101xxx
		assign b  = (opcode[1:0] == 2'b00 );// k  mod4=0,1,2,3
		assign h  = (opcode[1:0] == 2'b01 );// 2k mod4=0,2
		assign w  = (opcode[1:0] == 2'b11 );// 4k mod4=0
		assign wl = (opcode[2:0] == 3'b010);// 从有效地址开始，向左（低地址方向）加载1-4个字节到寄存器的高位
		assign wr = (opcode[2:1] == 2'b11 );// 从有效地址开始，向右（高地址方向）加载1-4个字节到寄存器的低位



	/*======================================================================================================*/
	/*		                             reg_fie						 	 */
	/*======================================================================================================*/
	assign RF_raddr1 = rs;
	assign RF_raddr2 = rt;
	assign RF_waddr  = {`ADDR_WIDTH{R_alu  || R_shift || R_mov}} & rd| // addu-sltu、sll-srlv、movz-movn
			   {`ADDR_WIDTH{I_alu  || I_read	  }} & rt| // addiu-sltiu(包括lui)、lw-lwr
			   {`ADDR_WIDTH{R_jump && funct[0]        }} & rd| // jalr
			   {`ADDR_WIDTH{J_Type && opcode[0]       }}     ; // jal
	assign RF_wdata  = {`DATA_WIDTH{R_alu   || I_alu && !lui}} & alu_result    | // addu-sltu、addiu-sltiu
			   {`DATA_WIDTH{R_shift 		}} & shifter_result| // sll-srlv、sllv-srlv
			   {`DATA_WIDTH{R_mov		  	}} & RF_rdata1     | // movz-movn
			   {`DATA_WIDTH{R_jump  || J_Type 	}} & PC_follow     | // jalr、jal; j和jr的wen=0
			   {`DATA_WIDTH{lui	  		}} & {imm, 16'b0}  | // lui
			   {`DATA_WIDTH{I_read		  	}} & aligned_data  ; // lw-lwr
	assign RF_wen    = 	R_alu 		    		|| 
				R_shift 	    		|| 
				R_mov  	&& (Zero ^ funct[0])	|| 
				I_alu 	 	    		|| 
				I_read		    		|| 
				R_jump	&&  	   funct[0] 	||
				J_Type 	&& 	  opcode[0] 	;

	/*======================================================================================================*/
	/*		                             alu						 	 */
	/*======================================================================================================*/
	assign imm_sign_ext = {{16{imm[15]}}, imm};
	assign imm_zero_ext = { 16'b0,        imm};
	
	assign alu_A =  {`DATA_WIDTH{!R_mov					}} 	& RF_rdata1   ; // movz、movn需要alu_A为0
	assign alu_B =  {`DATA_WIDTH{ R_alu || R_mov || I_branch && !opcode[1]	}} 	& RF_rdata2   | // addu-sltu、movz-movn、beq、bne
		        {`DATA_WIDTH{ I_alu 			 && !opcode[2]	}}	& imm_sign_ext| // addiu、slti、sltiu
		        {`DATA_WIDTH{ I_alu 			 &&  opcode[2]	}}    	& imm_zero_ext| // (lui)、andi、ori、xori
			{`DATA_WIDTH{I_read || I_write				}}    	& imm_sign_ext; // lw-lwr、sb-awr

	assign ALUop =  {3{R_alu && (funct [3:2] == 2'b00)}} & { funct[1],  2'b10	   }| // add、addu、sub、subu
			{3{R_alu && (funct [3:2] == 2'b01)}} & { funct[1],  1'b0,  funct[0]}| // and、or、xor、nor
			{3{R_alu && (funct [3:2] == 2'b10)}} & {~funct[0],  2'b11	   }| // slt、sltu
			{3{I_alu && (opcode[2:1] == 2'b00)}} & {opcode[1],  2'b10	   }| // addiu
			{3{I_alu && (opcode[ 2 ] == 1'b1 )}} & {opcode[1],  1'b0, opcode[0]}| // andi、ori、xori
			{3{I_alu && (opcode[2:1] == 2'b01)}} & {~opcode[0], 2'b11	   }| // slti、sltiu
			{3{I_branch && !opcode[1] || R_mov}} & SUB 	    		    | // movz-movn、beq、bne
			{3{I_branch &&  opcode[1]	  }} & SUB		            | // blez、bgtz  ≤和>不便于用slt区分
			{3{REGIMM			  }} & SLT			    | // bltz、bgez
			{3{I_read || I_write		  }} & ADD			    ; // lw-lwr、sb-awr; alu_result为操作开始的位置，但并非输出的address，需要4byte对齐

	/*======================================================================================================*/
	/*		                             shifter						 	 */
	/*======================================================================================================*/
	assign shifter_A = RF_rdata2;
	assign shifter_B = {5{R_shift && !funct[2]}} & shamt	| // sll、srl、sra
			   {5{R_shift &&  funct[2]}} & RF_rdata1; // sllv、srlv、srav
	assign Shiftop   = funct[1:0];

	/*======================================================================================================*/
	/*		                             memory		 				 	 */
	/*======================================================================================================*/
	assign addr_mod0 = (alu_result[1:0] == 2'b00);
	assign addr_mod1 = (alu_result[1:0] == 2'b01);
	assign addr_mod2 = (alu_result[1:0] == 2'b10);
	assign addr_mod3 = (alu_result[1:0] == 2'b11);

	assign MemRead      =  	I_read;
	assign MemWrite     = 	I_write;
	assign Address      =   {alu_result[31:2], 2'b00};
	assign aligned_data = 	{`DATA_WIDTH{I_read &&  b}} &  ({`DATA_WIDTH{addr_mod0}} & {{24{Read_data[ 7] && !opcode[2]}}, Read_data[ 7: 0]} |
								{`DATA_WIDTH{addr_mod1}} & {{24{Read_data[15] && !opcode[2]}}, Read_data[15: 8]} |
								{`DATA_WIDTH{addr_mod2}} & {{24{Read_data[23] && !opcode[2]}}, Read_data[23:16]} |
								{`DATA_WIDTH{addr_mod3}} & {{24{Read_data[31] && !opcode[2]}}, Read_data[31:24]} )|
				{`DATA_WIDTH{I_read &&  h}} &  ({`DATA_WIDTH{addr_mod0}} & {{24{Read_data[15] && !opcode[2]}}, Read_data[15: 0]} |
								{`DATA_WIDTH{addr_mod2}} & {{24{Read_data[31] && !opcode[2]}}, Read_data[31:16]} )|
				{`DATA_WIDTH{I_read &&  w}} &   Read_data									 |	//          b3 b2 b1 b0 ----rt
				{`DATA_WIDTH{I_read && wl}} &  ({`DATA_WIDTH{addr_mod0}} & {Read_data[ 7: 0], RF_rdata2[23: 0]		      } |    	//b3 b2 b1 |b0|--------------Read_data
								{`DATA_WIDTH{addr_mod1}} & {Read_data[15: 0], RF_rdata2[15: 0]		      } |	//   b3 b2 |b1 b0|--------------Read_data
								{`DATA_WIDTH{addr_mod2}} & {Read_data[23: 0], RF_rdata2[ 7: 0]		      } |	//      b3 |b2 b1 b0|--------------Read_data
								{`DATA_WIDTH{addr_mod3}} & {Read_data[31: 0]				      } )|	//   	   |b3 b2 b1 b0|--------------Read_data
																			//rt-------- b3 b2 b1 b0
				{`DATA_WIDTH{I_read && wr}} &  ({`DATA_WIDTH{addr_mod0}} & {		      Read_data[31: 0]		      } |       //Read_data-|b3 b2 b1 b0|
								{`DATA_WIDTH{addr_mod1}} & {RF_rdata2[31:24], Read_data[31: 8]		      } |	//Read_data----|b3 b2 b1| b0
								{`DATA_WIDTH{addr_mod2}} & {RF_rdata2[31:16], Read_data[31:16]		      } |	//Read_data-------|b3 b2| b1 b0
								{`DATA_WIDTH{addr_mod3}} & {RF_rdata2[31: 8], Read_data[31:24]		      } );	//Read_data----------|b3| b2 b1 b0

	assign Write_data  =	{`DATA_WIDTH{I_write &&  b}} & {  4{RF_rdata2[ 7:0]				   } }|
				{`DATA_WIDTH{I_write &&  h}} & {  2{RF_rdata2[15:0]				   } }|
				{`DATA_WIDTH{I_write &&  w}} &      RF_rdata2[31:0]				      |
				{`DATA_WIDTH{I_write && wl}} & ({`DATA_WIDTH{addr_mod0}} & {24'b0, RF_rdata2[31:24]} |
								{`DATA_WIDTH{addr_mod1}} & {16'b0, RF_rdata2[31:16]} |
								{`DATA_WIDTH{addr_mod2}} & { 8'b0, RF_rdata2[31: 8]} |
								{`DATA_WIDTH{addr_mod3}} & {RF_rdata2[31: 0]	   } )|
				{`DATA_WIDTH{I_write && wr}} & ({`DATA_WIDTH{addr_mod0}} & {RF_rdata2[31: 0]	   } |
								{`DATA_WIDTH{addr_mod1}} & {RF_rdata2[23: 0],  8'b0} |
								{`DATA_WIDTH{addr_mod2}} & {RF_rdata2[15: 0], 16'b0} |
								{`DATA_WIDTH{addr_mod3}} & {RF_rdata2[ 7: 0], 24'b0} );

	assign Write_strb  =	{`STRB_WIDTH{I_write &&  b}} & ({`STRB_WIDTH{addr_mod0}} & 4'b0001 |        
								{`STRB_WIDTH{addr_mod1}} & 4'b0010 |	
								{`STRB_WIDTH{addr_mod2}} & 4'b0100 |	
								{`STRB_WIDTH{addr_mod3}} & 4'b1000 )|
				{`STRB_WIDTH{I_write &&  h}} & ({`STRB_WIDTH{addr_mod0}} & 4'b0011 |        	
								{`STRB_WIDTH{addr_mod2}} & 4'b1100 )|
				{`STRB_WIDTH{I_write &&  w}} & 4'b1111 				     |
				{`STRB_WIDTH{I_write && wl}} & ({`STRB_WIDTH{addr_mod0}} & 4'b0001 |        
								{`STRB_WIDTH{addr_mod1}} & 4'b0011 |	
								{`STRB_WIDTH{addr_mod2}} & 4'b0111 |	
								{`STRB_WIDTH{addr_mod3}} & 4'b1111 )|
				{`STRB_WIDTH{I_write && wr}} & ({`STRB_WIDTH{addr_mod0}} & 4'b1111 |        
								{`STRB_WIDTH{addr_mod1}} & 4'b1110 |	
								{`STRB_WIDTH{addr_mod2}} & 4'b1100 |	
								{`STRB_WIDTH{addr_mod3}} & 4'b1000 );


	/*======================================================================================================*/
	/*		                             PC的更新						 	 */
	/*======================================================================================================*/
	assign branch_sign = 	REGIMM   && 		 !rt[0] &&  alu_result  	      || // bltz
				REGIMM   &&  		  rt[0] && (!alu_result     ||  Zero) || // bgez
				I_branch && 	     !opcode[1] && (opcode[0]	    ^   Zero) || // beq、bne
				I_branch && (opcode[1:0]==2'b10)&& (alu_result[31]  ||  Zero) || // blez
				I_branch && (opcode[1:0]==2'b11)&& !alu_result[31]  && !Zero  ;  // bgtz

	assign PC_step   = (R_jump || J_Type) ? `DATA_WIDTH'h8 : `DATA_WIDTH'h4; // 跳转指令存在delay slot
	assign PC_follow = PC + PC_step;
	assign new_PC    = {`DATA_WIDTH{R_jump}} 	   &  RF_rdata1 			    	| // jr、jalr
			   {`DATA_WIDTH{J_Type}} 	   & {PC_follow[31:28], instr_index  , 2'b00}  	| // j、jal
			   {`DATA_WIDTH{branch_sign}}      & (PC_follow + {imm_sign_ext[29:0], 2'b00}) 	; // bltz、bgez、beq、bne、blez、bgtz
	always @(posedge clk) begin
		if (rst) begin
			PC <= `DATA_WIDTH'b0;
		end
		else begin
			if (branch_sign || R_jump || J_Type) begin
				PC <= new_PC;
			end
			else begin
				PC <= PC_follow;
			end
		end
	end

endmodule
