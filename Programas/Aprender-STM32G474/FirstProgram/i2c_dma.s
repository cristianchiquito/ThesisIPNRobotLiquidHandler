.syntax unified
.cpu cortex-m4
.thumb

@ =========================================================
@ VARIABLES EN RAM PARA EL DMA
@ =========================================================
.section .bss
.align 2
.global i2c_dma_buffer
i2c_dma_buffer: .space 2     @ Dos bytes crudos del I2C

.align 2                    
.global i2c_state
i2c_state: .space 4          @ Para la máquina de estados

.section .text               @ <--- ¡ESTA LÍNEA ES LA QUE TE FALTA!
.align 2
@ =========================================================
@ 1. CONFIGURACIÓN DEL DMA (Llamar 1 vez en Reset_Handler)
@ =========================================================
.global i2c_dma_conf
.type i2c_dma_conf, %function
i2c_dma_conf:
    push {lr}

    @ B. DMAMUX1 Canal 0: Conectar a I2C3_RX (Request 46 en STM32G4)
    ldr r0, =0x40020800          @ DMAMUX1_C0CR
    mov r1, #20
    str r1, [r0]        

    @ C. Configurar DMA1 Canal 1
    ldr r0, =0x40020000          @ Base DMA1
    
    mov r1, #0                   @ Apagar DMA primero
    str r1, [r0, #0x08]          @ CCR1
    
    ldr r1, =0x40007824          @ CPAR1: Dirección I2C3_RXDR
    str r1, [r0, #0x10]
    
    ldr r1, =i2c_dma_buffer      @ CMAR1: Dirección de nuestra RAM
    str r1, [r0, #0x14]
    
    mov r1, #2                   @ CNDTR1: 2 bytes
    str r1, [r0, #0x0C]
    
    @ CCR1: MINC=1 (Incrementar memoria), EN=1 (Habilitar)
    ldr r1, =(1 << 7 | 1 << 0)
    str r1, [r0, #0x08]

    @ D. Habilitar petición DMA en I2C3
    ldr r0, =0x40007800          @ Base I2C3
    ldr r1, [r0, #0x00]          @ CR1
    orr r1, r1, #(1 << 15)       @ Bit 15: RXDMAEN
    str r1, [r0, #0x00]

    pop {pc}
.size i2c_dma_conf, .-i2c_dma_conf


@ =========================================================
@ 2. MÁQUINA DE ESTADOS NO BLOQUEANTE (Llamar en loop)
@ =========================================================
.global i2c_process_dma
.type i2c_process_dma, %function
i2c_process_dma:
    push {r4-r7, lr}
    ldr r0, =0x40007800          @ Base I2C3
    ldr r1, =i2c_state
    ldr r2, [r1]

    @ Enrutador de estados
    cmp r2, #0
    beq state_0
    cmp r2, #1
    beq state_1
    cmp r2, #2
    beq state_2
    cmp r2, #3
    beq state_3
    b end_process

state_0: @ Estado 0: Esperar a que el I2C se desocupe e iniciar escritura
    ldr r3, [r0, #0x18]          @ I2C_ISR
    tst r3, #(1 << 15)           @ BUSY bit (Bit 15)
    bne end_process              @ Si está ocupado ¡Huir! (No bloquear)
    
    @ Pedir escribir en el registro
    ldr r3, =(0x6C | (1 << 16) | (1 << 13)) @ SADD=0x6C, NBYTES=1, WR, START
    str r3, [r0, #0x04]
    mov r2, #1
    str r2, [r1]                 @ Pasar al estado 1
    b end_process

state_1: @ Estado 1: Esperar Hardware Listo para TX
    ldr r3, [r0, #0x18]
    mov r4, #0x02
    tst r3, r4                   @ TXIS bit (Bit 1)
    beq end_process              @ Si no está listo ¡Huir!
    
    mov r3, #0x0E                @ Registro del AS5600 (Raw Angle)
    str r3, [r0, #0x28]          @ TXDR
    mov r2, #2
    str r2, [r1]                 @ Pasar al estado 2
    b end_process

state_2: @ Estado 2: Esperar fin de escritura y disparar lectura por DMA
    ldr r3, [r0, #0x18]
    mov r4, #0x40
    tst r3, r4                   @ TC bit (Transfer Complete, Bit 6)
    beq end_process
    
    @ 1. Rearmar el canal del DMA
    ldr r4, =0x40020000          @ Base DMA1
    mov r5, #0
    str r5, [r4, #0x08]          @ Deshabilitar DMA (EN=0)
    mov r5, #2
    str r5, [r4, #0x0C]          @ CNDTR = 2 bytes
    ldr r5, =(1 << 7 | 1 << 0)
    str r5, [r4, #0x08]          @ Habilitar DMA (EN=1)
    
    @ 2. Disparar I2C en modo AUTOEND
    ldr r3, =(0x6C | (2 << 16) | (1 << 10) | (1 << 13) | (1 << 25))
    str r3, [r0, #0x04]          @ CR2
    mov r2, #3
    str r2, [r1]                 @ Pasar al estado 3 (Último)
    b end_process

state_3: @ Estado 3: Esperar a que el DMA mueva los 2 bytes a la RAM
    ldr r4, =0x40020000
    ldr r3, [r4, #0x00]          @ DMA1_ISR
    mov r5, #0x02
    tst r3, r5                   @ TCIF1 (Canal 1 finalizó transferencia, Bit 1)
    beq end_process
    
    @ Limpiar la bandera del DMA para el próximo viaje
    str r5, [r4, #0x04]          @ Escribir a DMA1_IFCR
    
    @ El DMA ya guardó todo silenciosamente. Leemos la RAM y ensamblamos:
    ldr r5, =i2c_dma_buffer
    ldrb r6, [r5, #0]            @ High Byte
    ldrb r7, [r5, #1]            @ Low Byte
    lsl r6, r6, #8
    orr r6, r6, r7
    ldr r7, =0xFFF
    and r6, r6, r7               @ Ángulo puro
    
    ldr r7, =i2c_angle_raw
    str r6, [r7]                 @ ¡Guardamos en la variable oficial del FOC!
    
    mov r2, #0
    str r2, [r1]                 @ Todo listo, volver al Estado 0 para reiniciar

end_process:
    pop {r4-r7, pc}
.size i2c_process_dma, .-i2c_process_dma



@ =========================================================
@ 3. LECTURA I2C BLOQUEANTE (Solo para calibración inicial)
@ =========================================================
.global i2c_read_blocking
.type i2c_read_blocking, %function
i2c_read_blocking:
    push {r4-r7, lr}
    ldr r0, =0x40007800          @ Base I2C3

    @ 1. FASE DE ESCRITURA
    ldr r1, =(0x6C | (1 << 16) | (1 << 13)) 
    str r1, [r0, #0x04]          @ I2C_CR2

wait_tx_blk:
    ldr r2, [r0, #0x18]          
    mov r5, #0x02                
    tst r2, r5            
    beq wait_tx_blk              @ Bloqueante: Espera hasta que esté listo

    mov r1, #0x0E                
    str r1, [r0, #0x28]          

wait_tc_blk:
    ldr r2, [r0, #0x18]
    mov r5, #0x40                
    tst r2, r5            
    beq wait_tc_blk

    @ 2. FASE DE LECTURA
    ldr r1, =(0x6C | (2 << 16) | (1 << 10) | (1 << 13) | (1 << 25))
    str r1, [r0, #0x04]

wait_rx1_blk:
    ldr r2, [r0, #0x18]
    mov r5, #0x04                
    tst r2, r5            
    beq wait_rx1_blk

    ldr r3, [r0, #0x24]          @ High Byte

wait_rx2_blk:
    ldr r2, [r0, #0x18]
    mov r5, #0x04                
    tst r2, r5            
    beq wait_rx2_blk

    ldr r4, [r0, #0x24]          @ Low Byte

    @ 3. ENSAMBLAR Y GUARDAR
    lsl r3, r3, #8               
    orr r3, r3, r4               
    ldr r1, =0xFFF
    and r3, r3, r1               

    ldr r5, =i2c_angle_raw
    str r3, [r5]                 

    pop {r4-r7, pc}
.size i2c_read_blocking, .-i2c_read_blocking
