# -----------------------------------------------------------------------------
# RTL file list (compile order-independent for most tools; given bottom-up).
# Use with e.g.:  iverilog -g2012 -f rtl/rtl.f tb/tb_top.v
#                 verilator --lint-only -f rtl/rtl.f
# Paths are relative to the project root.
# -----------------------------------------------------------------------------

# Components
rtl/components/mux2.v
rtl/components/mux3.v
rtl/components/adder.v
rtl/components/regfile.v
rtl/components/extend.v
rtl/components/alu.v
rtl/components/branch_unit.v

# Control
rtl/core/main_decoder.v
rtl/core/alu_decoder.v
rtl/core/controller.v
rtl/core/hazard_unit.v

# Pipeline stages
rtl/stages/fetch_stage.v
rtl/stages/decode_stage.v
rtl/stages/execute_stage.v
rtl/stages/memory_stage.v
rtl/stages/writeback_stage.v

# Core + memories + SoC
rtl/core/riscv.v
rtl/memory/imem.v
rtl/memory/dmem.v
rtl/soc/top.v
