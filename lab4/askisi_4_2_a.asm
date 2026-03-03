.include "m328PBdef.inc"      ;ATmega328P microcontroller definitions
    
.def Res1 = r2
.def Res2 = r3
.def m1L = r4
.def m1M = r5
.def m2 = r21
.def temp = r16    
.def temp_counter_low = r26
.def temp_counter_high = r27
.def gas_level = r28
.def flag = r29
    
    .org 0x0
    rjmp reset
    .org 0x02A
    rjmp ADC_Interrupt_handler
    
    
reset:
    ;Init Stack Pointer
    ldi r24, LOW(RAMEND)
    out SPL, r24
    ldi r24, HIGH(RAMEND)
    out SPH, r24
    
    ;Init PORTB as output (turning on-off leds)
    ser r24
    out DDRB, r24
    
    ;Init [LCD_PD2 : LCD_PD7] as output
    ser r24
    ;ldi r24, 63                 ; r24 = 00111111 = 63
    out DDRD, r24
    
    rcall lcd_init              ; Internal initialization of lcd
    
    ;Init PC2 as input (ADC2 analog input of ADC)
    cbi DDRC, 2 
    
    ;REFSn[1:0]=01 => select Vref=5V, MUXn[4:0]=0010 => select ADC2(pin PC2)
    ldi temp, 0b01000010
    sts ADMUX, temp
    
    ;ADEN=1 => ADC Enable, ADCS=1 => Start Conversion,
    ;ADATE=1 => ADC Auto Trigger Enable, ADIF=1 => ADC Interrupt Flag,
    ;ADIE=1 => enable adc interrupt, ADPS[2:0]= 111 => fADC=16MHz/128=125KHz
    ser temp
    sts ADCSRA, temp
    
    ;ADTSn[2:0]= 110 => Timer/Counter1 Oberflow Enable
    ldi temp, 0b00000110
    sts ADCSRB, temp
    
    ;set Timer1
    ;CLK/256 (from prescaling)
    ldi r24, (1 << CS12) | (0 << CS11) | (0 << CS10)
    sts TCCR1B, r24
    
    ;Init TCNT1
    ldi r24, HIGH(59285)       ;We are using CLK/256 and we need to count 0.1s
    sts TCNT1H, r24            ;0.1/0.000016 = 6250 cycles are equal to 0.1s
    ldi r24, LOW(59285)        ;65535-6250 = 59285
    sts TCNT1L, r24            ;Init TCNT1 to 59285
    
    ;Enable overflow interrupts (from timer1)
    ldi r24, (1 << TOIE1)
    sts TIMSK1, r24
    
    sei
    clr flag
    
main:
    cpi gas_level, 0 
    breq zero_level
    
    cpi gas_level, 1
    breq first_level
    
    cpi gas_level, 2
    breq second_level
    
    cpi gas_level, 3
    breq third_level
    
    cpi gas_level, 4
    breq fourth_level
    
    cpi gas_level, 5
    breq fifth_level
    
zero_level:
    ldi r24, 1
    out PORTB, r24
    rjmp main
    
first_level:
    ldi r24, 2
    out PORTB, r24

    ldi r24, low(64000)
    ldi r25, high(64000)
    rcall wait_usec
    
    clr r24
    out PORTB, r24
    
    ldi r24, low(64000)
    ldi r25, high(64000)
    rcall wait_usec
    
    rjmp main
    
second_level:
    ldi r24, 4
    out PORTB, r24

    ldi r24, low(64000)
    ldi r25, high(64000)
    rcall wait_usec
    
    clr r24
    out PORTB, r24
    
    ldi r24, low(64000)
    ldi r25, high(64000)
    rcall wait_usec
    
    rjmp main
    
    
third_level:
    ldi r24, 8
    out PORTB, r24

    ldi r24, low(64000)
    ldi r25, high(64000)
    rcall wait_usec
    
    clr r24
    out PORTB, r24
    
    ldi r24, low(64000)
    ldi r25, high(64000)
    rcall wait_usec
    
    rjmp main
    
fourth_level:
    ldi r24, 16
    out PORTB, r24
    
    ldi r24, low(64000)
    ldi r25, high(64000)
    rcall wait_usec
    
    clr r24
    out PORTB, r24
    
    ldi r24, low(64000)
    ldi r25, high(64000)
    rcall wait_usec
    
    rjmp main
    
