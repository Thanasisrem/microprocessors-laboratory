.include "m328PBdef.inc"      ;ATmega328P microcontroller definitions

    
.equ FOSC_MHZ=16              ;Microcontroller operating frequency in MHz
.equ DEL_ms=600               ;Delay in ms (valid number from 1 to 4095)
.equ DEL_mss=2000
.equ DEL_NU=FOSC_MHZ*DEL_ms   ;delay_ms routine: (1000*DEL_NU+6) cycles
.equ DEL_NUU=FOSC_MHZ*DEL_mss
.def counter=r16              ;Counts the number of PINB(0-5) that are low (0)
.def temp=r27                 ;Temporary register  
    
    .org 0x0
    rjmp reset
    .org 0x2 
    rjmp ISR0
    
reset:
    ;Init Stack Pointer
    ldi r24, LOW(RAMEND)
    out SPL, r24
    ldi r24, HIGH(RAMEND)
    out SPH, r24
    
    ;Interrupt on rising edge of INT0 pin
    ldi r24, (0 << ISC01) | (1 << ISC00)
    sts EICRA, r24
    
    ;Enable the INT0 interrupt (PD2)
    ldi r24, (1 << INT0)
    out EIMSK, r24
    
    sei                       ;Sets the Global Interrupt Flag
    
    ;Init PORTC as output
    ser r26
    out DDRC, r26
    
    ;Set PINB(0-5) to input
    clr r26
    out DDRB, r26
    ldi r26, 63               ;Activate pull-up resistors
    out PORTB, r26            ;
    

    
loop1:
    clr r26
loop2:
    out PORTC, r26
    
    ldi r24, low(DEL_NU)      ;
    ldi r25, high(DEL_NU)     ;Set delay (number of cycles)
    rcall delay_ms            ;
    
    inc r26
    
    cpi r26, 32               ;Compare r26 with 32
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

delay_mss:
    
;Total delay of next 4 instruction group = 1+(249*4-1) = 996 cycles
    ldi r23, 249              ; 1 cycle
loop_innn:
    dec r23                   ; 1 cycle
    nop                       ; 1 cycle
    brne loop_innn            ; 1 or 2 cycles
    
    sbiw r24,1                ; 2 cycles
    brne delay_mss            ; 1 or 2 cycles
    
    ret                       ; 4 cycles
    
ISR0: 
    push r24                  ;Save r24
    push r25                  ;Save r25
    ldi r24, low(DEL_NU)
    ldi r25, high(DEL_NU)
    in r17, SREG              ;Save SREG
    push r17                  ;
 
    clr counter               ;All PINB(0-5) are high
    
    in r20, PINB
    ldi r19, 6
    
;Count the number of PINB(0-5) that are 0
 lord:
    ror r20                   ;Send bit 0 to carry flag
    in r15, SREG
    sbrs r15, 0               ;Skip if carry flag is 0
    inc counter               ;
    dec r19
    brne lord
    
    ldi temp,0                ;
    cpi counter,0             ;If counter = 0 then display PORTC(0-5): 000000
    breq display              ;
    
    ldi temp,1                ;
    cpi counter,1             ;If counter = 1 then display PORTC(0-5): 000001
    breq display              ;
    
    ldi temp,3                ;
    cpi counter,2             ;If counter = 2 then display PORTC(0-5): 000011
    breq display              ;
    
    ldi temp,7                ;
    cpi counter,3             ;If counter = 3 then display PORTC(0-5): 000111
    breq display              ;
    
    ldi temp,15               ;
    cpi counter,4             ;If counter = 4 then display PORTC(0-5): 001111
    breq display              ;
    
    ldi temp,31               ;
    cpi counter,5             ;If counter = 5 then display PORTC(0-5): 011111
    breq display              ;
    
    ldi temp,63               ;If counter = 6 then display PORTC(0-6); 111111

 display:   
    out PORTC, temp
    ldi r17, 255
delay_loop:
    rcall delay_mss
    pop r17                   ;
    out SREG, r17             ;Restore SREG
    POP r24
    POP r25
    reti



    
    
    
    
