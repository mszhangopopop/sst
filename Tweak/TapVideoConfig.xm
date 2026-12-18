#import <CoreText/CoreText.h>
#import <dlfcn.h>
#import "CameraPrivate.h"

static NSInteger SSTResolutionGetter(id self, SEL _cmd) {
    NSInteger value;
    [objc_getAssociatedObject(self, (const void *)SSTResolutionGetter) getValue:&value];
    return value;
}

static void SSTResolutionSetter(id self, SEL _cmd, NSInteger value) {
    objc_setAssociatedObject(self, (const void *)SSTResolutionGetter,
                             [NSValue valueWithBytes:&value objCType:@encode(NSInteger)],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static NSInteger SSTFramerateGetter(id self, SEL _cmd) {
    NSInteger value;
    [objc_getAssociatedObject(self, (const void *)SSTFramerateGetter) getValue:&value];
    return value;
}

static void SSTFramerateSetter(id self, SEL _cmd, NSInteger value) {
    objc_setAssociatedObject(self, (const void *)SSTFramerateGetter,
                             [NSValue valueWithBytes:&value objCType:@encode(NSInteger)],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

%hook CAMFramerateIndicatorView

- (void)setStyle:(NSInteger)style {
    SSTConfig *config = [SSTConfig sst_shared];
    if ([config sst_isEnabled] &&
        [[config sst_valueForKey:@"tapVideoConfig" defaultValue:@NO] boolValue]) {
        [self setValue:@(style) forKey:@"_style"];
        [self _updateForAppearanceChange];
        return;
    }
    %orig(style);
}

- (void)_updateAppearance {
    SSTConfig *config = [SSTConfig sst_shared];
    if (![config sst_isEnabled] ||
        ![[config sst_valueForKey:@"tapVideoConfig" defaultValue:@NO] boolValue]) {
        %orig;
        return;
    }

    CGFloat fontSize = 0;
    if ([self layoutStyle] >= 0 && [self layoutStyle] <= 4) {
        [self _borderImageView].hidden = YES;
        fontSize = 14.0;
    }

    NSInteger fpsValue = 0;
    if ([self framerate] >= 1 && [self framerate] <= 5) {
        static const NSInteger fpsTable[] = {24, 30, 60, 120, 240};
        fpsValue = fpsTable[[self framerate] - 1];
    }
    static Class indicatorClass;
    if (!indicatorClass) {
        indicatorClass = objc_getClass("CAMControlStatusIndicator");
    }
    NSString *fpsString = [[indicatorClass integerFormatter] stringFromNumber:@(fpsValue)];

    NSString *resKey;
    switch ([self resolution]) {
        case 1:
            resKey = @"FRAMERATE_INDICATOR_720p30";
            break;
        case 2:
            resKey = @"FRAMERATE_INDICATOR_HD";
            break;
        case 3:
            resKey = @"FRAMERATE_INDICATOR_4K";
            break;
        default:
            resKey = @"";
            break;
    }
    static NSString *(*localizedString)(NSString *);
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        void *handle = dlopen("/System/Library/PrivateFrameworks/CameraUI.framework/CameraUI", RTLD_NOW);
        if (handle) {
            localizedString = (NSString *(*)(NSString *))dlsym(handle, "CAMLocalizedFrameworkString");
        }
    });
    NSString *resString = localizedString ? localizedString(resKey) : resKey;

    NSString *text = [NSString stringWithFormat:@"%@ · %@", resString, fpsString];
    UIFont *font = [UIFont cui_cameraFontOfSize:fontSize];
    UIFontDescriptor *descriptor = [[font fontDescriptor] fontDescriptorByAddingAttributes:@{
        (id)kCTFontFeatureSettingsAttribute: @{
            @"CTFeatureSelectorIdentifier": @2,
            @"CTFeatureTypeIdentifier": @35,
        },
    }];
    font = [UIFont fontWithDescriptor:descriptor size:fontSize];
    NSDictionary *attributes = @{
        (id)kCTFontAttributeName: font,
        (id)kCTKernAttributeName: @([UIFont cui_cameraKerningForFont:font]),
    };
    [self _label].attributedText = [[NSAttributedString alloc] initWithString:text attributes:attributes];
}

%end

%hook CAMCaptureCapabilities

- (BOOL)interactiveVideoFormatControlAlwaysEnabled {
    SSTConfig *config = [SSTConfig sst_shared];
    if ([config sst_isEnabled] &&
        [[config sst_valueForKey:@"tapVideoConfig" defaultValue:@NO] boolValue]) {
        return YES;
    }
    return %orig;
}

%end

%hook CAMViewfinderViewController

- (BOOL)_shouldHideFramerateIndicatorForGraphConfiguration:(CAMCaptureGraphConfiguration *)configuration {
    SSTConfig *config = [SSTConfig sst_shared];
    if ([config sst_isEnabled] &&
        [[config sst_valueForKey:@"tapVideoConfig" defaultValue:@NO] boolValue]) {
        if (![[self _captureController] isCapturingVideo] &&
            ![[self _topBar] shouldHideFramerateIndicatorForGraphConfiguration:configuration] &&
            ([configuration mode] == 1 || [configuration mode] == 2)) {
            return NO;
        }
    }
    return %orig(configuration);
}

- (void)_createFramerateIndicatorViewIfNecessary {
    %orig;
    SSTConfig *config = [SSTConfig sst_shared];
    if ([config sst_isEnabled] &&
        [[config sst_valueForKey:@"tapVideoConfig" defaultValue:@NO] boolValue]) {
        CAMFramerateIndicatorView *view = [self _framerateIndicatorView];
        if (view) {
            view.userInteractionEnabled = YES;
            UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc]
                initWithTarget:self action:@selector(changeVideoConfigurationMode:)];
            tap.numberOfTouchesRequired = 1;
            [view addGestureRecognizer:tap];
        }
    }
}