fifth_level:
    ldi r24, 32
    out PORTB, r24
    
    ldi r24, low(64000)
    ldi r25, high(64000)
    rcall wait_usec
    
    clr r24
    out PORTB, r24
    
    ldi r24, low(64000)
    ldi r25, high(64000)
    rcall wait_usec
    
    rjmp main

    
    
    
    lcd_init:
    ldi r24 ,40                  ;
    ldi r25 ,0                   ;
    rcall wait_usec              ; Wait 40 msec (internal initialization of lcd)
    
    
    ldi r24 ,0x30                ; Enter 8-bit mode
    out PORTD ,r24               ; If lcd controller is in 8-bit mode
    sbi PORTD ,3                 ; nothing will change.
    cbi PORTD ,3                 ; Else if lcd controller is in 4-bit mode then
    ldi r24 ,39                  ; it will enter 8-bit mode
    ldi r25 ,0                   ;
    rcall wait_usec              ;
    
    ldi r24 ,0x30                ;
    out PORTD ,r24               ;
    sbi PORTD ,3                 ;
    cbi PORTD ,3                 ;
    ldi r24 ,39                  ;
    ldi r25 ,0                   ;
    rcall wait_usec              ;
    
    ldi r24 ,0x20                ; Change to 4-bit mode
    out PORTD ,r24               ;
    sbi PORTD ,3                 ;
    cbi PORTD ,3                 ;
    ldi r24 ,39                  ;
    ldi r25 ,0                   ;
    rcall wait_usec              ;
    
    ldi r24 ,0x28                ; Numbers of display line (N: 2-line) and
    rcall lcd_command            ; display font type (F: 5*8 dots)
    
    ldi r24 ,0x0c                ; Set display and
    rcall lcd_command            ; disappear cursor
    
    ldi r24 ,0x01                ; Clear display
    rcall lcd_command            ;
    
    ldi r24 ,low(1530)           ;
    ldi r25 ,high(1530)          ;
    rcall wait_usec              ;
    
    ldi r24 ,0x06                ;
    rcall lcd_command            ;
    
    ret
    
    write_2_nibbles:
    push r24                     ;
    in r25 ,PIND                 ;
    andi r25 ,0x0f               ;
    andi r24 ,0xf0               ;
    add r24 ,r25                 ;
    out PORTD ,r24               ;
    sbi PORTD ,3                 ;
    cbi PORTD ,3                 ;
    pop r24                      ;
    swap r24                     ;
    andi r24 ,0xf0               ;
    add r24 ,r25                 ;
    out PORTD ,r24               ;
    sbi PORTD ,3                 ;
    cbi PORTD ,3                 ;
    ret                          ;
    
lcd_data:
    sbi PORTD ,2                 ;
    rcall write_2_nibbles        ;
    
    ldi r24 ,43                  ;
    ldi r25 ,0                   ;
    rcall wait_usec              ;
    
    ret               
    
lcd_command:
    cbi PORTD ,2                 ;
    rcall write_2_nibbles        ;
     
    ldi r24 ,39                  ;
    ldi r25 ,0                   ;
    rcall wait_usec              ;
    
    ret
    
    
    
    
    ; Delay uf 10 cycles  
wait4:
    nop                          ; 1 cycle
    nop                          ; 1 cycle
    nop                          ; 1 cycle
    nop                          ; 1 cycle
    nop                          ; 1 cycle
    nop                          ; 1 cycle
    ret                          ; 4 cycles
    
; Delay as many usec as r24 and r25 want
; Note that microcontroller operating frequency is 16 MHz so 16 cycles = 1 usec
wait_usec:
    rcall wait4                  ; 3+10 = 13 cycles 
    sbiw r24, 1                  ; 2 cycles 
    brne wait_usec               ; 1 or 2 cycles 
    
    ret                          ; 4 cycles
    
    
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
    
    
ADC_Interrupt_handler:
    push r24
    push r25
    in r24, SREG
    push r24
    
    lds m1L, ADCL
    lds m1M, ADCH
    ldi m2, 48
    
    mul m1L, m2
    mov Res1, r0
    mov Res2, r1
    
    mul m1M, m2
    
    add Res2, r0
    
    mov r24, Res1
    mov r25, Res2
    
    divide_with_100_first_time:
    ldi temp_counter_low, 0
    ldi temp_counter_high, 0
