.syntax unified
.cpu cortex-m4
.thumb

.global adc_conf
.type adc_conf, %function

.section .text
.align 2

adc_conf:

  
  @Okayyy, now let's use the ADC, first let's calibrate as stated by the reference Manual
  @Let's remember that base adress is 0x5000 0000
  
  @ 0. Configure the ADC Prescaler to divide 170 MHz by 4 (42.5 MHz)
  @ This prevents the ADC from reading garbage data due to clock violations.
  ldr r0, =0x50000308          @ Base address of ADC_CCR (Common Control Register)
  ldr r1, [r0]
  bic r1, r1, #(0b1111 << 18)  @ Clear PRESC bits [21:18]
  bic r1, r1, #(0b11 << 16)
  orr r1, r1, #(0b0010 << 18)  @ Set PRESC to 0b0010 (Divide asynchronous clock by 4)
  str r1, [r0]
  
  @ 1.Ensure DEEPPWD = 0, ADVREGEN = 1 and that ADC voltage regulator startup time has elapsed.
  ldr r0, =(0x50000000 | 0x08)
  ldr r1, [r0]
  bic r1, r1, #(1 << 29)
  orr r1, r1, #(1 << 28)
  str r1, [r0]
  
  @This is to wait... 20 us
    
  ldr r2, =1000
wait_20us:
  subs r2, r2, #1
  bne wait_20us

  @ 2.Ensure that ADEN = 0.
  ldr r1, [r0]
  bic r1, r1, #(1 << 0)
  str r1, [r0]
  
  @ 3.Select the input mode for this calibration by setting ADCALDIF = 0 (single-ended input) or ADCALDIF = 1 (differential input).
  ldr r1, [r0]
  bic r1, r1, #(1 << 30)
  str r1, [r0]
  
  @ 4.Set ADCAL.
  ldr r1, [r0]
  orr r1, r1, #(1 << 31)
  str r1, [r0]
  
  @ 5.Wait until ADCAL = 0.
wait_adc_cal:
  ldr r1, [r0]
  tst r1, #(1 << 31)
  
  bne wait_adc_cal
  
  @ 6.The calibration factor can be read from ADC_CALFACT register.
  @I will skip this for now
  
  @ =========================================================
  @ NUEVO: Esperar 4 ciclos de reloj del ADC (aprox 32 ciclos CPU)
  @ =========================================================
  mov r2, #15
wait_adc_sync:
  subs r2, r2, #1
  bne wait_adc_sync
  
  
  @So, now let's turn it on!
  
  @ We enable the ADC by setting ADEN = 1 
  ldr r0, =(0x50000000 | 0x08)
  ldr r1, [r0]
  orr r1, r1, #(1 << 0)
  str r1, [r0]
  
  @Then wait till it's running
  ldr r0, =(0x50000000)
  
wait_adc_on:
  ldr r1, [r0]
  tst r1, #(1 << 0)
  beq wait_adc_on
  
  
  @ 3. Dar tiempo de muestreo máximo a los Canales 1 & 8 & 9 (ADC1_SMPR1 - Offset 0x14)
  @ Canal 1: bits [5:3]. Set a 0b111 (640.5 ciclos)
  ldr r0, =(0x50000000 | 0x14)
  ldr r1, [r0]
  bic r1, r1, #(0b111 << 3) @ Limpia bits del 3
  orr r1, r1, #(0b011 << 3) @ Setea SMP1 al máximo
  bic r1, r1, #(0b111 << 21) @ Limpia bits del 24
  orr r1, r1, #(0b011 << 21) @ Setea SMP7 al máximo
  bic r1, r1, #(0b111 << 24) @ Limpia bits del 24
  orr r1, r1, #(0b010 << 24) @ Setea SMP8 al máximo
  bic r1, r1, #(0b111 << 27) @ Limpia bits del 27
  orr r1, r1, #(0b011 << 27) @ Setea SMP9 al máximo
  str r1, [r0]
  
  @ =========================================================
  @ 3.5 Configurar secuencia REGULAR (Para la calibración inicial)
  @ =========================================================
  @ Queremos 1 conversión total (L=0) y que apunte al Canal 1 (PA0)
  ldr r0, =(0x50000000 | 0x30) @ ADC1_SQR1
  ldr r1, [r0]
  bic r1, r1, #(0xF)           @ Limpiar L (1 conversión total)
  bic r1, r1, #(0x1F << 6)     @ Limpiar ranura SQ1
  orr r1, r1, #(1 << 6)        @ Set SQ1 = 1 (Canal 1 - PA0)
  str r1, [r0]
  
  @ =========================================================
  @ 4. Configurar secuencia INYECTADA en ADC1_JSQR (Offset 0x4C) 
  @ =========================================================
  @ JL[1:0]: 2 (4 conversiones totales) -> 3 << 0
  @ JEXTSEL[6:2]: 00000 (TIM1_TRGO) -> 0 << 2
  @ JEXTEN[8:7]: 01 (Flanco de subida) -> 1 << 7
  @ JSQ1[13:9]: 1 (Canal 1 - Encoder) -> 1 << 9
  @ JSQ2[19:15]: 8 (Canal 8 - Phase A en PC2) -> 8 << 15
  @ JSQ3[25:21]: 9 (Canal 9 - Phase B en PC3) -> 9 << 21
  @ JSQ4[25:21]: 7 (Canal 7 - Phase C en PC1) -> 7 << 27
  
  ldr r0, =(0x50000000 | 0x4C)
  ldr r1, [r0]
  
  @ Limpiamos todos los bits del 0 al 31 que vamos a configurar.
  @ 0xFFFFFFF en binario son 26 unos seguidos (cubre de bit 0 a bit 31)
  ldr r2, =0xFFFFFFF          
  bic r1, r1, r2
  
  @ Cargamos la configuración exacta (JL=3, Ch1, Ch8, Ch9, CH7)
  ldr r2, =((0b11 << 0) | (0 << 2) | (1 << 7) | (1 << 9) | (8 << 15) | (9 << 21) | (7 << 27))
  orr r1, r1, r2
  str r1, [r0]
  
  
  
  bx lr
.size adc_conf, .-adc_conf
  
  