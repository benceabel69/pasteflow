// A keyboard that isn't there: macOS gets its key presses from the HID system, as from a real one.
// Only as root, only on GitHub's throwaway Macs.
//
//   keyboard double cmd          two taps of a modifier
//   keyboard tap cmd+shift+3     a shortcut
//   keyboard hold cmd+v 900      a shortcut held for that many milliseconds
#include <CoreFoundation/CoreFoundation.h>
#include <IOKit/IOKitLib.h>
#include <IOKit/hid/IOHIDKeys.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

typedef struct __IOHIDUserDevice *IOHIDUserDeviceRef;
extern IOHIDUserDeviceRef IOHIDUserDeviceCreateWithProperties(CFAllocatorRef, CFDictionaryRef, IOOptionBits);
extern IOReturn IOHIDUserDeviceHandleReportWithTimeStamp(IOHIDUserDeviceRef, uint64_t, const uint8_t *, CFIndex);
extern void IOHIDUserDeviceSetDispatchQueue(IOHIDUserDeviceRef, dispatch_queue_t);
extern void IOHIDUserDeviceActivate(IOHIDUserDeviceRef);
extern uint64_t mach_absolute_time(void);

static const uint8_t descriptor[] = {
    0x05, 0x01, 0x09, 0x06, 0xA1, 0x01,                    // generic desktop, keyboard, application
    0x05, 0x07, 0x19, 0xE0, 0x29, 0xE7, 0x15, 0x00, 0x25, 0x01, 0x75, 0x01, 0x95, 0x08, 0x81, 0x02,  // modifiers
    0x95, 0x01, 0x75, 0x08, 0x81, 0x01,                    // reserved
    0x95, 0x06, 0x75, 0x08, 0x15, 0x00, 0x26, 0xFF, 0x00, 0x05, 0x07, 0x19, 0x00, 0x2A, 0xFF, 0x00, 0x81, 0x00,  // six keys
    0xC0};

static IOHIDUserDeviceRef device;
static void set(CFMutableDictionaryRef d, const char *key, int value) {
    CFStringRef k = CFStringCreateWithCString(NULL, key, kCFStringEncodingUTF8);
    CFNumberRef n = CFNumberCreate(NULL, kCFNumberIntType, &value);
    CFDictionarySetValue(d, k, n);
}
static void report(uint8_t modifiers, uint8_t key) {
    uint8_t bytes[8] = {modifiers, 0, key, 0, 0, 0, 0, 0};
    IOReturn r = IOHIDUserDeviceHandleReportWithTimeStamp(device, mach_absolute_time(), bytes, sizeof bytes);
    if (r != kIOReturnSuccess) printf("a report failed: %x\n", r);
}
static uint8_t modifier(const char *name) {
    if (!strcmp(name, "ctrl")) return 1;
    if (!strcmp(name, "shift")) return 2;
    if (!strcmp(name, "alt")) return 4;
    if (!strcmp(name, "cmd")) return 8;
    if (!strcmp(name, "rightcmd")) return 128;
    return 0;
}
static uint8_t key(const char *name) {
    if (strlen(name) == 1 && *name >= 'a' && *name <= 'z') return 4 + *name - 'a';
    if (strlen(name) == 1 && *name >= '1' && *name <= '9') return 30 + *name - '1';
    if (!strcmp(name, "return")) return 40;
    if (!strcmp(name, "esc")) return 41;
    if (!strcmp(name, "space")) return 44;
    return 0;
}
int main(int argc, char **argv) {
    if (argc < 3) return 2;
    CFMutableDictionaryRef p = CFDictionaryCreateMutable(NULL, 0, &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
    CFDictionarySetValue(p, CFSTR(kIOHIDReportDescriptorKey), CFDataCreate(NULL, descriptor, sizeof descriptor));
    set(p, kIOHIDVendorIDKey, 0x05AC); set(p, kIOHIDProductIDKey, 0x024F); set(p, kIOHIDCountryCodeKey, 33);
    set(p, kIOHIDPrimaryUsagePageKey, 1); set(p, kIOHIDPrimaryUsageKey, 6);
    CFDictionarySetValue(p, CFSTR(kIOHIDProductKey), CFSTR("Test keyboard"));
    CFDictionarySetValue(p, CFSTR(kIOHIDTransportKey), CFSTR("USB"));
    device = IOHIDUserDeviceCreateWithProperties(NULL, p, 0);
    if (!device) { printf("macOS doesn't allow a virtual keyboard here\n"); return 3; }
    IOHIDUserDeviceSetDispatchQueue(device, dispatch_queue_create("keyboard", NULL));
    IOHIDUserDeviceActivate(device);
    usleep(1500000);  // until the system has found it
    char text[80]; strlcpy(text, argv[2], sizeof text);
    uint8_t held = 0, last = 0;
    for (char *part = strtok(text, "+"); part; part = strtok(NULL, "+")) {
        uint8_t m = modifier(part);
        if (m) held |= m; else last = key(part);
    }
    if (!strcmp(argv[1], "double")) {
        for (int i = 0; i < 2; i++) { report(held, 0); usleep(60000); report(0, 0); usleep(110000); }
    } else {
        int ms = !strcmp(argv[1], "hold") && argc > 3 ? atoi(argv[3]) : 50;
        report(held, 0); usleep(40000);
        report(held, last); usleep(ms * 1000);
        report(held, 0); usleep(40000);
        report(0, 0);
    }
    usleep(400000);
    printf("pressed %s %s\n", argv[1], argv[2]);
    return 0;
}
