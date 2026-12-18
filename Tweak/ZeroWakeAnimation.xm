#import <Foundation/Foundation.h>
#import "../SSTConfig.h"

%hook SBScreenWakeAnimationController

+ (NSTimeInterval)backlightFadeDurationForSource:(NSInteger)source isWake:(BOOL)isWake {
    SSTConfig *config = [SSTConfig sst_shared];
    if ([config sst_isEnabled] &&
        [[config sst_valueForKey:@"zeroWakeAnimation" defaultValue:@NO] boolValue]) {
        return 0;
    }
    return %orig;
}

%end