- (void)_updateFramerateIndicatorTextForGraphConfiguration:(CAMCaptureGraphConfiguration *)configuration {
    SSTConfig *config = [SSTConfig sst_shared];
    if ([config sst_isEnabled] &&
        [[config sst_valueForKey:@"tapVideoConfig" defaultValue:@NO] boolValue]) {
        CAMFramerateIndicatorView *view = [self _framerateIndicatorView];
        if (view) {
            view.resolution = [self _videoConfigurationResolutionForGraphConfiguration:configuration];
            view.framerate = [self _videoConfigurationFramerateForGraphConfiguration:configuration];
        }
    }
    %orig(configuration);
}

- (void)_createVideoConfigurationStatusIndicatorIfNecessary {
    %orig;
    SSTConfig *config = [SSTConfig sst_shared];
    if ([config sst_isEnabled] &&
        [[config sst_valueForKey:@"tapVideoConfig" defaultValue:@NO] boolValue]) {
        UIView *indicator = [self valueForKey:@"__videoConfigurationStatusIndicator"];
        if (indicator) {
            indicator.userInteractionEnabled = YES;
            UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc]
                initWithTarget:self action:@selector(changeVideoConfigurationMode:)];
            tap.numberOfTouchesRequired = 1;
            [indicator addGestureRecognizer:tap];
        }
    }
}

- (void)videoConfigurationStatusIndicatorDidTapFramerate:(id)indicator {
    SSTConfig *config = [SSTConfig sst_shared];
    if ([config sst_isEnabled] &&
        [[config sst_valueForKey:@"tapVideoConfig" defaultValue:@NO] boolValue]) {
        [self changeVideoConfigurationMode:nil];
        return;
    }
    %orig(indicator);
}

- (void)videoConfigurationStatusIndicatorDidTapResolution:(id)indicator {
    SSTConfig *config = [SSTConfig sst_shared];
    if ([config sst_isEnabled] &&
        [[config sst_valueForKey:@"tapVideoConfig" defaultValue:@NO] boolValue]) {
        [self changeVideoConfigurationMode:nil];
        return;
    }
    %orig(indicator);
}