two_times_1:
    ldi temp, 2
sub_50_1:
    sbiw r24, 50
    cpi r25, 255
    breq divide_with_100_second_time
    dec temp
    brne sub_50_1
    adiw temp_counter_low, 1
    rjmp two_times_1
     
divide_with_100_second_time:
    mov r24, temp_counter_low
    mov r25, temp_counter_high
    
    cpi r25, 0
    breq below_three_level
    
    cpi r24, 62
    brlo three_level_interrupt
    
    cpi r24, 141
    brlo four_level_interrupt
    
    rjmp five_level_interrupt
    
below_three_level:
    cpi r24, 71
    brlo zero_level_interrupt
    
    cpi r24, 152
    brlo one_level_interrupt
    
    cpi r24, 255
    brlo two_level_interrupt
    
zero_level_interrupt:
    ldi gas_level, 0
    cpi flag, 1
    breq print_clear
    rjmp return_home
    
one_level_interrupt:
    ldi gas_level, 1
    cpi r24, 100
    brsh print_gas_detected
    cpi flag, 1
    breq print_clear
    rjmp return_home
    
two_level_interrupt:
    ldi gas_level, 2
    ;ldi flag, 1
    rjmp print_gas_detected
    
three_level_interrupt:
    ldi gas_level, 3
    ;ldi flag, 1
    rjmp print_gas_detected
    
four_level_interrupt:
    ldi gas_level, 4
    ;ldi flag, 1
    rjmp print_gas_detected
    
five_level_interrupt:
    ldi gas_level, 5
    ;ldi flag, 1
    rjmp print_gas_detected
    
print_gas_detected:
    ldi flag, 1
    ldi r24, 1
    rcall lcd_command
    
    ldi r24, low(1530)
    ldi r25, high(1530)
    rcall wait_usec
    
    ldi r24, 2
    rcall lcd_command
    
    ldi r24, low(1530)
    ldi r25, high(1530)
    rcall wait_usec
    
    ldi r24, 'G'
    rcall lcd_data
    
    ldi r24, 'A'
    rcall lcd_data
    
    ldi r24, 'S'
    rcall lcd_data
    
    ldi r24, ' '
    rcall lcd_data
    
    ldi r24, 'D'
    rcall lcd_data
    
    ldi r24, 'E'
    rcall lcd_data
    
    ldi r24, 'T'
    rcall lcd_data
    
    ldi r24, 'E'
    rcall lcd_data
    
    ldi r24, 'C'
    rcall lcd_data
    
    ldi r24, 'T'
    rcall lcd_data
    
    ldi r24, 'E'
    rcall lcd_data
    
    ldi r24, 'D'
    rcall lcd_data
    
    rjmp return_home
    
print_clear:
    ldi flag, 0
    
    ldi r24, 1
    rcall lcd_command
    
    ldi r24, low(1530)
    ldi r25, high(1530)
    rcall wait_usec
    
    ldi r24, 2
    rcall lcd_command
    
    ldi r24, low(1530)
    ldi r25, high(1530)
    rcall wait_usec
    
    ldi r24, 'C'
    rcall lcd_data
    
    ldi r24, 'L'
    rcall lcd_data
    
    ldi r24, 'E'
    rcall lcd_data
    
    ldi r24, 'A'
    rcall lcd_data
    
    ldi r24, 'R'
    rcall lcd_data
    
return_home:
    ;set Timer1
    ;CLK/256 (from prescaling)
    ldi r24, (1 << CS12) | (0 << CS11) | (0 << CS10)
    sts TCCR1B, r24
    
    ;Init TCNT1
    ldi r24, HIGH(59285)       ;We are using CLK/256 and we need to count 0.1s
    sts TCNT1H, r24            ;0.1/0.000016 = 6250 cycles are equal to 0.1s
    ldi r24, LOW(59285)        ;65535-6250 = 59285
    sts TCNT1L, r24            ;Init TCNT1 to 59285
    
    pop r24
    out SREG, r24
    pop r25
    pop r24
    
    reti
    
    
    
    

    
    
    
    
    
    
    


