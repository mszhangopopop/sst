#import <dlfcn.h>
#import "CameraPrivate.h"

%hook CAMElapsedTimeView

- (void)_updateText {
    SSTConfig *config = [SSTConfig sst_shared];
    if (![config sst_isEnabled] ||
        ![[config sst_valueForKey:@"msTimer" defaultValue:@NO] boolValue]) {
        %orig;
        return;
    }
    NSDate *start = [self valueForKey:@"__startTime"];
    NSTimeInterval elapsed = [[NSDate date] timeIntervalSinceDate:start];
    NSDate *date = [NSDate dateWithTimeIntervalSince1970:elapsed];
    static NSDateFormatter *formatter;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        formatter = [[NSDateFormatter alloc] init];
        formatter.dateFormat = @"HH:mm:ss.SS";
        formatter.timeZone = [NSTimeZone timeZoneForSecondsFromGMT:0];
    });
    [self _timeLabel].text = [formatter stringFromDate:date];
}

- (void)startTimer {
    SSTConfig *config = [SSTConfig sst_shared];
    if (![config sst_isEnabled] ||
        ![[config sst_valueForKey:@"msTimer" defaultValue:@NO] boolValue]) {
        %orig;
        return;
    }
    [[self valueForKey:@"__updateTimer"] invalidate];
    NSDate *now = [[NSDate alloc] init];
    [self setValue:now forKey:@"__startTime"];
    NSTimer *timer = [[NSTimer alloc] initWithFireDate:now
                                              interval:0.001
                                                target:self
                                              selector:@selector(_updateForTimer:)
                                              userInfo:nil
                                               repeats:YES];
    [self setValue:timer forKey:@"__updateTimer"];
    [[NSRunLoop currentRunLoop] addTimer:timer forMode:NSDefaultRunLoopMode];
    [[NSRunLoop currentRunLoop] addTimer:timer forMode:UITrackingRunLoopMode];
}

%end

%ctor {
    @autoreleasepool {
        if ([[NSBundle mainBundle].bundleIdentifier isEqualToString:@"com.apple.camera"]) {
            dlopen("/System/Library/PrivateFrameworks/CameraUI.framework/CameraUI", RTLD_NOW);
            Class elapsedClass = NSClassFromString(@"CAMElapsedTimeView");
            if (elapsedClass &&
                [elapsedClass instancesRespondToSelector:@selector(_updateText)]) {
                %init;
            }
        }
    }
}
