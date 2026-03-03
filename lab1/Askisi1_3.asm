.include "m328PBdef.inc"

reset:
    ldi r24,low(RAMEND)
    out SPL,r24
    ldi r24,high(RAMEND)
    out SPH,r24
    clr r24

    clr r20
    ser r20
    out DDRD,r20

main:

    ldi r23,0x80
loopR2L:
    set
    out PORTD,r23
    ;ldi r24,0
    rcall wait_500_msec
    cpi r23,0x01
    breq DirChange
    lsr r23
    rjmp loopR2L
DirChange:
    ;rcall wait_500_msec ; 1,5sec on left edge (LSB)
    rcall wait_500_msec
    rcall wait_500_msec
    ldi r23,2
loopL2R:
    clt
    out PORTD,r23
    ;ldi r24,0
    rcall wait_500_msec
    cpi r23,0x80
    breq DirChange2
    lsl r23
    brne loopL2R
dirChange2:
    rcall wait_500_msec
    rcall wait_500_msec
    lsr r23
    rjmp loopR2L




wait4:
    ret; wait 4us

wait_500_msec:
    ldi r25,0x01 ; 1 cycle
    ldi r24,0xf4 ; 1 cycle
loopx:
    ldi r26,99  ;1cycle

loop1:
    rcall wait4    ;7cycles
    dec r26    ;1cycle
    brne loop1    ;1-2cycle 
    nop
    nop
    nop
    nop
    nop
    nop
    sbiw r24,1    ;2cycle
    brne loopx    ;1-2cycle
    ret
end:


