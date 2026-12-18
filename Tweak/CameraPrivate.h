#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <stdio.h>
#import "../SSTConfig.h"

typedef struct {
    CGFloat red;
    CGFloat green;
    CGFloat blue;
    CGFloat alpha;
} SSTColorComponents;

@interface CAMCaptureGraphConfiguration : NSObject
- (NSInteger)mode;
- (NSInteger)device;
- (NSInteger)devicePosition;
- (NSInteger)videoEncodingBehavior;
@end

@interface CUCaptureController : NSObject
- (BOOL)isCapturingVideo;
- (BOOL)isCapturingTimelapse;
- (BOOL)isCapturingCTMVideo;
- (id)_captureEngine;
@end

@interface CAMTopBar : UIView
- (BOOL)shouldHideFramerateIndicatorForGraphConfiguration:(CAMCaptureGraphConfiguration *)configuration;
@end

@interface CAMFlashButton : UIButton
- (void)setAllowsAutomaticFlash:(BOOL)allows;
@end

@interface CUShutterButton : UIButton
+ (instancetype)smallShutterButton;
+ (instancetype)smallShutterButtonWithLayoutStyle:(NSInteger)layoutStyle;
- (NSInteger)mode;
- (void)setMode:(NSInteger)mode;
- (UIView *)_innerView;
- (UIColor *)_colorForMode:(NSInteger)mode;
- (UIColor *)_innerCircleColorForMode:(NSInteger)mode spinning:(BOOL)spinning;
- (void)setTappableEdgeInsets:(UIEdgeInsets)insets;
@end

@interface CAMFramerateIndicatorView : UIView
- (NSInteger)layoutStyle;
- (UIView *)_borderImageView;
- (UILabel *)_label;
- (void)_updateForAppearanceChange;
- (NSInteger)resolution;
- (void)setResolution:(NSInteger)resolution;
- (NSInteger)framerate;
- (void)setFramerate:(NSInteger)framerate;
@end

@interface CAMElapsedTimeView : UIView
- (UILabel *)_timeLabel;
- (BOOL)usingBadgeAppearance;
- (UIColor *)_backgroundRedColor;
- (UIImageView *)_recordingImageView;
- (void)pauseTimer;
- (void)resumeTimer;
- (void)updateUI:(BOOL)paused recording:(BOOL)recording;
@end

@interface CAMBottomBar : UIView
+ (BOOL)wantsVerticalBarForLayoutStyle:(NSInteger)layoutStyle;
- (CUShutterButton *)shutterButton;
- (NSInteger)layoutStyle;
- (CUShutterButton *)pauseResumeDuringVideoButton;
- (void)setPauseResumeDuringVideoButton:(CUShutterButton *)button;
- (void)_layoutPauseResumeDuringVideoButtonForLayoutStyle:(long)layoutStyle;
@end

@interface CAMFullscreenViewfinder : UIView
- (CAMBottomBar *)bottomBar;
@end

@interface CAMDynamicShutterControl : UIView
- (UIView *)_centerOuterView;
- (void)_updateRendererShapes;
- (CUShutterButton *)pauseResumeDuringVideoButton;
- (void)setPauseResumeDuringVideoButton:(CUShutterButton *)button;
- (BOOL)overrideShutterButtonColor;
- (void)setOverrideShutterButtonColor:(BOOL)override;
@end

@interface CAMViewfinderViewController : UIViewController
- (CUCaptureController *)_captureController;
- (CAMTopBar *)_topBar;
- (CAMFlashButton *)_flashButton;
- (CAMElapsedTimeView *)_elapsedTimeView;
- (CUShutterButton *)_shutterButton;
- (CAMCaptureGraphConfiguration *)_currentGraphConfiguration;
- (NSInteger)_currentMode;
- (NSInteger)_currentDevice;
- (NSInteger)_layoutStyle;
- (CAMFramerateIndicatorView *)_framerateIndicatorView;
- (CAMFullscreenViewfinder *)viewfinderView;
- (NSInteger)_videoConfigurationResolutionForGraphConfiguration:(CAMCaptureGraphConfiguration *)configuration;
- (NSInteger)_videoConfigurationFramerateForGraphConfiguration:(CAMCaptureGraphConfiguration *)configuration;
- (BOOL)isEmulatingImagePicker;
- (BOOL)_shouldCreateAndEmbedControls;
- (BOOL)_shouldHideStillDuringVideoButtonForGraphConfiguration:(CAMCaptureGraphConfiguration *)configuration;
- (BOOL)_isSpatialVideoInVideoModeActiveForMode:(NSInteger)mode devicePosition:(NSInteger)devicePosition;
- (void)_writeUserPreferences;
- (void)readUserPreferencesAndHandleChangesWithOverrides:(id)overrides;
- (void)changeVideoConfigurationMode:(id)sender;
- (CUShutterButton *)_pauseResumeDuringVideoButton;
- (void)set_pauseResumeDuringVideoButton:(CUShutterButton *)button;
- (void)_updatePauseResumeDuringVideoButton:(BOOL)paused;
- (void)_createPauseResumeDuringVideoButtonIfNecessary;
- (void)_embedPauseResumeDuringVideoButtonWithLayoutStyle:(long)layoutStyle;
- (void)handlePauseResumeDuringVideoButtonPressed:(id)sender;
@end

@interface CAMCaptureCapabilities : NSObject
+ (instancetype)capabilities;
- (BOOL)isSupportedVideoConfiguration:(NSInteger)configuration forMode:(NSInteger)mode device:(NSInteger)device;
@end

@interface CAMUserPreferences : NSObject
+ (instancetype)preferences;
- (NSInteger)videoConfiguration;
- (NSInteger)slomoConfiguration;
@end

@interface CAMControlStatusIndicator : UIView
+ (NSNumberFormatter *)integerFormatter;
@end

@interface UIFont (CameraUIAdditions)
+ (UIFont *)cui_cameraFontOfSize:(CGFloat)size;
+ (CGFloat)cui_cameraKerningForFont:(UIFont *)font;
@end

@interface UIImage (CameraUIAdditions)
- (UIImage *)_flatImageWithColor:(UIColor *)color;
@end

@interface UIView (CameraUIAdditions)
- (BOOL)_shouldReverseLayoutDirection;
- (CGRect)alignmentRectForFrame:(CGRect)frame;
- (CGRect)frameForAlignmentRect:(CGRect)alignmentRect;
@end

@interface AVCaptureMovieFileOutput : NSObject
- (BOOL)isRecordingPaused;
- (void)pauseRecording;
- (void)resumeRecording;
@end

static inline void SSTAddProperty(Class cls, const char *name, const char *type,
                                     BOOL strong, SEL getter, IMP getterIMP,
                                     SEL setter, IMP setterIMP) {
    objc_property_attribute_t attributes[3];
    attributes[0].name = "T";
    attributes[0].value = type;
    NSUInteger count = 1;
    if (strong) {
        attributes[count].name = "&";
        attributes[count].value = "";
        count++;
    }
    attributes[count].name = "N";
    attributes[count].value = "";
    count++;
    class_addProperty(cls, name, attributes, (unsigned int)count);

    char encoding[1024];
    snprintf(encoding, sizeof(encoding), "%s@:", type[0] == '@' ? "@" : type);
    class_addMethod(cls, getter, getterIMP, encoding);
    snprintf(encoding, sizeof(encoding), "v@:%s", type[0] == '@' ? "@" : type);
    class_addMethod(cls, setter, setterIMP, encoding);
}

extern "C" CGRect UIRectIntegralWithScale(CGRect rect, CGFloat scale);
extern "C" CGFloat UIRoundToViewScale(CGFloat value, UIView *view);

@interface NSObject (SSTCamera)
- (AVCaptureMovieFileOutput *)movieFileOutput;
- (void)renderIfNecessary;
@end
