ENTRY(Reset_Handler)

/*2.- Mapa de Memoria */

MEMORY
{ 
    FLASH (rx)  : ORIGIN = 0x08000000, LENGTH = 512K
    RAM   (rwx) : ORIGIN = 0x20000000, LENGTH = 128K
}

SECTIONS
{
   .text :    /* Va a la FLASH*/
   {
       KEEP(*(.isr_vector))
       
       *(.text)
       
       *(.rodata)
       
   } > FLASH
   
   
   .data :
   {
       *(.data)
   } > RAM AT > FLASH
   
   .bss :
    {
        . = ALIGN(4);
        _sbss = .;         /* <-- ETIQUETA DE INICIO PARA TU ENSAMBLADOR */
        *(.bss)
        *(.bss*)
        *(COMMON)
        . = ALIGN(4);
        _ebss = .;         /* <-- ETIQUETA DE FIN PARA TU ENSAMBLADOR */
    } > RAM
   
 }

