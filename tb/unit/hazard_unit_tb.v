// =============================================================================
// hazard_unit_tb — Unit test cho hazard unit (forwarding / stall / flush)
// =============================================================================
`timescale 1ns/1ps
module hazard_unit_tb;
    reg  [4:0] Rs1D, Rs2D, Rs1E, Rs2E, RdE, RdM, RdW;
    reg        RegWriteM, RegWriteW;
    reg  [1:0] ResultSrcE;
    reg        PCSrcE;
    wire [1:0] ForwardAE, ForwardBE;
    wire       StallF, StallD, FlushD, FlushE;
    integer    errors = 0;

    hazard_unit dut (
        .Rs1D(Rs1D), .Rs2D(Rs2D), .Rs1E(Rs1E), .Rs2E(Rs2E),
        .RdE(RdE), .RdM(RdM), .RdW(RdW),
        .RegWriteM(RegWriteM), .RegWriteW(RegWriteW),
        .ResultSrcE(ResultSrcE), .PCSrcE(PCSrcE),
        .ForwardAE(ForwardAE), .ForwardBE(ForwardBE),
        .StallF(StallF), .StallD(StallD), .FlushD(FlushD), .FlushE(FlushE)
    );

    task chk;
        input [31:0]  got;
        input [31:0]  exp;
        input [255:0] nm;
        begin
            if (got !== exp) begin
                errors = errors + 1;
                $display("  FAIL %0s: got %0d exp %0d", nm, got, exp);
            end else
                $display("  ok   %0s", nm);
        end
    endtask

    task clear_all;
        begin
            Rs1D=0; Rs2D=0; Rs1E=0; Rs2E=0; RdE=0; RdM=0; RdW=0;
            RegWriteM=0; RegWriteW=0; ResultSrcE=2'b00; PCSrcE=0;
        end
    endtask

    initial begin
        // --- Forward A từ MEM (ưu tiên cao nhất) ----------------------------
        clear_all; RegWriteM=1; RdM=5; Rs1E=5; #1;
        chk(ForwardAE,2'b10,"ForwardAE=MEM");

        // --- Forward A từ WB ------------------------------------------------
        clear_all; RegWriteW=1; RdW=6; Rs1E=6; #1;
        chk(ForwardAE,2'b01,"ForwardAE=WB");

        // --- MEM ưu tiên hơn WB khi cùng thanh ghi --------------------------
        clear_all; RegWriteM=1; RdM=7; RegWriteW=1; RdW=7; Rs1E=7; #1;
        chk(ForwardAE,2'b10,"ForwardAE MEM>WB");

        // --- Không forward khi Rd=0 -----------------------------------------
        clear_all; RegWriteM=1; RdM=0; Rs1E=0; #1;
        chk(ForwardAE,2'b00,"khong forward x0");

        // --- Forward B từ MEM/WB --------------------------------------------
        clear_all; RegWriteM=1; RdM=9; Rs2E=9; #1;
        chk(ForwardBE,2'b10,"ForwardBE=MEM");
        clear_all; RegWriteW=1; RdW=10; Rs2E=10; #1;
        chk(ForwardBE,2'b01,"ForwardBE=WB");

        // --- Load-use stall: load ở EX, đích bị Decode đọc ------------------
        clear_all; ResultSrcE=2'b01; RdE=12; Rs1D=12; #1;
        chk(StallF,1,"lwStall.StallF"); chk(StallD,1,"lwStall.StallD");
        chk(FlushE,1,"lwStall.FlushE");

        // --- Không stall khi EX không phải load -----------------------------
        clear_all; ResultSrcE=2'b00; RdE=12; Rs1D=12; #1;
        chk(StallF,0,"khong stall (khong phai load)");

        // --- Control hazard: PCSrcE=1 -> flush D & E ------------------------
        clear_all; PCSrcE=1; #1;
        chk(FlushD,1,"PCSrc.FlushD"); chk(FlushE,1,"PCSrc.FlushE");

        if (errors==0) $display("=== hazard_unit_tb: ALL TESTS PASSED ===");
        else           $display("=== hazard_unit_tb: %0d FAILURE(S) ===", errors);
        $finish;
    end
endmodule
