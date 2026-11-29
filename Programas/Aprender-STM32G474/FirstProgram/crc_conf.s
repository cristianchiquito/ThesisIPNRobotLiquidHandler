.global crc_conf
.type crc_conf, %function
crc_conf:

    @ 2. Configure CRC Peripheral
    ldr r0, =0x40023000       @ CRC Base Address
    
    @ Set Polynomial Size to 16-bit (Bits 4:3 = 01)
    @ Set Reverse Input to Byte (Bits 6:5 = 01)
    @ Set Reverse Output (Bit 7 = 1)
    ldr r1, =0xA8             @ 0x80 | 0x20 | 0x08
    str r1, [r0, #0x08]       @ Write to CRC_CR
    
    @ Set Polynomial to Modbus standard (0x8005)
    ldr r1, =0x8005
    str r1, [r0, #0x14]       @ Write to CRC_POL
    
    @ Set Initial Value to 0xFFFF
    ldr r1, =0xFFFF
    str r1, [r0, #0x10]       @ Write to CRC_INIT
    
    bx lr
.size crc_conf, .-crc_conf
