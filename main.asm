.data
.align 2
.globl input_text
.globl input_len
.globl target
.globl count
.globl numbers
.globl subset
.globl subset_count
.globl result
.globl result_len

input_text:   .word 0
input_len:    .word 0
target:       .word 0
count:        .word 0
numbers:      .space 80
subset:       .space 80
subset_count: .word 0
result:       .space 512
result_len:   .word 0

file_path:     .space 4096
output_path:   .asciiz "output.txt"
path_prompt:   .asciiz "Enter the input file name or path: "
path_error:    .asciiz "Enter a valid input file path.\n"
open_error:    .asciiz "Could not open the input file.\n"
read_error:    .asciiz "Could not read the input file.\n"
empty_error:   .asciiz "The input file is empty.\n"
size_error:    .asciiz "The input file is too large for MARS memory.\n"
parse_error:   .asciiz "Invalid input: put the target on the first line, then 32-bit integers separated by spaces or new lines.\n"
count_error:   .asciiz "Invalid input: the list has more than 20 numbers.\n"
result_error:  .asciiz "Invalid output length.\n"
output_error:  .asciiz "Could not open output.txt for writing.\n"
write_error:   .asciiz "Could not write output.txt.\n"
done_message:  .asciiz "Result written to output.txt.\n"

.text
.globl main
main:
    la $a0, path_prompt
    li $v0, 4
    syscall

    la $a0, file_path
    li $a1, 4096
    li $v0, 8
    syscall

    # Remove the newline. A missing newline means the path was truncated.
    la $t0, file_path
    move $t1, $t0
    li $t2, 10
find_path_end:
    lbu $t3, 0($t1)
    beqz $t3, bad_path
    beq $t3, $t2, end_path
    addiu $t1, $t1, 1
    j find_path_end
end_path:
    beq $t0, $t1, bad_path
    sb $zero, 0($t1)

    la $a0, file_path
    move $a1, $zero
    move $a2, $zero
    li $v0, 13
    syscall
    bltz $v0, input_open_failed
    move $t0, $v0               # Input descriptor

    li $a0, 4096
    li $v0, 9
    syscall
    sw $v0, input_text
    move $t1, $v0               # Next byte to fill
    li $t2, 4095                # Leave a byte for the terminator
read_input:
    move $a0, $t0
    move $a1, $t1
    move $a2, $t2
    li $v0, 14
    syscall
    bltz $v0, input_read_failed
    beqz $v0, input_done
    addu $t1, $t1, $v0
    subu $t2, $t2, $v0
    bnez $t2, read_input

    # Use the spare byte to check for EOF before growing the buffer.
    move $a0, $t0
    move $a1, $t1
    li $a2, 1
    li $v0, 14
    syscall
    bltz $v0, input_read_failed
    beqz $v0, input_done

    # MARS requires allocations to end below the default data segment limit.
    addiu $t1, $t1, 1
    addiu $t3, $t1, 4096
    li $t4, 0x10400000
    bgeu $t3, $t4, input_too_large
    li $a0, 4096
    li $v0, 9
    syscall
    li $t2, 4095
    j read_input

input_done:
    move $a0, $t0
    li $v0, 16
    syscall

    lw $t2, input_text
    subu $t2, $t1, $t2
    beqz $t2, input_empty
    sw $t2, input_len
    sb $zero, 0($t1)

    jal parse_input
    nop
    li $t1, 2                   # 2 means more than 20 numbers
    beq $v0, $t1, too_many_numbers
    bnez $v0, input_invalid
    jal make_result
    nop

    lw $t1, result_len
    blez $t1, bad_result
    li $t2, 512
    bgt $t1, $t2, bad_result

    la $a0, output_path
    li $a1, 1
    move $a2, $zero
    li $v0, 13
    syscall
    bltz $v0, output_open_failed
    move $t0, $v0               # Output descriptor

    move $a0, $t0
    la $a1, result
    move $a2, $t1
    li $v0, 15
    syscall
    move $t2, $v0

    move $a0, $t0
    li $v0, 16
    syscall
    bne $t2, $t1, output_write_failed
    la $a0, done_message
    j show_message

bad_path:
    la $a0, path_error
    j show_message
input_open_failed:
    la $a0, open_error
    j show_message
input_read_failed:
    la $t1, read_error
    j close_input_with_error
input_too_large:
    la $t1, size_error
close_input_with_error:
    move $a0, $t0
    li $v0, 16
    syscall
    move $a0, $t1
    j show_message
input_empty:
    la $a0, empty_error
    j show_message
input_invalid:
    la $a0, parse_error
    j show_message
too_many_numbers:
    la $a0, count_error
    j show_message
bad_result:
    la $a0, result_error
    j show_message
output_open_failed:
    la $a0, output_error
    j show_message
output_write_failed:
    la $a0, write_error
show_message:
    li $v0, 4
    syscall
    li $v0, 10
    syscall
