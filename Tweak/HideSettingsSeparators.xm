#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import "../SSTConfig.h"

%hook UITableView

- (void)setSeparatorStyle:(UITableViewCellSeparatorStyle)separatorStyle {
    SSTConfig *config = [SSTConfig sst_shared];
    if ([config sst_isEnabled] &&
        [[config sst_valueForKey:@"hideSettingsSeparators" defaultValue:@NO] boolValue]) {
        separatorStyle = UITableViewCellSeparatorStyleNone;
    }
    %orig(separatorStyle);
}

%end

%ctor {
    @autoreleasepool {
        if ([[NSBundle mainBundle].bundleIdentifier isEqualToString:@"com.apple.Preferences"]) {
            %init;
        }
    }
}
