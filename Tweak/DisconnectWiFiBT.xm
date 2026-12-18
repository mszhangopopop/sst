#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#import <dlfcn.h>
#import "../SSTConfig.h"

@interface BluetoothManager : NSObject
- (BOOL)powered;
- (void)setPowered:(BOOL)powered;
@end

static char SSTAirplaneOverrideCountKey;

static inline BOOL SSTDisconnectEnabled(void) {
    SSTConfig *config = [SSTConfig sst_shared];
    return [config sst_isEnabled] &&
        [[config sst_valueForKey:@"disconnectWiFiBT" defaultValue:@NO] boolValue];
}

static void SSTAdjustAirplaneOverrideCount(id monitor, BOOL increment) {
    @synchronized (monitor) {
        NSUInteger count = [objc_getAssociatedObject(monitor, &SSTAirplaneOverrideCountKey)
            unsignedIntegerValue];
        NSNumber *next = increment ? @(count + 1)
                                   : (count < 2 ? nil : @(count - 1));
        objc_setAssociatedObject(monitor, &SSTAirplaneOverrideCountKey, next,
                                 OBJC_ASSOCIATION_RETAIN);
    }
}

%group BluetoothHooks

%hook BluetoothManager

- (void)bluetoothStateActionWithCompletion:(id)completion {
    if (SSTDisconnectEnabled() && [self powered]) {
        %orig;
        [self setPowered:NO];
        return;
    }
    %orig;
}

%end

%end

%group WiFiHooks

%hook WFControlCenterStateMonitor

- (void)performAction:(id)action {
    if (SSTDisconnectEnabled()) {
        @try {
            SSTAdjustAirplaneOverrideCount(self, YES);
            %orig;
        } @finally {
            SSTAdjustAirplaneOverrideCount(self, NO);
        }
    } else {
        %orig;
    }
}

- (BOOL)_airplaneModeEnabled {
    if (objc_getAssociatedObject(self, &SSTAirplaneOverrideCountKey) &&
        SSTDisconnectEnabled()) {
        return YES;
    }
    return %orig;
}

%end

%end

%ctor {
    @autoreleasepool {
        dlopen("/System/Library/PrivateFrameworks/BluetoothManager.framework/BluetoothManager", RTLD_LAZY);
        dlopen("/System/Library/PrivateFrameworks/WiFiKit.framework/WiFiKit", RTLD_LAZY);

        Class bluetoothClass = NSClassFromString(@"BluetoothManager");
        BOOL hookBluetooth = bluetoothClass &&
            class_getInstanceMethod(bluetoothClass, @selector(bluetoothStateActionWithCompletion:));

        Class wifiClass = NSClassFromString(@"WFControlCenterStateMonitor");
        BOOL hookWiFi = wifiClass &&
            class_getInstanceMethod(wifiClass, @selector(performAction:)) &&
            class_getInstanceMethod(wifiClass, @selector(_airplaneModeEnabled));

        if (hookBluetooth) {
            %init(BluetoothHooks);
        }
        if (hookWiFi) {
            %init(WiFiHooks);
        }
        [SSTConfig sst_shared];
    }
}
