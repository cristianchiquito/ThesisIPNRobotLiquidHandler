/*Lenguaje y arquitectura*/
.syntax unified
.cpu cortex-m4
.thumb

@ Tabla de vectores (INICIO DE LA FLASH)
.section .isr_vector, "a" 
.align 2                   @Asegura alineación a 4 bytes


 .global vector_table

vector_table:
  .word 0x20020000       @ 0. Initial Stack Pointer
  .word Reset_Handler    @ 1. Reset Handler
  .word Default_Handler  @ 2. NMI
  .word Default_Handler  @ 3. HardFault
  .word Default_Handler  @ 4. MemManage
  .word Default_Handler  @ 5. BusFault
  .word Default_Handler  @ 6. UsageFault
  .word 0                @ 7. Reserved
  .word 0                @ 8. Reserved
  .word 0                @ 9. Reserved
  .word 0                @ 10. Reserved
  .word Default_Handler  @ 11. SVCall
  .word Default_Handler  @ 12. DebugMonitor
  .word 0                @ 13. Reserved
  .word Default_Handler  @ 14. PendSV
  .word Default_Handler  @ 15. (ELIMINAMOS SYSTICK)
  .word Default_Handler  @ 16. WWDG (IRQ0)
  .word Default_Handler  @ 17. PVD_PVM
  .word Default_Handler  @ 18. RTC_TAMP_CSS
  .word Default_Handler  @ 19. RTC_WKUP
  .word Default_Handler  @ 20. FLASH
  .word Default_Handler  @ 21. RCC
  .word Default_Handler  @ 22. EXTI0
  .word Default_Handler  @ 23. EXTI1
  .word Default_Handler  @ 24. EXTI2
  .word Default_Handler  @ 25. EXTI3
  .word Default_Handler  @ 26. EXTI4
  .word Default_Handler  @ 27. DMA1_CH1
  .word Default_Handler  @ 28. DMA1_CH2
  .word Default_Handler  @ 29. DMA1_CH3
  .word Default_Handler  @ 30. DMA1_CH4
  .word Default_Handler  @ 31. DMA1_CH5
  .word Default_Handler  @ 32. DMA1_CH6
  .word Default_Handler  @ 33. DMA1_CH7
  .word ADC1_2_IRQHandler @ 34. ¡NUESTRA INTERRUPCIÓN DEL ADC! (IRQ18) 
  .word Default_Handler  @ 35. Reserved
  .word Default_Handler  @ 36. SVCall
  .word Default_Handler  @ 37. DebugMonitor
  .word Default_Handler  @ 38. Reserved
  .word Default_Handler  @ 39. PendSV
  .word Default_Handler  @ 40. (ELIMINAMOS SYSTICK)
  .word Default_Handler  @ 41. WWDG (IRQ0)
  .word Default_Handler  @ 42. PVD_PVM
  .word Default_Handler  @ 43. RTC_TAMP_CSS
  .word Default_Handler  @ 44. RTC_WKUP
  .word Default_Handler  @ 45. FLASH
  .word Default_Handler  @ 46. RCC
  .word Default_Handler  @ 47. EXTI0
  .word Default_Handler  @ 48. EXTI1
  .word Default_Handler  @ 49. EXTI2
  .word Default_Handler  @ 50. EXTI3
  .word Default_Handler  @ 51. EXTI4
  .word Default_Handler  @ 52. DMA1_CH1
  .word Default_Handler  @ 53. DMA1_CH2
  .word USART2_IRQHandler  @ 54. DMA1_CH3
 
.section .text
.align 2


.global Reset_Handler    @Etiqueta visible al linker
.type Reset_Handler, %function

Reset_Handler:

  @ =========================================================
  @ 1. INICIALIZACIÓN DE LA SECCIÓN .bss (Llenar con 0s)
  @ =========================================================
  ldr r0, =_sbss      @ Dirección de inicio de .bss (viene del linker script)
  ldr r1, =_ebss      @ Dirección de fin de .bss (viene del linker script)
  mov r2, #0          @ Registro con el valor 0 para limpiar

clear_bss_loop:
  cmp r0, r1          @ Compara si el puntero actual ya llegó al final
  bge bss_cleared     @ Si r0 >= r1, termina de limpiar
  str r2, [r0], #4    @ Guarda 0 en la dirección de r0 e incrementa r0 en 4 bytes
  b clear_bss_loop    @ Repite el ciclo

bss_cleared:

  bl pll_170
  
  bl clocks_conf
  
  bl gpio_conf
  
