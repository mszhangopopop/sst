#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import "../SSTConfig.h"

static BOOL SSTBoolForKey(NSString *key) {
    SSTConfig *config = [SSTConfig sst_shared];
    return [config sst_isEnabled] &&
        [[config sst_valueForKey:key defaultValue:@NO] boolValue];
}

%hook CSQuickActionsViewController

- (BOOL)hasFlashlight {
    if (SSTBoolForKey(@"hideLockScreenFlashlight")) {
        return NO;
    }
    return %orig;
}

- (BOOL)hasCamera {
    if (SSTBoolForKey(@"hideLockScreenCamera")) {
        return NO;
    }
    return %orig;
}

%end
