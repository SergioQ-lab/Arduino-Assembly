
.include "ATMEGA328p.inc"

.text
.org 0x0000
    JMP main            ; Vector de Reset

.org 0x0100
main:
    RCALL cfg_ports
    RCALL cfg_timer0

loop:
    SBIS PIND, 0        ; Si PD0=0 (Pulsado), salta a play_DO
    RJMP play_DO
    SBIS PIND, 1        ; Si PD1=0 (Pulsado), salta a play_RE
    RJMP play_RE
    SBIS PIND, 2        ; Si PD2=0 (Pulsado), salta a play_MI
    RJMP play_MI
    SBIS PIND, 3        ; Si PD3=0 (Pulsado), salta a play_FA
    RJMP play_FA

    ; Si ningún botón está pulsado, apagar el sonido
    RCALL FrecOFF
    RJMP loop

play_DO:
    LDI R16, 118
    RJMP emitir
play_RE:
    LDI R16, 105
    RJMP emitir
play_MI:
    LDI R16, 94
    RJMP emitir
play_FA:
    LDI R16, 88
emitir:
    OUT OCR0A, R16      ; Cargar la frecuencia al Timer 0
    RCALL FrecON        ; Activar salida
    RJMP loop

; --- Configuraciones ---
cfg_ports:
    LDI R16, 0x0F
    LDI R17, 0xF0
    OUT PORTD, R16      ; Pull-ups en PD0-PD3
    OUT DDRD, R17       ; PD4-PD7 salidas, PD0-PD3 entradas
    RET

cfg_timer0:
    LDI R16, (1<<WGM01) ; Modo CTC (WGM01=1), Salida desconectada (COM0A0=0)
    OUT TCCR0A, R16
    LDI R16, (1<<CS02)  ; Prescaler 256
    OUT TCCR0B, R16
    RET

; --- Control del Zumbador ---
FrecON:
    IN R16, TCCR0A
    ORI R16, (1<<COM0A0) ; Modo Toggle: Oscila OC0A (PD6) al coincidir [cite: 6124-6127]
    OUT TCCR0A, R16
    RET

FrecOFF:
    IN R16, TCCR0A
    ANDI R16, ~(1<<COM0A0) ; Desconecta el Timer de PD6 [cite: 6142-6147]
    OUT TCCR0A, R16
    CBI PORTD, 6         ; Pone PD6 a 0V para no quemar el zumbador con voltaje continuo
    RET
