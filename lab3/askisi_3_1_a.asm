.include "m328PBdef.inc"      ;ATmega328P microcontroller definitions

.def unfinished_job = r16
.def new_unfinished_job = r17
.def flag = r20
    
    .org 0x0
    rjmp reset
    .org 0x4 
    rjmp ISR1
    .org 0x1A
    rjmp ISR_TIMER1_OVF
    
reset:
    ;Init Stack Pointer
    ldi r24, LOW(RAMEND)
    out SPL, r24
    ldi r24, HIGH(RAMEND)
    out SPH, r24
    
    ;Interrupt on rising edge of INT1 pin
    ldi r24, (1 << ISC11) | (1 << ISC10)
    sts EICRA, r24
    
    ;Enable the INT1 interrupt (PD3)
    ldi r24, (1 << INT1)
    out EIMSK, r24
    
    sei                       ;Sets the Global Interrupt Flag
    
   ;Init PORTB as output
    ser r24
    out DDRB, r24 
    
    ;Init PC5 as input
    cbi DDRC, 5
    sbi PORTC, 5              ;Activate pull-up resistor
    
    clr r24
    out PORTB, r24
    
    clr unfinished_job
    clr new_unfinished_job
    
main:
    sbic PINC, 5
    rjmp main
    rcall the_most_significant_decision
    rjmp main
   
    
the_most_significant_decision:
    inc new_unfinished_job
    cp new_unfinished_job, unfinished_job
    brne sec_500ms
    
    
sec_4s:
    clr flag
    ;CLK/1024 (from prescaling)
    ldi r24, (1 << CS12) | (0 << CS11) | (1 << CS10)
    sts TCCR1B, r24
    
    ;Init TCNT1
    ldi r24, HIGH(3035)       ;We are using CLK/1024 and we need to count 4s
    sts TCNT1H, r24           ;4/0.000064 = 62500 cycles are equal to 4s
    ldi r24, LOW(3035)        ;65535-62500 = 3035
    sts TCNT1L, r24           ;Init TCNT1 to 3035
    
    ;Enable overflow interrupts (from timer1)
    ldi r24, (1 << TOIE1)
    sts TIMSK1, r24
    
    ldi r24, 0x01              ;Turn-on LED B0
    out PORTB, r24             ;

    ret
    
sec_500ms:
    ser flag
    inc unfinished_job
    cpi unfinished_job, 1
    breq sec_4s
    
    ;CLK/256 (from prescaling)
    ldi r24, (1 << CS12) | (0 << CS11) | (0 << CS10)
    sts TCCR1B, r24

    ;Init TCNT1
    ldi r24, HIGH(34285)      ;We are using CLK/256 and we need to count 500ms
    sts TCNT1H, r24           ;0.5/0.000016 = 31250 cycles are equal to 0,5s
    ldi r24, LOW(34285)       ;65535-31250 = 34285
    sts TCNT1L, r24           ;Init TCNT1 to 34285

    ;Enable overflow interrupts (from timer1)
    ldi r24, (1 << TOIE1)
    sts TIMSK1, r24
    
    ser r24                    ;Turn-on all LEDs
    out PORTB, r24             ;
    
    ret
    
    
ISR1:
   rcall the_most_significant_decision
   
    reti
    
    
ISR_TIMER1_OVF:
    cpi flag, 0x00
    breq turn_off_leds
    
    ldi r24, 1
    out PORTB, r24
    rcall sec_4s
    rjmp return_from_overflow
    
turn_off_leds:
    clr unfinished_job
    clr new_unfinished_job
    clr r24
    out PORTB, r24
    
return_from_overflow:
    reti