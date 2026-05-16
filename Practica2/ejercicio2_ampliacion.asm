
.include "ATMEGA328p.inc"

.text
.org 0x0000
    JMP main

.org 0x0100
main:
    RCALL cfg_ports

seq_up_init:
    LDI R17, 0x01       ; Iniciar en LED 0

seq_up:
    RCALL wait_and_check ; Rutina que gestiona la espera y los pulsadores
    LSL R17
    CPI R17, 0x40
    BREQ seq_down_init
    RJMP seq_up

seq_down_init:
    LDI R17, 0x10       ; Iniciar bajada en LED 4

seq_down:
    RCALL wait_and_check
    LSR R17
    CPI R17, 0x01
    BREQ seq_up_init
    RJMP seq_down

; --- Configuración de Puertos ---
cfg_ports:
    LDI R16, 0x00
    LDI R19, 0x3F
    OUT PORTB, R16
    OUT DDRB, R19
    LDI R16, 0x0F
    LDI R19, 0xF0
    OUT PORTD, R16
    OUT DDRD, R19
    RET

; --- Rutina de control inteligente de retardo y botones ---
wait_and_check:
    CLR R18             ; Contador de ciclos de 10ms

w_loop:
    RCALL delay_10ms

    ; --- Prioridad 1: PD0 (Apagar y Resetear) ---
    SBIC PIND, 0
    RJMP check_pd1
    CLR R16
    OUT PORTB, R16      ; Apagar todos los LEDs
wait_pd0:
    SBIS PIND, 0
    RJMP wait_pd0       ; Esperar a que suelte PD0
    POP R16             ; Extraer 2 bytes de la pila (dirección de retorno de RCALL)
    POP R16             ; Esto evita desbordar la pila al no hacer RET
    RJMP seq_up_init    ; Saltar al inicio forzosamente

check_pd1:
    ; --- Prioridad 2: PD1 (Complementar y Congelar) ---
    SBIC PIND, 1
    RJMP check_pd2
    MOV R16, R17
    COM R16
    ANDI R16, 0x3F      ; Asegurar solo 6 LEDs
    OUT PORTB, R16
    RJMP w_loop         ; Repite el bucle sin incrementar R18 (congela el tiempo)

check_pd2:
    ; --- Prioridad 3: PD2 (Congelar) ---
    OUT PORTB, R17      ; Estado normal de la secuencia
    SBIC PIND, 2
    RJMP advance_timer
    RJMP w_loop         ; Congela el tiempo al no incrementar R18

advance_timer:
    ; --- Prioridad 4: PD3 (Aumentar velocidad / Contar tiempo) ---
    INC R18
    LDI R19, 40         ; Límite por defecto: 40 x 10ms = 400ms
    
    SBIS PIND, 3        ; Si PD3 está pulsado (0)...
    LDI R19, 20         ; ...el límite baja a 20 x 10ms = 200ms (doble velocidad)

    CP R18, R19         ; ¿Llegamos al tiempo objetivo?
    BRNE w_loop         ; Si no, iterar otra vez
    RET                 ; Si sí, terminar espera

; --- Retardo base de ~10ms (16MHz) ---
delay_10ms:
    LDI R21, 208
dl1: LDI R22, 250
dl2: DEC R22
    BRNE dl2
    DEC R21
    BRNE dl1
    RET
