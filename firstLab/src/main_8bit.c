#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
 
int8_t a, b, c;
int16_t numerator, denominator, fraction;
 
int16_t asm_numerator, asm_denominator, asm_fraction;
extern void calc_8bit(void);
 
void input() {
    printf("Enter a value for variable 'a': ");
    scanf("%hhd", &a);
 
    printf("Enter a value for variable 'b': ");
    scanf("%hhd", &b);
 
    printf("Enter a value for variable 'c': ");
    scanf("%hhd", &c);
}
 
void calculate_numerator() {
    if (a == 0) {
        fprintf(stderr, "Делить на ноль нельзя!\n");
        exit(1);
    }
 
    numerator = b * 7 + 64 / a;
    printf("Numerator = %d\n", numerator);
}
 
void calculate_denominator() {
    denominator = 31 - (c * b) / 2;
    printf("Denominator = %d\n", denominator);
}
 
void calculate_fraction() {
    if (denominator == 0) {
        fprintf(stderr, "Делить на ноль нельзя!\n");
        exit(1);
    }
 
    fraction = numerator / denominator;
    printf("Fraction = %d\n", fraction);
}
 
int main() {
    input(); 
 
    printf("\n--- C calculation results ---\n");
    printf("Variables: a = %d, b = %d, c = %d\n", a, b, c);
    calculate_numerator();
    calculate_denominator();
    calculate_fraction();
 
    calc_8bit();
    printf("\n--- ASM calculation results ---\n");
    printf("Variables: a = %d, b = %d, c = %d\n", a, b, c);
    printf("Numerator = %d\n", asm_numerator);
    printf("Denominator = %d\n", asm_denominator);
    printf("Fraction = %d\n", asm_fraction);
 
    return 0;
}