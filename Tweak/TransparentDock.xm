#import <UIKit/UIKit.h>
#import "../SSTConfig.h"

@interface SBDockView : UIView
- (UIView *)backgroundView;
@end

%hook SBDockView

- (void)layoutSubviews {
    %orig;
    SSTConfig *config = [SSTConfig sst_shared];
    BOOL hide = [config sst_isEnabled] &&
        [[config sst_valueForKey:@"transparentDock" defaultValue:@NO] boolValue];
    [self backgroundView].hidden = hide;
}

%end
