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

file_path:     .space 268           # 256 for the path, extra space for output.txt
input_buffer:  .space 8192
output_name:   .asciiz "output.txt"
path_prompt:   .asciiz "Enter the input file name or path: "
open_error:    .asciiz "Could not open the input file.\n"
read_error:    .asciiz "Could not read the input file.\n"
empty_error:   .asciiz "The input file is empty.\n"
size_error:    .asciiz "The input file is too large.\n"
parse_error:   .asciiz "Invalid input. Use a target on the first line, then 32-bit integers.\n"
count_error:   .asciiz "Invalid input. The list has more than 20 numbers.\n"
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
    li $a1, 256
    li $v0, 8
    syscall

    # Replace the newline at the end of the path with a zero
    la $t1, file_path
    li $t2, 10
find_path_end:
    lbu $t3, 0($t1)
    beqz $t3, open_input
    beq $t3, $t2, end_path
    addiu $t1, $t1, 1
    j find_path_end
end_path:
    sb $zero, 0($t1)

open_input:
    la $a0, file_path
    li $a1, 0                   # 0 = read
    li $a2, 0
    li $v0, 13
    syscall
    bltz $v0, input_open_failed
    move $t0, $v0               # Input descriptor

    move $a0, $t0
    la $a1, input_buffer
    li $a2, 8192
    li $v0, 14
    syscall
    move $t1, $v0               # Number of bytes read

    move $a0, $t0
    li $v0, 16
    syscall

    bltz $t1, input_read_failed
    beqz $t1, input_empty
    li $t2, 8192
    beq $t1, $t2, input_too_large   # The buffer is full

    la $t2, input_buffer
    sw $t2, input_text
    sw $t1, input_len

    jal parse_input
    li $t1, 2                   # 2 means more than 20 numbers
    beq $v0, $t1, too_many_numbers
    bnez $v0, input_invalid
    jal make_result

    la $a0, result
    li $v0, 4
    syscall

    # Put output.txt in the same folder as the input file
    la $t0, file_path
    move $t1, $t0               # Where the file name starts
    li $t2, 47                  # '/'
    li $t3, 92                  # '\'
find_folder:
    lbu $t4, 0($t0)
    beqz $t4, folder_done
    addiu $t0, $t0, 1
    beq $t4, $t2, folder_found
    bne $t4, $t3, find_folder
folder_found:
    move $t1, $t0
    j find_folder

folder_done:
    la $t0, output_name
copy_name:
    lbu $t4, 0($t0)
    sb $t4, 0($t1)
    addiu $t0, $t0, 1
    addiu $t1, $t1, 1
    bnez $t4, copy_name

    la $a0, file_path
    li $a1, 1                   # 1 = write
    li $a2, 0
    li $v0, 13
    syscall
    bltz $v0, output_open_failed
    move $t0, $v0               # Output descriptor

    move $a0, $t0
    la $a1, result
    lw $a2, result_len
    li $v0, 15
    syscall
    move $t1, $v0

    move $a0, $t0
    li $v0, 16
    syscall
    bltz $t1, output_write_failed
    la $a0, done_message
    j show_message

input_open_failed:
    la $a0, open_error
    j show_message
input_read_failed:
    la $a0, read_error
    j show_message
input_too_large:
    la $a0, size_error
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
