.include "ATMEGA328p.inc"

; --- MEMORIA DE PROGRAMA ---
.text
.org 0x0000
    JMP main            ; Vector de Reset

.org 0x0100
main:
    RCALL cfg_ports     ; Configurar entradas y salidas

ini:
    LDI ZH, hi8(tabla)  ; Inicializar puntero Z al principio de la tabla
    LDI ZL, lo8(tabla)
    LDI R18, 8          ; Contador para los 8 pasos de la tabla

buc:
    LPM R17, Z+         ; Carga el valor de la tabla en R17 e incrementa Z
    OUT PORTC, R17      ; Saca el valor por el Puerto C (bobinas del motor)
    
    LDI R16, 2          ; Configurar 2 milisegundos para el retardo
    RCALL delay_ms      ; Llamada a la rutina de espera
    
    DEC R18             ; Decrementar contador de pasos
    BRNE buc            ; Si no ha terminado la tabla, sigue al siguiente paso
    RJMP ini            ; Al terminar la tabla, vuelve a empezar (giro indefinido)

; --- CONFIGURACIÓN DE PUERTOS ---
; Basado en el estándar del documento Dispositivos E/S
cfg_ports:
    ; Puerto B: PB0-PB5 salidas (LEDs), PB6-PB7 entradas
    LDI R16, 0x00
    LDI R17, 0x3F       ; 00111111
    OUT PORTB, R16
    OUT DDRB, R17
    
    ; Puerto D: PD0-PD3 entradas (Pulsadores con pull-up), PD4-PD7 salidas a 0
    LDI R16, 0x0F       ; Activa Pull-ups
    LDI R17, 0xF0       ; Direcciones
    OUT PORTD, R16
    OUT DDRD, R17
    
    ; Puerto C: PC0-PC3 salidas (Motor), PC4-PC6 entradas (o salidas a 0)
    LDI R16, 0x00
    LDI R17, 0x0F       ; 00001111 (PC0-PC3 como salidas)
    OUT PORTC, R16
    OUT DDRC, R17
    RET

; --- RUTINA DE RETARDO (delay_ms) ---
; Genera un retardo de R16 milisegundos
.equ cnt1, 25
.equ cnt2, 212

delay_ms:
    PUSH R16
    PUSH R23
    PUSH R24
loop_ms3:
    LDI R24, cnt1
loop_ms2:
    LDI R23, cnt2
loop_ms1:
    DEC R23
    BRNE loop_ms1
    DEC R24
    BRNE loop_ms2
    DEC R16
    BRNE loop_ms3
    POP R24
    POP R23
    POP R16
    RET

; --- TABLA DE DATOS (Medios Pasos) ---
tabla:
    .byte 0x1, 0x3, 0x2, 0x6, 0x4, 0xC, 0x8, 0x9
