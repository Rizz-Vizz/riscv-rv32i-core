#ifndef UART_H
#define UART_H

#include <stdint.h>

/* ---- MMIO base addresses (must match defines.vh) ---- */
#define UART_BASE  ((volatile uint32_t *)0x10000000UL)
#define GPIO_BASE  ((volatile uint32_t *)0x20000000UL)

/* Send a single character */
static inline void uart_putc(char c)
{
    *UART_BASE = (uint32_t)(unsigned char)c;
}

/* Send a null-terminated string */
static inline void uart_puts(const char *s)
{
    while (*s)
        uart_putc(*s++);
}

/* Primitive decimal integer printer (no stdlib needed) */
static inline void uart_puti(int32_t n)
{
    char buf[12];
    int  idx = 0;

    if (n < 0) { uart_putc('-'); n = -n; }
    if (n == 0) { uart_putc('0'); return; }

    while (n > 0) {
        buf[idx++] = '0' + (n % 10);
        n /= 10;
    }
    /* buf is reversed */
    while (idx > 0)
        uart_putc(buf[--idx]);
}

/* GPIO helper */
static inline void gpio_write(uint32_t val)
{
    *GPIO_BASE = val;
}

#endif /* UART_H */
