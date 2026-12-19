# parse.asm  -  Sadeel: input parsing and validation
# parse_input : reads input_text/input_len, fills target, count, numbers
#               returns $v0 = 0 on success, 1 on error
# int_to_text : $a0 = signed value, $a1 = destination address
#               returns $v0 = bytes written (no terminator)

.text
.globl parse_input
.globl int_to_text

parse_input:
    lw   $t0, input_text          # $t0 = pointer to current character
    lw   $t1, input_len
    addu $t1, $t0, $t1            # $t1 = address just after the last character
    move $t2, $zero               # $t2 = tokens read so far (token 0 = target)
    la   $t3, numbers             # $t3 = where the next number will be stored
    sw   $zero, count

p_skip_ws:
    bgeu $t0, $t1, p_finish       # reached the end of the text
    lbu  $t4, 0($t0)
    li   $t5, 32                  # space
    beq  $t4, $t5, p_ws_next
    li   $t5, 9                   # tab
    beq  $t4, $t5, p_ws_next
    li   $t5, 10                  # new line
    beq  $t4, $t5, p_ws_next
    li   $t5, 13                  # carriage return
    beq  $t4, $t5, p_ws_next
    j    p_read_token
p_ws_next:
    addiu $t0, $t0, 1
    j    p_skip_ws

p_read_token:
    move $t6, $zero               # $t6 = 1 if the number is negative
    li   $t5, 45                  # '-'
    beq  $t4, $t5, p_minus
    li   $t5, 43                  # '+'
    beq  $t4, $t5, p_skip_sign
    j    p_digits_start
p_minus:
    li   $t6, 1
p_skip_sign:
    addiu $t0, $t0, 1             # move past the sign

p_digits_start:
    move $t7, $zero               # $t7 = magnitude of the number
    move $t8, $zero               # $t8 = how many digits we saw

p_digit_loop:
    bgeu $t0, $t1, p_digits_end
    lbu  $t4, 0($t0)
    addiu $t5, $t4, -48           # digit value (big unsigned if not a digit)
    li   $t9, 10
    bgeu $t5, $t9, p_not_digit

    # check that magnitude*10 + digit still fits in 32 unsigned bits
    li   $t9, 429496729
    bgtu $t7, $t9, p_bad
    bne  $t7, $t9, p_mul_ok
    li   $t9, 5
    bgtu $t5, $t9, p_bad
p_mul_ok:
    li   $t9, 10
    mul  $t7, $t7, $t9
    addu $t7, $t7, $t5
    addiu $t8, $t8, 1
    addiu $t0, $t0, 1
    j    p_digit_loop

p_not_digit:                      # the token must end with whitespace
    li   $t9, 32
    beq  $t4, $t9, p_digits_end
    li   $t9, 9
    beq  $t4, $t9, p_digits_end
    li   $t9, 10
    beq  $t4, $t9, p_digits_end
    li   $t9, 13
    beq  $t4, $t9, p_digits_end
    j    p_bad                    # a letter or symbol inside the number

p_digits_end:
    beqz $t8, p_bad               # a sign with no digits
    li   $t9, 0x7FFFFFFF
    addu $t9, $t9, $t6            # limit is 2147483647, or 2147483648 if negative
    bgtu $t7, $t9, p_bad          # outside the signed 32-bit range
    beqz $t6, p_store
    subu $t7, $zero, $t7          # make it negative
p_store:
    bnez $t2, p_store_number
    sw   $t7, target              # the first token is the target
    j    p_token_done
p_store_number:
    addiu $t9, $t2, -1            # how many numbers are already stored
    li   $t5, 20
    bge  $t9, $t5, p_bad          # more than 20 numbers
    sw   $t7, 0($t3)
    addiu $t3, $t3, 4
p_token_done:
    addiu $t2, $t2, 1
    j    p_skip_ws

p_finish:
    li   $t9, 2
    blt  $t2, $t9, p_bad          # need the target and at least one number
    addiu $t2, $t2, -1
    sw   $t2, count
    move $v0, $zero
    jr   $ra

p_bad:
    li   $v0, 1
    jr   $ra


# int_to_text: converts a signed integer to ASCII digits
int_to_text:
    move $t0, $a1                 # $t0 = where to write
    move $t1, $a0
    bgez $t1, i_positive
    li   $t2, 45                  # '-'
    sb   $t2, 0($t0)
    addiu $t0, $t0, 1
    subu $t1, $zero, $t1          # absolute value (works as unsigned for INT_MIN)
i_positive:
    li   $t3, 10
    move $t4, $zero               # number of digits
    addiu $sp, $sp, -12           # temporary space (max 10 digits)
i_loop:
    divu $t1, $t3
    mfhi $t5                      # last digit
    mflo $t1                      # the rest
    addiu $t5, $t5, 48            # digit -> ASCII
    addu $t6, $sp, $t4
    sb   $t5, 0($t6)
    addiu $t4, $t4, 1
    bnez $t1, i_loop
i_out:                            # digits came out reversed, so write them backwards
    addiu $t4, $t4, -1
    addu $t6, $sp, $t4
    lbu  $t5, 0($t6)
    sb   $t5, 0($t0)
    addiu $t0, $t0, 1
    bnez $t4, i_out
    addiu $sp, $sp, 12
    subu $v0, $t0, $a1            # bytes written
    jr   $ra
