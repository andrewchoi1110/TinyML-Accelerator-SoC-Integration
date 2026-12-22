// TOP.v (synthesis top for Part B APR)
// Based on the lab's provided TOP module, adapted to this design's port names.
// Changes from the provided file:
//   1. Module names: wbm -> w_master, wbs -> w_slave.
//   2. Slave ports: tinyml_sel_o/tinyml_w_o -> TinyML_sel_o/TinyML_w_o.
//      This slave has no tinyml_pwdata/tinyml_prdata ports: TinyML reads and
//      writes through the slave's shared dataBus (dataBus_slave), as in main.v.
//   3. TinyML PWDATA comes from dataBus_slave. PRDATA drives dataBus_slave
//      through a tristate only during TinyML reads (same as main.v).
//   4. CMU port: tinyml_intr_i -> TinyML_intr_i.
//   5. Interrupt is gated with the ARM write and FIFO address (same as main.v).
//   6. TinyML gets its own reset input, tinyml_clear (per the lab note).

module TOP (clear,tinyml_clear,clock,armadr,dataBus,memread,memwrite,memwr,memreqb,phi1,phi2,dataBus_slave,memadr,memr,memw);

input clear;
input tinyml_clear;
input clock;

input [25:0] armadr;
inout [31:0] dataBus;
input memread;
input memwrite;
input memwr;
input memreqb;

output phi1;
output phi2;

inout [31:0] dataBus_slave;
output [25:0] memadr;
output memr;
output memw;


wire	clr;
wire	clk;

wire [25:0] adr;
wire [31:0] dat1;
wire [31:0] dat2;
wire we;
wire stb;
wire ack;
wire cyc;
wire tag1;
wire tag2;

wire tinymlclk;
wire tinymlsel;
wire [25:0] tinymlpaddr;
wire [31:0] tinymlprdata;
wire tinymlw;
wire [1:0] tinymlintr;
wire tinymlafull;
wire tinymlwfull;
assign tinymlclk = clk;

// interrupt: only when the ARM writes to a full FIFO
assign tinymlintr[1] = tinymlafull & memwrite & (armadr == 26'h0010000);
assign tinymlintr[0] = tinymlwfull & memwrite & (armadr == 26'h0010001);

// TinyML read data onto the slave's shared bus during TinyML reads
assign dataBus_slave = (tinymlsel & ~tinymlw) ? tinymlprdata : 32'bz;


w_master wishmaster (.rst_i(clr), .clk_i(clk), .mem_req(memreqb), .mwr_arm(memwr), .memoryRead(memread), .memoryWrite(memwrite), .addressBus(armadr), .dat_i(dat1), .ack_i(ack), .tagn_i(tag2), .adr_o(adr), .dat_o(dat2), .we_o(we), .stb_o(stb), .cyc_o(cyc), .tagn_o(tag1), .dataBus(dataBus));

w_slave wishslave (.rst_i(clr), .clk_i(clk), .dat_i(dat2), .adr_i(adr), .tagn_i(tag1), .we_i(we), .stb_i(stb), .cyc_i(cyc), .mem_adr_o(memadr), .mem_r_o(memr), .mem_w_o(memw), .TinyML_sel_o(tinymlsel), .TinyML_w_o(tinymlw), .tinyml_paddr(tinymlpaddr), .dat_o(dat1), .tagn_o(tag2), .ack_o(ack), .dataBus(dataBus_slave));

tinyml tinyml2 ( .PCLK         (tinymlclk),
    .CLEAR_B      (tinyml_clear),
    .PSEL         (tinymlsel),
    .PWRITE       (tinymlw),
    .PADDR        (tinymlpaddr),
    .PWDATA       (dataBus_slave),
    .PRDATA       (tinymlprdata),
    .tinyml_afull (tinymlafull),
    .tinyml_wfull (tinymlwfull));

cmu cmu(.clk_i(clock), .clear_i(clear), .TinyML_intr_i(tinymlintr), .phi1(phi1), .phi2(phi2), .clk_o(clk), .clear_o(clr));

endmodule
