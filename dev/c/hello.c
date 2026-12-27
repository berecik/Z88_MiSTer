/* hello.c: a first C program for the Cambridge Z88, compiled with z88dk.
 * It runs from BBC BASIC:  RUN "HELLO.BAS"
 * Build: make -C dev c          (zcc +z88 hello.c -o hello.bas)
 */
#include <stdio.h>

int main(void)
{
    int i, sum = 0;

    printf("Hello from C on the Z88!\n");
    for (i = 1; i <= 10; i++)
        sum += i * i;
    printf("Sum of squares 1..10 = %d\n", sum);
    return 0;
}
