.include "ATMEGA328p.inc"

.text
.org 0x0000
    JMP main            

.org 0x0100             
main:
    RCALL cfg_ports     

loop:
    IN R17, PIND        
    COM R17             ; Complemento 
    ANDI R17, 0x0F      
    OUT PORTB, R17      
    
    RJMP loop           

; Puertos subrutina
cfg_ports:
    ; Configurar PORTB
    LDI R16, 0x00       
    LDI R19, 0x3F       
    OUT PORTB, R16     
    OUT DDRB, R19       

    ; Configurar PORTD
    LDI R16, 0x0F       
    LDI R19, 0xF0       
    OUT PORTD, R16      ; Escribir 1s en PD0-PD3 (configurados como entrada) activa sus Pull-Ups interno
    OUT DDRD, R19       ; Configurar PD0 a PD3 como entradas y PD4 a PD7 como salidas

    RET                 

