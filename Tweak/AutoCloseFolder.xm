#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import "../SSTConfig.h"

@interface SBHIconManager : NSObject
- (void)closeFolderAnimated:(BOOL)animated withCompletion:(void (^)(void))completion;
@end

@interface SBIconController : NSObject
+ (instancetype)sharedInstance;
- (SBHIconManager *)iconManager;
@end

%hook SBUIController

- (void)activateApplication:(id)application fromIcon:(id)icon location:(NSUInteger)location activationSettings:(id)activationSettings actions:(id)actions {
    %orig;
    SSTConfig *config = [SSTConfig sst_shared];
    if ([config sst_isEnabled] &&
        [[config sst_valueForKey:@"autoCloseFolder" defaultValue:@NO] boolValue]) {
        [[[%c(SBIconController) sharedInstance] iconManager] closeFolderAnimated:YES withCompletion:nil];
    }
}

%end
