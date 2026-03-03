.include "m328PBdef.inc"      ;ATmega328P microcontroller definitions

    
.equ FOSC_MHZ=16              ;Microcontroller operating frequency in MHz
.equ DEL_ms=500               ;Delay in ms (valid number from 1 to 4095)
.equ DEL_NU=FOSC_MHZ*DEL_ms   ;delay_ms routine: (1000*DEL_NU+6) cycles
.def counter=r16              ;Counts INT1 interrupts occured
    
    .org 0x0
    rjmp reset
    .org 0x4 
    rjmp ISR1
    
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
    ser r26
    out DDRB, r26
    
    ;Init PORTC as output
    out DDRC, r26
    
    ;Set PIND7 to input
    cbi DDRD, PIND7
    sbi PORTD, PIND7          ;Activate pull-up resistor 
    
    clr counter
    out PORTC, counter        ;No interrupt INT1 has occured yet

    
loop1:
    clr r26
loop2:
    out PORTB, r26
    
    ldi r24, low(DEL_NU)      ;
    ldi r25, high(DEL_NU)     ;Set delay (number of cycles)
    rcall delay_ms            ;
    
    inc r26
    
    cpi r26, 16               ;Compare r26 with 16
    breq loop1                ;
    rjmp loop2                ;
    
;Delay of 1000*F1+6 cycles (almost equal to 1000*F1 cycels)
delay_ms:
    
;Total delay of next 4 instruction group = 1+(249*4-1) = 996 cycles
    ldi r23, 249              ; 1 cycle
loop_inn:
    dec r23                   ; 1 cycle
    nop                       ; 1 cycle
    brne loop_inn             ; 1 or 2 cycles
    
    sbiw r24,1                ; 2 cycles
    brne delay_ms             ; 1 or 2 cycles
    
    ret                       ; 4 cycles
    
 
ISR1:                 
    in r17, SREG              ;Save SREG
    push r17                  ;
    
    ldi r20, 5                ;
delay_loop:                   ;Delay of 5 ms
    rcall wait1m              ;
    dec r20                   ;
    brne delay_loop           ;
    
    sbic EIFR, INTF1          ;If switch bouncing has occured
    sbi EIFR, INTF1           ;Set INTF1 and clear pending interrupt
    
    sbis PIND, PIND7          ;Skip if PIND7 is high (1)
    rjmp return_from_interrupt
   
    
    inc counter
    cpi counter, 32           ;Compare counter with 31
    in r14, SREG
    sbrc r14, 1              ;Skip if bit Z in SREG is low (0)
    clr counter               
    out PORTC, counter
   
return_from_interrupt:
    pop r17                   ;
    out SREG, r17             ;Restore SREG
    
    reti            
    
    
;Dealy of 1ms
wait4:
    ret                       ; 4 cycles
    
wait1m:
    ldi r21, 99               ; 1 cycle
    
loop:
    rcall wait4               ; 3+4=7 cycles
    dec r21                   ; 1 cycle
    brne loop                 ; 1 or 2 cycles
    
    nop                       ; 1 cycle 
    nop                       ; 1 cycle
    nop                       ; 1 cycle
    ret                       ; 4 cycles


