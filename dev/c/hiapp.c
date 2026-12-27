/* hiapp.c: a small Z88 application in C, compiled with z88dk into a card image.
 * Mount build/hiapp.epr as a card (chip EPROM); the program then appears in the Index as "HiApp".
 * Build: make -C dev c
 */
#pragma -no-expandz88

#include <stdio.h>
#include <stdlib.h>
#include <z88.h>

int main(void)
{
    int i;

    puts("Hi! This program is a card made with z88dk.");
    for (i = 1; i <= 5; i++)
        printf("%d squared is %d\n", i, i * i);
    puts("Press a key to leave.");
    getkey();
    exit(0);
}

#include <dor.h>

#define APP_INFO  ""
#define HELP1     "A small example application for the Z88 MiSTer core"
#define HELP2     "Written in C, compiled with z88dk"
#define HELP3     ""
#define HELP4     ""
#define HELP5     ""
#define HELP6     ""

#define APP_KEY   'H'
#define APP_NAME  "HiApp"

#include <application.h>
