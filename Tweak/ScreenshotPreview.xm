#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import "../SSTConfig.h"

#import <dlfcn.h>

@interface SSDittoProcessEnvironmentDescription : NSObject
- (NSInteger)presentationMode;
@end

%hook SSScreenCapturer

+ (void)playScreenshotSound {
    SSTConfig *config = [SSTConfig sst_shared];
    if ([config sst_isEnabled] &&
        [[config sst_valueForKey:@"disableScreenshotPreview" defaultValue:@NO] boolValue]) {
        return;
    }
    %orig;
}

%end

%hook SSDittoRemoteConnection

- (void)sendDittoProcessEnvironmentDescription:(SSDittoProcessEnvironmentDescription *)description completion:(void (^)(void))completion {
    SSTConfig *config = [SSTConfig sst_shared];
    if ([config sst_isEnabled] &&
        [[config sst_valueForKey:@"disableScreenshotPreview" defaultValue:@NO] boolValue] &&
        [description presentationMode] == 0) {
        if (completion) {
            completion();
        }
        return;
    }
    %orig;
}

%end

%ctor {
    @autoreleasepool {
        if ([[NSBundle mainBundle].bundleIdentifier isEqualToString:@"com.apple.springboard"]) {
            dlopen("/System/Library/PrivateFrameworks/ScreenshotServices.framework/ScreenshotServices", RTLD_NOW);
            if (NSClassFromString(@"SSDittoRemoteConnection") &&
                NSClassFromString(@"SSScreenCapturer")) {
                %init;
            }
        }
    }
}
