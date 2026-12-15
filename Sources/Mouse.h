#pragma once
#include <stdbool.h>
#include <stdint.h>

typedef struct { int32_t id; float x, y; } Finger;
typedef struct {
    int count;
    Finger a, b;
    double time;
} MouseFrame;
typedef void (*FrameHandler)(MouseFrame);
typedef enum { MTUnavailable = -2, MTStartFailed = -1, MTWaiting = 0, MTReady = 1 } MouseStatus;
MouseStatus mouseConnect(FrameHandler _Nonnull handler);
void mouseDisconnect(void);
bool mouseAttached(void);

#include <CoreGraphics/CoreGraphics.h>
CGEventRef _Nullable makeMagnification(int phase, double amount, CGPoint anchor) CF_RETURNS_RETAINED;
