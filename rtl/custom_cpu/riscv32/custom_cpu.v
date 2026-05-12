`timescale 10ns / 1ns

module custom_cpu(
	input         clk,
	input         rst,

	//Instruction request channel
	output reg [31:0] PC,
	output        Inst_Req_Valid,
	input         Inst_Req_Ready,

	//Instruction response channel
	input  [31:0] Instruction,
	input         Inst_Valid,
	output        Inst_Ready,

	//Memory request channel
	output [31:0] Address,
	output        MemWrite,
	output [31:0] Write_data,
	output [ 3:0] Write_strb,
	output        MemRead,
	input         Mem_Req_Ready,

	//Memory data response channel
	input  [31:0] Read_data,
	input         Read_data_Valid,
	output        Read_data_Ready,

	input         intr,

	output [31:0] cpu_perf_cnt_0,
	output [31:0] cpu_perf_cnt_1,
	output [31:0] cpu_perf_cnt_2,
	output [31:0] cpu_perf_cnt_3,
	output [31:0] cpu_perf_cnt_4,
	output [31:0] cpu_perf_cnt_5,
	output [31:0] cpu_perf_cnt_6,
	output [31:0] cpu_perf_cnt_7,
	output [31:0] cpu_perf_cnt_8,
	output [31:0] cpu_perf_cnt_9,
	output [31:0] cpu_perf_cnt_10,
	output [31:0] cpu_perf_cnt_11,
	output [31:0] cpu_perf_cnt_12,
	output [31:0] cpu_perf_cnt_13,
	output [31:0] cpu_perf_cnt_14,
	output [31:0] cpu_perf_cnt_15,

	output [69:0] inst_retire
);

/* The following signal is leveraged for behavioral simulation, 
* which is delivered to testbench.
*
* STUDENTS MUST CONTROL LOGICAL BEHAVIORS of THIS SIGNAL.
*
* inst_retired (70-bit): detailed information of the retired instruction,
* mainly including (in order) 
* { 
*   reg_file write-back enable  (69:69,  1-bit),
*   reg_file write-back address (68:64,  5-bit), 
*   reg_file write-back data    (63:32, 32-bit),  
*   retired PC                  (31: 0, 32-bit)
* }
*
*/
//   wire [69:0] inst_retire;


// TODO: Please add your custom CPU code here
	/*======================================================================================================*/
	/*		                            Local Params			   	 		 */
	/*======================================================================================================*/
	`define DATA_WIDTH 32
	`define ADDR_WIDTH 5  
	`define STRB_WIDTH 4

	// ALUop
	// # new ALUop encode is useful for calculating the branch_sign
	localparam  SUB = 3'b000; //SUB 000 
	localparam  ADD = 3'b001; //ADD 001
	localparam  SLT = 3'b010; //SLT 010
	localparam SLTU = 3'b011; //SLTU 011
	localparam  XOR = 3'b100; //XOR 100
	localparam   OR = 3'b110; //OR 110
	localparam  AND = 3'b111; //AND 111 


	// state
	localparam INIT = 9'b000000001; /* Initialize */
	localparam IF   = 9'b000000010; /* Instruction Fetch; Reg_File Read */
	localparam IW   = 9'b000000100; /* Instruction Wait */
	localparam ID   = 9'b000001000; /* Instruction Decode */
	localparam EX   = 9'b000010000; /* Execute or Calculate the address  */
	localparam ST   = 9'b000100000; /* Store */
	localparam LD   = 9'b001000000; /* Load */
	localparam RDW  = 9'b010000000; /* Read Data Wait */
	localparam WB   = 9'b100000000; /* Write Back */

	/*======================================================================================================*/
	/*		                         Varibles declarition				 		 */
	/*======================================================================================================*/
	// state machine
	reg  [8:0] current_state;
	wire [8:0] next_state;
	//use for indicating current state
	wire state_INIT; //001  H
	wire state_IF; 	 //002
	wire state_IW;   //004
	wire state_ID;   //008
	wire state_EX;   //010
	wire state_ST;   //020
	wire state_LD;   //040
	wire state_RDW;  //080
	wire state_WB;   //100


	// instruction fetch
	reg  [31:0] IR; // instruction register

	// instruction decode
	wire [ 6:0] opcode;
	wire [ 4:0] rs1, rs2, rd, shamt;
	wire [ 2:0] funct3;
	wire [ 6:0] funct7;
	wire [31:0] I_imm, S_imm, B_imm, U_imm, J_imm;
	
	   
	/* #Instruction Types:
	** U-type: [LUI], [AUIPC]
	**
	** J-type: [JAL]
	**
	** I-type:
	**          jalr: [JALR]
	**          I_load: [LB],[LH],[LW],[LBU],[LHU]
	**          I_calcu: [ADDI],[SLTI],[SLTIU],[XORI],[ORI],[ANDI],[SLLI],[SRLI],[SRAI]
	**
	** B-type: [BEQ],[BNE],[BLT],[BGE],[BLTU],[BGEU]
	**
	** S-type: [SB],[SH],[SW]
	**
	** R-type: [SLL],[SRL],[SRI],[ADD],[SUB],[SLT],[SLTU],[XOR],[OR],[AND]，MUL,MULH,MULHSU,MULHU

	*/
	wire U_type, J_type, I_type, B_type, S_type, R_type;
	wire jalr, I_load, I_calcu;
	wire R_shift; // SLL, SRL, SRA
	wire I_shift; // SLLI, SRLI, SRAI
	wire jump; // JAL, JALR
	wire lui;
	wire b, h, w, u;
	wire R_mul, R_calcu; //乘法/其他运算操作
	wire MUL, MULH, MULHSU, MULHU;
	// 000 MUL    存低位
	// 001 MULH
	// 010 MULHSU rs2无符号
	// 011 MULHU  rs1,rs2无符号

	// multiple
	wire signed [31:0] signed_data1, signed_data2;
	wire unsigned [31:0] unsigned_data1, unsigned_data2;
	wire [63:0] multiple_res;

	// reg_file
	wire 			 RF_wen;
	wire [`ADDR_WIDTH - 1:0] RF_waddr;
	wire [`DATA_WIDTH - 1:0] RF_wdata;
	wire [`ADDR_WIDTH - 1:0] RF_raddr1, RF_raddr2;
	wire [`DATA_WIDTH - 1:0] RF_rdata1, RF_rdata2;

	// alu
	wire [`DATA_WIDTH - 1:0] alu_A, alu_B, inst_alu_res;
	wire [2:0] 		 ALUop;
	wire [`DATA_WIDTH - 1:0] alu_result;
	wire 			 Zero;
	reg  [`DATA_WIDTH - 1:0] alu_out;


	// shifter
	wire [`DATA_WIDTH - 1:0] shifter_A;
	wire [`ADDR_WIDTH - 1:0] shifter_B;
	wire [1:0] 		 Shiftop;
	wire [`DATA_WIDTH - 1:0] shifter_result;
	// reg  [`DATA_WIDTH - 1:0] shifter_out;

	// memory
	wire [`DATA_WIDTH - 1:0] aligned_data;
	wire  			 addr_mod0, addr_mod1, addr_mod2, addr_mod3; // for aligning mem_write_data	
	reg  [`DATA_WIDTH - 1:0] MDR;

	// PC
	wire  			 branch_sign; 	// Conditional jumps signal 
	reg  [`DATA_WIDTH - 1:0] PC_next; // temporarily save PC+4

	// performance counter
	reg  [`DATA_WIDTH - 1:0] cycle_cnt;  // 0：cycle
	reg  [`DATA_WIDTH - 1:0] ins_cnt;    // 1: instructions    
	reg  [`DATA_WIDTH - 1:0] branch_cnt; // 2: branch        
	reg  [`DATA_WIDTH - 1:0] branch_sucs;// 3: branch success       
	reg  [`DATA_WIDTH - 1:0] jump_cnt;   // 4: jump       
	reg  [`DATA_WIDTH - 1:0] MemR_cnt;   // 5: memory read  
	reg  [`DATA_WIDTH - 1:0] MemW_cnt;   // 6: memory write   
	reg  [`DATA_WIDTH - 1:0] IF_cnt;     // 7: Inst_Req_Valid but not Ready
	reg  [`DATA_WIDTH - 1:0] IW_cnt;     // 8: Waiting for Inst_Valid          
	reg  [`DATA_WIDTH - 1:0] LD_cnt;     // 9: MemRead_req but not Mem_Req_Ready
	reg  [`DATA_WIDTH - 1:0] RDW_cnt;    //10: Read Data Wait            
	reg  [`DATA_WIDTH - 1:0] ST_cnt;     //11: MemWrite_req but not Mem_Req_Ready    
	reg  [`DATA_WIDTH - 1:0] Jtype_cnt;  //12: Jtype: JAL // * big jump for calling functions
	// reg  [`DATA_WIDTH - 1:0] mov_sucs;   //13: mov success     
	reg  [`DATA_WIDTH - 1:0] RFW_cnt;    //14: RF write        




	/*======================================================================================================*/
	/*		                         Module instantiation					 	 */
	/*======================================================================================================*/
	alu alu_inst(
		.A	 (alu_A	    ),
		.B	 (alu_B	    ),
		.ALUop	 (ALUop     ),
		.Overflow(	    ),
		.CarryOut(	    ),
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

	reg [31:0] pc_this_state;
	always @(posedge clk) begin
		if (rst) begin
			pc_this_state <= 32'h00000000;
		end
		else if(state_IF) begin
			pc_this_state <= PC;
		end
	end
	assign inst_retire = {RF_wen && state_WB, RF_waddr, RF_wdata, pc_this_state};
	/*======================================================================================================*/
	/*		                      finite state machine						 */
	/*======================================================================================================*/
	// indicate current state(use these signals to displace "case" with "and/or" logic) 
	assign state_INIT = current_state[0];
	assign state_IF   = current_state[1];
	assign state_IW   = current_state[2];
	assign state_ID   = current_state[3];
	assign state_EX   = current_state[4];
	assign state_ST   = current_state[5];
	assign state_LD   = current_state[6];
	assign state_RDW  = current_state[7];
	assign state_WB   = current_state[8];

	// state update (first stage)
	always @(posedge clk) begin
		if (rst) 	begin current_state <= INIT; 		end
		else 		begin current_state <= next_state; 	end
	end

	// prepare the next state (second stage)

	assign  next_state = 	{9{state_INIT}} & IF |
				{9{state_IF  }} & (Inst_Req_Ready ? IW : IF)| // send request then wait, or resend request
				{9{state_IW  }} & (Inst_Valid     ? ID : IW)| // response valid then go to EX, or wait
				{9{state_ID  }} & EX 			    | // nop is realized with ADDI x0 x0 0
				{9{state_EX  }} & {9{B_type}}  & IF 	    | // branch
				{9{state_EX  }} & {9{R_type || I_calcu || jalr || U_type || J_type}} & WB|			// branch
				{9{state_EX  }} & {9{S_type}} & ST	    | // Store
				{9{state_EX  }} & {9{I_load}} & LD	    | // Load
				{9{state_ST  }} & (Mem_Req_Ready  ? IF : ST)| 
				{9{state_LD  }} & (Mem_Req_Ready  ? RDW: LD)|
				{9{state_RDW }} & (Read_data_Valid? WB :RDW)|
				{9{state_WB  }} & IF;

	// third stage: as follows
	/*--------------cpu request timing------------*/
	// instruction request
	assign Inst_Req_Valid  = state_IF; 
	// memory request
	assign MemRead      =  	state_LD;
	assign MemWrite     = 	state_ST;

	/*--------------cpu response timing------------*/
	// instruction response
	assign Inst_Ready   =  	state_INIT || state_IW;   // INIT: clear the bus
	// memory response
	assign Read_data_Ready = state_INIT || state_RDW; // INIT: clear the bus


	/*======================================================================================================*/
	/*		                    instruction fetch & decode						 */
	/*======================================================================================================*/
	/* instruction fetch*/
	always @(posedge clk) begin
		if     (rst)	  		begin IR <= `DATA_WIDTH'b0; end
		else if(state_IW && Inst_Valid) begin IR <= Instruction;    end
	end

	/* break down the instruction */
	assign opcode	 	= IR[ 6: 0];
	assign rd    		= IR[11: 7];
	assign funct3     	= IR[14:12];
	assign rs1     		= IR[19:15];
	assign rs2  		= IR[24:20];
	assign shamt  		= IR[24:20];
	assign funct7  		= IR[31:25];
	assign I_imm    	= {{21{IR[31]}}, IR[30: 20]};
	assign S_imm    	= {{21{IR[31]}}, IR[30:25], IR[11: 7]};
	assign B_imm    	= {{20{IR[31]}}, IR[7],  IR[30:25], IR[11: 8], 1'b0};
	assign U_imm    	= {{ IR[31:12]}, 12'b0};
	assign J_imm    	= {{12{IR[31]}}, IR[19:12], IR[20], IR[30:21], 1'b0};

	/* generate control signals */
	assign jump   	=  opcode[2] &&  opcode[6];
	assign jalr   	=  jump	     && !opcode[3]; // JALR
	assign I_load 	= !opcode[2] && (opcode[5:4] == 2'b00);
	assign I_calcu 	= !opcode[2] && (opcode[5:4] == 2'b01); // Actually, SLLI,SRLI,SRAI are in R_type, but we treat them as I_type(use rs2 as imm)

	assign I_type  	=  jalr || I_load || I_calcu;
	assign U_type 	=  opcode[2] && !opcode[6]; // LUI, AUIPC
	assign J_type 	=  jump	     &&  opcode[3]; // JAL
	assign B_type 	= !opcode[2] && (opcode[6:5] == 2'b11); // BEQ, BNE, BLT, BGE, BLTU, BGEU
	assign S_type 	= !opcode[2] && (opcode[6:4] == 3'b010); // SB, SH, SW
	assign R_type 	= !opcode[2] && (opcode[6:4] == 3'b011); 

	assign R_shift 	=  R_type    && (funct3[1:0] == 2'b01); // SLL,SRL,SRA
	assign I_shift 	=  I_calcu   && (funct3[1:0] == 2'b01); // SLLI,SRLI,SRAI
	assign lui	=  U_type    &&  opcode[5]; 
	assign R_mul	=  R_type    &&  funct7[0];
	assign R_calcu	=  R_type    && !funct7[0];	
	assign MUL	=  R_mul     && (funct3[1:0] == 2'b00);
	assign MULH	=  R_mul     && (funct3[1:0] == 2'b01);
	assign MULHSU	=  R_mul     && (funct3[1:0] == 2'b10);
	assign MULHU	=  R_mul     && (funct3[1:0] == 2'b11);
	/*======================================================================================================*/
	/*		                             multiple						 	 */
	/*======================================================================================================*/
	assign signed_data1 = $signed(RF_rdata1);
	assign signed_data2 = $signed(RF_rdata2);
	assign unsigned_data1 = $unsigned(RF_rdata1);
	assign unsigned_data2 = $unsigned(RF_rdata2);
	assign multiple_res = 	{64{MUL   }} & (signed_data1 * signed_data2)|
			   	{64{MULH  }} & (signed_data1 * signed_data2)|
			   	{64{MULHSU}} & (signed_data1 * unsigned_data2)|
			   	{64{MULHU }} & (unsigned_data1 * unsigned_data2); 
	// assign multiple_res = RF_rdata1 * RF_rdata2;

	/*======================================================================================================*/
	/*		                             reg_fie						 	 */
	/*======================================================================================================*/
	assign RF_raddr1 = rs1;
	assign RF_raddr2 = rs2;
	assign RF_waddr  = rd;
	assign RF_wdata  = {`DATA_WIDTH{U_type		  }} & alu_out 		| // LUI(0+U_imm), AUIPC(PC+U_imm)
			   {`DATA_WIDTH{jump		  }} & PC_next 		| // JAL, JALR: write PC+4
			   {`DATA_WIDTH{I_load		  }} & aligned_data 	| // Load
			   {`DATA_WIDTH{I_calcu || R_calcu}} & ((I_shift || R_shift) ? shifter_result : alu_out) | 
			   {`DATA_WIDTH{R_mul		  }} & (MUL ? multiple_res[31:0] : multiple_res[63:32]); 
	
	assign RF_wen    = (U_type || jump || I_load || I_calcu || R_type) && state_WB;


	/*======================================================================================================*/
	/*		                             alu						 	 */
	/*======================================================================================================*/
	assign alu_A	= {`DATA_WIDTH{state_IF}} & PC | // PC+4
			  {`DATA_WIDTH{state_ID && B_type}} & PC | // Branch: New PC = PC+B_imm
			  {`DATA_WIDTH{state_EX && J_type}} & PC | // JAL: New PC = PC+J_imm
			  {`DATA_WIDTH{state_EX && jalr  }} & RF_rdata1 | // JAL: New PC = [rs1]+I_imm (clear the lowest bit)
			  {`DATA_WIDTH{state_EX && S_type}} & RF_rdata1 | // Store : EA of Mem = [rs1]+S_imm
			  {`DATA_WIDTH{state_EX && R_type}} & RF_rdata1 | // Calculate
			  {`DATA_WIDTH{state_EX && I_calcu}} & RF_rdata1 | // Calculate
			  {`DATA_WIDTH{state_EX && I_load}} & RF_rdata1 | // Load : EA of Mem = [rs1]+S_imm
			  {`DATA_WIDTH{state_EX && U_type && !lui}} & PC | // 0/pc+U_imm
			  {`DATA_WIDTH{state_EX && B_type}} & RF_rdata1 ; // Branch: generate branch_sign

	// assign alu_A 	= {`DATA_WIDTH{state_IF || state_ID || state_EX && U_type  && !lui  ||J_type }} & PC 	|
	// 		  {`DATA_WIDTH{state_EX && (S_type  || R_type   || I_type || B_type)}} & RF_rdata1 	;

	assign alu_B	= {`DATA_WIDTH{state_IF}} & 32'h4 | // PC+4
			  {`DATA_WIDTH{state_ID}} & B_imm | // Branch: New PC = PC+B_imm
			  {`DATA_WIDTH{state_EX && S_type}} & S_imm | // Store : EA of Mem = [rs1]+S_imm
			  {`DATA_WIDTH{state_EX && R_type}} & RF_rdata2 | // Calculate
			  {`DATA_WIDTH{state_EX && B_type}} & RF_rdata2 | // Branch: generate branch_sign
			  {`DATA_WIDTH{state_EX && I_type}} & I_imm | // Calculate、Load : EA of Mem = [rs1]+S_imm、JALR：PC+I_imm // ! JALR：PC+I_imm is calculated in EX!!!!
			  {`DATA_WIDTH{state_EX && U_type}} & U_imm | // 0/pc+U_imm
			  {`DATA_WIDTH{state_EX && J_type}} & J_imm ; // JAL: New PC = PC+J_imm

	assign ALUop	= {3{state_IF}} & ADD |
			  {3{state_ID}} & ADD |
			  {3{state_EX && (I_load || S_type || U_type || jump)}} & ADD |
			  {3{state_EX && B_type}} & {1'b0, funct3[2:1]} |
			  {3{state_EX && I_calcu && !I_shift}} & ((|funct3) ? funct3 : ADD)|			//                   funct7    funct3
			  {3{state_EX && R_type  && !R_shift}} & (!(|funct3) && !funct7[5] ? ADD : funct3) ; // ADD is a special case: 0000000	 000

	always @(posedge clk) begin
		if     (rst)	 		begin alu_out <= 0; 		end
		else if(state_ID || state_EX)	begin alu_out <= alu_result; 	end // ID: save New PC for branch & jump
		else 		 		begin alu_out <= alu_out; 	end // keep same
	end

	/*======================================================================================================*/
	/*		                             shifter						 	 */
	/*======================================================================================================*/
	assign shifter_A = RF_rdata1;
	assign shifter_B = {5{R_shift}} & RF_rdata2[4:0] | // SLL, SRL, SRA
			   {5{I_shift}} & shamt		 ; // SLLI, SRLI, SRAI
	assign Shiftop   = {funct3[2], funct7[5]};

	/*======================================================================================================*/
	/*		                             memory		 				 	 */
	/*======================================================================================================*/
	assign addr_mod0 = (alu_out[1:0] == 2'b00);
	assign addr_mod1 = (alu_out[1:0] == 2'b01);
	assign addr_mod2 = (alu_out[1:0] == 2'b10);
	assign addr_mod3 = (alu_out[1:0] == 2'b11);

	assign b = (funct3[1:0] == 2'b00);
	assign h = (funct3[1:0] == 2'b01);
	assign w = (funct3[1:0] == 2'b10);
	assign u =  funct3[2]; // u=1: zero_extend

	always @(posedge clk) begin
		if     (rst) 				begin MDR <= `DATA_WIDTH'h0; 	end
		else if(state_RDW && Read_data_Valid) 	begin MDR <= Read_data; 	end
		else 					begin MDR <= MDR; 		end
	end

	assign Address      =   {alu_out[31:2], 2'b00};
	assign aligned_data = 	{`DATA_WIDTH{I_load &&  b}} &  ({`DATA_WIDTH{addr_mod0}} & {{24{MDR[ 7] && !u}}, MDR[ 7: 0]} |
								{`DATA_WIDTH{addr_mod1}} & {{24{MDR[15] && !u}}, MDR[15: 8]} |
								{`DATA_WIDTH{addr_mod2}} & {{24{MDR[23] && !u}}, MDR[23:16]} |
								{`DATA_WIDTH{addr_mod3}} & {{24{MDR[31] && !u}}, MDR[31:24]} )|
				{`DATA_WIDTH{I_load &&  h}} &  ({`DATA_WIDTH{addr_mod0}} & {{16{MDR[15] && !u}}, MDR[15: 0]} |
								{`DATA_WIDTH{addr_mod2}} & {{16{MDR[31] && !u}}, MDR[31:16]} )|
				{`DATA_WIDTH{I_load &&  w}} &   MDR							     ;

	assign Write_data  =	{`DATA_WIDTH{S_type &&  b}} & {4{RF_rdata2[ 7:0]} }|
				{`DATA_WIDTH{S_type &&  h}} & {2{RF_rdata2[15:0]} }|
				{`DATA_WIDTH{S_type &&  w}} &    RF_rdata2[31:0]   ;

	assign Write_strb  =	{`STRB_WIDTH{S_type &&  b}} & ({`STRB_WIDTH{addr_mod0}} & 4'b0001 |        
								{`STRB_WIDTH{addr_mod1}} & 4'b0010 |	
								{`STRB_WIDTH{addr_mod2}} & 4'b0100 |	
								{`STRB_WIDTH{addr_mod3}} & 4'b1000 )|
				{`STRB_WIDTH{S_type &&  h}} & ({`STRB_WIDTH{addr_mod0}} & 4'b0011 |        	
								{`STRB_WIDTH{addr_mod2}} & 4'b1100 )|
				{`STRB_WIDTH{S_type &&  w}} & 4'b1111 				   ;

	/*======================================================================================================*/
	/*		                              PC						 	 */
	/*======================================================================================================*/
	assign branch_sign =	!funct3[2] && (funct3[0] ^ Zero) || // BEQ, BNE
				 funct3[2] && (funct3[0] ^ alu_result[0]); //  BLT, BGE, BLTU, BGEU

	always @(posedge clk) begin
	if     (rst) 					begin  PC_next <= `DATA_WIDTH'b0; 		end
	else if(state_IF && Inst_Req_Ready) 		begin  PC_next <= alu_result; 			end
	end

	always @(posedge clk) begin
	if     (rst) 					begin  PC <= `DATA_WIDTH'b0; 			end
	// else if(state_IF && Inst_Req_Ready) 		begin  PC <= alu_result; 			end 
	// ! Error: should not update PC in IF, because the calculation of target address of jump & branch uses the original PC, instead of PC+4
	else if(state_EX && B_type && branch_sign) 	begin  PC <= alu_out; 				end // branch
	else if(state_EX && jump) 			begin  PC <= alu_result; 			end // JAL,JALR
	else if(state_EX && jalr) 			begin  PC <= {alu_result[31:1], 1'b0}; 		end // ! JALR：PC+I_imm is calculated in EX!!!!
	else if(state_EX)				begin  PC <= PC_next; 				end // point to the next instruction
	end

	/*======================================================================================================*/
	/*		                	performance counter						 */
	/*======================================================================================================*/
	assign cpu_perf_cnt_0  = cycle_cnt;  // 0：cycle
	assign cpu_perf_cnt_1  = ins_cnt;    // 1: instructions    
	assign cpu_perf_cnt_2  = branch_cnt; // 2: branch        
	assign cpu_perf_cnt_3  = branch_sucs;// 3: branch success       
	assign cpu_perf_cnt_4  = jump_cnt;   // 4: jump       
	assign cpu_perf_cnt_5  = MemR_cnt;   // 5: memory read  
	assign cpu_perf_cnt_6  = MemW_cnt;   // 6: memory write   
	assign cpu_perf_cnt_7  = IF_cnt;     // 7: Inst_Req_Valid but not Ready
	assign cpu_perf_cnt_8  = IW_cnt;     // 8: Waiting for Inst_Valid          
	assign cpu_perf_cnt_9  = LD_cnt;     // 9: MemRead_req but not Mem_Req_Ready
	assign cpu_perf_cnt_10 = RDW_cnt;    //10: Read Data Wait            
	assign cpu_perf_cnt_11 = ST_cnt;     //11: MemWrite_req but not Mem_Req_Ready    
	assign cpu_perf_cnt_12 = Jtype_cnt;    //12: nop    
	// assign cpu_perf_cnt_13 = mov_sucs;   //13: mov success     
	assign cpu_perf_cnt_14 = RFW_cnt;    //14: RF write  


	always @(posedge clk) begin
		if(rst) begin cycle_cnt <= `DATA_WIDTH'b0; end
		else 	begin cycle_cnt <= cycle_cnt + 1;  end 
	end //0
	always @(posedge clk) begin
		if	(rst) 					begin ins_cnt 	  <= `DATA_WIDTH'b0; 	end
		else if	(state_IF && Inst_Req_Ready) 		begin ins_cnt 	  <= ins_cnt + 1;  	end 
	end //1
	always @(posedge clk) begin
		if	(rst) 					begin branch_cnt  <= `DATA_WIDTH'b0; 	end
		else if	(state_ID && B_type)			begin branch_cnt  <= branch_cnt + 1;  	end 
	end //2
	always @(posedge clk) begin
		if	(rst) 					begin branch_sucs <= `DATA_WIDTH'b0; 	end
		else if	(state_EX && B_type && branch_sign)	begin branch_sucs <= branch_sucs + 1;  	end 
	end //3
	always @(posedge clk) begin
		if	(rst) 					begin jump_cnt    <= `DATA_WIDTH'b0; 	end
		else if	(state_ID && jump)			begin jump_cnt    <= jump_cnt + 1;  	end 
	end //4
	always @(posedge clk) begin
		if	(rst) 					begin MemR_cnt    <= `DATA_WIDTH'b0; 	end
		else if	(state_ID && I_load)			begin MemR_cnt    <= MemR_cnt + 1;  	end 
	end //5
	always @(posedge clk) begin
		if	(rst) 					begin MemW_cnt    <= `DATA_WIDTH'b0; 	end
		else if	(state_ID && S_type)			begin MemW_cnt    <= MemW_cnt + 1;  	end 
	end //6
	always @(posedge clk) begin
		if	(rst) 					begin IF_cnt      <= `DATA_WIDTH'b0; 	end
		else if	(state_IF)				begin IF_cnt      <= IF_cnt + 1;  	end 
	end //7
	always @(posedge clk) begin
		if	(rst) 					begin IW_cnt      <= `DATA_WIDTH'b0; 	end
		else if	(state_IW)				begin IW_cnt      <= IW_cnt + 1;  	end 
	end //8
	always @(posedge clk) begin
		if	(rst) 					begin LD_cnt      <= `DATA_WIDTH'b0; 	end
		else if	(state_LD)				begin LD_cnt      <= LD_cnt + 1;  	end 
	end //9
	always @(posedge clk) begin
		if	(rst) 					begin RDW_cnt     <= `DATA_WIDTH'b0; 	end
		else if	(state_RDW)				begin RDW_cnt     <= RDW_cnt + 1;  	end 
	end //10
	always @(posedge clk) begin
		if	(rst) 					begin ST_cnt      <= `DATA_WIDTH'b0; 	end
		else if	(state_ST)				begin ST_cnt      <= ST_cnt + 1;  	end 
	end //11
	always @(posedge clk) begin
		if	(rst) 					begin Jtype_cnt   <= `DATA_WIDTH'b0; 	end
		else if	(state_ID && J_type)			begin Jtype_cnt   <= Jtype_cnt + 1;  	end 
	end //12
	// always @(posedge clk) begin
	// 	if	(rst) 					begin mov_sucs    <= `DATA_WIDTH'b0; 	end
	// 	else if	(state_WB && R_mov && (Zero ^ funct[0]))begin mov_sucs    <= mov_sucs + 1;  	end 
	// end //13
	always @(posedge clk) begin
		if	(rst) 					begin RFW_cnt     <= `DATA_WIDTH'b0; 	end
		else if	(state_WB && RF_wen)			begin RFW_cnt     <= RFW_cnt + 1;  	end 
	end //14

endmodule
