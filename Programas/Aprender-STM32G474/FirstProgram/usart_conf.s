.syntax unified
.cpu cortex-m4
.thumb

.global usart_conf
.type usart_conf, %function
.section .text
.align 2

usart_conf:
  ldr r0, =0x40004400        @ USART2 Base Address
  
  @ 1. Set Baud Rate in BRR (Offset 0x0C)
  ldr r1, =0x5C4             @ 1476 for 115200 baud @ 170MHz
  str r1, [r0, #0x0C]
  
  @ 2. Set Receiver Timeout in RTOR (Offset 0x14)
  @ Modbus standard: 3.5 character times of silence
  @ Assuming 11 bits/char (1 start, 8 data, 1 parity/stop), 3.5 chars = 39 bits
  @ CRITICAL: Must be done before UE is set to 1
  mov r1, #300
  str r1, [r0, #0x14]
  
  @ 3. Configure Control Register 1 (CR1, Offset 0x00)
  ldr r1, [r0, #0x00]
  orr r1, r1, #(1 << 5)      @ RXNEIE: Receive Not Empty Interrupt Enable
  orr r1, r1, #(1 << 3)      @ TE: Transmitter Enable
  orr r1, r1, #(1 << 2)      @ RE: Receiver Enable
  orr r1, r1, #(1 << 26)     @ RTOEN: Receiver Timeout Enable (NEW)
  str r1, [r0, #0x00]
  
  @ 4. Configure Control Register 2 (CR2, Offset 0x04)
  ldr r1, [r0, #0x04]
  orr r1, r1, #(1 << 23)     @ RTOEN: Receiver Timeout Enable
  str r1, [r0, #0x04]
  
  @ 4. Enable the USART Peripheral in CR1
  ldr r1, [r0, #0x00]
  orr r1, r1, #(1 << 0)      @ UE (USART Enable)
  str r1, [r0, #0x00]
  
  @ 5. Enable IRQ 38 in the NVIC
  @ IRQ 38 is in NVIC_ISER1 (Base + 0x04), at bit 6 (38 - 32)
  ldr r0, =0xE000E104        @ NVIC_ISER1
  ldr r1, =(1 << 6)
  str r1, [r0]
  
  bx lr
.size usart_conf, .-usart_conf
