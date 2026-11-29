.syntax unified
.cpu cortex-m4
.thumb

.global pll_170
.type pll_170, %function

.section .text
.align 2

pll_170:
  @ 0. Configure Flash Wait States for high-speed!
  @ FLASH_ACR base address is 0x40022000
  ldr r0, =0x40022000
  ldr r1, [r0]
  bic r1, r1, #(0xF)       @ Clear latency bits 0-3
  orr r1, r1, #5           @ Set 5 Wait States (Safe for 170 MHz)
  str r1, [r0]

  @Okayyy, let's start working to super duper high frequencies
  @The RCC base is 0x40021000
  @1.Disable the PLL by setting PLLON to 0 in Clock control register  
  @(RCC_CR)
  ldr r0, =(0x40021000) 
  ldr r1, [r0]
  bic r1, r1, (1<<24)
  str r1, [r0]
  
  @2.Wait until PLLRDY is cleared. The PLL is now fully stopped.
  wait_pllrdy:
    ldr r1, [r0]
    tst r1, #(1 << 25)
  
    bne wait_pllrdy
  
  @3.Change the desired parameter.
  ldr r0, =(0x40021000 | 0x0C) 
  ldr r1, [r0]
  bic r1, r1, #(0xFFFFFFFF)
  orr r1, r1, #(0b1010101 << 8)
  orr r1, r1, #(0b0011 << 4 | 0b10 << 0)
  str r1, [r0]
  
  @4.Enable the PLL again by setting PLLON to 1.
  ldr r0, =(0x40021000) 
  ldr r1, [r0]
  orr r1, r1, #(1<<24)
  str r1, [r0]
  
    @4.1.Wait until PLLRDY is cleared. The PLL is now fully stopped.
  wait_pllrlock:
    ldr r1, [r0]
    tst r1, #(1 << 25)
  
    beq wait_pllrlock
  
  @5.Enable the desired PLL outputs by configuring PLLPEN, PLLQEN, 
  @PLLREN in PLL configuration register (RCC_PLLCFGR).
  ldr r0, =(0x40021000 | 0x0C) 
  ldr r1, [r0]
  orr r1, r1, #(1 << 24)
  str r1, [r0]
  
  @An interrupt can be generated when the PLL is ready, if enabled in the
  @Clock interrupt enable register (RCC_CIER).


  @5.Enable the desired PLL outputs by configuring PLLPEN, PLLQEN, 
  @PLLREN in PLL configuration register (RCC_PLLCFGR).
  ldr r0, =(0x40021000 | 0x08) 
  ldr r1, [r0]
  bic r1, r1, #(0xF << 4)
  orr r1, r1, #(0b1000 << 4 | 0b11 << 0)
  str r1, [r0]
  
  @Now, manyy nops
  .rept 170
    nop
  .endr
  
  @And quitting the division
  ldr r1, [r0]
  bic r1, r1, #(0xF << 4)
  str r1, [r0]
  
  bx lr
.size pll_170, .-pll_170

