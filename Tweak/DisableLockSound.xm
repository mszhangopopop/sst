#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import "../SSTConfig.h"

%hook SBLockScreenManager

- (BOOL)shouldPlayLockSound {
    SSTConfig *config = [SSTConfig sst_shared];
    if ([config sst_isEnabled] &&
        [[config sst_valueForKey:@"disableLockSound" defaultValue:@NO] boolValue]) {
        return NO;
    }
    return %orig;
}

%end
