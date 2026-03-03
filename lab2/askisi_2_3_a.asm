.include "m328PBdef.inc"      ;ATmega328P microcontroller definitions

.def unfinished_job = r16
.def new_unfinished_job = r17
    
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
    ser r24
    out DDRB, r24 
    
    clr unfinished_job
    clr new_unfinished_job
    
    
main:
    ldi r28, LOW(4000)
    ldi r29, HIGH(4000) 
    
sec_4:
    ldi r24, LOW(16)
    ldi r25, HIGH(16)
    rcall waitxm
    
    cp new_unfinished_job, unfinished_job
    brne redo_fucking_job
    
natural_flow_4s:
    sbiw r28, 1
    brne sec_4
    rjmp finished_job

redo_fucking_job:
    inc unfinished_job
    cpi unfinished_job, 1
    breq main
    
loading_values:
    ldi r20, 160
    
    ser r24
    out PORTB, r24
    
sec_500ms:
    ldi r24, LOW(50)
    ldi r25, HIGH(50)
    rcall waitxm
    
    cp new_unfinished_job, unfinished_job
    brne redo_fucking_job
    
natural_flow_500ms:
    dec r20
    brne sec_500ms
    
    ldi r24, 1
    out PORTB, r24
    rjmp main
    
finished_job:
    clr r24
    out PORTB, r24
    clr unfinished_job
    clr new_unfinished_job
    rjmp main
    
    
 
ISR1:
    in r10, SREG     ;Save SREG
    push r10
    push r24
    push r25
  
    
   ldi r24, LOW(80)
   ldi r25, HIGH(80)
   rcall waitxm
   
   sbic EIFR, INTF1          ;If switch bouncing has occured
   sbi EIFR, INTF1           ;Set INTF1 and clear pending interrupt
   
   inc new_unfinished_job
   
   ldi r24, 1
   out PORTB, r24
   
   pop r25
   pop r24
   pop r10
   out SREG, r10
   
   reti
   
   
;---------------------------- Wait x ms ----------------------------------------
;                                                                              |
;                                                                              |
 waitxm:	     ;							       |
    sbiw r24,1       ; 2 cycle						       |
                     ;                                                         |
loopx:               ;							       |
    rcall wait996u   ; 996 cycles                                              |
    sbiw r24,1       ; 2 cycles                                                |
    brne loopx       ; 2 or 1 cyles                                            |
                     ;                                                         |
                     ;                                                         |
    rcall wait990u   ;                                                         |
                     ;                                                         |
    ret              ;                                                         |
                     ;                                                         |
                     ;                                                         |
wait7:               ;                                                         |
    nop              ; 1 cycle                                                 |
    nop              ; 1 cycle                                                 |
    nop              ; 1 cycle                                                 |
    ret              ; 4 cycles                                                |
                     ;                                                         |
                     ;                                                         |
                     ;                                                         |
wait996u:            ;                                                         |
    ldi r26,76       ; 1 cycle                                                 |
                     ;                                                         |
loop996u:            ;                                                         |
    rcall wait7      ; 3+4 = 7 cycles                                          |
    dec r26          ; 1 cycle                                                 |
    brne loop996u    ; 2 or 1 cycles                                           |
                     ;                                                         |
    nop              ; 1 cycle                                                 |
    ret              ; 4 cycles                                                |
                     ;                                                         |
		     ;                                                         |
		     ;                                                         |
wait4:		     ;                                                         |
    ret              ; 4 cycles                                                |
		     ;                                                         |
wait990u:            ;                                                         |
    ldi r26,98       ; 1 cycle		                                       |
                     ;                                                         |
loop990u:            ;                                                         |
    rcall wait4      ; 3+4 = 7 cycles                                          |
    dec r26          ; 1 cycle                                                 |
    brne loop990u    ; 2 or 1 cycles                                           |
                     ;                                                         |
    nop              ; 1 cycle                                                 |
    nop              ; 1 cycle                                                 |
    nop              ; 1 cycle                                                 |
    ret              ; 4 cycles                                                |
;-------------------------------------------------------------------------------    