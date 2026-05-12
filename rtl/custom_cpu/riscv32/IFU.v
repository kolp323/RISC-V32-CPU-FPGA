`timescale 10ns / 1ns

module IFU (
        input           clk,
        input           rst,

        // 获取pc
        input          [31:0]   pc_this_stage, // 从ID获取

        // 取指请求
        output  reg    [31:0]   PC,   // 获取的本次取指PC
        output                  Inst_Req_Valid,
        input                   Inst_Req_Ready,

        // 取指回应
        input          [31:0]   Instruction,
        output                  Inst_Ready,
        input                   Inst_Valid,

        // 输出到ID_EX
        output  reg    [31:0]   IR,  

        // 控制信号
        output   reg            fetch_valid, // IR中的指令是否有效
        output                  IF_ready, // IF工作完成

        input                   Data_hazard,  
        input                   Ready_go  // 准备流水


);

        localparam GETPC        = 5'b00001; // 从ID获取本次PC（流水一次后接入IR的数据才有效，等待一个周期后IR才记录有效数据）
        localparam JUDGE        = 5'b00010; // 判断本次是否要取指  // ?（等待输入的Datat_hazard信号有效）
        localparam FTREQ        = 5'b00100; // 发送请求
        localparam IW           = 5'b01000; // 等待指令
        localparam RDY          = 5'b10000; // 取值完成

        // FSM
        reg  [4:0] current_state;
        wire [4:0] next_state;
        wire state_GETPC, state_JUDGE, state_FTREQ, state_IW, state_RDY;

	/*======================================================================================================*/
	/*		                                FSM						        */
	/*======================================================================================================*/
        assign state_GETPC     = current_state[0];
        assign state_JUDGE     = current_state[1];
        assign state_FTREQ     = current_state[2];
        assign state_IW        = current_state[3];
        assign state_RDY       = current_state[4];

        /* First stage */
        always @(posedge clk) begin
		if (rst)        begin current_state <= FTREQ; 	        end
		else 	        begin current_state <= next_state; 	end
	end

        /* Second stage */
        assign next_state =     {5{state_GETPC}} & JUDGE                           |
                                {5{state_JUDGE}} & (Data_hazard    ? RDY   : FTREQ)|
                                {5{state_FTREQ}} & (Inst_Req_Ready ? IW    : FTREQ)|
                                {5{state_IW   }} & (Inst_Valid     ? RDY   : IW   )|
                                {5{state_RDY  }} & (Ready_go       ? GETPC : RDY  ); // 外部所有部件工作完成后，进入下轮工作

        /* Third stage */
        // fetch instruction
        assign Inst_Req_Valid = state_FTREQ && !rst; 
        assign Inst_Ready     = state_IW || rst;

        // IF_ID
        assign IF_ready   = state_RDY;

	/*======================================================================================================*/
	/*		                                取指						        */
	/*======================================================================================================*/
        always @(posedge clk) begin
                if (rst) begin
                        IR <= 32'b0;
                        fetch_valid <= 1'b0;
                end
                else if (state_IW && Inst_Valid)begin
                        IR <= Instruction;
                        fetch_valid <= 1'b1;
                end
                else begin
                        IR <= IR;
                        fetch_valid <= fetch_valid;
                end
        end


	/*======================================================================================================*/
	/*		                                 pc更新						        */
	/*======================================================================================================*/

        always @(posedge clk) begin 
                if      (rst)                           begin PC <= 32'h0;              end
                else if (state_GETPC && !Data_hazard)   begin PC <= pc_this_stage;      end
                else                                    begin PC <= PC;                 end
        end
endmodule


