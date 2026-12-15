#include "Mouse.h"
#include <CoreFoundation/CoreFoundation.h>
#include <IOKit/IOKitLib.h>
#include <dispatch/dispatch.h>
#include <dlfcn.h>
#include <stdatomic.h>
#include <stddef.h>
#include <time.h>

// Only this translation unit depends on the private MultitouchSupport ABI.
// The normalized position starts at byte 32 in the 64-bit contact record.
typedef struct {
    int32_t frame;
    double timestamp;
    int32_t path, phase;
    uint8_t reserved[8];
    float x, y;
    uint8_t tail[56];
} Contact;
_Static_assert(sizeof(Contact) == 96 && offsetof(Contact, x) == 32, "contact layout");

typedef CFTypeRef Device;
typedef int (*Callback)(Device, const Contact *, int, double, int);
static struct {
    CFArrayRef (*list)(void);
    int (*family)(Device, int32_t *);
    int (*identifier)(Device, uint64_t *);
    int (*start)(Device, int);
    int (*stop)(Device);
    void (*subscribe)(Device, Callback);
    void (*unsubscribe)(Device, Callback);
    bool (*running)(Device);
} api;

static bool loadAPI(void) {
    static dispatch_once_t once;
    static bool ready;
    dispatch_once(&once, ^{
        void *lib = dlopen("/System/Library/PrivateFrameworks/MultitouchSupport.framework/MultitouchSupport",
                           RTLD_LOCAL | RTLD_NOW);
        if (!lib) return;
#define LOAD(field, symbol) if (!(api.field = dlsym(lib, "MT" #symbol))) return
        LOAD(list, DeviceCreateList);
        LOAD(family, DeviceGetFamilyID);
        LOAD(identifier, DeviceGetDeviceID);
        LOAD(start, DeviceStart);
        LOAD(stop, DeviceStop);
        LOAD(subscribe, RegisterContactFrameCallback);
        LOAD(unsubscribe, UnregisterContactFrameCallback);
        LOAD(running, DeviceIsRunning);
#undef LOAD
        ready = true;
    });
    return ready;
}

// Detect the mouse without opening the input stream before permission is granted.
bool mouseAttached(void) {
    io_iterator_t it;
    if (IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("AppleMultitouchDevice"), &it)
        != KERN_SUCCESS) return false;
    bool found = false;
    io_object_t entry;
    while ((entry = IOIteratorNext(it))) {
        CFTypeRef product = IORegistryEntryCreateCFProperty(entry, CFSTR("Product"), NULL, 0);
        if (product) {
            if (CFEqual(product, CFSTR("Magic Mouse")) || CFEqual(product, CFSTR("Magic Mouse 2"))) found = true;
            CFRelease(product);
        }
        IOObjectRelease(entry);
    }
    IOObjectRelease(it);
    return found;
}

static Device current;
static uint64_t currentID;
static FrameHandler receive;
static atomic_uint generation;

static int onContacts(Device sender, const Contact *contacts, int n, double stamp, int frame) {
    // The buffer is owned by the driver. Copy just two positions before returning.
    unsigned session = atomic_load(&generation);
    MouseFrame f = { .time = clock_gettime_nsec_np(CLOCK_UPTIME_RAW) / 1e9 };
    if (contacts && n > 0 && n <= 16) {
        for (int i = 0; i < n; ++i) {
            const Contact *c = contacts + i;
            if (c->phase != 3 && c->phase != 4) continue;
            Finger finger = {c->path, c->x, c->y};
            if (f.count == 0) f.a = finger;
            if (f.count == 1) f.b = finger;
            ++f.count;
        }
    }
    dispatch_async(dispatch_get_main_queue(), ^{
        if (session == atomic_load(&generation) && current == sender && receive) receive(f);
    });
    return 0;
}

void mouseDisconnect(void) {
    if (!current) return;
    receive = NULL;
    api.unsubscribe(current, onContacts);
    api.stop(current);
    atomic_fetch_add(&generation, 1);
    CFRelease(current);
    current = NULL;
}

MouseStatus mouseConnect(FrameHandler handler) {
    if (!loadAPI()) return MTUnavailable;
    CFArrayRef devices = api.list();
    Device match = NULL;
    uint64_t key = 0;
    for (CFIndex i = 0; devices && i < CFArrayGetCount(devices); ++i) {
        Device d = CFArrayGetValueAtIndex(devices, i);
        int32_t family = 0;
        if (api.family(d, &family) == 0 && (family == 112 || family == 113) &&
            api.identifier(d, &key) == 0) {
            match = CFRetain(d);
            break;
        }
    }
    if (devices) CFRelease(devices);
    if (current && (!match || key != currentID || !api.running(current))) mouseDisconnect();
    if (!match) return MTWaiting;
    if (current) {
        CFRelease(match);
        return MTReady;
    }
    current = match;
    currentID = key;
    receive = handler;
    api.subscribe(current, onContacts);
    if (api.start(current, 0) != 0) {
        mouseDisconnect();
        return MTStartFailed;
    }
    return MTReady;
}

// Private gesture fields. Tests round-trip these via AppKit before packaging.
CGEventRef makeMagnification(int phase, double amount, CGPoint anchor) {
    enum { gestureType = 29, gestureKind = 110, pinchSubtype = 8, value = 113, stage = 132 };
    CGEventRef e = CGEventCreate(NULL);
    if (e) {
        CGEventSetLocation(e, anchor);
        CGEventSetType(e, gestureType);
        CGEventSetIntegerValueField(e, gestureKind, pinchSubtype);
        CGEventSetDoubleValueField(e, value, amount);
        CGEventSetIntegerValueField(e, stage, phase);
    }
    return e;
}
