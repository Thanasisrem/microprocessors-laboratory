#define F_CPU 16000000UL
#include<avr/io.h>
#include<avr/interrupt.h>
#include<util/delay.h>
#define LCD_Dir  DDRD		/* Define LCD data port direction */
#define LCD_Port PORTD	    /* Define LCD data port */
#define RS PD2				/* Define Register Select pin */
#define EN PD3 
#include<stdlib.h>
#include<stdio.h>

//------------- Global Variables -------------//
uint16_t previous_state_input = 0x0000, processed_data = 0x0000, new_state_input;

uint8_t keypad_output[4] = {
    0b11111110,
    0b11111101, 
    0b11111011,
    0b11110111
};

unsigned char ascii_keypad_table[4][4] = {
    {'D','#','0','*'},
    {'C','9','8','7'},
    {'B','6','5','4'},
    {'A','3','2','1'}
};

#define PCA9555_0_ADDRESS 0x40 //A0=A1=A2=0 by hardware

#define TWI_READ 1 // reading from twi device

#define TWI_WRITE 0 // writing to twi device

#define SCL_CLOCK 100000L // twi clock in Hz

//Fscl=Fcpu/(16+2*TWBR0_VALUE*PRESCALER_VALUE)

#define TWBR0_VALUE ((F_CPU/SCL_CLOCK)-16)/2

// PCA9555 REGISTERS
typedef enum {
REG_INPUT_0 = 0,
REG_INPUT_1 = 1,
REG_OUTPUT_0 = 2,
REG_OUTPUT_1 = 3,
REG_POLARITY_INV_0 = 4,
REG_POLARITY_INV_1 = 5,
REG_CONFIGURATION_0 = 6,
REG_CONFIGURATION_1 = 7,
} PCA9555_REGISTERS;

//----------- Master Transmitter/Receiver -------------------
#define TW_START 0x08
#define TW_REP_START 0x10
//---------------- Master Transmitter ----------------------
#define TW_MT_SLA_ACK 0x18
#define TW_MT_SLA_NACK 0x20
#define TW_MT_DATA_ACK 0x28
//---------------- Master Receiver ----------------
#define TW_MR_SLA_ACK 0x40
#define TW_MR_SLA_NACK 0x48
#define TW_MR_DATA_NACK 0x58
#define TW_STATUS_MASK 0b11111000
#define TW_STATUS (TWSR0 & TW_STATUS_MASK)

void LCD_Command( unsigned char cmnd )
{
	LCD_Port = (LCD_Port & 0x0F) | (cmnd & 0xF0); /* sending upper nibble */
	LCD_Port &= ~ (1<<RS);		/* RS=0, command reg. */
	LCD_Port |= (1<<EN);		/* Enable pulse */
	_delay_us(1);
	LCD_Port &= ~ (1<<EN);

	_delay_us(200);

	LCD_Port = (LCD_Port & 0x0F) | (cmnd << 4);  /* sending lower nibble */
	LCD_Port |= (1<<EN);
	_delay_us(1);
	LCD_Port &= ~ (1<<EN);
	_delay_ms(2);
}

void LCD_Char( unsigned char data )
{
	LCD_Port = (LCD_Port & 0x0F) | (data & 0xF0); /* sending upper nibble */
	LCD_Port |= (1<<RS);		/* RS=1, data reg. */
	LCD_Port|= (1<<EN);
	_delay_us(1);
	LCD_Port &= ~ (1<<EN);

	_delay_us(200);

	LCD_Port = (LCD_Port & 0x0F) | (data << 4); /* sending lower nibble */
	LCD_Port |= (1<<EN);
	_delay_us(1);
	LCD_Port &= ~ (1<<EN);
	_delay_ms(2);
}

