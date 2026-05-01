# Archive: lk2nd Visual Diagnostic & Handover Stubs

This document preserves the debug code used to verify the 32-bit to 64-bit transition on the Samsung SM-T380.

## 1. Framebuffer Color Strips (32-bit scm.c)
Used to track execution progress through the SCM Milestone call.

```c
// Pink Strip (Entry)
volatile uint8_t *fb_raw = (volatile uint8_t *)0xa8001000 + (160000 * 3);
for (int i = 0; i < 40000; i++) {
    *fb_raw++ = 0xFF; *fb_raw++ = 0x00; *fb_raw++ = 0xFF;
}

// Light Blue Strip (ARMv8 Call2 Path)
volatile uint8_t *fb_raw_blue = (volatile uint8_t *)0xa8001000 + (200000 * 3);
for (int i = 0; i < 40000; i++) {
    *fb_raw_blue++ = 0xFF; *fb_raw_blue++ = 0xA0; *fb_raw_blue++ = 0x00;
}

// White Strip (Return from SCM)
volatile uint8_t *fb_raw_white = (volatile uint8_t *)0xa8001000 + (240000 * 3);
for (int i = 0; i < 40000; i++) {
    *fb_raw_white++ = 0xFF; *fb_raw_white++ = 0xFF; *fb_raw_white++ = 0xFF;
}
```

## 2. AArch64 Diagnostic Stub (Purple Block)
Verified that the CPU successfully switched to 64-bit and could execute code from HLOS RAM.

```c
static uint32_t a64_stub_enhanced[] __attribute__((aligned(16))) = {
    0xd2820000, // mov x0, #0x1000
    0xf2b50000, // movk x0, #0xa800, lsl #16 (Framebuffer Base)
    0x52801fe1, // mov w1, #0x00ff
    0x72b01fe1, // movk w1, #0x00ff, lsl #16 (Purple Color)
    0x52880002, // mov w2, #0x4000 (16384 pixels)
    0xb8004401, // str w1, [x0], #4
    0x71000452, // subs w2, w2, #1
    0x54ffffc1, // b.ne -8
    0x17ffffff  // b . (loop)
};
```

## 3. Aboot Pixel Markers
Used to track `boot_linux` progress.

```c
pixel_marker(0x00FFFF); // Cyan - Entry
pixel_marker(0x800080); // Purple - Forced 64-bit mode
pixel_marker(0xFFFFFF); // White - DT Done
```
