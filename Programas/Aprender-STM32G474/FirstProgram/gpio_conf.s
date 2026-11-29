.syntax unified
.cpu cortex-m4
.thumb

.global gpio_conf
.type gpio_conf, %function

.section .text
.align 2

gpio_conf:
 
  @Base address green led GPIO A 0x4800 0000
  ldr r0, =0x48000000
  ldr r1, [r0]
  bic r1, r1, #(3 << 10)
  orr r1, r1, #(1 << 10)
  bic r1, r1, #(0b11 << 0)
  orr r1, r1, #(0b11 << 0)
  str r1, [r0]
  
  ldr r1, [r0, 0x14]
  orr r1, r1, #(1 << 5)
  str r1, [r0, 0x14]
  
  
  @We set the pin PA7 & PA8 & PA9 & PA10 (refer to datasheet) to output 
  ldr r1, [r0]
  bic r1, r1, #(0b11 << 14 | 0b11 << 16 | 0b11 << 18 | 0b11 << 20)
  orr r1, r1, #(0b10 << 14 | 0b10 << 16 | 0b10 << 18 | 0b10 << 20)
  bic r1, r1, #(0b1111 << 4) @ Clear bits 4-7
  orr r1, r1, #(0b1010 << 4) @ Set PA2=10, PA3=10
  str r1, [r0]
  
  @Let the speed be the fastest with 0x08 offset
  ldr r1, [r0, 0x08]
  orr r1, r1, #(0b11 << 14 | 0b11 << 16 | 0b11 << 18 | 0b11 << 20)
  str r1, [r0, 0x08]
  
  @And set the specific alternative option forr high bits (8 to 15)
  
  ldr r1, [r0, 0x24]
  bic r1, r1, #(0b1111 << 0 | 0b1111 << 4)
  bic r1, r1, #(0b1111 << 8)
  orr r1, r1, #(0b0110 << 0 | 0b0110 << 4)
  orr r1, r1, #(0b0110 << 8)
  str r1, [r0, 0x24]
  
  ldr r1, [r0, 0x20]
  bic r1, r1, #(0b1111 << 28)
  orr r1, r1, #(0b0110 << 28)   @ Low bit 7
  bic r1, r1, #(0b11111111 << 8) @ Clear AF bits for PA2 & PA3
  orr r1, r1, #(0b01110111 << 8) @ Set AF7 (0b0111) for both
  str r1, [r0, 0x20]
  
  
  @We set the pin PB0 & PB1
  ldr r0, =0x48000400
  
  ldr r1, [r0]
  bic r1, r1, #(0b11 << 0 | 0b11 << 2)
  orr r1, r1, #(0b10 << 0 | 0b10 << 2)
  str r1, [r0]
  
  @Let the speed be the fastest with 0x08 offset
  ldr r1, [r0, 0x08]
  orr r1, r1, #(0b11 << 0 | 0b11 << 2)
  str r1, [r0, 0x08]
  
  @And set the specific alternative option forr low bits
  
  ldr r1, [r0, 0x20]
  bic r1, r1, #(0b1111 << 0)
  bic r1, r1, #(0b1111 << 4)
  orr r1, r1, #(0b0110 << 0)   @ Low bit 0 and 1
  orr r1, r1, #(0b0110 << 4)
  str r1, [r0, 0x20]
  
  
  @Now we configure for PC8 & PC9 port 
  ldr r0, =0x48000800
  
  ldr r1, [r0]
  bic r1, r1, #(0b11 << 16 | 0b11 << 18)
  orr r1, r1, #(0b10 << 16 | 0b10 << 18)
  bic r1, r1, #(0b11 << 4 | 0b11 << 6)
  bic r1, r1, #(0b11 << 2)
  orr r1, r1, #(0b11 << 4 | 0b11 << 6)
  orr r1, r1, #(0b11 << 2)
  str r1, [r0]
  
  @Necesita Open Drain
  ldr r1, [r0, #0x04]
  orr r1, r1, #(1 << 8 | 1 << 9)         @ Open-Drain para PC8 y PC9
  str r1, [r0, #0x04]
  
  @Let the speed be the fastest with 0x08 offset
  ldr r1, [r0, 0x08]
  orr r1, r1, #(0b11 << 16 | 0b11 << 18)
  str r1, [r0, 0x08]
  
  @With Pull up resistor 
  ldr r1, [r0, 0x0C]
  orr r1, r1, #(0b01 << 16 | 0b01 << 18)
  str r1, [r0, 0xC]
  
  @And set the specific alternative option for high bits
  
  ldr r1, [r0, 0x24]
  bic r1, r1, #(0b1111 << 0 | 0b1111 << 4)
  orr r1, r1, #(0b1000 << 0 | 0b1000 << 4)
  str r1, [r0, 0x24]
  
  bx lr
.size gpio_conf, .-gpio_conf