//LCD initialize
void LCD_Init(void)			/* LCD Initialize function */
{
	LCD_Dir = 0xFF;			/* Make LCD port direction as o/p */
	_delay_ms(20);			/* LCD Power ON delay always >15ms */
	
	LCD_Command(0x30);		/* send for 4 bit initialization of LCD  */
	LCD_Command(0x30);  
    LCD_Command(0x20);   
    LCD_Command(0x28);      /* 2 line, 5*7 matrix in 4-bit mode */
	//LCD_Command(0x3C);
    LCD_Command(0x0c);              /* Display on cursor off*/
	LCD_Command(0x06);              /* Increment cursor (shift cursor to right)*/
	LCD_Command(0x01);              /* Clear display screen*/
	
    _delay_ms(2);
}

void LCD_String(char *str)		/* Send string to LCD function */
{
	int i;
    
	for(i=0;i<4;i++)		/* Send each char of string till the NULL */
	{
		//_delay_ms(100);
        LCD_Char (str[i]);
        //_delay_ms(100);
	}
}

void LCD_StringDC(char *str)		/* Send string to LCD function */
{
	int i;
    //LCD_Command(0xC0);
	for(i=0;str[i]!=0;i++)		/* Send each char of string till the NULL */
	{
		//_delay_ms(100);
        LCD_Char (str[i]);
        //_delay_ms(100);
	}
}

void LCD_Clear()
{
	LCD_Command (0x01);		/* clear display */
	LCD_Command (0x80);		/* cursor at home position */
}

//initialize TWI clock
void twi_init(void)
{
    TWSR0 = 0; // PRESCALER_VALUE=1
    TWBR0 = TWBR0_VALUE; // SCL_CLOCK 100KHz
}

// Read one byte from the twi device (request more data from device)
unsigned char twi_readAck(void)
{
    TWCR0 = (1<<TWINT) | (1<<TWEN) | (1<<TWEA);
    while(!(TWCR0 & (1<<TWINT)));
    return TWDR0;
}

//Read one byte from the twi device, read is followed by a stop condition
unsigned char twi_readNak(void)
{
    TWCR0 = (1<<TWINT) | (1<<TWEN);
    while(!(TWCR0 & (1<<TWINT)));
    return TWDR0;
}

// Issues a start condition and sends address and transfer direction.
// return 0 = device accessible, 1= failed to access device
unsigned char twi_start(unsigned char address)
{
    uint8_t twi_status;
    // send START condition
    TWCR0 = (1<<TWINT) | (1<<TWSTA) | (1<<TWEN);
    
    // wait until transmission completed
    while(!(TWCR0 & (1<<TWINT)));
    
    // check value of TWI Status Register.
    twi_status = TW_STATUS & 0xF8;
    if ( (twi_status != TW_START) && (twi_status != TW_REP_START)) return 1;
    
    // send device address
    TWDR0 = address;
    TWCR0 = (1<<TWINT) | (1<<TWEN);
    
    // wail until transmission completed and ACK/NACK has been received
    while(!(TWCR0 & (1<<TWINT)));
    
    // check value of TWI Status Register.
    twi_status = TW_STATUS & 0xF8;
    
    if ( (twi_status != TW_MT_SLA_ACK) && (twi_status != TW_MR_SLA_ACK) )
    {
        return 1;
    }
    return 0;
}
// Send start condition, address, transfer direction.
// Use ack polling to wait until device is ready
void twi_start_wait(unsigned char address)
{
    uint8_t twi_status;
    while ( 1 )
    {
        // send START condition
        TWCR0 = (1<<TWINT) | (1<<TWSTA) | (1<<TWEN);
        
        // wait until transmission completed
        while(!(TWCR0 & (1<<TWINT)));
        
        // check value of TWI Status Register.
        twi_status = TW_STATUS & 0xF8;
        if ( (twi_status != TW_START) && (twi_status != TW_REP_START)) continue;
        
        // send device address
        TWDR0 = address;
        TWCR0 = (1<<TWINT) | (1<<TWEN);
        
        // wail until transmission completed
        while(!(TWCR0 & (1<<TWINT)));
        
        // check value of TWI Status Register.
        twi_status = TW_STATUS & 0xF8;
        if ( (twi_status == TW_MT_SLA_NACK )||(twi_status ==TW_MR_DATA_NACK) )
        {
            /* device busy, send stop condition to terminate write operation */
            TWCR0 = (1<<TWINT) | (1<<TWEN) | (1<<TWSTO);
        
            // wait until stop condition is executed and bus released
            while(TWCR0 & (1<<TWSTO));
            
            continue;
        }
    break;
    }
}

