#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import "../SSTConfig.h"

#import <objc/runtime.h>

@interface SBHomeGrabberView : UIView
@end

@interface CSHomeAffordanceView : UIView
- (UIView *)dynamicHomeAffordance;
- (UIView *)staticHomeAffordance;
- (UIView *)alwaysOnHomeAffordance;
@end

static void SSTUpdateHomeAffordance(UIView *owner, UIView *view, BOOL hide) {
    if (!view || view == owner) {
        return;
    }
    if (!hide) {
        [view.layer removeAnimationForKey:@"SST.hideHomeBar"];
    } else if (![view.layer animationForKey:@"SST.hideHomeBar"]) {
        CABasicAnimation *animation = [CABasicAnimation animationWithKeyPath:@"opacity"];
        animation.toValue = @0;
        animation.fromValue = @0;
        animation.duration = 1.0;
        animation.repeatCount = HUGE_VALF;
        [view.layer addAnimation:animation forKey:@"SST.hideHomeBar"];
    }
}

static inline BOOL SSTShouldHideHomeBar(void) {
    SSTConfig *config = [SSTConfig sst_shared];
    return [config sst_isEnabled] &&
        [[config sst_valueForKey:@"hideHomeBar" defaultValue:@NO] boolValue];
}

%hook SBHomeGrabberView

- (void)layoutSubviews {
    %orig;
    Ivar pillViewIvar = class_getInstanceVariable([self class], "_pillView");
    if (!pillViewIvar) {
        return;
    }
    UIView *pillView = object_getIvar(self, pillViewIvar);
    SSTUpdateHomeAffordance(self, pillView, SSTShouldHideHomeBar());
}

%end

%hook CSHomeAffordanceView

- (void)layoutSubviews {
    %orig;
    BOOL hide = SSTShouldHideHomeBar();
    SSTUpdateHomeAffordance(self, [self dynamicHomeAffordance], hide);
    SSTUpdateHomeAffordance(self, [self staticHomeAffordance], hide);
    SSTUpdateHomeAffordance(self, [self alwaysOnHomeAffordance], hide);
}

%end
