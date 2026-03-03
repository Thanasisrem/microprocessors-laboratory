main:
    rcall waitxm     ; 3 cycles
    rjmp main
    
waitxm:
    ldi r24,0x01     ; 1 cycle
    ldi r25,0x00     ; 1 cycle
    sbiw r24,1       ; 2 cycle
    brne wait991u    ; 2 or 1 cycles
loopx:
    rcall wait996u   ; 996 cycles
    sbiw r24,1       ; 2 cycles
    brne loopx       ; 2 or 1 cyles
    
    
    rcall wait989u   ; 990 cycles
    
    ret              ; 4 cycles
    
    
wait7:
    nop              ; 1 cycle
    nop              ; 1 cycle
    nop              ; 1 cycle
    ret              ; 4 cycles
    
    
    
wait996u:
    ldi r26,76     ; 1 cycle
    
loop996u:
    rcall wait7      ; 3+7 = 10 cycles
    dec r26          ; 1 cycle
    brne loop996u    ; 2 or 1 cycles
    
    nop              ; 1 cycle
    ret              ; 4 cycles
  
    
    
wait4_1:
    ret              ; 4 cycles
    
wait989u:
    ldi r26,98       ; 1 cycle
    
loop989u:
    rcall wait4_1      ; 3+4 = 7 cycles
    dec r26          ; 1 cycle
    brne loop989u    ; 2 or 1 cycles
    
    nop              ; 1 cycle
    nop              ; 1 cycle
    nop              ; 1 cycle
    ret              ; 4 cycles


wait4_2:
    ret              ; 4 cycles
    
wait991u:
    ldi r26,98       ; 1 cycle
    
loop991u:
    rcall wait4_2
    dec r26
    brne loop991u
    
    nop
    nop
    nop
    nop
    nop
    jmp main
    