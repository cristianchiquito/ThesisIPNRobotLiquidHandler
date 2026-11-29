.syntax unified
.cpu cortex-m4
.thumb

.global I2C_conf
.type I2C_conf, %function

.section .text
.align 2

I2C_conf:

  @Para el I2C
  ldr r0, =0x40007800
  
  @Deshabilitamos el I2C antes de configurarlo
  @PE = 0
  ldr r1, [r0, #0x00]
  bic r1, r1, #(1 << 0)
  str r1, [r0, #0x00]
  
  @ Escribir el TIMINGR mágico para
  @ 400 kHz
  ldr r1, =0x00300F38
  str r1, [r0, #0x10]              @ I2C_TIMINGR
  
  @Habilitamos el I2C antes de configurarlo
  @PE = 1
  ldr r1, [r0, #0x00]
  orr r1, r1, #(1 << 0)
  str r1, [r0, #0x00]
  
  bx lr
.size I2C_conf, .-I2C_conf


