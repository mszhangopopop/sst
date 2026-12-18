#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import "../SSTConfig.h"

%hook SpringBoard

- (BOOL)lockScreenCameraSupported {
    SSTConfig *config = [SSTConfig sst_shared];
    if ([config sst_isEnabled] &&
        [[config sst_valueForKey:@"disableLockScreenCamera" defaultValue:@NO] boolValue]) {
        return NO;
    }
    return %orig;
}

%end
