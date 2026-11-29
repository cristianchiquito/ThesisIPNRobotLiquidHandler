.syntax unified
.cpu cortex-m4
.thumb

.global generate_trajectory
.type generate_trajectory, %function

.section .text
.align 2

generate_trajectory:
    push {r4-r12, lr}

    @ =========================================================
    @ 1. CHECK IF TRAJECTORY IS ACTIVE
    @ =========================================================
    ldr r4, =traj_step
    ldr r1, [r4]                 @ r1 = Current step
    ldr r5, =traj_duration
    ldr r2, [r5]                 @ r2 = Total duration

    cmp r1, r2
    bge end_trajectory           @ If step >= duration, movement is complete

    @ =========================================================
    @ 2. NORMALIZE TIME (x = step * 512 / duration)
    @ =========================================================
    @ Maps the time from 0 to 1.0 into an integer from 0 to 512 (Q9 format)
    lsl r3, r1, #9               @ r3 = step * 512
    udiv r3, r3, r2              @ r3 = x

    @ =========================================================
    @ 3. CALCULATE x^2 AND x^3
    @ =========================================================
    mul r5, r3, r3               @ r5 = x^2
    mul r6, r5, r3               @ r6 = x^3

    @ =========================================================
    @ 4. CALCULATE S-CURVE FRACTION (3x^2 - 2x^3)
    @ =========================================================
    mov r7, #3
    mul r5, r5, r7               @ 3 * x^2
    lsl r5, r5, #9               @ Align decimal point (shift << 9)
    
    mov r7, #2
    mul r6, r6, r7               @ 2 * x^3

    sub r7, r5, r6               @ r7 = S (A fraction from 0 to 134,217,728)

    @ =========================================================
    @ 5. APPLY TO TARGET (Delta * S) -> 64-bit Multiplication
    @ =========================================================
    ldr r8, =traj_delta
    ldr r9, [r8]                 @ r9 = Total distance to move (Delta Theta)

    @ 64-bit multiply: r10 = Low 32 bits, r11 = High 32 bits
    smull r10, r11, r7, r9       

    @ =========================================================
    @ 6. DIVIDE BY 134,217,728 (Bitwise Right Shift by 27)
    @ =========================================================
    lsr r10, r10, #27            @ Shift low half right
    lsl r11, r11, #5             @ Shift high half left (32 - 27)
    orr r12, r10, r11            @ r12 = Progress in Ticks

    @ =========================================================
    @ 7. ADD TO STARTING POSITION & UPDATE REFERENCE
    @ =========================================================
    ldr r8, =traj_start
    ldr r9, [r8]
    add r12, r12, r9             @ Add start position to current progress

    ldr r8, =angulo_ref
    str r12, [r8]                @ Feed the new moving target to the angle PID!

    @ =========================================================
    @ 8. INCREMENT TIME
    @ =========================================================
    add r1, r1, #1
    str r1, [r4]

end_trajectory:
    pop {r4-r12, pc}
.size generate_trajectory, .-generate_trajectory


@ =========================================================
@ RAM VARIABLES FOR TRAJECTORY
@ =========================================================
.section .data
.align 2

.global traj_step
traj_step: .word 1000            @ Current time step (Starts finished)

.global traj_duration
traj_duration: .word 1000        @ Fixed duration: 1000 steps = 1.0 second

.global traj_start
traj_start: .word 0              @ Starting angle

.global traj_delta
traj_delta: .word 0              @ Distance to travel
