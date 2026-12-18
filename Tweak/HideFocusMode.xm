#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import "../SSTConfig.h"

%hook NCNotificationListCountIndicatorView

- (void)setTitleString:(NSString *)titleString {
    SSTConfig *config = [SSTConfig sst_shared];
    if ([config sst_isEnabled] &&
        [[config sst_valueForKey:@"hideFocusMode" defaultValue:@NO] boolValue]) {
        titleString = nil;
    }
    %orig(titleString);
}

- (void)setSymbolImageName:(NSString *)symbolImageName {
    SSTConfig *config = [SSTConfig sst_shared];
    if ([config sst_isEnabled] &&
        [[config sst_valueForKey:@"hideFocusMode" defaultValue:@NO] boolValue]) {
        symbolImageName = nil;
    }
    %orig(symbolImageName);
}

%end
