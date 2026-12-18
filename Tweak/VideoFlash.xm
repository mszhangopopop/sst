#import <dlfcn.h>
#import "CameraPrivate.h"

static BOOL SSTInFlashHandling;

static inline BOOL SSTVideoFlashEnabled(void) {
    SSTConfig *config = [SSTConfig sst_shared];
    return [config sst_isEnabled] &&
        [[config sst_valueForKey:@"videoFlash" defaultValue:@NO] boolValue];
}

%hook CAMViewfinderViewController

- (void)_startCapturingVideoWithRequest:(id)request {
    %orig(request);
    if (SSTVideoFlashEnabled()) {
        NSInteger mode = [self _currentMode];
        NSInteger device = [self _currentDevice];
        if (device != 1 && device <= 7 && (mode == 1 || mode == 2 || mode == 5)) {
            [[self _flashButton] setAllowsAutomaticFlash:NO];
        }
    }
}

- (BOOL)_shouldShowIndicatorOfType:(NSUInteger)type forGraphConfiguration:(CAMCaptureGraphConfiguration *)configuration {
    if (SSTVideoFlashEnabled()) {
        CUCaptureController *controller = [self _captureController];
        if (type == 0) {
            NSInteger mode = [configuration mode];
            NSInteger device = [configuration device];
            if (device != 1 && device <= 7 && (mode == 1 || mode == 2 || mode == 5) &&
                ([controller isCapturingVideo] || [controller isCapturingTimelapse])) {
                return YES;
            }
        }
    }
    return %orig(type, configuration);
}

- (BOOL)_shouldHideFlashButtonForGraphConfiguration:(CAMCaptureGraphConfiguration *)configuration {
    if (SSTVideoFlashEnabled()) {
        NSInteger mode = [configuration mode];
        NSInteger device = [configuration device];
        if (device != 1 && device <= 7 && (mode == 1 || mode == 2 || mode == 5) &&
            [[self _captureController] isCapturingVideo]) {
            return NO;
        }
    }
    return %orig(configuration);
}

- (void)_updateTopBarStyleForGraphConfiguration:(CAMCaptureGraphConfiguration *)configuration capturing:(BOOL)capturing animated:(BOOL)animated {
    if (SSTVideoFlashEnabled()) {
        NSInteger device = [configuration device];
        if (device != 1 && device <= 7) {
            capturing = NO;
        }
    }
    %orig(configuration, capturing, animated);
}

- (void)_handleFlashIndicator {
    if (SSTVideoFlashEnabled()) {
        SSTInFlashHandling = YES;
        %orig;
        SSTInFlashHandling = NO;
        return;
    }
    %orig;
}

- (void)_handleUserChangedToFlashMode:(NSInteger)flashMode {
    if (SSTVideoFlashEnabled() && flashMode == 2 && SSTInFlashHandling) {
        flashMode = 1;
    }
    %orig(flashMode);
}

- (void)_updateTorchModeOnControllerForMode:(NSInteger)mode {
    if (SSTVideoFlashEnabled()) {
        SSTInFlashHandling = YES;
        %orig(mode);
        SSTInFlashHandling = NO;
        return;
    }
    %orig(mode);
}

%end

%hook CUCaptureController

- (BOOL)isCapturingVideo {
    if (SSTVideoFlashEnabled() && SSTInFlashHandling) {
        return NO;
    }
    return %orig;
}

%end

%ctor {
    @autoreleasepool {
        if ([[NSBundle mainBundle].bundleIdentifier isEqualToString:@"com.apple.camera"]) {
            dlopen("/System/Library/PrivateFrameworks/CameraUI.framework/CameraUI", RTLD_NOW);
            if (NSClassFromString(@"CAMViewfinderViewController") &&
                NSClassFromString(@"CUCaptureController")) {
                %init;
            }
        }
    }
}
