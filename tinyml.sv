// tinyml top level (Lab 3 Part A)
// processor = APB master, tinyml = slave
// wires together: decoder, activation fifo, weight fifo, mac, result fifo, control

module tinyml(CLEAR_B, PCLK, PSEL, PWRITE, PADDR, PWDATA, PRDATA, tinyml_afull, tinyml_wfull);

input CLEAR_B;              // negative level sensitive synchronous reset
input PCLK;                 // APB clock
input PSEL;                 // APB slave select
input PWRITE;               // 1 = write, 0 = read
input [25:0] PADDR;         // address, decoded on PADDR[2:0]
input [31:0] PWDATA;        // write data from processor
output [31:0] PRDATA;       // read data to processor
output tinyml_afull;        // activation fifo full
output tinyml_wfull;        // weight fifo full

// decoder strobes
wire activationwrite;       // A_DATA write  -> activation fifo wr_en
wire weightwrite;           // W_DATA write  -> weight fifo wr_en
wire commandwrite;          // COMMAND write -> control
wire resultread;            // RESULT read   -> result fifo rd_en

// fifo data and flags
wire [31:0] activationword; // head of activation fifo -> mac
wire [31:0] weightword;     // head of weight fifo -> mac
wire [31:0] resultword;     // head of result fifo -> decoder (PRDATA)
wire aempty, wempty;        // input fifo empty flags -> control
wire rempty, rfull;         // result fifo flags -> decoder (STATUS) and control

// mac
wire [31:0] macsum;         // running total incl. this word -> result fifo

// control outputs
wire busy;                  // -> decoder (STATUS bit 0)
wire pop;                   // pops activation and weight fifos together
wire acc_clr, acc_en;       // -> mac
wire rwrite;                // -> result fifo wr_en

decoder u_decoder (
	.PSEL(PSEL),
	.PWRITE(PWRITE),
	.PADDR(PADDR),
	.PRDATA(PRDATA),
	.busy(busy),
	.resultempty(rempty),
	.resultfull(rfull),
	.resultdata(resultword),
	.activationwrite(activationwrite),
	.weightwrite(weightwrite),
	.commandwrite(commandwrite),
	.resultread(resultread)
);

// activation fifo: depth 4, width 32
fifo u_afifo (
	.clk(PCLK),
	.clear_b(CLEAR_B),
	.wdata(PWDATA),
	.rdata(activationword),
	.wr_en(activationwrite),
	.rd_en(pop),
	.full(tinyml_afull),
	.empty(aempty)
);

// weight fifo: depth 4, width 32
fifo u_wfifo (
	.clk(PCLK),
	.clear_b(CLEAR_B),
	.wdata(PWDATA),
	.rdata(weightword),
	.wr_en(weightwrite),
	.rd_en(pop),
	.full(tinyml_wfull),
	.empty(wempty)
);

mac u_mac (
	.clk(PCLK),
	.clear_b(CLEAR_B),
	.activationval(activationword),
	.weightval(weightword),
	.sum(macsum),
	.acc_en(acc_en),
	.acc_clr(acc_clr)
);

// result fifo: depth 4, width 32
fifo u_rfifo (
	.clk(PCLK),
	.clear_b(CLEAR_B),
	.wdata(macsum),
	.rdata(resultword),
	.wr_en(rwrite),
	.rd_en(resultread),
	.full(rfull),
	.empty(rempty)
);

control u_control (
	.command(commandwrite),
	.clk(PCLK),
	.busy(busy),
	.clear_b(CLEAR_B),
	.pwdata(PWDATA[1:0]),
	.acc_clr(acc_clr),
	.acc_en(acc_en),
	.pop(pop),
	.rwrite(rwrite),
	.aempty(aempty),
	.wempty(wempty),
	.rfull(rfull)
);

endmodule
