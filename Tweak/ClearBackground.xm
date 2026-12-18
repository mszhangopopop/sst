#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import "../SSTConfig.h"
#import "../SSTClearBackgroundGestureTarget.h"

@interface SBRootFolderView : UIView
@end

@interface SBFluidSwitcherViewController : UIViewController
@end

@interface SBMainSwitcherControllerCoordinator : NSObject
@end

@interface SBAppLayout : NSObject
- (NSArray *)allItems;
@end

@interface SBDisplayItem : NSObject
- (NSString *)bundleIdentifier;
@end

@interface SBSwitcherController : NSObject
+ (instancetype)sharedInstance;
- (NSArray<SBAppLayout *> *)recentAppLayouts;
- (void)_deleteAppLayoutsMatchingBundleIdentifier:(NSString *)bundleIdentifier;
- (BOOL)isAnySwitcherVisible;
@end

@interface SBMediaController : NSObject
+ (instancetype)sharedInstance;
- (BOOL)isPlaying;
- (id)nowPlayingApplication;
@end

static BOOL SSTBoolForKey(NSString *key) {
    SSTConfig *config = [SSTConfig sst_shared];
    if (![config sst_isEnabled]) {
        return NO;
    }
    return [[config sst_valueForKey:key defaultValue:@NO] boolValue];
}

static SBSwitcherController *SSTSwitcherSharedInstance(void) {
    Class cls;
    if (@available(iOS 16.0, *)) {
        static Class coordinatorClass;
        if (!coordinatorClass) {
            coordinatorClass = objc_getClass("SBMainSwitcherControllerCoordinator");
        }
        cls = coordinatorClass;
    } else {
        static Class switcherClass;
        if (!switcherClass) {
            switcherClass = objc_getClass("SBMainSwitcherViewController");
        }
        cls = switcherClass;
    }
    return [cls sharedInstance];
}

