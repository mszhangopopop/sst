#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import "../SSTConfig.h"

@interface CSTeachableMomentsContainerView : UIView
- (UIView *)controlCenterGrabberView;
- (UIView *)controlCenterGrabberContainerView;
- (UIView *)controlCenterGlyphContainerView;
- (UIView *)controlCenterTutorsContainerView;
@end

%hook CSTeachableMomentsContainerView

- (void)layoutSubviews {
    %orig;
    SSTConfig *config = [SSTConfig sst_shared];
    if ([config sst_isEnabled] &&
        [[config sst_valueForKey:@"hideLockScreenControlCenterGrabber" defaultValue:@NO] boolValue]) {
        UIView *views[] = {
            [self controlCenterGrabberView],
            [self controlCenterGrabberContainerView],
            [self controlCenterGlyphContainerView],
            [self controlCenterTutorsContainerView],
        };
        for (NSUInteger i = 0; i < sizeof(views) / sizeof(views[0]); i++) {
            UIView *view = views[i];
            if (view) {
                view.hidden = YES;
                view.alpha = 0;
                view.userInteractionEnabled = NO;
            }
        }
    }
}

%end
