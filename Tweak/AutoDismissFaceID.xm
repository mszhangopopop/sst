#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import "../SSTConfig.h"

%hook CSLockScreenSettings

- (BOOL)autoDismissUnlockedLockScreen {
    SSTConfig *config = [SSTConfig sst_shared];
    if ([config sst_isEnabled] &&
        [[config sst_valueForKey:@"autoDismissFaceID" defaultValue:@NO] boolValue]) {
        return YES;
    }
    return %orig;
}

%end
