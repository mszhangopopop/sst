#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import "../SSTConfig.h"

%hook SBDeviceApplicationSceneStatusBarBreadcrumbProvider

+ (BOOL)_shouldAddBreadcrumbToActivatingSceneEntity:(id)sceneEntity sceneHandle:(id)sceneHandle withTransitionContext:(id)transitionContext {
    SSTConfig *config = [SSTConfig sst_shared];
    if ([config sst_isEnabled] &&
        [[config sst_valueForKey:@"hideStatusBarBreadcrumb" defaultValue:@NO] boolValue]) {
        return NO;
    }
    return %orig;
}

%end
