.include "m328PBdef.inc"     ;ATmega328P microcontroller definitions
    

    .org 0x0
    rjmp reset
    
reset:
    ;Init Stack Pointer
    ldi r24, LOW(RAMEND)
    out SPL, r24
    ldi r24, HIGH(RAMEND)
    out SPH, r24
    
    ;Init PD0, PD1, PD2 and PD3 as input
    ldi r24, 240
    out DDRD, r24
    ldi r24, 15              ;Activate pull-up resistors
    out PORTD, r24
    ;Init PB1 as output
    sbi DDRB, 1
    
    
main:
    sbis PIND, 0
    rjmp PD0
    
    sbis PIND, 1
    rjmp PD1
    
    sbis PIND, 2
    rjmp PD2
    
    sbis PIND, 3
    rjmp PD3
    
    rjmp main
    
PD0:
    ldi r24, 0x3E
    sts ICR1H, r24
    ldi r24, 0x7F
    sts ICR1L, r24
    
    ldi r24, 0x1F
    sts OCR1AH, r24
    ldi r24, 0x40
    sts OCR1AL, R24
    
    call set_TMR1A

loop0:
    sbic PIND, 0
    rjmp stop_TMR1A
    
    rjmp loop0
    
PD1:
    ldi r24, 0x1F
    sts ICR1H, r24
    ldi r24, 0x3F
    sts ICR1L, r24
    
    ldi r24, 0x0F
    sts OCR1AH, r24
    ldi r24, 0xA0
    sts OCR1AL, r24
    
    call set_TMR1A
    
loop1:
    sbic PIND, 1
    rjmp stop_TMR1A
    
    rjmp loop1
    
PD2:
    ldi r24, 0x0F
    sts ICR1H, r24
    ldi r24, 0x9F
    sts ICR1L, r24
    
    ldi r24, 0x07
    sts OCR1AH, r24
    ldi r24, 0xD0
    sts OCR1AL, r24
    
    call set_TMR1A
    
loop2:
    sbic PIND, 2
    rjmp stop_TMR1A
    
    rjmp loop2
    
PD3:
    ldi r24, 0x07
    sts ICR1H, r24
    ldi r24, 0xCF
    sts ICR1L, r24
    
    ldi r24, 0x03
    sts OCR1AH, r24
    ldi r24, 0xE8
    sts OCR1AL, r24
    
    call set_TMR1A 
    
loop3:
    sbic PIND, 3
    rjmp stop_TMR1A
    
    rjmp loop3

;Set TMR1A in fast PWM and TOP=ICR1 with non-inverted output
;Prescale = 8
set_TMR1A:
    ldi r24, (1 << WGM11) | (1 << COM1A1)
    sts TCCR1A, r24
    ldi r24, (1 << WGM13) | (1 << WGM12) | (1 << CS10)
    sts TCCR1B, r24
    ret
    
    
;Stop TMRIA
stop_TMR1A:
     ldi r24, 0
    sts OCR1AH, r24
    sts OCR1AL, r24
    sts ICR1H, r24
    sts ICR1L, r24
    sts TCNT1H, r24
    sts TCNT1L, r24
    ldi r24, (0 << COM1A0)
    sts TCCR1A, r24
    ldi r24, (0 << CS12) | (0 << CS11) | (0 << CS11)
    sts TCCR1B, r24
   
    rjmp main
    