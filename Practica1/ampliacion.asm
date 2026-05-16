.include "ATMEGA328p.inc"

.text
.org 0x0000
    JMP main

.org 0x0100
main:
    RCALL cfg_ports

loop:
    IN R17, PIND
    COM R17
    ANDI R17, 0x0F

    CLR R18
    MOV R16, R17

    SBRC R16, 0
    INC R18
    SBRC R16, 1
    INC R18
    SBRC R16, 2
    INC R18
    SBRC R16, 3
    INC R18

    CPI R18, 0
    BRNE check_led4
    ORI R17, 0x20

check_led4:
    CPI R18, 2
    BRCS output_leds
    ORI R17, 0x10

output_leds:
    OUT PORTB, R17
    RJMP loop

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