// Send one byte to twi device, Return 0 if write successful or 1 if write failed
unsigned char twi_write( unsigned char data )
{
    // send data to the previously addressed device
    TWDR0 = data;
    TWCR0 = (1<<TWINT) | (1<<TWEN);
    
    // wait until transmission completed
    while(!(TWCR0 & (1<<TWINT)));
    if( (TW_STATUS & 0xF8) != TW_MT_DATA_ACK) return 1;
    return 0;
}

// Send repeated start condition, address, transfer direction
//Return: 0 device accessible
//        1 failed to access device
unsigned char twi_rep_start(unsigned char address)
{
    return twi_start( address );
}

// Terminates the data transfer and releases the twi bus
void twi_stop(void)
{
    // send stop condition
    TWCR0 = (1<<TWINT) | (1<<TWEN) | (1<<TWSTO);
    
    // wait until stop condition is executed and bus released
    while(TWCR0 & (1<<TWSTO));
}

void PCA9555_0_write(PCA9555_REGISTERS reg, uint8_t value)
{
    twi_start_wait(PCA9555_0_ADDRESS + TWI_WRITE);
    twi_write(reg);
    twi_write(value);
    twi_stop();
}

uint8_t PCA9555_0_read(PCA9555_REGISTERS reg)
{
    uint8_t ret_val;
    twi_start_wait(PCA9555_0_ADDRESS + TWI_WRITE);
    twi_write(reg);
    twi_rep_start(PCA9555_0_ADDRESS + TWI_READ);
    ret_val = twi_readNak();
    twi_stop();
    return ret_val;
}

uint8_t scan_row(void) {
  
    uint8_t input;
    input = PCA9555_0_read(REG_INPUT_1);
    input = ~(input >> 4);
    input = input & 0b00001111;
   
    return input;  
}
    

uint16_t scan_keypad(void) {
    
    uint8_t input;
    uint16_t final_input = 0x0000;
    
    for(int i = 0; i < 4; i++) {
        
        PCA9555_0_write(REG_OUTPUT_1, keypad_output[i]);
       
        final_input = final_input << 4;
        input = scan_row();
        final_input = final_input | (uint16_t) input;
    } 
    return final_input;
}

uint16_t scan_keypad_rising_edge(void) {
    
    uint16_t first_state_input, second_state_input;
    
    first_state_input = scan_keypad();
    _delay_ms(20);
    second_state_input = scan_keypad();
    
    new_state_input = first_state_input & second_state_input;
    
    if(new_state_input == previous_state_input)
        return processed_data;
    else if(new_state_input > previous_state_input) {
        previous_state_input = new_state_input & previous_state_input;
        previous_state_input = ~(previous_state_input);
        processed_data = new_state_input & previous_state_input;
        previous_state_input = new_state_input;
        return processed_data;
    }
    
    processed_data = new_state_input & previous_state_input;
    previous_state_input = new_state_input;
    return processed_data;
    
}

unsigned char keypad_to_ascii(void) {
    

    int counter = 0;
    uint16_t keypad_final_state;
    
    keypad_final_state = scan_keypad_rising_edge();
   
    
    if(keypad_final_state == 0x0000)
        goto Zero;
    
    while((keypad_final_state !=  0b1000000000000000) && (keypad_final_state != 0)) {
        
        keypad_final_state = keypad_final_state << 1;
        counter++;
        
    }
    
    return ascii_keypad_table[counter/4][counter%4];
    
    Zero:
    return ' ';
}    






int main() {
    
    unsigned char ascii_code;
   
    
    LCD_Init();
    twi_init();
    
    //Set EXT_PORT1 4-7 as input and 0-3 as output
    PCA9555_0_write(REG_CONFIGURATION_1, 0b11110000); 
    
    while(1) {
        ascii_code = keypad_to_ascii();
        LCD_Char(ascii_code);
        _delay_ms(200);
        LCD_Clear();
        
    }
} 

