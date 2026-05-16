.include "ATMEGA328p.inc"

; --- VECTORES DE INTERRUPCIÓN ---
.text
.org 0x0000
    JMP RESET       ; Vector de Reset
    
.org 0x0004         ; 1 * 0x04 (Vector INT0) [cite: 3681-3689]
    JMP INT_EXT0    ; Cambio de sentido (PD2)
    
.org 0x0008         ; 2 * 0x04 (Vector INT1) [cite: 3574-3575]
    JMP INT_EXT1    ; Marcha / Paro (PD3)

; --- INICIO DEL PROGRAMA ---
.org 0x0100
RESET:
    RCALL cfg_ports ; Configurar puertos E/S
    RCALL cfg_ints  ; Configurar Interrupciones
    RCALL cfg_adc   ; Configurar ADC en modo Free Running

    LDI R20, 0      ; R20: Registro de estado (Bit 0 = Marcha, Bit 1 = Sentido)
    LDI R22, 0      ; R22: Índice de la tabla del motor (0 a 7)
    SEI             ; Habilitar interrupciones globales [cite: 3695]

loop:
    ; --- 1. LECTURA DEL ADC Y ACTUALIZACIÓN DE LEDs ---
    LDS R16, ADCH   ; Leer los 8 bits MSB de la conversión [cite: 3908-3909]
    MOV R18, R16    ; Guardar una copia para calcular la velocidad luego
    
    ; Desplazar para que los 4 MSB (bits 7 a 4) caigan en las posiciones PB5 a PB2
    LSR R16         ; [cite: 3910]
    LSR R16         ; [cite: 3912]
    ANDI R16, 0x3C  ; Máscara (00111100) para limpiar el resto de bits

    ; Combinar con el estado de marcha/sentido (PB0 y PB1)
    MOV R17, R20
    ANDI R17, 0x03  ; Quedarnos solo con el bit 0 y 1 del registro de estado
    OR R16, R17     ; Unir ADC + Estado
    OUT PORTB, R16  ; Actualizar todos los LEDs a la vez [cite: 3914]

    ; --- 2. CONTROL DE MOTOR ---
    SBRS R20, 0     ; ¿Bit de marcha está a 1? [cite: 6764]
    RJMP loop       ; Si está a 0 (parado), saltar al inicio del loop sin mover el motor

    ; Cargar paso desde la tabla [cite: 6418-6425]
    LDI ZH, hi8(tabla)
    LDI ZL, lo8(tabla)
    ADD ZL, R22
    CLR R17
    ADC ZH, R17     ; Propagar acarreo
    LPM R16, Z      ; Leer valor de la memoria Flash [cite: 6742]
    OUT PORTC, R16  ; Escribir al motor [cite: 6426-6428]

    ; --- 3. VELOCIDAD PROPORCIONAL ---
    ; Extraemos un valor de 0 a 15 a partir de la copia del ADC (R18)
    SWAP R18
    ANDI R18, 0x0F
    LDI R19, 16
    SUB R19, R18    ; R19 = 16 - valor. (Mayor valor ADC = menos retardo = más velocidad)

delay_loop:
    RCALL delay_ms  ; Llamar al retardo base de 2ms
    DEC R19         ; Decrementar el contador proporcional [cite: 6749]
    BRNE delay_loop ; Iterar hasta alcanzar la velocidad calculada [cite: 6760]

    ; --- 4. ACTUALIZAR ÍNDICE DE PASO ---
    SBRC R20, 1     ; Revisar el bit de sentido [cite: 6764]
    RJMP antihorario
horario:
    INC R22         ; Sentido horario [cite: 6749]
    RJMP check_limit
antihorario:
    DEC R22         ; Sentido antihorario [cite: 6749]
check_limit:
    ANDI R22, 0x07  ; Mantener el índice acotado entre 0 y 7 (0x07 = 00000111)
    RJMP loop       ; [cite: 6760]

; --- RUTINAS DE INTERRUPCIÓN ---
; Se guardan SREG y registros modificados para evitar fallos [cite: 3574-3583]
INT_EXT0:           ; Cambio de sentido (PD2)
    PUSH R16
    IN R16, SREG
    PUSH R16
    
    LDI R16, 2
    EOR R20, R16    ; Alternar el bit 1 de R20 (Sentido) [cite: 6753]
    
    POP R16
    OUT SREG, R16
    POP R16
    RETI            ; [cite: 6760]

INT_EXT1:           ; Marcha / Parada (PD3)
    PUSH R16
    IN R16, SREG
    PUSH R16
    
    LDI R16, 1
    EOR R20, R16    ; Alternar el bit 0 de R20 (Marcha) [cite: 6753]
    
    POP R16
    OUT SREG, R16
    POP R16
    RETI            ; [cite: 6760]

; --- SUBRUTINAS DE CONFIGURACIÓN ---
cfg_ports:
    LDI R16, 0x3F   ; PB0-PB5 salidas (LEDs)
    OUT DDRB, R16   ; [cite: 5006-5011]
    
    LDI R16, 0xF0   ; PD4-PD7 salidas, PD2-PD3 entradas
    OUT DDRD, R16   ; [cite: 5014-5028]
    LDI R16, 0x0C   ; Activar Pull-ups en PD2 y PD3
    OUT PORTD, R16  ; [cite: 5014-5028]
    
    LDI R16, 0x2F   ; PC0-PC3 salidas (motor), PC5 salida a 0V [cite: 6442]
    OUT DDRC, R16
    LDI R16, 0x00   ; Poner las bobinas y PC5 a nivel bajo (0V)
    OUT PORTC, R16
    RET             ; [cite: 6760]

cfg_ints:
    LDI R16, 0x0A   ; Flanco de bajada para INT0 e INT1 [cite: 5190-5204]
    STS EICRA, R16
    LDI R16, 0x03   ; Habilitar máscaras de INT0 e INT1 [cite: 5205-5220]
    OUT EIMSK, R16
    RET             ; [cite: 6760]

cfg_adc:
    ; REFS0=1 (AVcc), ADLAR=1 (Left Adjust), MUX=4 (ADC4) [cite: 3846-3855]
    LDI R16, (1<<REFS0) | (1<<ADLAR) | 4
    STS ADMUX, R16
    
    ; ADEN=1, ADSC=1, ADATE=1 (Free Running), ADPS=7 (Prescaler 128) [cite: 3856-3870]
    LDI R16, (1<<ADEN) | (1<<ADSC) | (1<<ADATE) | 7
    STS ADCSRA, R16
    
    LDI R16, 0x10   ; Deshabilitar buffer digital en PC4 [cite: 3871-3874]
    STS DIDR0, R16
    RET             ; [cite: 6760]

; --- RETARDO BASE (aprox 2ms a 16MHz) ---
delay_ms:
    PUSH R23        ; [cite: 5045-5084]
    PUSH R24
    LDI R24, 40
l2: LDI R23, 250
l1: DEC R23
    BRNE l1
    DEC R24
    BRNE l2
    POP R24
    POP R23
    RET             ; [cite: 6760]

; --- TABLA DE DATOS MOTOR ---
tabla:
    .byte 0x1, 0x3, 0x2, 0x6, 0x4, 0xC, 0x8, 0x9 ; [cite: 6432-6434]

