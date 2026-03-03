.include "m328PBdef.inc"

.def F0=r16
.def F1=r17
.def A=r18
.def B=r19
.def C=r20
.def D=r21
.def cntr=r22
.def temp1=r23
.def temp2=r24


main:
    ldi cntr,0x07
    ldi A,0x55
    ldi B,0x43
    ldi C,0x22
    ldi D,0x02
loop1:
    dec cntr
    cpi cntr,0
    breq end1
    mov temp1,A 
    mov temp2,B ; 
    com temp1    ;A'
    com temp2    ;B'
    mov F0,temp1    ;F0=A'
    and F0,temp2    ;F0=A'B'
    mov temp1,D        ;temp1=D 
    and temp1,temp2 ;temp1=DB'
    or F0,temp1    ;F0=(A'B' + DB') = (A'B' + B'D)
    com F0        ;F0=(A'B' + B'D)'
    mov temp1,A ;F1
    mov temp2,C
    mov F1,temp1    ;F1=A
    or F1,temp2        ;F1=A+C
    mov temp1,B
    mov temp2,D
    com temp2
    or temp2,temp1  ;B+D'
    and F1,temp2    ;F1=(A+C)*(B+D')
    ldi temp1,0x02 ; Increase values 
    add A,temp1
    inc temp1
    add B,temp1
    inc temp1
    add C,temp1
    inc temp1
    add D,temp1
    rjmp loop1
end1:
    ret


