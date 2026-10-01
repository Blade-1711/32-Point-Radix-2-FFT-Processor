`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: IIT MANDI
// Engineer: Vikrant Singh B24296
// 
// Create Date: 30.09.2026 11:57:16
// Design Name: FFT 32 Point Radix 2 Constant Geometry Processor
// Module Name: Twiddle Memory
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


module Twiddle_Memory_32 (

    input wire clk,
    input wire rst,
    input wire en,

    // Twiddle addresses for 16 butterflies
    input wire [4:0] addr0,
    input wire [4:0] addr1,
    input wire [4:0] addr2,
    input wire [4:0] addr3,
    input wire [4:0] addr4,
    input wire [4:0] addr5,
    input wire [4:0] addr6,
    input wire [4:0] addr7,
    input wire [4:0] addr8,
    input wire [4:0] addr9,
    input wire [4:0] addr10,
    input wire [4:0] addr11,
    input wire [4:0] addr12,
    input wire [4:0] addr13,
    input wire [4:0] addr14,
    input wire [4:0] addr15,

    // Twiddle outputs for 16 butterflies
    output reg signed [31:0] W0R,
    output reg signed [31:0] W0I,

    output reg signed [31:0] W1R,
    output reg signed [31:0] W1I,

    output reg signed [31:0] W2R,
    output reg signed [31:0] W2I,

    output reg signed [31:0] W3R,
    output reg signed [31:0] W3I,

    output reg signed [31:0] W4R,
    output reg signed [31:0] W4I,

    output reg signed [31:0] W5R,
    output reg signed [31:0] W5I,

    output reg signed [31:0] W6R,
    output reg signed [31:0] W6I,

    output reg signed [31:0] W7R,
    output reg signed [31:0] W7I,

    output reg signed [31:0] W8R,
    output reg signed [31:0] W8I,

    output reg signed [31:0] W9R,
    output reg signed [31:0] W9I,

    output reg signed [31:0] W10R,
    output reg signed [31:0] W10I,

    output reg signed [31:0] W11R,
    output reg signed [31:0] W11I,

    output reg signed [31:0] W12R,
    output reg signed [31:0] W12I,

    output reg signed [31:0] W13R,
    output reg signed [31:0] W13I,

    output reg signed [31:0] W14R,
    output reg signed [31:0] W14I,

    output reg signed [31:0] W15R,
    output reg signed [31:0] W15I
);

    // =========================================================
    // 32-point FFT Twiddle Factor Memory
    //
    // Q16.16 representation
    //
    // W32^k = cos(2*pi*k/32) - j*sin(2*pi*k/32)
    //
    // Address range used:
    //      0 <= k <= 15
    // =========================================================

    reg signed [31:0] twiddle_real [0:15];
    reg signed [31:0] twiddle_imag [0:15];


    // =========================================================
    // Twiddle Factor Initialization
    // =========================================================

    initial begin

        // W32^0 = 1 + j0
        twiddle_real[0] = 32'sh00010000;
        twiddle_imag[0] = 32'sh00000000;

        // W32^1 = cos(pi/16) - j sin(pi/16)
        twiddle_real[1] = 32'sh0000FB15;
        twiddle_imag[1] = 32'shFFFFCE0F;

        // W32^2 = cos(pi/8) - j sin(pi/8)
        twiddle_real[2] = 32'sh0000EC83;
        twiddle_imag[2] = 32'shFFFF9E08;

        // W32^3
        twiddle_real[3] = 32'sh0000D4DB;
        twiddle_imag[3] = 32'shFFFF71C6;

        // W32^4 = 1/sqrt(2) - j/sqrt(2)
        twiddle_real[4] = 32'sh0000B505;
        twiddle_imag[4] = 32'shFFFF4AFB;

        // W32^5
        twiddle_real[5] = 32'sh00008E3A;
        twiddle_imag[5] = 32'shFFFF2B25;

        // W32^6
        twiddle_real[6] = 32'sh000061F8;
        twiddle_imag[6] = 32'shFFFF137D;

        // W32^7
        twiddle_real[7] = 32'sh000031F1;
        twiddle_imag[7] = 32'shFFFF04EB;

        // W32^8 = -j
        twiddle_real[8] = 32'sh00000000;
        twiddle_imag[8] = 32'shFFFF0000;

        // W32^9
        twiddle_real[9] = 32'shFFFFCE0F;
        twiddle_imag[9] = 32'shFFFF04EB;

        // W32^10
        twiddle_real[10] = 32'shFFFF9E08;
        twiddle_imag[10] = 32'shFFFF137D;

        // W32^11
        twiddle_real[11] = 32'shFFFF71C6;
        twiddle_imag[11] = 32'shFFFF2B25;

        // W32^12
        twiddle_real[12] = 32'shFFFF4AFB;
        twiddle_imag[12] = 32'shFFFF4AFB;

        // W32^13
        twiddle_real[13] = 32'shFFFF2B25;
        twiddle_imag[13] = 32'shFFFF71C6;

        // W32^14
        twiddle_real[14] = 32'shFFFF137D;
        twiddle_imag[14] = 32'shFFFF9E08;

        // W32^15
        twiddle_real[15] = 32'shFFFF04EB;
        twiddle_imag[15] = 32'shFFFFCE0F;

    end


    // =========================================================
    // Twiddle Memory Read
    //
    // rst = 1  -> all outputs = 0
    // en  = 0  -> all outputs = 0
    // rst = 0,
    // en  = 1  -> outputs corresponding to addresses
    // =========================================================

    always @(*) begin

        if (rst || !en) begin

            W0R  = 32'sd0;
            W0I  = 32'sd0;

            W1R  = 32'sd0;
            W1I  = 32'sd0;

            W2R  = 32'sd0;
            W2I  = 32'sd0;

            W3R  = 32'sd0;
            W3I  = 32'sd0;

            W4R  = 32'sd0;
            W4I  = 32'sd0;

            W5R  = 32'sd0;
            W5I  = 32'sd0;

            W6R  = 32'sd0;
            W6I  = 32'sd0;

            W7R  = 32'sd0;
            W7I  = 32'sd0;

            W8R  = 32'sd0;
            W8I  = 32'sd0;

            W9R  = 32'sd0;
            W9I  = 32'sd0;

            W10R = 32'sd0;
            W10I = 32'sd0;

            W11R = 32'sd0;
            W11I = 32'sd0;

            W12R = 32'sd0;
            W12I = 32'sd0;

            W13R = 32'sd0;
            W13I = 32'sd0;

            W14R = 32'sd0;
            W14I = 32'sd0;

            W15R = 32'sd0;
            W15I = 32'sd0;

        end

        else begin

            W0R  = twiddle_real[addr0];
            W0I  = twiddle_imag[addr0];

            W1R  = twiddle_real[addr1];
            W1I  = twiddle_imag[addr1];

            W2R  = twiddle_real[addr2];
            W2I  = twiddle_imag[addr2];

            W3R  = twiddle_real[addr3];
            W3I  = twiddle_imag[addr3];

            W4R  = twiddle_real[addr4];
            W4I  = twiddle_imag[addr4];

            W5R  = twiddle_real[addr5];
            W5I  = twiddle_imag[addr5];

            W6R  = twiddle_real[addr6];
            W6I  = twiddle_imag[addr6];

            W7R  = twiddle_real[addr7];
            W7I  = twiddle_imag[addr7];

            W8R  = twiddle_real[addr8];
            W8I  = twiddle_imag[addr8];

            W9R  = twiddle_real[addr9];
            W9I  = twiddle_imag[addr9];

            W10R = twiddle_real[addr10];
            W10I = twiddle_imag[addr10];

            W11R = twiddle_real[addr11];
            W11I = twiddle_imag[addr11];

            W12R = twiddle_real[addr12];
            W12I = twiddle_imag[addr12];

            W13R = twiddle_real[addr13];
            W13I = twiddle_imag[addr13];

            W14R = twiddle_real[addr14];
            W14I = twiddle_imag[addr14];

            W15R = twiddle_real[addr15];
            W15I = twiddle_imag[addr15];

        end

    end

endmodule

