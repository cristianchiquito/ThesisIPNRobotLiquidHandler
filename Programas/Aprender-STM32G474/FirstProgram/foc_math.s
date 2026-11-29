.syntax unified
.cpu cortex-m4
.thumb

.global foc_math
.type foc_math, %function

.section .text
.align 2

foc_math:
    push {r4-r11, lr}
    
    @ =========================================================
    @ 1. CORRIENTES CENTRADAS (IA -> I_alpha)
    @ =========================================================
    ldr r0, =2046
    sub r3, r3, r0     @ r3 = IA (I_alpha)
    ldr r0, =2045
    sub r4, r4, r0     @ r4 = IB 
    ldr r0, =2045
    sub r7, r7, r0
    
    

    @ I_beta = (IB - IC) / sqrt(3)
    sub r5, r4, r7       @ r5 = IB - IC
    ldr r6, =0x49E69D16  @ 1/sqrt(3) en q1.31
    smmul r5, r5, r6     @ Multiplicar por 1/sqrt(3)
    lsl r5, r5, #1       @ r5 = I_beta
    
    
    @ =========================================================
    @ 2. ÁNGULO PURO AL CORDIC (Sin sumar 90 grados)
    @ =========================================================
    
    mov r1, #7
    mul r12, r12, r1     @ Ángulo eléctrico
    lsl r12, r12, #20    @ Convertir a formato q1.31
    
    ldr r0, =0x40020C00
    str r12, [r0, #0x04] @ Alimentar CORDIC

wait_cordic_ready:
    ldr r1, [r0, #0x00]
    cmp r1, #0
    bge wait_cordic_ready @ Espera súper rápida leyendo el bit de signo

    @ Usamos r8 y r9 para NO destruir nuestras corrientes (r3 y r5)
    ldr r8, [r0, #0x08]  @ r8 = Coseno(theta)
    ldr r9, [r0, #0x08]  @ r9 = Seno(theta)

@ =========================================================
    @ 3. TRANSFORMADA DE PARK (I_alpha, I_beta -> I_d, I_q)
    @ =========================================================
    @ Id = (I_alpha * Cos) + (I_beta * Sin)
    smmul r10, r3, r8        
    smmla r10, r5, r9, r10  
    lsl r10, r10, #1        @ r10 = I_d

    @ Iq = (I_beta * Cos) - (I_alpha * Sin)
    smmul r11, r5, r8       
    smmul r12, r3, r9       
    sub r11, r11, r12       
    lsl r11, r11, #1        @ r11 = I_q
    
    
    @ =========================================================
    @ 3.5 FILTROS PASA BAJO EMA PARA Id e Iq (Suavizado digital)
    @ =========================================================
    @ Ecuación: Y = Y + (X - Y) * alpha  (alpha = 1/16 usando shift #4)

    @ --- Filtrar I_d (r10) ---
    ldr r0, =id_filtrado
    ldr r1, [r0]             @ Cargar Id filtrado anterior
    sub r2, r10, r1          @ Error = Id_crudo - Id_filtrado
    asr r2, r2, #4           @ Multiplicar por 1/16 (Fuerza del filtro)
    add r1, r1, r2           @ Actualizar Id filtrado
    str r1, [r0]             @ Guardar en RAM
    mov r10, r1              @ Usar el Id filtrado para el resto del código

    @ --- Filtrar I_q (r11) ---
    ldr r0, =iq_filtrado
    ldr r1, [r0]             
    sub r2, r11, r1          
    asr r2, r2, #4           
    add r1, r1, r2           
    str r1, [r0]             
    mov r11, r1
    
    

@ =========================================================
    @ 4.5 CONTROLADORES PI (MATEMÁTICA CORREGIDA)
    @ =========================================================
    
    @ --- PI Eje Q (Torque) ---
    ldr r0, =-1000
    sub r1, r0, r11      @ r1 = Error_Q
    
    @ Término P: Kp = 1/16
    asr r3, r1, #4       @ <--- CORRECCIÓN: asr #4 divide entre 16
    
    ldr r2, =iq_int      
    ldr r0, [r2]
    
    @ Término I: Sumar error COMPLETO
    add r0, r0, r1       @ <--- CORRECCIÓN: Evita truncar a cero
    
    @ Anti-Windup 
    ldr r12, =256000     @ Límite sano escalado
    rsb r14, r12, #0
    cmp r0, r12
    it gt
    movgt r0, r12
    cmp r0, r14
    it lt
    movlt r0, r14
    str r0, [r2]         
    
    @ Vq = P + I (Donde I = Acc / 128)
    asr r4, r0, #7       @ <--- CORRECCIÓN: Dividir hasta el final
    add r6, r3, r4       
    
    ldr r0, =vq_salida
    str r6, [r0]

    @ --- PI Eje D (Magnetización) ---
    mov r0, #0           @ Ref = 0
    sub r1, r0, r10      @ Error D
    
    @ Término P: Kp = 1/16
    asr r3, r1, #4       
    
    ldr r2, =id_int      
    ldr r0, [r2]
    
    @ Término I: Sumar error COMPLETO
    add r0, r0, r1       
    
    @ Anti-Windup D
    ldr r12, =256000
    rsb r14, r12, #0
    cmp r0, r12
    it gt
    movgt r0, r12
    cmp r0, r14
    it lt
    movlt r0, r14
    str r0, [r2]
    
    @ Vd = P + I (Donde I = Acc / 128)
    asr r4, r0, #7       
    add r7, r3, r4       
    
    ldr r0, =vd_salida
    str r7, [r0]

    @ =========================================================
    @ 4. GUARDAR HISTORIAL PARA PYTHON (EL TRUCO DE r6 y r7)
    @ =========================================================
    ldr r0, =capture_done
    ldr r1, [r0]
    cmp r1, #1
    beq skip_buffer_write    

    ldr r0, =sample_index
    ldr r1, [r0]
    sub r1, r1, #1           
    lsl r2, r1, #2           

    @ Guardar Vd_calculado (r7) engañando al buffer de Id
    ldr r0, =buffer_id
    str r10, [r0, r2]

    @ Guardar Vq_calculado (r6) engañando al buffer de Iq
    ldr r0, =buffer_iq
    str r11, [r0, r2]

skip_buffer_write:

    @ =========================================================
    @ 5. PARK INVERSO (Lazo Cerrado Real)
    @ =========================================================
    @ V_alpha (Va) = Vd*Cos - Vq*Sin  (r7 = Vd, r6 = Vq)
    smmul r4, r7, r8     @ Vd * Cos
    smmul r12, r6, r9    @ Vq * Sin
    sub r4, r4, r12
    lsl r4, r4, #1       @ r4 = Va

    @ V_beta (Vb) = Vq*Cos + Vd*Sin
    smmul r5, r6, r8     @ Vq * Cos
    smmul r12, r7, r9    @ Vd * Sin
    add r5, r5, r12
    lsl r5, r5, #1       @ r5 = Vb

    @ =========================================================
    @ 6. INYECCIÓN DE SECUENCIA CERO & INVERSE CLARKE
    @ =========================================================
    asr r6, r4, #1       @ r6 = Va/2
    rsb r6, r6, #0       @ r6 = -Va/2

    @ --- NUEVO: ESCALAR V_beta por sqrt(3)/2 ---
    ldr r12, =0x6ED9EBA1 @ sqrt(3)/2 en formato q1.31
    smmul r5, r5, r12    @ Multiplicar Vb (r5) por sqrt(3)/2
    lsl r5, r5, #1       @ Restaurar magnitud tras smmul
    @ -------------------------------------------

    add r7, r6, r5       @ r7 = -Va/2 + (Vb * sqrt(3)/2)
    sub r8, r6, r5       @ r8 = -Va/2 - (Vb * sqrt(3)/2)
    
    @ Buscar MÁXIMO
    mov r9, r4
    cmp r7, r9
    it gt
    movgt r9, r7
    cmp r8, r9
    it gt
    movgt r9, r8     @ r9 = Max
    
    @ Buscar MÍNIMO
    mov r10, r4
    cmp r7, r10
    it lt
    movlt r10, r7
    cmp r8, r10
    it lt
    movlt r10, r8    @ r10 = Min
    
    @ Calcular Offset = -1/2(Max + Min)
    add r1, r10, r9
    rsb r1, r1, #0
    asr r11, r1, #1
    
    @ Añadir Offset SVPWM
    add r4, r4, r11     
    add r7, r7, r11
    add r8, r8, r11
    
    @ Añadir el Centro (Timer)
    ldr r1, =2124    
    add r4, r4, r1
    add r7, r7, r1
    add r8, r8, r1
    
    @ Escribir en PWM
    ldr r0, =0x40012C00
    str r4, [r0, #0x34]
    str r7, [r0, #0x38]
    str r8, [r0, #0x3C]
    
    pop {r4-r11, pc}
.size foc_math, .-foc_math

@ ==========================================
@ VARIABLES GLOBALES EN RAM PARA GRAFICAR
@ ==========================================
.section .data
.align 2

.global id_medido
id_medido: .word 0

.global iq_medido
iq_medido: .word 0

.global vq_salida
vq_salida: .word 0

.global vd_salida
vd_salida: .word 0

.global iq_int
iq_int: .word 0

.global id_int
id_int: .word 0

 
.global iq_filtrado
iq_filtrado: .word 0

.global id_filtrado
id_filtrado: .word 0
