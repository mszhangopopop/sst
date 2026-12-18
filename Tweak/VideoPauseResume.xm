#import <QuartzCore/QuartzCore.h>
#import <dlfcn.h>
#import "CameraPrivate.h"

static CUShutterButton *SSTDynButtonGetter(id self, SEL _cmd) {
    return objc_getAssociatedObject(self, (const void *)SSTDynButtonGetter);
}

static void SSTDynButtonSetter(id self, SEL _cmd, CUShutterButton *button) {
    objc_setAssociatedObject(self, (const void *)SSTDynButtonGetter, button,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static BOOL SSTOverrideColorGetter(id self, SEL _cmd) {
    BOOL value;
    [objc_getAssociatedObject(self, (const void *)SSTOverrideColorGetter) getValue:&value];
    return value;
}

static void SSTOverrideColorSetter(id self, SEL _cmd, BOOL value) {
    objc_setAssociatedObject(self, (const void *)SSTOverrideColorGetter,
                             [NSValue valueWithBytes:&value objCType:@encode(BOOL)],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static CUShutterButton *SSTBarButtonGetter(id self, SEL _cmd) {
    return objc_getAssociatedObject(self, (const void *)SSTBarButtonGetter);
}

static void SSTBarButtonSetter(id self, SEL _cmd, CUShutterButton *button) {
    objc_setAssociatedObject(self, (const void *)SSTBarButtonGetter, button,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static CUShutterButton *SSTVCButtonGetter(id self, SEL _cmd) {
    return objc_getAssociatedObject(self, (const void *)SSTVCButtonGetter);
}

static void SSTVCButtonSetter(id self, SEL _cmd, CUShutterButton *button) {
    objc_setAssociatedObject(self, (const void *)SSTVCButtonGetter, button,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static void SSTLayoutPauseButton(UIView *host, CUShutterButton *button,
                                    UIView *reference, BOOL flag, CGFloat scale) {
    CGSize size = [button intrinsicContentSize];
    CGRect integral = UIRectIntegralWithScale(CGRectMake(0, 0, size.width, size.height), scale);
    CGRect referenceAlignment = [reference alignmentRectForFrame:reference.frame];
    CGFloat y = UIRoundToViewScale(CGRectGetMidY(referenceAlignment) - size.height * 0.5, host);
    CGRect bounds = host.bounds;
    CGFloat x;
    if (([host _shouldReverseLayoutDirection] | flag) == 1) {
        x = CGRectGetMinX(bounds) + 15.0;
    } else {
        x = CGRectGetMaxX(bounds) - size.width - 15.0;
    }
    [button setTappableEdgeInsets:UIEdgeInsetsMake(20, 20, 20, 20)];
    [button setFrame:[button frameForAlignmentRect:
        CGRectMake(x, y, integral.size.width, integral.size.height)]];
}

static BOOL SSTShouldHidePauseButton(CAMViewfinderViewController *controller) {
    SSTConfig *config = [SSTConfig sst_shared];
    if (![config sst_isEnabled] ||
        ![[config sst_valueForKey:@"videoPauseResume" defaultValue:@NO] boolValue]) {
        return YES;
    }
    CAMCaptureGraphConfiguration *graph = [controller _currentGraphConfiguration];
    if (!graph) {
        return NO;
    }
    if ([controller respondsToSelector:
            @selector(_isSpatialVideoInVideoModeActiveForMode:devicePosition:)] &&
        [controller _isSpatialVideoInVideoModeActiveForMode:[graph mode]
                                            devicePosition:[graph devicePosition]]) {
        return YES;
    }
    if ([graph videoEncodingBehavior] <= 1) {
        if ([[controller _captureController] isCapturingCTMVideo]) {
            return YES;
        }
        return [controller _shouldHideStillDuringVideoButtonForGraphConfiguration:graph];
    }
    return YES;
}

%hook CAMDynamicShutterControl

- (SSTColorComponents)_innerShapeColor {
    SSTColorComponents color = %orig;
    if ([self overrideShutterButtonColor]) {
        CGFloat red, green, blue;
        [[UIColor systemYellowColor] getRed:&red green:&green blue:&blue alpha:NULL];
        color.red = red;
        color.green = green;
        color.blue = blue;
    }
    return color;
}

- (void)layoutSubviews {
    %orig;
    SSTLayoutPauseButton(self, [self pauseResumeDuringVideoButton],
                            [self _centerOuterView], YES,
                            self.traitCollection.displayScale);
}

%end

%hook CAMElapsedTimeView

%new
- (void)pauseTimer {
    NSTimer *timer = [self valueForKey:@"__updateTimer"];
    if (timer) {
        objc_setAssociatedObject(timer, (const void *)@"NSTimerPauseDate", [NSDate date],
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(timer, (const void *)@"NSTimerPreviousFireDate", timer.fireDate,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        timer.fireDate = [NSDate distantFuture];
    }
}

%new
- (void)resumeTimer {
    NSTimer *timer = [self valueForKey:@"__updateTimer"];
    NSDate *pauseDate = objc_getAssociatedObject(timer, (const void *)@"NSTimerPauseDate");
    NSDate *previousFireDate = objc_getAssociatedObject(timer, (const void *)@"NSTimerPreviousFireDate");
    NSTimeInterval pausedFor = -[pauseDate timeIntervalSinceNow];
    timer.fireDate = [NSDate dateWithTimeInterval:pausedFor sinceDate:previousFireDate];
    NSDate *start = [self valueForKey:@"__startTime"];
    [self setValue:[NSDate dateWithTimeInterval:pausedFor sinceDate:start]
            forKey:@"__startTime"];
}

%new
- (void)updateUI:(BOOL)paused recording:(BOOL)recording {
    BOOL badge = [self respondsToSelector:@selector(usingBadgeAppearance)]
        ? [self usingBadgeAppearance] : NO;
    UIColor *red = [self respondsToSelector:@selector(_backgroundRedColor)]
        ? [self _backgroundRedColor] : [UIColor redColor];
    id backgroundView = [self valueForKey:@"_backgroundView"];

    if (badge) {
        UIColor *tint;
        if (paused) {
            tint = [UIColor systemYellowColor];
        } else if (recording) {
            tint = red;
        } else {
            tint = [UIColor clearColor];
        }
        [backgroundView setTintColor:tint];
        return;
    }

    UIColor *imageColor;
    UIColor *textColor;
    if (paused) {
        imageColor = [UIColor systemYellowColor];
        textColor = [UIColor systemYellowColor];
    } else {
        imageColor = red;
        textColor = [UIColor whiteColor];
    }
    [self _timeLabel].textColor = textColor;
    if ([self respondsToSelector:@selector(_recordingImageView)]) {
        UIImageView *recordingView = [self _recordingImageView];
        if (recordingView) {
            [recordingView setImage:[[recordingView image] _flatImageWithColor:imageColor]];
        }
    }
    if (backgroundView) {
        [backgroundView setImage:[(UIImage *)[backgroundView image] _flatImageWithColor:imageColor]];
    }
}

- (void)endTimer {
    NSTimer *timer = [self valueForKey:@"__updateTimer"];
    if (timer) {
        objc_setAssociatedObject(timer, (const void *)@"NSTimerPauseDate", nil,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(timer, (const void *)@"NSTimerPreviousFireDate", nil,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [self updateUI:NO recording:NO];
        %orig;
    }
}

%end

%hook CAMBottomBar

%new
- (void)_layoutPauseResumeDuringVideoButtonForLayoutStyle:(long)layoutStyle {
    if ([[self class] wantsVerticalBarForLayoutStyle:layoutStyle]) {
        CGRect frame = self.frame;
        CGFloat y = CGRectGetMaxY(frame) - 126.0;
        CGFloat x = CGRectGetWidth(frame) * 0.5 - 23.5;
        [self pauseResumeDuringVideoButton].frame = CGRectMake(x, y, 47.0, 47.0);
    } else {
        SSTLayoutPauseButton(self, [self pauseResumeDuringVideoButton],
                                [self shutterButton], NO,
                                self.traitCollection.displayScale);
    }
}

- (void)layoutSubviews {
    %orig;
    if ([self respondsToSelector:@selector(layoutStyle)]) {
        [self _layoutPauseResumeDuringVideoButtonForLayoutStyle:[self layoutStyle]];
    }
}

%end

%hook CAMViewfinderViewController

- (void)_createVideoControlsIfNecessary {
    %orig;
    [self _createPauseResumeDuringVideoButtonIfNecessary];
}

%new
- (void)_updatePauseResumeDuringVideoButton:(BOOL)paused {
    CUShutterButton *button = [self _pauseResumeDuringVideoButton];
    UIView *inner = [button _innerView];
    UIView *pauseIcon = [button viewWithTag:2024];
    inner.hidden = !paused;
    pauseIcon.hidden = paused;
}

%new
- (void)_createPauseResumeDuringVideoButtonIfNecessary {
    SSTConfig *config = [SSTConfig sst_shared];
    if (![config sst_isEnabled] ||
        ![[config sst_valueForKey:@"videoPauseResume" defaultValue:@NO] boolValue]) {
        return;
    }
    if ([self _pauseResumeDuringVideoButton]) {
        return;
    }

    NSInteger layoutStyle = [self _layoutStyle];
    static Class shutterClass;
    if (!shutterClass) {
        shutterClass = objc_getClass("CUShutterButton");
    }
    CUShutterButton *button;
    if ([shutterClass respondsToSelector:@selector(smallShutterButtonWithLayoutStyle:)]) {
        button = [shutterClass smallShutterButtonWithLayoutStyle:layoutStyle];
    } else {
        button = [shutterClass smallShutterButton];
    }

    UIView *inner = [button _innerView];
    UIImage *image = [UIImage systemImageNamed:@"pause.fill"
        withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:24.0]];
    UIImageView *icon = [[UIImageView alloc] initWithImage:image];
    icon.tintColor = [UIColor whiteColor];
    icon.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    icon.contentMode = UIViewContentModeCenter;
    icon.frame = inner.bounds;
    icon.tag = 2024;
    [button addSubview:icon];
    inner.hidden = YES;

    [self set_pauseResumeDuringVideoButton:button];
    [button addTarget:self
               action:@selector(handlePauseResumeDuringVideoButtonPressed:)
     forControlEvents:UIControlEventTouchUpInside];
    button.mode = 1;
    button.exclusiveTouch = YES;
    [self _embedPauseResumeDuringVideoButtonWithLayoutStyle:layoutStyle];
}

%new
- (void)_embedPauseResumeDuringVideoButtonWithLayoutStyle:(long)layoutStyle {
    CUShutterButton *button = [self _pauseResumeDuringVideoButton];
    BOOL hideFromBar = layoutStyle == 2 ? YES : [self isEmulatingImagePicker];
    id host;
    if ([self _shouldCreateAndEmbedControls]) {
        host = [[self viewfinderView] bottomBar];
    } else {
        host = [self valueForKey:@"_dynamicShutterControl"];
    }
    if (hideFromBar) {
        [host setPauseResumeDuringVideoButton:nil];
    } else if ([host pauseResumeDuringVideoButton] != button) {
        [[host pauseResumeDuringVideoButton] removeFromSuperview];
        [host setPauseResumeDuringVideoButton:button];
        [host addSubview:button];
    }
}

%new
- (void)handlePauseResumeDuringVideoButtonPressed:(id)sender {
    CUCaptureController *controller = [self _captureController];
    if ([controller isCapturingCTMVideo]) {
        return;
    }
    if (![controller isCapturingVideo]) {
        return;
    }
    AVCaptureMovieFileOutput *movieOutput = [[controller _captureEngine] movieFileOutput];
    if (!movieOutput) {
        return;
    }

    BOOL wasPaused = [movieOutput isRecordingPaused];
    CAMElapsedTimeView *elapsed = [self _elapsedTimeView];
    if (!elapsed) {
        elapsed = [self.view valueForKey:@"_elapsedTimeView"];
    }
    BOOL nowPaused = !wasPaused;
    [elapsed updateUI:nowPaused recording:YES];

    CUShutterButton *shutter = [self _shutterButton];
    if (shutter) {
        UIColor *color;
        if (!wasPaused) {
            color = [UIColor systemYellowColor];
        } else if ([shutter respondsToSelector:@selector(_innerCircleColorForMode:spinning:)]) {
            color = [shutter _innerCircleColorForMode:[shutter mode] spinning:NO];
        } else {
            color = [shutter _colorForMode:[shutter mode]];
        }
        [shutter _innerView].layer.backgroundColor = color.CGColor;
    }

    id dynamic = [self valueForKey:@"_dynamicShutterControl"];
    if (dynamic) {
        if (!wasPaused) {
            [dynamic setOverrideShutterButtonColor:YES];
        }
        [dynamic _updateRendererShapes];
        id renderer = [dynamic valueForKey:@"_liquidShutterRenderer"];
        if ([renderer respondsToSelector:@selector(renderIfNecessary)]) {
            [renderer renderIfNecessary];
        } else {
            [dynamic _updateRendererShapes];
        }
        [dynamic setOverrideShutterButtonColor:NO];
    }

    [self _updatePauseResumeDuringVideoButton:nowPaused];
    if (!wasPaused) {
        [elapsed pauseTimer];
        [movieOutput pauseRecording];
    } else {
        [elapsed resumeTimer];
        [movieOutput resumeRecording];
    }
}

- (void)updateControlVisibilityAnimated:(BOOL)animated {
    %orig(animated);
    BOOL hide = SSTShouldHidePauseButton(self);
    [self _pauseResumeDuringVideoButton].alpha = hide ? 0.0 : 1.0;
    if (!hide) {
        [self _updatePauseResumeDuringVideoButton:NO];
    }
}

- (void)_showControlsForGraphConfiguration:(id)configuration animated:(BOOL)animated {
    %orig(configuration, animated);
    BOOL hide = SSTShouldHidePauseButton(self);
    [self _pauseResumeDuringVideoButton].alpha = hide ? 0.0 : 1.0;
    if (!hide) {
        [self _updatePauseResumeDuringVideoButton:NO];
    }
}

- (void)_hideControlsForGraphConfiguration:(id)configuration animated:(BOOL)animated {
    %orig(configuration, animated);
    BOOL hide = SSTShouldHidePauseButton(self);
    [self _pauseResumeDuringVideoButton].alpha = hide ? 0.0 : 1.0;
}

%end

%ctor {
    @autoreleasepool {
        if ([[NSBundle mainBundle].bundleIdentifier isEqualToString:@"com.apple.camera"]) {
            dlopen("/System/Library/PrivateFrameworks/CameraUI.framework/CameraUI", RTLD_NOW);
            if (NSClassFromString(@"CAMViewfinderViewController") &&
                NSClassFromString(@"CUShutterButton")) {
                Class dynamicClass = objc_getClass("CAMDynamicShutterControl");
                SSTAddProperty(dynamicClass, "pauseResumeDuringVideoButton",
                                  "@\"CUShutterButton\"", YES,
                                  @selector(pauseResumeDuringVideoButton), (IMP)SSTDynButtonGetter,
                                  @selector(setPauseResumeDuringVideoButton:), (IMP)SSTDynButtonSetter);
                SSTAddProperty(dynamicClass, "overrideShutterButtonColor",
                                  @encode(BOOL), NO,
                                  @selector(overrideShutterButtonColor), (IMP)SSTOverrideColorGetter,
                                  @selector(setOverrideShutterButtonColor:), (IMP)SSTOverrideColorSetter);

                Class bottomBarClass = objc_getClass("CAMBottomBar");
                SSTAddProperty(bottomBarClass, "pauseResumeDuringVideoButton",
                                  "@\"CUShutterButton\"", YES,
                                  @selector(pauseResumeDuringVideoButton), (IMP)SSTBarButtonGetter,
                                  @selector(setPauseResumeDuringVideoButton:), (IMP)SSTBarButtonSetter);

                Class viewfinderClass = objc_getClass("CAMViewfinderViewController");
                SSTAddProperty(viewfinderClass, "_pauseResumeDuringVideoButton",
                                  "@\"CUShutterButton\"", YES,
                                  @selector(_pauseResumeDuringVideoButton), (IMP)SSTVCButtonGetter,
                                  @selector(set_pauseResumeDuringVideoButton:), (IMP)SSTVCButtonSetter);

                %init;
            }
        }
    }
}
