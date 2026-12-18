#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import "../SSTConfig.h"

#import <objc/runtime.h>

static char SSTOriginalHiddenKey;
static char SSTOriginalAlphaKey;

static void SSTUpdatePageControl(UIView *view) {
    if (!view) {
        return;
    }
    NSNumber *originalHidden = objc_getAssociatedObject(view, &SSTOriginalHiddenKey);
    if (!originalHidden) {
        originalHidden = @(view.hidden);
        objc_setAssociatedObject(view, &SSTOriginalHiddenKey, originalHidden, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    NSNumber *originalAlpha = objc_getAssociatedObject(view, &SSTOriginalAlphaKey);
    if (!originalAlpha) {
        originalAlpha = @(view.alpha);
        objc_setAssociatedObject(view, &SSTOriginalAlphaKey, originalAlpha, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }

    SSTConfig *config = [SSTConfig sst_shared];
    BOOL hide = [config sst_isEnabled] &&
        [[config sst_valueForKey:@"hidePageDots" defaultValue:@NO] boolValue];
    view.hidden = hide ? YES : [originalHidden boolValue];
    view.alpha = hide ? 0 : [originalAlpha doubleValue];
}

%hook SBIconListPageControl

- (void)didMoveToWindow {
    %orig;
    SSTUpdatePageControl((UIView *)self);
}

- (void)layoutSubviews {
    %orig;
    SSTUpdatePageControl((UIView *)self);
}

%end
