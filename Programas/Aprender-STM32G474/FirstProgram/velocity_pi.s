.syntax unified
.cpu cortex-m4
.thumb

.global velocity_pi
.type velocity_pi, %function

.section .text
.align 2

velocity_pi:
  push {r4-r7, lr}             @ Guardamos registros para no corromper la interrupción

  @ =========================================================
  @ 1. CALCULAR EL ERROR (Referencia - Medición)
  @ =========================================================
  ldr r5, =velocidad_ref
  ldr r1, [r5]                 @ r1 = Velocidad Deseada (RPM)
  
  ldr r5, =velocidad_filtrada
  ldr r2, [r5]                 @ r2 = Velocidad Real (RPM)
  
  @A small offset
  add r1, r1, #49
  
  sub r0, r1, r2               @ r0 = Error de Velocidad

  @ =========================================================
  @ 2. TÉRMINO PROPORCIONAL (P)
  @ =========================================================
  ldr r5, =Kp_vel
  ldr r1, [r5]                 @ Cargar ganancia Proporcional
  mul r4, r0, r1               @ r4 = Error * Kp
  
  @ Dividimos entre 16 (shift de 4) para permitir "decimales" en enteros.
  @ Ej: Si Kp_vel = 8, al dividir entre 16, la ganancia real es 0.5
  asr r4, r4, #2               @ r4 = P_out

@ =========================================================
  @ 3. TÉRMINO INTEGRAL (I)
  @ =========================================================
  ldr r5, =Ki_vel
  ldr r2, [r5]                 @ Cargar ganancia Integral
  mul r3, r0, r2               @ r3 = Error * Ki
  asr r3, r3, #8               @ Ajuste decimal igual que el P
  
  ldr r5, =integral_vel
  ldr r6, [r5]                 @ Leer el acumulador integral anterior
  add r6, r6, r3               @ Integral_Nueva = Integral_Anterior + (Error * Ki)

  @ --- ANTI-WINDUP (Límite manual a +/- 1600) ---
  ldr r7, =1600                @ Cargar límite superior (+1600) en r7
  rsb r12, r7, #0              @ Crear límite inferior (-1600) en r12 (0 - 1600)
  
  cmp r6, r7                   @ ¿Integral > 1600?
  it gt
  movgt r6, r7                 @ Si sí, topar a 1600
  
  cmp r6, r12                  @ ¿Integral < -1600?
  it lt
  movlt r6, r12                @ Si sí, topar a -1600
  
  str r6, [r5]                 @ Guardar la integral recortada en RAM

  @ =========================================================
  @ 4. CALCULAR SALIDA TOTAL Y LIMITAR (Corriente Iq)
  @ =========================================================
  add r4, r4, r6               @ r4 = Salida Total = P_out + Integral_Nueva
  
  @ Limitamos la salida total. Usamos r7 y r12 que ya tienen +/- 1600
  cmp r4, r7
  it gt
  movgt r4, r7                 @ Limitar a +1600
  
  cmp r4, r12
  it lt
  movlt r4, r12                @ Limitar a -1600

  @ =========================================================
  @ 5. GUARDAR LA REFERENCIA PARA EL FOC
  @ =========================================================
  ldr r5, =iq_ref
  str r4, [r5]                 @ Guardamos la salida como objetivo de Torque

  pop {r4-r7, lr}
  bx lr

.size velocity_pi, .-velocity_pi


@ =========================================================
@ SECCIÓN DE VARIABLES EN RAM
@ =========================================================
.section .data
.align 2

.global velocidad_ref
velocidad_ref: .word 1000      @ Tu "Acelerador": Target en RPM (Ej. 1000 RPM)

.global Kp_vel
Kp_vel: .word 8                @ Ganancia Proporcional (Ajustable)

.global Ki_vel
Ki_vel: .word 2                @ Ganancia Integral (Ajustable)

.global integral_vel
integral_vel: .word 0          @ Memoria del acumulador integral (Inicia en 0)

.global iq_ref
iq_ref: .word 0                @ Salida del controlador (Entrada al FOC)
