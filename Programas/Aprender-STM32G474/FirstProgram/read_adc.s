

.syntax unified
.cpu cortex-m4
.thumb

.global read_adc
.type read_adc, %function

.section .text
.align 2

read_adc:
  
  @ =========================================================
  @ 1. LEER ÁNGULO ACTUAL VÍA ADC
  @ =========================================================
  ldr r0, =0x50000000        @ Base del ADC1
  
  @ Iniciar la conversión
  ldr r1, [r0, #0x08]        @ ADC_CR
  orr r1, r1, #(1 << 2)      @ Bit 2 es ADSTART
  str r1, [r0, #0x08]
  
wait_adc_loop:
  @ Esperar a que termine la lectura
  ldr r1, [r0, #0x00]        @ ADC_ISR
  tst r1, #(1 << 2)          @ Bit 2 es EOC (End of Conversion)
  beq wait_adc_loop
  
  @ Guardar el ángulo crudo (409 a 3686) en r12
  ldr r12, [r0, #0x40]       @ Leer ADC_DR
  nop
  nop
  nop
  nop
  @ Limpiar la bandera EOC
  mov r1, #(1 << 2)
  str r1, [r0, #0x00]
  
  @ --- AQUÍ APLICAMOS LA MAGIA DE LA CALIBRACIÓN ---
  ldr r1, =encoder_offset_val  @ Apuntar a la variable en RAM
  ldr r2, [r1]                 @ Cargar el valor del offset en r2
  
  sub r12, r12, r2             @ Ángulo Relativo = Ángulo Actual - Offset
  
  @ ¿Qué pasa si la resta da negativo? Necesitamos módulo 4096 (0 a 4095).
  ldr r1, =0xFFF
  and r12, r12, r1             @ r12 ahora es estrictamente de 0 a 4095
  
  bx lr
.size read_adc, .-read_adc



  