
.include "ATMEGA328p.inc"


.text
.org 0x0000
    
	JMP main            ; Vector de reset


.org 0x0100             ; Inicio del programa

main:
    
	RCALL cfg_ports     ; Configuracion de puertos


seq_up_init:
    
	LDI R17, 0x01       ; Empezar encendiendo el LED 0 (PB0)


seq_up:
    
	OUT PORTB, R17      ; Salida a LEDs
    
	RCALL delay_400ms   ; Esperar 0.4s
    
	LSL R17             ; Desplazar a la izquierda
    
	CPI R17, 0x40       ; 
	BREQ seq_down_init  ; 
	RJMP seq_up         ; Si no, seguir desplazando a la izquierda


seq_down_init:
    
	LDI R17, 0x10       ; Empezar el retroceso desde el LED 4 (PB4)

	
seq_down:
    
	OUT PORTB, R17      ; Salida a LEDs
    
	RCALL delay_400ms   ; Esperar 0.4s
    
	LSR R17             ; Desplazar a la derecha
    
	CPI R17, 0x01       ; ¿Llegó a PB0?
    
	BREQ seq_up_init    ; Si es así, reiniciar ciclo hacia arriba
    
	RJMP seq_down	


; --- Configuracionn de Puertos ---

	cfg_ports:
    
	LDI R16, 0x00
    
	LDI R19, 0x3F       ; PB0-PB5 como salidas
    
	OUT PORTB, R16
    
	OUT DDRB, R19
    
    
	LDI R16, 0x0F       ; Pull-ups en PD0-PD3
    
	LDI R19, 0xF0       ; PD4-PD7 como salidas, PD0-PD3 como entradas
    
	OUT PORTD, R16
    
	OUT DDRD, R19
    
	RET

; 
--- Retardo de ~400ms (Asumiendo reloj 16MHz) ---
delay_400ms:
    
	LDI R21, 41
d1: 
	LDI R22, 150
d2: 
	LDI R23, 128
d3: DEC R23
    BRNE d3
    DEC R22
    BRNE d2
    DEC R21
    BRNE d1
    RET


