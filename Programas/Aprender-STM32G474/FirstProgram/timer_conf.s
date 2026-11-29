.syntax unified
.cpu cortex-m4
.thumb

.global timer_conf
.type timer_conf, %function

.section .text
.align 2

timer_conf:

 @Here we put the Base for the Timer1 0x40012C00 
  ldr r0, =(0x40012C00)
  
  ldr r1, =4249
  str r1, [r0, #0x2C]
  
  @ =========================================================
  @ 2. Set Repetition Counter to 1
  ldr r1, =1
  str r1, [r0, #0x30]      @ TIM1_RCR (Offset 0x30)

  @ 3. Force an Update Event (UG bit) to load the shadow registers 
  @    (ARR and RCR) right now while the counter is at 0.
  @    This ensures the first natural update happens at the bottom!
  ldr r1, =1
  str r1, [r0, #0x14]      @ TIM1_EGR (Offset 0x14)
  
  
  @ Bits 6:4 (MMS) = 0b010 (Update Event como disparador maestro)
  ldr r0, =0x40012C00
  ldr r1, [r0, #0x04]
  bic r1, r1, #(0b111 << 4)    
  orr r1, r1, #(0b010 << 4)    @ Set MMS = 010
  str r1, [r0, #0x04]          @ This is to use the injected
  
  
  @ Configurar PWM Mode 1 en CCMR1 (Offset 0x18)
  @ Bits 6:4 (OC1M) a 0b110 y Bit 3 (OC1PE) a 1
  ldr r1, [r0, #0x18]
  bic r1, r1, #(0b111 << 4)   @ Limpia el modo actual de CH1 y CH2
  bic r1, r1, #(0b111 << 12)
  orr r1, r1, #(0b110 << 4)   @ PWM Mode 1 para CH1 y CH2
  orr r1, r1, #(0b110 << 12)
  orr r1, r1, #(1 << 3)           @ Preload Enable para CH1 y CH2
  orr r1, r1, #(1 << 11)
  str r1, [r0, #0x18]
  
  @ Configurar PWM Mode 1 en CCMR2 (Offset 0x1C)
  @ Bits 6:4 (OC1M) a 0b110 y Bit 3 (OC1PE) a 1
  ldr r1, [r0, #0x1C]
  bic r1, r1, #(0b111 << 4)   @ Limpia el modo actual de CH3 
  orr r1, r1, #(0b110 << 4)   @ PWM Mode 1 para CH3 
  orr r1, r1, #(1 << 3)           @ Preload Enable para CH3 
  str r1, [r0, #0x1C]
  
  @ TIM1_CCR1 está en el offset 0x34
  ldr r1, =4249
  str r1, [r0, #0x34]
  
  @ TIM1_CCR2 is 4 bits shifted
  ldr r1, =0
  str r1, [r0, #0x38]
  
  @ TIM1_CCR3 is 4 bits shifted
  ldr r1, =0
  str r1, [r0, #0x3C]
  
  @ 1. Habilitar la salida del Canal 1 en CCER (Offset 0x20)
  ldr r1, [r0, #0x20]
  orr r1, r1, #(0b0101 << 0)       @ Bit 0 es CC1E & CC2E(Capture/Compare 1 Output Enable)
  orr r1, r1, #(0b0101 << 4)
  orr r1, r1, #(0b0101 << 8)
  str r1, [r0, #0x20]

  @ 2. Habilitar la Salida Principal (MOE) en BDTR (Offset 0x44) 
  ldr r1, [r0, #0x44]
  orr r1, r1, #(1 << 15)      @ Bit 15 es MOE (Main Output Enable)
  orr r1, r1, #149
  str r1, [r0, #0x44]

  @ 3. ¡Arrancar el Timer! (TIM1_CR1 Offset 0x00)
  ldr r1, [r0, #0x00]
  orr r1, r1, #(0b01 << 5)    @ Bits 6:5 a 0b01 para Center-aligned mode 1
  orr r1, r1, #(1 << 0)       @ Bit 0 es CEN (Counter Enable)
  str r1, [r0, #0x00]
  
  
  
  @Okay, here we setup the Cordic accelerator
  ldr r0, =0x40020C00    @This is our base
  
  ldr r1, [r0, #0x00]
  bic r1, r1, #(0b1111)
  orr r1, r1, #(0b0101 << 4)
  orr r1, r1, #(1 << 19)
  str r1, [r0, 0x00]

  bx lr
.size timer_conf, .-timer_conf

