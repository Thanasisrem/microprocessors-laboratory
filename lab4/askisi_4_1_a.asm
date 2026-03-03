.include "m328PBdef.inc"      ;ATmega328P microcontroller definitions

.equ FOSC_MHZ=16              ;Microcontroller operating frequency in MHz
.equ DEL_ms=1000              ;Delay in ms (valid number from 1 to 4095)
.equ DEL_NU=FOSC_MHZ*DEL_ms   ;delay_ms routine: (1000*DEL_NU+6) cycles

.def Res1 = r2
.def Res2 = r3
.def m1L = r4
.def m1M = r5
.def m2 = r21
.def temp = r16
.def counter = r20
.def temp_counter_low = r26
.def temp_counter_high = r27
.def storage_low = r18
.def storage_high = r19
.def previous_ADC_low = r28
.def previous_ADC_high = r29

    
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
    
    sei                          ;Sets the Global Interrupt Flag
    
    clr counter                  ; counter = 00000000
    clr previous_ADC_low
    clr previous_ADC_high
    
    
increase_counter:
    out PORTB, counter
    
    ldi r24, low(DEL_NU)        ;
    ldi r25, high(DEL_NU)       ; Set delay number of cycles
    rcall delay_ms              ;
    
    inc counter
    
    rjmp increase_counter
    
; delay of 1000*F1+6 cycles (almost equal to 1000*F1 cycles)
delay_ms:
    
; total delay of next 4 instruction group = 1+(249*4-1) = 996 cycles
    ldi r23, 249                 ; 1 cycle
loop_inn:
    dec r23                      ; 1 cycle
    nop                          ; 1 cycle
    brne loop_inn                ; 1 or 2 cycles
    
    sbiw r24,1                   ; 2 cycles
    brne delay_ms                ; 1 or 2 cycles
    
    ret                          ; 4 cycles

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
    
 
ADC_Interrupt_handler:
    push r24
    push r25
    in r24, SREG
    push r24
    
    lds r24, ADCL
    cp previous_ADC_low, r24
    brne new_ADC_conversion
    lds r24, ADCH
    cp previous_ADC_high, r24
    brne new_ADC_conversion
    
    rjmp return_home
    
new_ADC_conversion: 
    ldi r24, 2;
    rcall lcd_command
    
    ldi r24, low(1530)
    ldi r25, high(1530)
    rcall wait_usec
    
    lds previous_ADC_low, ADCL
    lds previous_ADC_high, ADCH
    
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
    ldi temp_counter_low, 0
    ldi temp_counter_high, 0
two_times_2:
    ldi temp, 2
sub_50_2:
    sbiw r24,50
    cpi r25, 255
    breq print_ones
    dec temp
    brne sub_50_2
    
    inc temp_counter_high
    rjmp two_times_2
    
print_ones:
    mov storage_low, r24
    mov storage_high, r25
    
    mov r24, temp_counter_high
    add r24, m2
    rcall lcd_data
    ldi r24, '.'
    rcall lcd_data
    
    mov r24, storage_low
    mov r25, storage_high
    
divide_with_10:
    adiw r24, 50
    cpi temp, 2
    breq loading
    adiw r24, 50
loading:
    ldi temp_counter_low, 0
sub_10:
    sbiw r24, 10
    in Res1, SREG
    sbrc Res1, 2
    rjmp print_decimals
    
    inc temp_counter_low
    rjmp sub_10
    
print_decimals:
    mov temp, r24
    mov r24, temp_counter_low
    add r24, m2
    rcall lcd_data 
    
    mov r24, temp
    
    adiw r24, 10
    
    add r24, m2
    rcall lcd_data
   
return_home:
    pop r24
    out SREG, r24
    pop r25
    pop r24
    
    reti
    

    
    