.include "ATMEGA328p.inc"

; Constantes de las notas musicales (Sintaxis corregida para avr-as)
.equ DO_,  118
.equ RE_,  105
.equ MI_,  94
.equ FA_,  88
.equ SOL_, 79
.equ LA_,  70
.equ SI_,  62
.equ FIN,  0     ; Marca de final de tabla

.text
.org 0x0000
    JMP main

.org 0x0100
main:
    ; Configurar Pila (necesaria para las subrutinas de retardo)
    LDI R16, lo8(RAMEND)
    OUT SPL, R16
    LDI R16, hi8(RAMEND)
    OUT SPH, R16

    RCALL cfg_ports
    RCALL cfg_timer0

esperar_pulsador:
    IN R16, PIND
    ANDI R16, 0x0F
    CPI R16, 0x0F       ; Si R16 = 0x0F (00001111), ningún botón está presionado
    BREQ esperar_pulsador
    
    ; Si se llega aquí, algún botón fue pulsado
    LDI ZH, hi8(melodia)
    LDI ZL, lo8(melodia)

reproducir:
    LPM R17, Z+         ; Cargar nota e incrementar puntero
    CPI R17, FIN        ; ¿Es el fin de la melodía?
    BREQ esperar_pulsador ; Si lo es, vuelve a esperar pulsación

    ; 1. Reproducir nota actual
    OUT OCR0A, R17
    RCALL FrecON

    ; 2. Esperar 0.3 segundos (300 ms)
    LDI R16, 30         ; 30 iteraciones de 10 ms = 300 ms
    RCALL retardo_nx10ms

    ; 3. Parar sonido
    RCALL FrecOFF

    ; 4. Pausa entre notas de 3 ms
    LDI R16, 3
    RCALL retardo_ms
    
    RJMP reproducir

; --- Configuraciones Hardware ---
cfg_ports:
    LDI R16, 0x0F
    LDI R17, 0xF0
    OUT PORTD, R16      ; Activar pull-ups en PD0-PD3
    OUT DDRD, R17       ; PD4-PD7 como salidas, PD0-PD3 como entradas
    RET

cfg_timer0:
    LDI R16, (1<<WGM01) ; Modo CTC
    OUT TCCR0A, R16
    LDI R16, (1<<CS02)  ; Prescaler 256
    OUT TCCR0B, R16
    RET

FrecON:
    IN R16, TCCR0A
    ORI R16, (1<<COM0A0) ; Activar Toggle en OC0A (PD6)
    OUT TCCR0A, R16
    RET

FrecOFF:
    IN R16, TCCR0A
    ANDI R16, ~(1<<COM0A0) ; Desactivar Toggle en OC0A
    OUT TCCR0A, R16
    CBI PORTD, 6         ; Asegurar que PD6 queda en 0V
    RET

; --- Rutinas de Retardo ---
retardo_nx10ms:
    PUSH R16
d_10:
    LDI R18, 10         ; Base = 10 ms
    RCALL retardo_ms_inner
    DEC R16
    BRNE d_10
    POP R16
    RET

retardo_ms:
    PUSH R18
    MOV R18, R16
    RCALL retardo_ms_inner
    POP R18
    RET

retardo_ms_inner:       ; Base: R18 iteraciones de ~1ms a 16MHz
    PUSH R18
    PUSH R24
    PUSH R25
l_ms3: 
    LDI R24, 40
l_ms2: 
    LDI R25, 133
l_ms1: 
    DEC R25
    BRNE l_ms1
    DEC R24
    BRNE l_ms2
    DEC R18
    BRNE l_ms3
    POP R25
    POP R24
    POP R18
    RET

; --- Tabla de Notas (Melodía) ---
; "DO, DO, DO, FA, LA, DO, DO, DO, FA, LA, FA, FA, MI, MI, 
;  RE, RE, DO, DO, DO, DO, MI, SOL, DO, DO, DO, MI, SOL, DO, 
;  RE, DO, SI, SOL, FA"
melodia:
    .byte DO_, DO_, DO_, FA_, LA_, DO_, DO_, DO_, FA_, LA_
    .byte FA_, FA_, MI_, MI_, RE_, RE_, DO_, DO_, DO_, DO_
    .byte MI_, SOL_, DO_, DO_, DO_, MI_, SOL_, DO_, RE_, DO_
    .byte SI_, SOL_, FA_, FIN
