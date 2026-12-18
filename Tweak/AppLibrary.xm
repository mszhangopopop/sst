#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import "../SSTConfig.h"

@interface SBRootFolderView : UIView
- (UIViewController *)trailingCustomViewController;
@end

%hook SBRootFolderControllerConfiguration

- (BOOL)ignoresOverscrollOnLastPageOrientations {
    SSTConfig *config = [SSTConfig sst_shared];
    if ([config sst_isEnabled] &&
        [[config sst_valueForKey:@"disableAppLibrary" defaultValue:@NO] boolValue]) {
        return NO;
    }
    return %orig;
}

- (void)setIgnoresOverscrollOnLastPageOrientations:(BOOL)ignores {
    SSTConfig *config = [SSTConfig sst_shared];
    if ([config sst_isEnabled] &&
        [[config sst_valueForKey:@"disableAppLibrary" defaultValue:@NO] boolValue]) {
        ignores = NO;
    }
    %orig(ignores);
}

%end

%hook SBRootFolderView

- (NSInteger)_trailingCustomPageCount {
    SSTConfig *config = [SSTConfig sst_shared];
    if ([config sst_isEnabled] &&
        [[config sst_valueForKey:@"disableAppLibrary" defaultValue:@NO] boolValue]) {
        UIViewController *trailing = [self trailingCustomViewController];
        static Class overscrollClass;
        static dispatch_once_t onceToken;
        dispatch_once(&onceToken, ^{
            overscrollClass = NSClassFromString(@"SBHLibraryOverscrollViewController");
        });
        if (overscrollClass && [trailing isKindOfClass:overscrollClass]) {
            return 0;
        }
    }
    return %orig;
}

%end

%hook SBIconController

- (BOOL)isAppLibraryAllowed {
    SSTConfig *config = [SSTConfig sst_shared];
    if ([config sst_isEnabled] &&
        [[config sst_valueForKey:@"disableAppLibrary" defaultValue:@NO] boolValue]) {
        return NO;
    }
    return %orig;
}

- (BOOL)isAppLibrarySupported {
    SSTConfig *config = [SSTConfig sst_shared];
    if ([config sst_isEnabled] &&
        [[config sst_valueForKey:@"disableAppLibrary" defaultValue:@NO] boolValue]) {
        return NO;
    }
    return %orig;
}

- (void)iconManager:(id)iconManager rootFolderController:(id)rootFolderController didOverscrollOnLastPageByAmount:(double)amount {
    SSTConfig *config = [SSTConfig sst_shared];
    if ([config sst_isEnabled] &&
        [[config sst_valueForKey:@"disableAppLibrary" defaultValue:@NO] boolValue]) {
        return;
    }
    %orig;
}

- (void)iconManager:(id)iconManager rootFolderController:(id)rootFolderController didEndOverscrollOnLastPageWithVelocity:(double)velocity translation:(double)translation {
    SSTConfig *config = [SSTConfig sst_shared];
    if ([config sst_isEnabled] &&
        [[config sst_valueForKey:@"disableAppLibrary" defaultValue:@NO] boolValue]) {
        return;
    }
    %orig;
}

%end
