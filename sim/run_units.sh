#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# Biên dịch & chạy tất cả unit testbench trong tb/unit/.
# Chạy từ thư mục gốc:  bash sim/run_units.sh   (hoặc: make -C sim units)
# -----------------------------------------------------------------------------
set -u
cd "$(dirname "$0")/.." || exit 1

# Mỗi unit -> các file RTL cần thiết để biên dịch
declare -A SRC
SRC[alu]="rtl/components/alu.v"
SRC[regfile]="rtl/components/regfile.v"
SRC[extend]="rtl/components/extend.v"
SRC[branch_unit]="rtl/components/branch_unit.v"
SRC[alu_decoder]="rtl/core/alu_decoder.v"
SRC[controller]="rtl/core/controller.v rtl/core/main_decoder.v rtl/core/alu_decoder.v"
SRC[hazard_unit]="rtl/core/hazard_unit.v"

UNITS="alu regfile extend branch_unit alu_decoder controller hazard_unit"

fails=0
for u in $UNITS; do
    tb="tb/unit/${u}_tb.v"
    out="sim/${u}_tb.vvp"
    echo "----------------------------------------------------------------"
    echo ">> $u"
    if ! iverilog -g2012 -o "$out" ${SRC[$u]} "$tb" 2>&1; then
        echo "   COMPILE FAILED"
        fails=$((fails+1))
        continue
    fi
    log=$(vvp "$out")
    echo "$log" | sed 's/^/   /'
    if ! echo "$log" | grep -q "ALL TESTS PASSED"; then
        fails=$((fails+1))
    fi
done

echo "================================================================"
if [ "$fails" -eq 0 ]; then
    echo "  ✓ TAT CA UNIT TEST PASS"
else
    echo "  ✗ CO $fails UNIT TEST THAT BAI"
fi
echo "================================================================"
exit "$fails"
