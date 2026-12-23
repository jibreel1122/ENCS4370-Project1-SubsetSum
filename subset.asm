# subset.asm
# make_result:   finds a subset with the target sum and writes the output text
#                in result and its length in result_len.
# subset_search: tries the numbers one by one using recursion.
# verify_subset: adds the chosen numbers again to check the sum.
# append_text:   copies a string into the output text.

.data
target_label:  .asciiz "Target Sum: "
found_status:  .asciiz "\nStatus: Solution Found\nSubset: "
sum_label:     .asciiz "\nSubset Sum: "
none_message:  .asciiz "\nStatus: No Solution Exists\nMessage: No subset sums to the target value.\n"

.text
.globl make_result

make_result:
    addi $sp, $sp, -24
    sw   $s0, 0($sp)
    sw   $s1, 4($sp)
    sw   $s2, 8($sp)
    sw   $s3, 12($sp)
    sw   $s4, 16($sp)
    sw   $ra, 20($sp)

    sw   $zero, subset_count

    # Both output cases start with the target sum
    la   $s0, result            # where to write next
    li   $s1, 0                 # length of the output text
    la   $a0, target_label
    move $a1, $s0
    jal  append_text
    addu $s0, $s0, $v0
    addu $s1, $s1, $v0

    lw   $a0, target
    move $a1, $s0
    jal  int_to_text
    addu $s0, $s0, $v0
    addu $s1, $s1, $v0

    # These registers do not change during the search
    lw   $t0, count
    sll  $t0, $t0, 2
    la   $s2, numbers
    addu $s2, $s2, $t0          # address after the last number
    lw   $s3, target            # low 32 bits of the target
    sra  $s4, $s3, 31           # high 32 bits (sign of the target)

    la   $a0, numbers
    li   $a1, 0
    li   $a2, 0
    la   $a3, subset
    jal  subset_search

    beqz $v0, build_no_solution

    jal  verify_subset
    beqz $v0, build_no_solution

build_found:
    la   $a0, found_status
    move $a1, $s0
    jal  append_text
    addu $s0, $s0, $v0
    addu $s1, $s1, $v0

    li   $s2, 0                 # index in the subset
    lw   $s3, subset_count

output_loop:
    sll  $t0, $s2, 2
    la   $t1, subset
    addu $t1, $t1, $t0
    lw   $a0, 0($t1)

    move $a1, $s0
    jal  int_to_text

    addu $s0, $s0, $v0
    addu $s1, $s1, $v0

    addi $s2, $s2, 1
    beq  $s2, $s3, output_sum   # no space after the last number

    li   $t0, 32
    sb   $t0, 0($s0)
    addi $s0, $s0, 1
    addi $s1, $s1, 1

    j    output_loop

output_sum:
    la   $a0, sum_label
    move $a1, $s0
    jal  append_text
    addu $s0, $s0, $v0
    addu $s1, $s1, $v0

    lw   $a0, target            # verify_subset checked that the sum equals it
    move $a1, $s0
    jal  int_to_text
    addu $s0, $s0, $v0
    addu $s1, $s1, $v0

    li   $t0, 10                # new line at the end
    sb   $t0, 0($s0)
    addi $s1, $s1, 1
    j    make_result_done

build_no_solution:
    sw   $zero, subset_count
    la   $a0, none_message
    move $a1, $s0
    jal  append_text
    addu $s1, $s1, $v0

make_result_done:
    sw   $s1, result_len
    lw   $s0, 0($sp)
    lw   $s1, 4($sp)
    lw   $s2, 8($sp)
    lw   $s3, 12($sp)
    lw   $s4, 16($sp)
    lw   $ra, 20($sp)
    addi $sp, $sp, 24
    jr   $ra


# append_text: copies the string at $a0 to the address in $a1.
#              $v0 = number of bytes copied (no terminator).
append_text:
    li   $v0, 0
copy_char:
    lb   $t1, 0($a0)
    beqz $t1, copy_done
    sb   $t1, 0($a1)
    addi $a0, $a0, 1
    addi $a1, $a1, 1
    addi $v0, $v0, 1
    j    copy_char
copy_done:
    jr   $ra


# subset_search: $a0 = address of the current number
#                $a1, $a2 = low and high 32 bits of the sum so far
#                $a3 = address of the next free place in subset
#                $s2 = end of numbers, $s3, $s4 = target (low, high)
#                $v0 = 1 if a subset was found, 0 if not.
# Two 32-bit numbers can overflow, so the sum is kept in 64 bits.
subset_search:
    addi $sp, $sp, -20
    sw   $ra, 0($sp)

search_loop:
    lw   $t2, 0($a0)
    sw   $t2, 0($a3)            # take the current number

    # 64-bit sum = old sum + number
    addu $t3, $a1, $t2          # add the low parts
    sltu $t4, $t3, $a1          # carry = 1 if the low part wrapped around
    sra  $t5, $t2, 31           # high part of the number (0 or -1)
    addu $t5, $a2, $t5
    addu $t5, $t5, $t4          # add the high parts and the carry

    bne  $t3, $s3, search_next
    beq  $t5, $s4, search_found

search_next:
    addi $t0, $a0, 4
    beq  $t0, $s2, search_fail  # this was the last number

    # Keep this number and search the ones after it
    sw   $a0, 4($sp)
    sw   $a1, 8($sp)
    sw   $a2, 12($sp)
    sw   $a3, 16($sp)

    move $a0, $t0
    move $a1, $t3
    move $a2, $t5
    addi $a3, $a3, 4
    jal  subset_search
    bnez $v0, search_done

    # It did not work, so skip this number and use the old sum
    lw   $a0, 4($sp)
    lw   $a1, 8($sp)
    lw   $a2, 12($sp)
    lw   $a3, 16($sp)
    addi $a0, $a0, 4
    j    search_loop

search_found:
    la   $t0, subset
    subu $t0, $a3, $t0
    srl  $t0, $t0, 2
    addi $t0, $t0, 1            # how many numbers were taken
    sw   $t0, subset_count
    li   $v0, 1
    j    search_done

search_fail:
    li   $v0, 0

search_done:
    lw   $ra, 0($sp)
    addi $sp, $sp, 20
    jr   $ra


# verify_subset: adds the subset again in 64 bits and compares it with target.
#                $v0 = 1 if the sum is correct, 0 if not.
verify_subset:
    lw   $t0, subset_count
    blez $t0, verify_fail

    lw   $t1, count
    slt  $t2, $t1, $t0
    bnez $t2, verify_fail       # cannot use more numbers than we have

    li   $t3, 0                 # index
    li   $t4, 0                 # low part of the sum
    li   $t5, 0                 # high part of the sum
    la   $t6, subset

verify_loop:
    bge  $t3, $t0, verify_done

    lw   $t7, 0($t6)

    addu $t8, $t4, $t7
    sltu $t9, $t8, $t4          # carry from the low part

    sra  $t7, $t7, 31           # high part of the number
    addu $t5, $t5, $t7
    addu $t5, $t5, $t9

    move $t4, $t8

    addi $t6, $t6, 4
    addi $t3, $t3, 1
    j    verify_loop

verify_done:
    lw   $t7, target
    bne  $t4, $t7, verify_fail

    sra  $t7, $t7, 31
    bne  $t5, $t7, verify_fail

    li   $v0, 1
    jr   $ra

verify_fail:
    li   $v0, 0
    jr   $ra
