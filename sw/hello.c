#include "uart.h"

int main(void)
{
    uart_puts("Hello, World!\r\n");
    uart_puts("rv32i-core is alive.\r\n");
    gpio_write(0x1);   /* toggle GPIO bit 0 as a heartbeat indicator */

    /* Spin — nothing more to do */
    while (1)
        ;

    return 0;
}
