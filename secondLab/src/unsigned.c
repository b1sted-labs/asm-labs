#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
 
uint16_t a, b;
int64_t result;
int32_t asm_result;
 
extern void unsigned_a(void);
 
void input() {
    printf("Enter a value for variable 'a': ");
    scanf("%hu", &a);
 
    printf("Enter a value for variable 'b': ");
    scanf("%hu", &b);
}
 
void calculations() {
    if (b == 0 && a <= b) {
        fprintf(stderr, "Can't divide by zero!\n");
        exit(1);
    }
 
    if (a < b) {
        result = 100 + a / b;
    } else if (a > b) {
        result = 32;
    } else {
        result = a;
        result *= a;
        result /= b;
    }
 
    printf("Result = %ld\n", result);
}
 
int main(void) {
    input();
 
    printf("\n--- C calculation results ---\n");
    printf("Variables: a = %hu, b = %hu\n", a, b);
    calculations();
 
    printf("\n--- ASM calculation results ---\n");
    printf("Variables: a = %hu, b = %hu\n", a, b);
    unsigned_a();
    printf("Result = %d\n", asm_result);
}