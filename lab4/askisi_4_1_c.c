#define F_CPU 16000000UL
#include <avr/io.h>
#include <avr/interrupt.h>
#include<util/delay.h>
#define LCD_Dir  DDRD			/* Define LCD data port direction */
#define LCD_Port PORTD			/* Define LCD data port */
#define RS PD2				/* Define Register Select pin */
#define EN PD3 
#include<stdlib.h>
#include<stdio.h>


// quick and dirty ftoa for legacy code
char * ftoa(float f)
{
    static char        buf[17];
    char *            cp = buf;
    unsigned long    l, rem;

    if(f < 0) {
        *cp++ = '-';
        f = -f;
    }
    l = (unsigned long)f;
    f -= (float)l;
    rem = (unsigned long)(f * 1e6);
    sprintf(cp, "%lu.%6.6lu", l, rem);
    return buf;
}


void ADC_init(){
    ADCSRA |= (1 << ADPS2) | (1 << ADPS1) | (1 << ADPS0); //128 prescaler (125KHz))
    ADMUX |= (1 << REFS0); //Vreff = 5V
    ADMUX |= (0 << ADLAR); //left alignment to ADCH
    //ADCSRA |= (1 << ADATE);
    ADCSRB |= (0 << ADTS2) | (0 << ADTS1) | (0 << ADTS0); // Free running Mode
    ADCSRA |= (1 << ADEN); //ADC enable
    //ADCSRA |= (1 << ADSC);
}

unsigned int ADC_read()
{

//chnl= chnl & 0b00000111; // select adc channel between 0 to 7
ADMUX |= (0 << MUX3) |(0 << MUX2) |(0 << MUX1) |(0 << MUX0); //Analog Input ADC0

//ADMUX = 0x40;        //channel A0 selected

ADCSRA|=(1<<ADSC);   // start conversion

while(!(ADCSRA & (1<<ADIF)));   // wait for ADIF conversion complete return

ADCSRA|=(1<<ADIF);   // clear ADIF when conversion complete by writing 1

return (ADC); //return calculated ADC value

}

uint16_t ReadADC()
{
    ADMUX |= (0 << MUX3) |(0 << MUX2) |(0 << MUX1) |(0 << MUX0); //Analog Input ADC0

    //select ADC channel with safety mask
    //ADMUX = (ADMUX & 0xF0) | (ADCchannel & 0x0F); 
    //single conversion mode
    ADCSRA |= (1<<ADSC);
    // wait until ADC conversion is complete
    while( ADCSRA & (1<<ADSC) );
   return ADC;
}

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


void LCD_Init(void)			/* LCD Initialize function */
{
	LCD_Dir = 0xFF;			/* Make LCD port direction as o/p */
	_delay_ms(20);			/* LCD Power ON delay always >15ms */
	
	LCD_Command(0x30);		/* send for 4 bit initialization of LCD  */
	_delay_ms(5);
    LCD_Command(0x30);
    _delay_ms(5);
    LCD_Command(0x20);
    LCD_Command(0x28);              /* 2 line, 5*7 matrix in 4-bit mode */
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

void LCD_Clear()
{
	LCD_Command (0x01);		/* clear display */
	LCD_Command (0x80);		/* cursor at home position */
}

int main()
{
    LCD_Init();
    ADC_init();
    while(1)
    {
       // LCD_Char('+');
        char * str; //< Use a array of char
        int adc = ADC_read();
        //char * ttt = itoa(adc,str,2);
        

        int  B = 1024;
        //int adc = ADC_read(1);
        float Vin = ((adc*1.0)/B)*5;
        char *  ss = ftoa(Vin);
        //LCD_Char('c');
        LCD_String(ss);
        _delay_ms(50);
        LCD_Clear();
        /*
        unsigned char *d[3] = {'b','c','d'};
        int i = 0;
        for(i = 0; i<3;i++)
        {    
          LCD_Char(d[i]);
          _delay_ms(500);
        }
*/
    }
    
}
 /*      LCD_Char(p);
      _delay_ms(500);
      int i = 0;
      for(i = 0; i<9;i++)
      {    
        LCD_Char(p);
        _delay_ms(500);
      }
      //LCD_String(p);
      //LCD_Command(0x06);
     /// _delay_ms(500);
      //LCD_Clear();
*/
