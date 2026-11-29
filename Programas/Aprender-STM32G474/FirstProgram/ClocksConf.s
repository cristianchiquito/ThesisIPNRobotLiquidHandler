.syntax unified
.cpu cortex-m4
.thumb

.global clocks_conf
.type clocks_conf, %function

.section .text
.align 2

clocks_conf:
 
 
  @Base to first turn on the clock forr the matrix bus forr AHB2 0X4002 1000
  ldr r0, =(0x40021000) 
  ldr r1, [r0, 0x4C]
  orr r1, r1, #(1<<0 | 1<<1 | 1 <<2)         @We enable the adc as well
  orr r1, r1, #(1<<13)
  str r1, [r0, 0x4C]
  
  @We enable the clock for cordic accelerator & CRC
  ldr r1, [r0, 0x48]
  orr r1, r1, #(1 << 3)       @ El Bit 3 es CORDICEN
  orr r1, r1, #(1 << 12)       @ El Bit 12 es CRC
  orr r1, r1, #(1 << 0)
  orr r1, r1, #(1 << 2)       @DMAMUX EN
  str r1, [r0, 0x48]
  
  @We enable the I2C3 Clock
  ldr r1, [r0, 0x58]
  orr r1, r1, #(1 << 30)
  orr r1, r1, #(1 << 17)     @ USART2EN (Bit 17)
  str r1, [r0, 0x58]
  
  @Now to see the clock, base is the same RCC with offset 0x08
  ldr r1, [r0, 0x08]
  orr r1, r1, #(0b0001 << 24)
  str r1, [r0, 0x08]
  
  @Now, we also have to connect the timer to the heartbeat of the ADC
  @ RCC_CCIPR offset
  ldr r1, [r0, 0x88]
  ldr r2, =0x30000000          @ Mask for ADC12SEL (bits 29:28)
  bic r1, r1, r2               @ Clear the bits
  ldr r2, =0x20000000          @ Set to 0b10 (System Clock)
  orr r1, r1, r2
  str r1, [r0, 0x88]
  
  @We'll use an independent clock
  @ RCC_CCIPR
  ldr r1, [r0, 0x88]
  bic r1, r1, #(0b11 << 16)        @ Limpia I2C3SEL
  orr r1, r1, #(0b10 << 16)        @ Selecciona HSI16 (0b10)
  str r1, [r0, 0x88]
  
  @Enable TIM1 clock on APB2
  ldr r1, [r0, 0x60]        @ RCC_APB2ENR
  orr r1, r1, #(1 << 11)    @ TIM1EN (Bit 11)
  str r1, [r0, 0x60]
  
  
  
  bx lr
.size clocks_conf, .-clocks_conf

