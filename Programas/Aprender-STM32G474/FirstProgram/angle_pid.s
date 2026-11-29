.syntax unified
.cpu cortex-m4
.thumb

.global angle_pid
.type angle_pid, %function

.section .text
.align 2

angle_pid:
    push {r4-r7, lr}

    @ =========================================================
    @ 1. LEER REFERENCIA Y POSICIÓN ACTUAL
    @ =========================================================
    ldr r4, =angulo_ref
    ldr r1, [r4]                 @ r1 = Posición deseada (Target)

    ldr r4, =angulo_absoluto
    ldr r2, [r4]                 @ r2 = Posición real continua

    @ =========================================================
    @ 2. CALCULAR ERROR DE POSICIÓN
    @ =========================================================
    sub r0, r1, r2               @ r0 = Error = Target - Real

    @ =========================================================
    @ 3. TÉRMINO PROPORCIONAL (K_p)
    @ =========================================================
    ldr r4, =Kp_angulo
    ldr r3, [r4]                 @ Cargar ganancia Proporcional de ángulo
    mul r5, r0, r3               @ r5 = Error * Kp

    @ Ajuste decimal: Dividimos entre 16 (shift de 4)
    asr r5, r5, #4               @ r5 = Velocidad Deseada calculada

    @ =========================================================
    @ 4. LIMITAR LA VELOCIDAD MÁXIMA (CLAMPING)
    @ =========================================================
    @ No queremos que un error enorme pida 50,000 RPM. 
    @ Limitamos la petición a +/- 1500 RPM.
    ldr r6, =1500                @ Límite superior (+1500 RPM)
    rsb r7, r6, #0               @ Límite inferior (-1500 RPM)

    cmp r5, r6
    it gt
    movgt r5, r6                 @ Topar a +1500 si es mayor

    cmp r5, r7
    it lt
    movlt r5, r7                 @ Topar a -1500 si es menor

    @ =========================================================
    @ 5. ALIMENTAR EL LAZO DE VELOCIDAD
    @ =========================================================
    ldr r4, =velocidad_ref
    str r5, [r4]                 @ Escribimos el resultado como la nueva referencia de velocidad

    pop {r4-r7, pc}
.size angle_pid, .-angle_pid


@ =========================================================
@ VARIABLES EN RAM
@ =========================================================
.section .data
.align 2

.global angulo_ref
angulo_ref: .word 0              @ Target. Ej: 38912 para 9.5 vueltas

.global Kp_angulo
Kp_angulo: .word 8               @ Ganancia P de posición (Ajustable)

.global Kd_angulo
Kd_angulo: .word 8
