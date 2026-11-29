.syntax unified
.cpu cortex-m4
.thumb

.global i2c_read_angle
.type i2c_read_angle, %function
.align 2

i2c_read_angle:
    push {r4-r7, lr}
    ldr r0, =0x40007800          @ Base I2C3

    @ 1. FASE DE ESCRITURA: Pedir el registro 0x0E
    @ SADD = 0x6C, NBYTES = 1, RD_WRN = 0 (Write), START = 1
    ldr r1, =(0x6C | (1 << 16) | (1 << 13))
    str r1, [r0, #0x04]          @ I2C_CR2

wait_txis:
    ldr r2, [r0, #0x18]          @ I2C_ISR
    mov r5, #0x02                @ Bit 1: TXIS (Listo para transmitir)
    tst r2, r5            
    beq wait_txis

    mov r1, #0x0E                @ Enviar dirección del registro (Raw Angle)
    str r1, [r0, #0x28]          @ I2C_TXDR

wait_tc:
    ldr r2, [r0, #0x18]
    mov r5, #0x40                @ Bit 6: TC (Transfer Complete)
    tst r2, r5            
    beq wait_tc

    @ 2. FASE DE LECTURA: Leer 2 bytes
    @ SADD = 0x6C, NBYTES = 2, RD_WRN = 1 (Read), START = 1, AUTOEND = 1
    ldr r1, =(0x6C | (2 << 16) | (1 << 10) | (1 << 13) | (1 << 25))
    str r1, [r0, #0x04]

wait_rxne1:
    ldr r2, [r0, #0x18]
    mov r5, #0x04                @ Bit 2: RXNE (Dato recibido)
    tst r2, r5            
    beq wait_rxne1

    ldr r3, [r0, #0x24]          @ I2C_RXDR (High Byte)

wait_rxne2:
    ldr r2, [r0, #0x18]
    mov r5, #0x04                @ Bit 2: RXNE
    tst r2, r5            
    beq wait_rxne2

    ldr r4, [r0, #0x24]          @ I2C_RXDR (Low Byte)

    @ 3. ENSAMBLAR LOS 12 BITS Y GUARDAR EN RAM
    lsl r3, r3, #8               @ Desplazar High Byte
    orr r3, r3, r4               @ Combinar con Low Byte
    ldr r1, =0xFFF
    and r3, r3, r1               @ Máscara de 12 bits por seguridad

    ldr r5, =i2c_angle_raw
    str r3, [r5]                 @ Guardar silenciosamente en memoria

    pop {r4-r7, pc}
.size i2c_read_angle, .-i2c_read_angle
