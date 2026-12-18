#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import "../SSTConfig.h"

%hook SBNCScreenController

- (BOOL)canTurnOnScreenForNotificationRequest:(id)request {
    SSTConfig *config = [SSTConfig sst_shared];
    if ([config sst_isEnabled] &&
        [[config sst_valueForKey:@"disableNotificationWake" defaultValue:@NO] boolValue]) {
        return NO;
    }
    return %orig;
}

- (void)_turnOnScreen {
    SSTConfig *config = [SSTConfig sst_shared];
    if ([config sst_isEnabled] &&
        [[config sst_valueForKey:@"disableNotificationWake" defaultValue:@NO] boolValue]) {
        return;
    }
    %orig;
}

%end
