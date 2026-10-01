`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: IIT MANDI
// Engineer: Vikrant Singh B24296
// 
// Create Date: 30.09.2026 11:57:16
// Design Name: FFT 32 Point Radix 2 Constant Geometry Processor
// Module Name: FFT_TOP
// Project Name: FFT Processor
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


//////////////////////////////////////////////////////////////////////////////
// FFT32_Top_SingleBank
//
//     Stage1_DIF        (XR/XI, TM, WR/WI, YR/YI)
//     Twiddle_Memory_32 (clk/rst/en, addr0..15, W0R..W15I)
//     butterfly_DIF     (inside Stage1_DIF, uses twiddle_mode)
//     register_bank_32  (single bank)
//
// Architecture: constant-geometry radix-2 DIF, one stage reused 5 times,
// single register bank with feedback:   bank -> stage -> bank
//
// Because Twiddle_Memory_32 has no mode output and takes 16 separate
// addresses, this top does the glue itself:
//   * generates the 16 addresses   k(i, stage) = (i >> stage) << stage
//   * generates TM (2 bits/butterfly): k==0 -> 01, k==8 -> 10, else 00
//   * packs W0R..W15I into the 512-bit buses Stage1_DIF expects
//
// Usage: put data on input_*, pulse `start` while busy = 0.
//        output_valid pulses 1 cycle when the result is ready; the result is
//        held in the bank (natural order) until the next start.
//////////////////////////////////////////////////////////////////////////////
module FFT32_Top_SingleBank (
    input  wire          clk,
    input  wire          rst,
    input  wire          en,
    input  wire          start,

    input  wire [1023:0] input_real,
    input  wire [1023:0] input_imag,

    output wire [1023:0] output_real,     // natural order X[0..31]
    output wire [1023:0] output_imag,

    output reg           busy,
    output reg           output_valid
);

    // =====================================================================
    // Control
    // =====================================================================
    reg  [2:0] stage_counter;                 // 0..4

    wire load = en && start && ~busy;       // accept new frame into the bank
    wire step = en & busy;                    // run one stage

    always @(posedge clk) begin
        if (rst) begin
            stage_counter <= 3'd0;
            busy          <= 1'b0;
            output_valid  <= 1'b0;
        end
        else if (en) begin
            output_valid <= 1'b0;

            if (load) begin   
                stage_counter <= 3'd0;
                busy          <= 1'b1;
            end
            else if (busy) begin
                if (stage_counter == 3'd4) begin
                    stage_counter <= 3'd0;
                    busy          <= 1'b0;
                    output_valid  <= 1'b1;
                end
                else
                    stage_counter <= stage_counter + 3'd1;
            end
        end
    end

    // =====================================================================
    // Register bank (feedback)
    // =====================================================================
    wire [1023:0] bank_real, bank_imag;
    wire [1023:0] stage_output_real, stage_output_imag;

    register_bank_32 BANK (
        .clk       (clk),
        .rst       (rst),
        .en        (load | step),
        .real_in  (busy ? stage_output_real : input_real),
        .imag_in  (busy ? stage_output_imag : input_imag),
        .real_out (bank_real),
        .imag_out (bank_imag)
    );

    // =====================================================================
    // Twiddle memory glue
    // =====================================================================
    wire [4:0]         tw_addr [0:15];
    wire signed [31:0] wr      [0:15];
    wire signed [31:0] wi      [0:15];

    wire [511:0]       tw_real;
    wire [511:0]       tw_imag;
    wire [31:0]        tw_mode;

    genvar i;
    generate
        for (i = 0; i < 16; i = i + 1) begin : g_tw
            localparam [4:0] I = i;

            // k = (i >> stage) << stage
            assign tw_addr[i] = I & (5'h1F << stage_counter);

            // 01: k = 0 (W = 1)   10: k = N/4 = 8 (W = -j)   00: general
            assign tw_mode[2*i +: 2] = (tw_addr[i] == 5'd0) ? 2'b01 :
                                       (tw_addr[i] == 5'd8) ? 2'b10 : 2'b00;

            assign tw_real[i*32 +: 32] = wr[i];
            assign tw_imag[i*32 +: 32] = wi[i];
        end
    endgenerate

    Twiddle_Memory_32 TWIDDLE_MEMORY (
        .clk (clk),
        .rst (rst),
        .en  (en),

        .addr0(tw_addr[0]),
        .addr1(tw_addr[1]),
        .addr2(tw_addr[2]),
        .addr3(tw_addr[3]),
        .addr4(tw_addr[4]),
        .addr5(tw_addr[5]),
        .addr6(tw_addr[6]),
        .addr7(tw_addr[7]),
        .addr8(tw_addr[8]),
        .addr9(tw_addr[9]),
        .addr10(tw_addr[10]),
        .addr11(tw_addr[11]),
        .addr12(tw_addr[12]),
        .addr13(tw_addr[13]),
        .addr14(tw_addr[14]),
        .addr15(tw_addr[15]),
        .W0R(wr[0]), .W0I(wi[0]),
        .W1R(wr[1]), .W1I(wi[1]),
        .W2R(wr[2]), .W2I(wi[2]),
        .W3R(wr[3]), .W3I(wi[3]),
        .W4R(wr[4]), .W4I(wi[4]),
        .W5R(wr[5]), .W5I(wi[5]),
        .W6R(wr[6]), .W6I(wi[6]),
        .W7R(wr[7]), .W7I(wi[7]),
        .W8R(wr[8]), .W8I(wi[8]),
        .W9R(wr[9]), .W9I(wi[9]),
        .W10R(wr[10]), .W10I(wi[10]),
        .W11R(wr[11]), .W11I(wi[11]),
        .W12R(wr[12]), .W12I(wi[12]),
        .W13R(wr[13]), .W13I(wi[13]),
        .W14R(wr[14]), .W14I(wi[14]),
        .W15R(wr[15]), .W15I(wi[15])
    );

    // =====================================================================
    // FFT stage
    // =====================================================================
    Stage1_DIF STAGE (
        .XR (bank_real),
        .XI (bank_imag),
        .TM (tw_mode),
        .WR (tw_real),
        .WI (tw_imag),
        .YR (stage_output_real),
        .YI (stage_output_imag)
    );

    // =====================================================================
    // Output: the bank holds the final result in bit-reversed order.
    // Reordering is wiring only. Use  assign output_real = bank_real;  etc.
    // for the raw bit-reversed order.
    // =====================================================================
    genvar n;
    generate
        for (n = 0; n < 32; n = n + 1) begin : g_bitrev
            localparam [4:0] N = n;
            localparam [4:0] R = {N[0], N[1], N[2], N[3], N[4]};

            assign output_real[n*32 +: 32] = bank_real[R*32 +: 32];
            assign output_imag[n*32 +: 32] = bank_imag[R*32 +: 32];
        end
    endgenerate

endmodule
