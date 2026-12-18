#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import "../SSTConfig.h"

%hook SBSearchGesture

- (BOOL)searchScrollViewShouldRecognize:(id)scrollView {
    SSTConfig *config = [SSTConfig sst_shared];
    if ([config sst_isEnabled] &&
        [[config sst_valueForKey:@"disableHomePullDownSearch" defaultValue:@NO] boolValue]) {
        return NO;
    }
    return %orig;
}

- (void)revealAnimated:(BOOL)animated {
    SSTConfig *config = [SSTConfig sst_shared];
    if ([config sst_isEnabled] &&
        [[config sst_valueForKey:@"disableHomePullDownSearch" defaultValue:@NO] boolValue]) {
        return;
    }
    %orig;
}

%end