static void SSTClearBackground(void) {
    NSString *raw = [[SSTConfig sst_shared]
        sst_valueForKey:@"clearBackgroundWhitelist" defaultValue:@""];
    NSMutableSet<NSString *> *whitelist = [NSMutableSet set];
    for (NSString *part in [raw componentsSeparatedByString:@","]) {
        NSString *bundleIdentifier = [part stringByTrimmingCharactersInSet:
            [NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (bundleIdentifier.length) {
            [whitelist addObject:bundleIdentifier];
        }
    }

    SBSwitcherController *switcher = SSTSwitcherSharedInstance();
    NSMutableSet<NSString *> *targets = [NSMutableSet set];
    for (SBAppLayout *layout in [[switcher recentAppLayouts] copy]) {
        for (SBDisplayItem *item in [layout allItems]) {
            NSString *bundleIdentifier = [item bundleIdentifier];
            if (bundleIdentifier.length &&
                ![bundleIdentifier isEqualToString:@"com.apple.springboard"] &&
                ![whitelist containsObject:bundleIdentifier]) {
                [targets addObject:bundleIdentifier];
            }
        }
    }

    NSString *nowPlayingBundleIdentifier = nil;
    if (SSTBoolForKey(@"clearBackgroundPreserveNowPlaying")) {
        static Class mediaClass;
        if (!mediaClass) {
            mediaClass = objc_getClass("SBMediaController");
        }
        SBMediaController *media = [mediaClass sharedInstance];
        if ([media isPlaying]) {
            nowPlayingBundleIdentifier = [[media nowPlayingApplication] bundleIdentifier];
        }
    }

    for (NSString *bundleIdentifier in targets) {
        if (![bundleIdentifier isEqualToString:nowPlayingBundleIdentifier]) {
            [switcher _deleteAppLayoutsMatchingBundleIdentifier:bundleIdentifier];
        }
    }
}

@implementation SSTClearBackgroundGestureTarget

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)recognizer shouldReceiveTouch:(UITouch *)touch {
    if (!SSTBoolForKey(@"clearBackgroundLongPress")) {
        return NO;
    }
    static Class iconViewClass;
    if (!iconViewClass) {
        iconViewClass = objc_getClass("SBIconView");
    }
    for (UIView *view = touch.view; view; view = view.superview) {
        if ([view isKindOfClass:iconViewClass]) {
            return NO;
        }
    }
    return YES;
}

- (void)sst_clearFromLongPress:(UILongPressGestureRecognizer *)recognizer {
    if (recognizer.state == UIGestureRecognizerStateBegan &&
        SSTBoolForKey(@"clearBackgroundLongPress")) {
        SSTClearBackground();
    }
}

@end

static __weak UIViewController *SSTSwitcherViewController;
static char SSTGestureTargetKey;
static char SSTClearButtonKey;

static void SSTUpdateClearButton(UIViewController *viewController, BOOL visible) {
    if (!viewController) {
        return;
    }
    UIView *view = viewController.view;
    UIButton *button = objc_getAssociatedObject(view, &SSTClearButtonKey);
    if (!button) {
        return;
    }
    button.hidden = visible ? !SSTBoolForKey(@"clearBackgroundSwitcherButton") : YES;
    [view bringSubviewToFront:button];
}

%hook SBRootFolderView

- (void)didMoveToWindow {
    %orig;
    if (objc_getAssociatedObject(self, &SSTGestureTargetKey)) {
        return;
    }
    SSTClearBackgroundGestureTarget *target = [[SSTClearBackgroundGestureTarget alloc] init];
    UILongPressGestureRecognizer *recognizer = [[UILongPressGestureRecognizer alloc]
        initWithTarget:target action:@selector(sst_clearFromLongPress:)];
    recognizer.minimumPressDuration = 0.5;
    recognizer.cancelsTouchesInView = NO;
    recognizer.delaysTouchesBegan = NO;
    recognizer.delaysTouchesEnded = NO;
    recognizer.delegate = target;
    [self addGestureRecognizer:recognizer];
    objc_setAssociatedObject(self, &SSTGestureTargetKey, target,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

%end

%group SwitcherHooks

%hook SBFluidSwitcherViewController

- (void)viewWillAppear:(BOOL)animated {
    %orig;
    SSTSwitcherViewController = self;
    UIView *view = [(UIViewController *)self view];
    UIButton *button = objc_getAssociatedObject(view, &SSTClearButtonKey);
    if (!button && SSTBoolForKey(@"clearBackgroundSwitcherButton")) {
        button = [UIButton buttonWithType:UIButtonTypeCustom];
        [button setImage:[UIImage systemImageNamed:@"trash"] forState:UIControlStateNormal];
        button.tintColor = [UIColor whiteColor];
        button.accessibilityLabel = @"清除后台应用";
        button.backgroundColor = [UIColor clearColor];
        button.hidden = YES;
        button.translatesAutoresizingMaskIntoConstraints = NO;
        [button addAction:[UIAction actionWithHandler:^(UIAction *action) {
            if (SSTBoolForKey(@"clearBackgroundSwitcherButton")) {
                SSTClearBackground();
            }
        }] forControlEvents:UIControlEventTouchUpInside];
        [view addSubview:button];
        [NSLayoutConstraint activateConstraints:@[
            [button.centerXAnchor constraintEqualToAnchor:view.centerXAnchor],
            [button.bottomAnchor constraintEqualToAnchor:view.safeAreaLayoutGuide.bottomAnchor
                                                constant:-22.0],
            [button.widthAnchor constraintEqualToConstant:89.0],
            [button.heightAnchor constraintEqualToConstant:44.0],
        ]];
        objc_setAssociatedObject(view, &SSTClearButtonKey, button,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    SSTUpdateClearButton(self, NO);
}

- (void)viewWillDisappear:(BOOL)animated {
    SSTUpdateClearButton(self, NO);
    %orig;
}

- (void)viewDidLayoutSubviews {
    %orig;
    UIView *view = [(UIViewController *)self view];
    UIButton *button = objc_getAssociatedObject(view, &SSTClearButtonKey);
    if (button) {
        if (!SSTBoolForKey(@"clearBackgroundSwitcherButton")) {
            button.hidden = YES;
        }
        [view bringSubviewToFront:button];
    }
}

%end

%hook SBMainSwitcherControllerCoordinator

- (void)layoutStateTransitionCoordinator:(id)coordinator transitionDidBeginWithTransitionContext:(id)context {
    SSTUpdateClearButton(SSTSwitcherViewController, NO);
    %orig;
}

- (void)layoutStateTransitionCoordinator:(id)coordinator transitionDidEndWithTransitionContext:(id)context {
    %orig;
    SSTUpdateClearButton(SSTSwitcherViewController,
                            [SSTSwitcherSharedInstance() isAnySwitcherVisible]);
}

%end

%end

%ctor {
    @autoreleasepool {
        if ([[NSBundle mainBundle].bundleIdentifier isEqualToString:@"com.apple.springboard"]) {
            Class viewClass;
            Class coordinatorClass;
            if (@available(iOS 16.0, *)) {
                viewClass = objc_getClass("SBFluidSwitcherViewController");
                coordinatorClass = objc_getClass("SBMainSwitcherControllerCoordinator");
            } else {
                viewClass = objc_getClass("SBMainSwitcherViewController");
                coordinatorClass = objc_getClass("SBMainSwitcherViewController");
            }
            %init(SwitcherHooks,
                  SBFluidSwitcherViewController = viewClass,
                  SBMainSwitcherControllerCoordinator = coordinatorClass);
            %init;
        }
    }
}
