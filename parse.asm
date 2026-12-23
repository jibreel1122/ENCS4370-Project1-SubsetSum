# parse.asm
# parse_input: reads the text in input_text and fills target, count and numbers.
#              $v0 = 0 if the input is valid, 1 if it is invalid,
#              2 if there are more than 20 numbers.
# int_to_text: writes the integer in $a0 as text at the address in $a1.
#              $v0 = number of bytes written (no terminator).

.text
.globl parse_input
.globl int_to_text

parse_input:
    lw $t0, input_text          # address of the current character
    lw $t1, input_len
    addu $t1, $t0, $t1          # address after the last character
    li $t2, 0                   # how many values we read so far
    la $t3, numbers             # where the next number is stored
    sw $zero, count

# Skip spaces and tabs before the target
p_initial_ws:
    bgeu $t0, $t1, bad_input
    lbu $t4, 0($t0)
    li $t5, 32
    beq $t4, $t5, p_initial_next
    li $t5, 9
    beq $t4, $t5, p_initial_next
    j read_value
p_initial_next:
    addiu $t0, $t0, 1
    j p_initial_ws

# Skip the spaces and new lines between the numbers
skip_spaces:
    bgeu $t0, $t1, check_count  # end of the text
    lbu $t4, 0($t0)
    li $t5, 32                  # space
    beq $t4, $t5, next_char
    li $t5, 9                   # tab
    beq $t4, $t5, next_char
    li $t5, 10                  # new line
    beq $t4, $t5, next_char
    li $t5, 13                  # carriage return
    beq $t4, $t5, next_char
    j read_value
next_char:
    addiu $t0, $t0, 1
    j skip_spaces

read_value:
    li $t6, 0                   # 1 if the value is negative
    li $t5, 45                  # '-'
    beq $t4, $t5, negative
    li $t5, 43                  # '+'
    beq $t4, $t5, skip_sign
    j start_digits
negative:
    li $t6, 1
skip_sign:
    addiu $t0, $t0, 1

start_digits:
    li $t7, 0                   # the value
    li $t8, 0                   # number of digits

digit_loop:
    bgeu $t0, $t1, end_value
    lbu $t4, 0($t0)
    li $t5, 32                  # space
    beq $t4, $t5, end_value
    li $t5, 9                   # tab
    beq $t4, $t5, end_value
    li $t5, 10                  # new line
    beq $t4, $t5, end_value
    li $t5, 13                  # carriage return
    beq $t4, $t5, end_value
    addiu $t4, $t4, -48         # character to digit
    li $t5, 9
    bgtu $t4, $t5, bad_input    # not a digit

    # check that the value will still fit in 32 bits
    li $t5, 214748364
    bgtu $t7, $t5, bad_input
    bne $t7, $t5, add_digit
    addiu $t9, $t6, 7           # last digit can be 7, or 8 if negative
    bgtu $t4, $t9, bad_input
add_digit:
    li $t5, 10
    mul $t7, $t7, $t5
    addu $t7, $t7, $t4
    addiu $t8, $t8, 1
    addiu $t0, $t0, 1
    j digit_loop

end_value:
    beqz $t8, bad_input         # no digits, for example a single '-'
    beqz $t6, save_value
    subu $t7, $zero, $t7        # negative value

save_value:
    bnez $t2, save_number
    sw $t7, target
    addiu $t2, $t2, 1
    j target_line_end

save_number:
    addiu $t9, $t2, -1          # numbers stored so far
    li $t5, 20
    bge $t9, $t5, too_many      # more than 20 numbers
    sw $t7, 0($t3)
    addiu $t3, $t3, 4
    addiu $t2, $t2, 1
    j skip_spaces

# Check that target is alone on the first line
target_line_end:
    bgeu $t0, $t1, bad_input
    lbu $t4, 0($t0)
    li $t5, 32
    beq $t4, $t5, target_next
    li $t5, 9
    beq $t4, $t5, target_next
    li $t5, 10
    beq $t4, $t5, target_newline
    li $t5, 13
    beq $t4, $t5, target_cr
    j bad_input

target_next:
    addiu $t0, $t0, 1
    j target_line_end

target_newline:
    addiu $t0, $t0, 1
    j numbers_start

target_cr:
    addiu $t0, $t0, 1
    bgeu $t0, $t1, numbers_start
    lbu $t4, 0($t0)
    li $t5, 10
    bne $t4, $t5, numbers_start
    addiu $t0, $t0, 1

numbers_start:
    j skip_spaces

check_count:
    li $t5, 2
    blt $t2, $t5, bad_input     # we need the target and one number at least
    addiu $t2, $t2, -1
    sw $t2, count
    li $v0, 0
    jr $ra

bad_input:
    li $v0, 1
    jr $ra

too_many:
    li $v0, 2
    jr $ra


int_to_text:
    move $t0, $a1               # where to write
    move $t1, $a0               # the number
    bgez $t1, convert
    li $t2, 45                  # '-'
    sb $t2, 0($t0)
    addiu $t0, $t0, 1
    subu $t1, $zero, $t1        # make it positive

convert:
    li $t3, 10
    li $t4, 0                   # number of digits
    addiu $sp, $sp, -12         # temporary space for the digits
get_digits:
    divu $t1, $t3
    mfhi $t5                    # last digit
    mflo $t1                    # the rest of the number
    addiu $t5, $t5, 48          # digit to character
    addu $t6, $sp, $t4
    sb $t5, 0($t6)
    addiu $t4, $t4, 1
    bnez $t1, get_digits

write_digits:                   # the digits are reversed, so write them backwards
    addiu $t4, $t4, -1
    addu $t6, $sp, $t4
    lbu $t5, 0($t6)
    sb $t5, 0($t0)
    addiu $t0, $t0, 1
    bnez $t4, write_digits

    addiu $sp, $sp, 12
    subu $v0, $t0, $a1          # bytes written
    jr $ra
