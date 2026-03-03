.include "m328PBdef.inc"     ;ATmega328P microcontroller definitions
    

    .org 0x0
    rjmp reset
    
reset:
    ;Init Stack Pointer
    ldi r24, LOW(RAMEND)
    out SPL, r24
    ldi r24, HIGH(RAMEND)
    out SPH, r24
    
    ;Init PD1 and PD2 as input
    cbi DDRD, 1
    cbi DDRD, 2
    sbi PORTD, 1             ;Activate pull-up resistors
    sbi PORTD, 2             ;
    
    ;Init PB1 as output
    sbi DDRB, 1
    ldi r24, 0xff
    out DDRB, r24
    clr r24
    out PORTB, r24
    
    ;Set min index --> 2% duty-cycle
    ldi xh, HIGH(Table*2)
    ldi xl, LOW(Table*2)
    
    ;Set max_index --> 98% duty-cycle
    ldi yh, HIGH(Table*2)
    ldi yl, LOW(Table*2)
    adiw yl, 12    

    ;Set index --> 50% duty-cycle
    ldi zh, HIGH(Table*2)
    ldi zl, LOW(Table*2)
    adiw zl, 6
    lpm
    sts OCR1AL, r0
    
    ;Set TMR1A in fast PWM 8 bit mode with non-inverted output
    ;Prescale = 8
    ldi r24, (1 << WGM10) | (1 << COM1A1)
    sts TCCR1A, r24
    ldi r24, (1 << WGM12) | (1 << CS11)
    sts TCCR1B, r24
    
    
    
main:
    sbis PIND, 1
    rjmp increase_duty_cycle
    
    sbis PIND, 2
    rjmp decrease_duty_cycle
    
    rjmp main
    
increase_duty_cycle:
    cp zl, yl                     ;If duty-cycle is 98% --> rjmp main
    breq main                     ; 
    
    adiw zl, 1                    ;Else increase duty-cycle by 8% 
    lpm                           ;
    sts OCR1AL, r0                ;
    
    ldi r24, 0x40                 ;Delay of 8000*1000 cycles
    ldi r25, 0x1f                 ;
delay_loop1:                      ;It means delay 500ms to prevent
    rcall wait1m                  ;switch bouncing
    sbiw r24, 1                   ;
    brne delay_loop1              ;
    
    rjmp main
    
decrease_duty_cycle:
    cp zl, xl                     ;If duty-cycle is 2% --> rjmp main
    breq main                     ;
    
    sbiw zl, 1                    ;Else decrease duty-cycle by 8%
    lpm                           ;
    sts OCR1AL, r0                ;
    
    ldi r24, 0x40                 ;Delay of 8000*1000 cycles
    ldi r25, 0x1f                 ;
delay_loop2:                      ;It means delay 500ms to prevent
    rcall wait1m                  ;switch bouncing
    sbiw r24, 1                   ;
    brne delay_loop2              ;
    
    rjmp main
    
       
;Dealy of 1000 cycles
wait4_new:
    ret                       ; 4 cycles
    
wait1m:
    ldi r21, 99               ; 1 cycle
    
loop:
    rcall wait4_new              ; 3+4=7 cycles
    dec r21                   ; 1 cycle
    brne loop                 ; 1 or 2 cycles
    
    nop                       ; 1 cycle 
    nop                       ; 1 cycle
    nop                       ; 1 cycle
    ret                       ; 4 cycles    
    
    
    

Table:
    .dw 0x1A05, 0x4232, 0x6B57, 0x9680
    .dw 0xBDA9, 0xE6D1, 0x00FA



