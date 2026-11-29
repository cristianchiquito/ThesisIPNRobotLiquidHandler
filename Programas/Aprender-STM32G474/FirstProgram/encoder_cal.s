.syntax unified
.cpu cortex-m4
.thumb

.global encoder_cal
.type encoder_cal, %function

.section .text
.align 2

encoder_cal:
  @ ¡NUEVO! Guardamos lr en la pila porque llamaremos a otra función
  push {lr}

  @ =================================================================
  @ RUTINA DE CALIBRACIÓN: ENCONTRAR EL CERO ELÉCTRICO
  @ =================================================================

  @ 1. Inyectar voltaje estático: Fase A alta, Fase B y C bajas
  ldr r0, =0x40012C00        @ Base de TIM1
  ldr r1, =3500              @ Fase A (Ligeramente alto)
  str r1, [r0, #0x34]        @ TIM1_CCR1
  ldr r1, =500               @ Fase B y C (Bajo)
  str r1, [r0, #0x38]        @ TIM1_CCR2
  str r1, [r0, #0x3C]        @ TIM1_CCR3

  @ 2. Esperar ~1s para que el motor rote físicamente y se estabilice
  ldr r2, =170000000         @ Valor arbitrario grande para delay
wait_align:
  subs r2, r2, #1
  bne wait_align

  @ =========================================================
  @ 3. LEER EL ÁNGULO DIGITAL VÍA I2C (VERSIÓN BLOQUEANTE)
  @ =========================================================
  @ Llamamos a la subrutina segura que espera pacientemente al sensor
  bl i2c_read_blocking
  
  @ La función i2c_read_blocking guarda el valor en la RAM (i2c_angle_raw).
  @ Leemos esa variable y la ponemos en r0, porque el archivo main.s 
  @ espera que la función retorne el Offset a través del registro r0.
  ldr r1, =i2c_angle_raw
  ldr r0, [r1]               @ r0 ahora contiene tu offset digital

  @ =================================================================
  @ FIN DE RUTINA DE CALIBRACIÓN
  @ =================================================================
  @ Restauramos el Program Counter para salir y regresar a main.s
  pop {pc}
.size encoder_cal, .-encoder_cal