@temporal
  
@ Habilitar reloj de GPIOA (RCC_AHB2ENR bit 0) por si no estaba activo
  ldr r0, =0x4002104C
  ldr r1, [r0]
  orr r1, r1, #(1 << 0)
  str r1, [r0]

  @ Base de GPIOA = 0x48000000
  ldr r0, =0x48000000
  ldr r1, [r0, #0x00]                       @ Leer GPIOA_MODER
  bic r1, r1, #((3 << 16) | (3 << 18) | (3 << 20)) @ Limpiar modo de PA8, PA9, PA10
  orr r1, r1, #((1 << 16) | (1 << 18) | (1 << 20)) @ Configurar PA8, PA9, PA10 como salida (01)
  str r1, [r0, #0x00]                       @ Guardar en GPIOA_MODER

blink_test_loop:
  ldr r1, [r0, #0x14]                       @ Leer GPIOA_ODR
  eor r1, r1, #((1 << 8) | (1 << 9) | (1 << 10))   @ Invertir (toggle) PA8, PA9 y PA10
  str r1, [r0, #0x14]                       @ Escribir en GPIOA_ODR

  ldr r2, =12000
delay_test:
  subs r2, r2, #1
  bne delay_test
  b blink_test_loop                         @ Volver a repetir el parpadeo
  
  bl I2C_conf
  
  bl timer_conf

  bl adc_conf
  
  bl usart_conf
  
  bl encoder_cal
  
  bl crc_conf
  
  bl i2c_dma_conf
  
  @ Guardar el offset en memoria
  ldr r1, =encoder_offset_val
  str r0, [r1]
  
  @ Inicializamos nuestro ángulo en 0
  mov r12, #0
  
  ldr r0, =sample_index
  mov r1, #0
  str r1, [r0]
  
  @ =========================================================
  @ INICIALIZACIÓN DEL CONTROLADOR PI DE VELOCIDAD
  @ =========================================================
  
  @ 1. Variables que deben arrancar estrictamente en 0
  mov r1, #0
  
  ldr r0, =velocidad_filtrada
  str r1, [r0]                 @ Arrancamos con velocidad medida en 0
  
  ldr r0, =integral_vel
  str r1, [r0]                 @ Limpiar el acumulador integral (¡Crítico!)
  
  ldr r0, =iq_ref
  str r1, [r0]                 @ Iniciar pidiendo 0 torque por seguridad

  @ 2. Variables de configuración (Ganancias y Referencia)
  
  ldr r1, =0             @ Tu objetivo de velocidad (Ej. 1000 RPM)
  ldr r0, =velocidad_ref
  str r1, [r0]
  
  mov r1, #16                   @ Ganancia Proporcional (Kp)
  ldr r0, =Kp_vel
  str r1, [r0]
  
  mov r1, #2                   @ Ganancia Integral (Ki)
  ldr r0, =Ki_vel
  str r1, [r0]
  
  ldr r1, =1024            
  ldr r0, =angulo_ref
  str r1, [r0]
  
  mov r1, #10                   @ Ganancia Proporcional (Kp)
  ldr r0, =Kp_angulo
  str r1, [r0]
  
  
  @ 1. Posición inicial (Start = 0)
  mov r1, #0
  ldr r0, =traj_start
  str r1, [r0]

  @ 2. Distancia a recorrer (Delta = 4960 ticks)
  ldr r1, =20000                 
  ldr r0, =traj_delta
  str r1, [r0]

  @ 3. Duración (Duration = 10000 ciclos = 10.0 segundos)
  ldr r1, =2000                 @ <--- 10,000 milisegundos
  ldr r0, =traj_duration
  str r1, [r0]

  @ 4. Paso actual (Step = 0). ¡Arranca el movimiento!
  mov r1, #0
  ldr r0, =traj_step
  str r1, [r0]
  
  

  
  @ --- AÑADIR ESTA LÍNEA ---
  ldr r0, =capture_done
  mov r1, #0
  str r1, [r0]                @ Asegura que capture_done comience en 0
  
  ldr r0, =delay_counter  
  str r1, [r0]

  @ 1. Habilitar la interrupción JEOCIE en el ADC1 (Bit 5 en ADC_IER)
  ldr r0, =(0x50000000 | 0x04)
  ldr r1, [r0]
  orr r1, r1, #(1 << 6)
  str r1, [r0]

  @ 2. Habilitar el IRQ18 (ADC1_2) en el NVIC (Controlador de interrupciones)
  ldr r0, =0xE000E100          @ NVIC_ISER0 base
  ldr r1, =(1 << 18)           @ Bit 18
  str r1, [r0]
  
  ldr r0, =(0x50000000 | 0x08) @ Base ADC1 + Offset ADC_CR
  ldr r1, [r0]
  orr r1, r1, #(1 << 3)        @ Bit 3 es JADSTART
  str r1, [r0]




loop:
    nop
    
    bl i2c_process_dma
    
    
    @ --- WAIT FOR FRAME ---
    ldr r0, =modbus_frame_ready
    ldr r1, [r0]
    cmp r1, #1
    bne loop                     
    
    @ --- CHECK LENGTH ---
    ldr r0, =modbus_rx_length    
    ldr r1, [r0]
    cmp r1, #12
    bne reset_buffer             
    
    @ --- LOAD BUFFER POINTER ---
    ldr r0, =modbus_rx_buffer
    
    
    @ =========================================================
    @ 1. MODBUS HEADER SANITY CHECK
    @ =========================================================
    @ Verify Byte 0 is 0x01 (Slave ID)
    ldrb r2, [r0, #0]
    cmp r2, #0x01
    bne reset_buffer             @ Wrong ID? Drop it!
    
    @ Verify Byte 1 is 0x10 (Write Multiple Registers)
    ldrb r2, [r0, #1]
    cmp r2, #0x10
    bne reset_buffer             @ Wrong Function? Drop it!

    @ =========================================================
    @ 2. HARDWARE CRC VERIFICATION
    @ =========================================================
    ldr r6, =0x40023000          @ CRC Peripheral Base Address
    mov r7, #0xA9                @ Reset accumulator, preserve 0xA8 config
    str r7, [r6, #0x08]          @ Write to CRC_CR
    
    ldr r7, =modbus_rx_buffer
    mov r8, #10                  @ 10 bytes payload
crc_loop:
    ldrb r9, [r7], #1            
    strb r9, [r6, #0x00]         @ Feed byte to CRC_DR
    subs r8, r8, #1
    bne crc_loop

    ldr r10, [r6, #0x00]         @ r10 = Calculated CRC
    ldrh r11, [r0, #10]          @ r11 = Received CRC (Bytes 10 & 11)
    
    cmp r10, r11                 @ COMPARE THEM
    bne reset_buffer             @ If they don't match, DROP THE FRAME!

    @ =========================================================
    @ 3. SAFE TO PARSE (Frame is 100% Valid & Verified)
    @ =========================================================
    @ Extract Target Distance/Delta (Bytes 2 to 5)
    ldr r4, [r0, #2]             
    rev r4, r4                   
    
    @ Extract Duration (Bytes 6 to 9)
    ldr r5, [r0, #6]             
    rev r5, r5                   

    @ =========================================================
    @ ---> FEED THE TRAJECTORY GENERATOR <---
    @ =========================================================
    
    @ 1. Save Duration (r5) to memory
    ldr r6, =traj_duration
    str r5, [r6]

    @ 2. Save Delta/Distance (r4) to memory
    ldr r6, =traj_delta
    str r4, [r6]

    @ 3. Update Start Position (Where the motor is RIGHT NOW)
    ldr r6, =angulo_absoluto     @ Read current absolute position from ADC interrupt
    ldr r7, [r6]
    ldr r6, =traj_start
    str r7, [r6]                 @ Set it as the starting point of the movement

    @ 4. RESET STEP TO 0 (This is the trigger!)
    ldr r6, =traj_step
    mov r7, #0
    str r7, [r6]                 @ As soon as this is 0, the ADC interrupt starts moving the motor!

reset_buffer:
    @ 4. Reset the ready flag to listen for the next frame
    ldr r0, =modbus_frame_ready
    mov r1, #0
    str r1, [r0]                 
    
    b loop
    
  
  
.size Reset_Handler, .-Reset_Handler


.section .text
.align 2
.global ADC1_2_IRQHandler
.type ADC1_2_IRQHandler, %function


ADC1_2_IRQHandler:
  
  push {r4-r11, lr}
  
  ldr r0, =(0x48000000 | 0x14)
  ldr r1, [r0]
  EOR r1, r1, #(1 << 5)
  str r1, [r0]
  
  
  
  @ =========================================================
  @ 0. LIMPIAR EL FLAG DE INTERRUPCIÓN 
  @ =========================================================
  ldr r0, =0x50000000        @ Base ADC1
  ldr r1, =(1 << 5 | 1 << 6)          @ Bit 2 es JEOC en ADC_ISR
  str r1, [r0, #0x00]        
  
  
  @Read the angle and current
  ldr r0, =0x50000000
  ldr r12, [r0, #0x80]         @ Lee el ÁNGULO crudo desde JDR1 directo a r12
  ldr r3, [r0, #0x84]
  ldr r4, [r0, #0x88]
  ldr r7, [r0, #0x8C]
  
  
  
  @ =========================================================
  @ 1. LEER CORRIENTES (ADC) Y ÁNGULO (I2C)
  @ =========================================================
  ldr r0, =0x50000000
  @ (Eliminamos la lectura de JDR1)
  ldr r3, [r0, #0x84]          @ Fase A
  ldr r4, [r0, #0x88]          @ Fase B
  ldr r7, [r0, #0x8C]          @ Fase C
  
  @ --- Cargar el ángulo directamente desde la RAM (I2C) ---
  ldr r0, =i2c_angle_raw
  ldr r12, [r0]                @ r12 AHORA TIENE EL ÁNGULO DIGITAL PERFECTO
  
  @ =========================================================
  @ APLICAR OFFSET MAGNÉTICO
  @ =========================================================
  ldr r1, =encoder_offset_val  
  ldr r2, [r1]                 
  sub r12, r12, r2             @ Restar offset magnético
  ldr r1, =0xFFF
  and r12, r12, r1             @ Modulo 4096. Ángulo listo para la transformada.
 
 
 @ =========================================================
  @ TURN COUNTING (MULTITURN POSITION)
  @ =========================================================
  ldr r0, =prev_angle
  ldr r1, [r0]                 @ r1 = Angle from previous interrupt
  str r12, [r0]                @ Save current angle (r12) for next time
  
  subs r2, r12, r1             @ r2 = Delta = Current Angle - Previous Angle
  
  @ Did we wrap FORWARD? (e.g., jump from 4000 down to 10 makes Delta ~ -3990)
  ldr r8, =-2048
  cmp r2, r8
  blt wrap_forward
  
  @ Did we wrap BACKWARD? (e.g., jump from 10 up to 4000 makes Delta ~ 3990)
  ldr r8, =2048
  cmp r2, r8
  bgt wrap_backward
  b end_wrap_check             @ No wrap occurred, continue
  
wrap_forward:
  ldr r0, =total_turns
  ldr r1, [r0]
  add r1, r1, #1               @ Add 1 to total turns
  str r1, [r0]
  b end_wrap_check
  
wrap_backward:
  ldr r0, =total_turns
  ldr r1, [r0]
  sub r1, r1, #1               @ Subtract 1 from total turns
  str r1, [r0]
  
end_wrap_check:
  @ =========================================================
  @ CALCULATE ABSOLUTE CONTINUOUS ANGLE (Optional but highly recommended)
  @ =========================================================
  ldr r0, =total_turns
  ldr r1, [r0]                 @ r1 = total turns
  lsl r1, r1, #12              @ r1 = total turns * 4096
  add r10, r1, r12             @ r10 = TOTAL ABSOLUTE POSITION
  
  
  ldr r0, =angulo_absoluto
  str r10, [r0]

  @ =========================================================
  @ 1. DELAY DE 10 SEGUNDOS (200,000 interrupciones a 20 kHz)
  @ =========================================================
  ldr r0, =delay_counter
  ldr r1, [r0]
  ldr r2, =200000              @ 200,000 ciclos = 10 segundos
  cmp r1, r2
  bge start_capture            @ Si ya pasaron los 10s, saltar a capturar
  
  add r1, r1, #1               @ Si no, incrementar contador
  str r1, [r0]
  b adc_irq_exit               @ Y salir sin guardar nada

  ldr r0, =capture_done
  ldr r1, [r0]

  cmp r1, #1
  beq adc_irq_exit
  
  
  start_capture:
  @ =========================================================
  @ 2. COMPROBAR SI LA CAPTURA YA TERMINÓ
  @ =========================================================
  ldr r0, =capture_done
  ldr r1, [r0]
  cmp r1, #1
  beq adc_irq_exit             @ Si ya capturamos las 4096 muestras, salir
  
  
  

  
@ =========================================================
  @ GET CURRENT SAMPLE INDEX
  @ =========================================================
  ldr r0, =sample_index
  ldr r1, [r0]

  @ Offset = sample_index × 4
  lsl r6, r1, #2

@ ---------------------------------------------------------
  @ READ RAW ENCODER Y GUARDAR (AHORA DESDE I2C)
  @ ---------------------------------------------------------
  ldr r5, =i2c_angle_raw       @ Cargar la dirección de la variable I2C
  ldr r2, [r5]                 @ Leer el valor digital más reciente
  
  ldr r5, =buffer_encoder
  add r5, r5, r6 
  str r2, [r5]                 @ Guardar en el buffer para graficar

  @ ---------------------------------------------------------
  @ READ PHASE A Y GUARDAR
  @ ---------------------------------------------------------
  ldr r5, =buffer_phase_a 
  add r5, r5, r6 
  str r3, [r5]
  
  
  
  @ ---------------------------------------------------------
  @ READ PHASE B Y GUARDAR EN DIRECCIÓN FIJA DE RAM
  @ ---------------------------------------------------------
  ldr r5, =buffer_phase_b

  add r5, r5, r6
  str r4, [r5]

  @ ---------------------------------------------------------
  @ READ PHASE C Y GUARDAR EN DIRECCIÓN FIJA DE RAM
  @ ---------------------------------------------------------
  ldr r5, =buffer_phase_c

  add r5, r5, r6
  str r7, [r5]
  
  
  @ ---------------------------------------------------------
  @ LEER LA VELOCIDAD CALCULADA Y GUARDARLA EN SU BUFFER
  @ ---------------------------------------------------------
  ldr r5, =velocidad_filtrada           @ Carga la dirección de la variable 'velocidad'
  ldr r2, [r5]                 @ Lee el último valor calculado por measure_velocity
  ldr r5, =buffer_velocidad    @ Carga la dirección del nuevo array
  add r5, r5, r6               @ Le suma el offset (sample_index * 4)
  str r2, [r5]                 @ Guarda el dato en el array

  
  @ ---------------------------------------------------------
  @ LEER IQ_REF CALCULADO Y GUARDARLO EN SU BUFFER
  @ ---------------------------------------------------------
  ldr r5, =iq_ref              @ Carga la dirección de iq_ref
  ldr r2, [r5]                 @ Lee el torque objetivo calculado por el PI
  ldr r5, =buffer_iq_ref       @ Dirección del array
  add r5, r5, r6               @ Sumar el offset (sample_index * 4)
  str r2, [r5]                 @ Guardar en memoria

  @ ---------------------------------------------------------
  @ LEER VELOCIDAD_REF Y GUARDARLO EN SU BUFFER
  @ ---------------------------------------------------------
  ldr r5, =velocidad_ref       @ Carga la dirección de velocidad_ref calculada por el angle_pid
  ldr r2, [r5]                 @ Lee el valor
  ldr r5, =buffer_velocidad_ref @ Carga la dirección de nuestro nuevo arreglo
  add r5, r5, r6               @ Le suma el offset del índice (sample_index * 4)
  str r2, [r5]                 @ Guarda el dato en la RAM
  
  

  @We increment the index
  add r1, r1, #1
  str r1, [r0]
  
  
  cmp r1, #2048
  blt adc_irq_exit


  @ =========================================================
  @ CAPTURE COMPLETE
  @ =========================================================

  ldr r0, =capture_done
  mov r1, #1
  str r1, [r0]

  @ From now on the ISR simply exits.


adc_irq_exit:
  
  
  bl foc_math  
  bl measure_velocity
  
ldr r0, =loop_counter
    ldr r1, [r0]
    add r1, r1, #1
    
    cmp r1, #20
    blt skip_velocity    @ Si es menor a 20, salta a guardar y salir

    @ =========================================================
    @ CONTADOR LLEGÓ A 20: RESETEAR Y GUARDAR INMEDIATAMENTE
    @ =========================================================
    mov r1, #0
    str r1, [r0]         @ ¡CRÍTICO: Guardar el 0 ANTES de hacer los bl!
    
    @ Ahora llamamos a las funciones, sabiendo que r1 se va a destruir
    bl generate_trajectory
    bl angle_pid
    bl velocity_pi
    
    b end_irq            @ Saltar al final para no volver a guardar r1

skip_velocity:
    @ =========================================================
    @ CONTADOR MENOR A 20: GUARDAR NORMALMENTE
    @ =========================================================
    str r1, [r0]         @ Aquí r1 está intacto porque no se llamó ningún bl

end_irq:
    pop {r4-r11, lr}
    bx lr
 

.size ADC1_2_IRQHandler, .-ADC1_2_IRQHandler





.section .text
.align 2
.global USART2_IRQHandler
.type USART2_IRQHandler, %function

USART2_IRQHandler:
    push {r4-r7, lr}

    ldr r4, =0x40004400         

    @ 1. Clear Errors (Overrun, Noise, Framing)
    mov r6, #0x0E
    str r6, [r4, #0x20]

    @ 2. Check RXNE (New byte arrived)
    ldr r5, [r4, #0x1C]         
    tst r5, #(1 << 5)
    beq check_timeout           
    
    @ Read byte
    ldr r6, [r4, #0x24]         
    
    ldr r7, =modbus_rx_index
    ldr r1, [r7]                
    
    cmp r1, #255
    bgt skip_save               
    
    ldr r2, =modbus_rx_buffer
    strb r6, [r2, r1]           
    
    add r1, r1, #1              
    str r1, [r7]                
    
skip_save:


check_timeout:
    @ 3. Check RTOF (Line went silent -> Frame Complete!)
    tst r5, #(1 << 11)
    beq end_usart_irq           
    
    @ Clear RTOF flag via ICR
    mov r6, #(1 << 11)
    str r6, [r4, #0x20]         
    
    @ --- NEW SAFTEY LOGIC ---
    @ Save the current index as the final length of the frame
    ldr r7, =modbus_rx_index
    ldr r1, [r7]
    ldr r2, =modbus_rx_length
    str r1, [r2]
    
    @ Reset index to 0 HERE so the first byte of the next frame is safe!
    mov r1, #0
    str r1, [r7]
    
    @ Set frame ready flag to wake up the main loop
    ldr r7, =modbus_frame_ready
    mov r6, #1
    str r6, [r7]

end_usart_irq:

   pop {r4-r7, lr}

    bx lr

.size USART2_IRQHandler, .-USART2_IRQHandler 

.size ADC1_2_IRQHandler, .-ADC1_2_IRQHandler

.section .bss
.align 2

.global traj_step
.global traj_duration
.global traj_start
.global traj_delta

.global encoder_offset_val
encoder_offset_val:
  .space 4

.global sample_index
sample_index:
  .space 4
  
.global capture_done
capture_done:
  .space 4
  

.global buffer_phase_a
buffer_phase_a:
  .space 8192        
  
.global buffer_phase_b
buffer_phase_b:
  .space 8192
  
.global buffer_phase_c
buffer_phase_c:
  .space 8192
  
.global buffer_id
buffer_id:
  .space 8192

.global buffer_iq
buffer_iq:
  .space 8192
  
.global buffer_encoder
buffer_encoder:
  .space 8192
  
.global buffer_velocidad
buffer_velocidad:
  .space 8192
  
.global buffer_iq_ref
buffer_iq_ref:
  .space 8192
  
.global buffer_velocidad_ref
buffer_velocidad_ref:
  .space 8192
  
.global delay_counter
delay_counter:
  .space 4
  
.global angulo_anterior
angulo_anterior:
  .space 4
  
.global velocidad_guardada
velocidad_guardada:
  .space 4
  
.global loop_counter
loop_counter:
  .space 4
  
.global uart_acc
uart_acc:
  .space 4         @ Acumulador para ir armando el número (Ej: 1 -> 15 -> 150)

.global uart_sign
uart_sign:
  .space 4         @ Bandera para saber si pasaron un signo menos '-'
  
.global total_turns
total_turns:
  .space 4       @ Tracks the total completed revolutions (-/+ integer)

.global prev_angle
prev_angle:
  .space 4       @ Stores the angle from the previous interrupt
  
  
.global angulo_absoluto
angulo_absoluto:
  .space 4
  
.global uart_temp_target
uart_temp_target:
  .space 4
  
  
.global modbus_rx_buffer
modbus_rx_buffer:
  .space 256             @ Max Modbus RTU frame size

.global modbus_rx_index
modbus_rx_index:
  .space 4               @ Current write position in the buffer

.global modbus_frame_ready
modbus_frame_ready:
  .space 4               @ Flag set to 1 when RTO detects end-of-frame
  
.global modbus_rx_length
modbus_rx_length:
  .space 4
  
.global i2c_angle_raw
i2c_angle_raw:
  .space 4
 
 
 .section .text
.align 2


.global Default_Handler
.type Default_Handler, %function
Default_Handler:
  b Default_Handler    @ Infinite loop trap for unhandled interrupts
