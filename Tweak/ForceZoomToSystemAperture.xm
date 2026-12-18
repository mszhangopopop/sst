#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import "../SSTConfig.h"

%hook SBSwitcherModifier

- (BOOL)shouldZoomToSystemApertureForEvent:(id)event activeLayout:(id)activeLayout {
    SSTConfig *config = [SSTConfig sst_shared];
    if ([config sst_isEnabled] &&
        [[config sst_valueForKey:@"forceZoomToSystemAperture" defaultValue:@NO] boolValue]) {
        return YES;
    }
    return %orig;
}

%end
