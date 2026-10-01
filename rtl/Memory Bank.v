`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: IIT MANDI
// Engineer: Vikrant Singh B24296
// 
// Create Date: 30.09.2026 11:57:16
// Design Name: FFT 32 Point Radix 2 Constant Geometry Processor
// Module Name: Memory Bank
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


module pipo_reg (

    input  wire               clk,
    input  wire               rst,
    input  wire               en,

    input  wire signed [31:0] din,
    output reg  signed [31:0] dout

);

    always @(posedge clk) begin

        if (rst)
            dout <= 32'b0;

        else if (~rst && en)
            dout <= din;

    end

endmodule


module register_bank_32 (

    input wire clk,
    input wire rst,
    input wire en,

    input wire [1023:0] real_in,
    input wire [1023:0] imag_in,

    output wire [1023:0] real_out,
    output wire [1023:0] imag_out

);

    genvar i;

    generate

        for (i = 0; i < 32; i = i + 1) begin : OUTPUT_REGISTERS

            wire signed [31:0] real_din_signed;
            wire signed [31:0] real_dout_signed;

            wire signed [31:0] imag_din_signed;
            wire signed [31:0] imag_dout_signed;


            assign real_din_signed = real_in[i*32 +: 32];
            assign imag_din_signed = imag_in[i*32 +: 32];


            assign real_out[i*32 +: 32] = real_dout_signed;
            assign imag_out[i*32 +: 32] = imag_dout_signed;


            pipo_reg REAL_REG (

                .clk  (clk),
                .rst  (rst),
                .en   (en),

                .din  (real_din_signed),
                .dout (real_dout_signed)

            );


            pipo_reg IMAG_REG (

                .clk  (clk),
                .rst  (rst),
                .en   (en),

                .din  (imag_din_signed),
                .dout (imag_dout_signed)

            );

        end

    endgenerate

endmodule
