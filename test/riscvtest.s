# =============================================================================
# riscvtest.s — Chương trình tự kiểm tra (Harris & Harris, RISC-V Edition)
#
#   Bài test kinh điển dùng để kiểm tra datapath: nó thực thi nhiều loại lệnh
#   và phụ thuộc dữ liệu liên tiếp nhau nên kích hoạt cả forwarding lẫn
#   load-use stall và flush khi nhảy.
#
#   Tiêu chí THÀNH CÔNG: chương trình ghi giá trị 25 vào địa chỉ bộ nhớ 100.
#   (Trên đường đi nó cũng ghi 7 vào địa chỉ 96 — đây là store hợp lệ.)
#
#   addr  machine    assembly                # bình luận (giá trị mong đợi)
# -----------------------------------------------------------------------------
# 0x00  00500113   main:  addi x2, x0, 5     # x2 = 5
# 0x04  00C00193          addi x3, x0, 12    # x3 = 12
# 0x08  FF718393          addi x7, x3, -9    # x7 = (12 - 9) = 3
# 0x0C  0023E233          or   x4, x7, x2    # x4 = (3 OR 5) = 7
# 0x10  0041F2B3          and  x5, x3, x4    # x5 = (12 AND 7) = 4
# 0x14  004282B3          add  x5, x5, x4    # x5 = (4 + 7) = 11
# 0x18  02728863          beq  x5, x7, end   # không nhảy (11 != 3)
# 0x1C  0041A233          slt  x4, x3, x4    # x4 = (12 < 7) = 0
# 0x20  00020463          beq  x4, x0, around# nhảy (0 == 0)
# 0x24  00000293          addi x5, x0, 0     # bị bỏ qua
# 0x28  0023A233   around:slt  x4, x7, x2    # x4 = (3 < 5) = 1
# 0x2C  005203B3          add  x7, x4, x5    # x7 = (1 + 11) = 12
# 0x30  402383B3          sub  x7, x7, x2    # x7 = (12 - 5) = 7
# 0x34  0471AA23          sw   x7, 84(x3)    # mem[12+84=96] = 7
# 0x38  06002103          lw   x2, 96(x0)    # x2 = mem[96] = 7   (load-use!)
# 0x3C  005104B3          add  x9, x2, x5    # x9 = (7 + 11) = 18
# 0x40  008001EF          jal  x3, end       # nhảy, x3 = PC+4 = 0x44
# 0x44  00100113          addi x2, x0, 1     # bị bỏ qua
# 0x48  00910133   end:   add  x2, x2, x9    # x2 = (7 + 18) = 25
# 0x4C  0221A023          sw   x2, 32(x3)    # mem[0x44+32=100] = 25  <-- THÀNH CÔNG
# 0x50  0221A023          (lặp/đệm)          # store lại 25 (vô hại)
# =============================================================================
