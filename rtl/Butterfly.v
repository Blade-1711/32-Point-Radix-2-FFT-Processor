`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: IIT MANDI
// Engineer: Vikrant Singh B24296
// 
// Create Date: 30.09.2026 11:57:16
// Design Name: FFT 32 Point Radix 2 Constant Geometry Processor
// Module Name: Butterfly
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


module butterfly_DIF (

    // =========================================================
    // Complex Input A
    // =========================================================

    input wire signed [31:0] AR,
    input wire signed [31:0] AI,

    // =========================================================
    // Complex Input B
    // =========================================================

    input wire signed [31:0] BR,
    input wire signed [31:0] BI,

    // =========================================================
    // Normal Twiddle Factor
    //
    // Q16.16
    // W = WR + jWI
    // =========================================================

    input wire signed [31:0] WR,
    input wire signed [31:0] WI,

    // =========================================================
    // Twiddle Mode
    //
    // 00 -> Normal twiddle multiplication
    // 01 -> K = 0
    // 10 -> K = N/4
    // =========================================================

    input wire [1:0] twiddle_mode,

    // =========================================================
    // Complex Outputs
    // =========================================================

    output reg signed [31:0] Y0R,
    output reg signed [31:0] Y0I,

    output reg signed [31:0] Y1R,
    output reg signed [31:0] Y1I

);


    // =========================================================
    // Difference
    //
    // D = A - B
    // =========================================================

    wire signed [31:0] DR;
    wire signed [31:0] DI;

    assign DR = AR - BR;
    assign DI = AI - BI;


    // =========================================================
    // Multiplication Intermediate Signals
    // =========================================================

    reg signed [63:0] P1;
    reg signed [63:0] P2;
    reg signed [63:0] P3;
    reg signed [63:0] P4;

    reg signed [64:0] TR_TEMP;
    reg signed [64:0] TI_TEMP;


    // =========================================================
    // DIF Butterfly
    //
    // Y0 = A + B
    //
    // Y1 = (A - B) * W
    // =========================================================

    always @(*) begin

        // -----------------------------------------------------
        // Addition branch
        // -----------------------------------------------------

        Y0R = AR + BR;
        Y0I = AI + BI;


        // -----------------------------------------------------
        // Default values
        //
        // Prevent latch inference for intermediate signals
        // -----------------------------------------------------

        P1 = 64'sd0;
        P2 = 64'sd0;
        P3 = 64'sd0;
        P4 = 64'sd0;

        TR_TEMP = 65'sd0;
        TI_TEMP = 65'sd0;

        Y1R = 32'sd0;
        Y1I = 32'sd0;


        // -----------------------------------------------------
        // Select Twiddle Operation
        // -----------------------------------------------------

        case (twiddle_mode)

            // =================================================
            // NORMAL TWIDDLE
            //
            // Y1 = (A-B) * W
            // =================================================

            2'b00: begin

                P1 = DR * WR;
                P2 = DI * WI;

                P3 = DR * WI;
                P4 = DI * WR;

                TR_TEMP = P1 - P2;
                TI_TEMP = P3 + P4;

                Y1R = TR_TEMP[47:16];
                Y1I = TI_TEMP[47:16];

            end


            // =================================================
            // K = 0
            //
            // W = 1
            //
            // Y1 = A-B
            // =================================================

            2'b01: begin

                Y1R = DR;
                Y1I = DI;

            end


            // =================================================
            // K = N/4
            //
            // For N = 32:
            //
            // W32^8 = -j
            //
            // (DR + jDI)(-j)
            //
            // = DI - jDR
            // =================================================

            2'b10: begin

                Y1R = DI;
                Y1I = -DR;

            end


            // =================================================
            // Invalid mode
            // =================================================

            default: begin

                Y1R = 32'sd0;
                Y1I = 32'sd0;

            end

        endcase

    end

endmodule