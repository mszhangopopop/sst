#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import "../SSTConfig.h"

%ctor {
    @autoreleasepool {
        [SSTConfig sst_shared];
    }
}
