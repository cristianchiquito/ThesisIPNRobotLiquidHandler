.syntax unified
.cpu cortex-m4
.thumb

.global measure_velocity
.type measure_velocity, %function

.section .text
.align 2

measure_velocity:
  @ 1. Leer posición actual (JDR1) y enmascarar
  ldr r5, =0x50000000
  ldr r2, [r5, #0x80]
  
  ldr r6, =encoder_offset_val
  ldr r6, [r6]
  sub r2, r2, r6
  
  ldr r6, =0xFFF
  and r2, r2, r6               @ r2 = Ángulo actual perfecto (0-4095)

  @ 2. Calcular la diferencia (Delta)
  ldr r3, =posicion_anterior
  ldr r6, [r3]                 
  sub r4, r2, r6               @ r4 = Actual - Anterior
  str r2, [r3]                 @ Guardar para el siguiente ciclo

  @ 3. Truco Wrap-Around (0 a 4095)
  lsl r4, r4, #20
  asr r4, r4, #20

  @ =========================================================
  @ ETAPA 1: RECHAZO DE PICOS (CLIPPING / SATURACIÓN)
  @ =========================================================
  @ La instrucción SSAT (Signed Saturate) recorta el valor a un límite de bits.
  @ #6 limita los ticks entre -32 y +31 por ciclo (Máximo ~9000 RPM).
  @ Cualquier pico analógico extraño será aplastado a este límite.
  ssat r4, #6, r4

  @ Convertir los Ticks a RPM (Multiplicando por 293)
  ldr r6, =293
  mul r4, r4, r6               @ r4 = RPM ruidosos pero sin picos masivos
  
  @ Guardamos la velocidad cruda (si aún quieres graficarla)
  ldr r1, =velocidad
  str r4, [r1]

  @ =========================================================
  @ ETAPA 2: FILTRO EXPONENCIAL (EMA LOW-PASS)
  @ =========================================================
  @ Fórmula: Filtro = Filtro + (Nuevo - Filtro) / 32
  @ Al dividir entre 32 (shift de 5), creamos un promedio móvil rápido.
  ldr r3, =velocidad_filtrada
  ldr r7, [r3]                 @ Leer el último valor filtrado
  
  sub r0, r4, r7               @ Calcular el Error (Nuevo - Filtro)
  asr r0, r0, #5               @ Dividir el Error entre 32 (Ganancia del filtro)
  add r7, r7, r0               @ Sumar al valor filtrado
  
  str r7, [r3]                 @ Guardar la velocidad limpia y suave

  bx lr

.size measure_velocity, .-measure_velocity

.section .data
.align 2

.global velocidad
velocidad: .word 0

.global posicion_anterior
posicion_anterior: .word 0

.global velocidad_filtrada
velocidad_filtrada: .word 0