%new
- (void)changeVideoConfigurationMode:(id)sender {
    SSTConfig *config = [SSTConfig sst_shared];
    if (![config sst_isEnabled] ||
        ![[config sst_valueForKey:@"tapVideoConfig" defaultValue:@NO] boolValue]) {
        return;
    }

    CAMCaptureGraphConfiguration *graph = [self _currentGraphConfiguration];
    NSInteger mode = [graph mode];
    NSInteger device = 0;
    switch ([graph device]) {
        case 1:
        case 5:
        case 6:
            device = 1;
            break;
        default:
            device = 0;
            break;
    }

    UIAlertController *alert = [UIAlertController
        alertControllerWithTitle:@"TapVideoConfig"
                         message:@"Select video configuration:"
                  preferredStyle:UIAlertControllerStyleActionSheet];

    static Class preferencesClass;
    if (!preferencesClass) {
        preferencesClass = objc_getClass("CAMUserPreferences");
    }
    CAMUserPreferences *preferences = [preferencesClass preferences];
    NSInteger current = mode == 2 ? [preferences slomoConfiguration]
                                  : [preferences videoConfiguration];
    static Class capabilitiesClass;
    if (!capabilitiesClass) {
        capabilitiesClass = objc_getClass("CAMCaptureCapabilities");
    }
    CAMCaptureCapabilities *capabilities = [capabilitiesClass capabilities];

    static NSString *const titles[] = {
        @"Default", @"1080p60", @"720p120", @"720p240", @"1080p120",
        @"4k30", @"720p30", @"1080p30", @"1080p240", @"4k60",
        @"4k24", @"1080p25", @"4k25", @"4k120", @"4k100",
    };
    NSMutableDictionary<NSString *, NSNumber *> *options = [NSMutableDictionary dictionary];
    for (NSInteger i = 0; i < 15; i++) {
        if (i == current) {
            continue;
        }
        if (![capabilities isSupportedVideoConfiguration:i forMode:mode device:device]) {
            continue;
        }
        NSString *title = i <= 14 ? titles[i] : @"Unknown";
        options[title] = @(i);
    }

    NSArray<NSString *> *sortedTitles = [[options allKeys]
        sortedArrayUsingSelector:@selector(localizedCaseInsensitiveCompare:)];
    __unsafe_unretained typeof(self) unsafeSelf = self;
    for (NSString *title in sortedTitles) {
        [alert addAction:[UIAlertAction actionWithTitle:title
            style:UIAlertActionStyleDefault
            handler:^(UIAlertAction *action) {
                [unsafeSelf _writeUserPreferences];
                NSNumber *value = options[title];
                CFPreferencesSetAppValue(
                    mode == 2 ? CFSTR("CAMUserPreferenceSlomoConfiguration")
                              : CFSTR("CAMUserPreferenceVideoConfiguration"),
                    (__bridge CFPropertyListRef)value,
                    CFSTR("com.apple.camera"));
                CFPreferencesAppSynchronize(CFSTR("com.apple.camera"));
                [unsafeSelf readUserPreferencesAndHandleChangesWithOverrides:nil];
            }]];
    }
    [alert addAction:[UIAlertAction actionWithTitle:@"Cancel"
        style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

%end

%ctor {
    @autoreleasepool {
        if ([[NSBundle mainBundle].bundleIdentifier isEqualToString:@"com.apple.camera"]) {
            dlopen("/System/Library/PrivateFrameworks/CameraUI.framework/CameraUI", RTLD_NOW);
            if (NSClassFromString(@"CAMViewfinderViewController") &&
                NSClassFromString(@"CAMFramerateIndicatorView")) {
                Class indicatorClass = objc_getClass("CAMFramerateIndicatorView");
                SSTAddProperty(indicatorClass, "resolution", @encode(NSInteger), NO,
                                  @selector(resolution), (IMP)SSTResolutionGetter,
                                  @selector(setResolution:), (IMP)SSTResolutionSetter);
                SSTAddProperty(indicatorClass, "framerate", @encode(NSInteger), NO,
                                  @selector(framerate), (IMP)SSTFramerateGetter,
                                  @selector(setFramerate:), (IMP)SSTFramerateSetter);
                %init;
            }
        }
    }
}
