#include "uart.h"
#include <stdint.h>

/* Iterative Fibonacci to avoid deep recursion on limited stack */
static int32_t fib(int32_t n)
{
    if (n <= 1) return n;

    int32_t a = 0, b = 1, c;
    for (int32_t i = 2; i <= n; i++) {
        c = a + b;
        a = b;
        b = c;
    }
    return b;
}

int main(void)
{
    uart_puts("Fibonacci sequence:\r\n");

    for (int32_t i = 1; i <= 16; i++) {
        uart_puts("fib(");
        uart_puti(i);
        uart_puts(") = ");
        uart_puti(fib(i));
        uart_puts("\r\n");
    }

    uart_puts("Done.\r\n");
    gpio_write(0xFF);   /* all GPIO bits high — signals completion on FPGA */

    while (1)
        ;

    return 0;
}
