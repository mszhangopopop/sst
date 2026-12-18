TARGET := iphone:clang:latest:15.0
ARCHS := arm64 arm64e
THEOS_PACKAGE_SCHEME ?= rootless
export THEOS_PACKAGE_SCHEME

# 15.0/15.1 不认 class_ro 签名，能关就关
SST_PAC_CFLAGS := $(shell clang -fno-ptrauth-objc-class-ro -fsyntax-only -x objective-c /dev/null >/dev/null 2>&1 && echo -fno-ptrauth-objc-class-ro)

INSTALL_TARGET_PROCESSES := SpringBoard

include $(THEOS)/makefiles/common.mk

TWEAK_NAME := SST SSTShutterSound

SST_FILES := Tweak/AppLibrary.xm \
	Tweak/AutoCloseFolder.xm \
	Tweak/AutoDismissFaceID.xm \
	Tweak/ClearBackground.xm \
	Tweak/ConfigInit.xm \
	Tweak/DisableHomePullDownSearch.xm \
	Tweak/DisableLockScreenCamera.xm \
	Tweak/DisableLockSound.xm \
	Tweak/DisableNotificationWake.xm \
	Tweak/DisconnectWiFiBT.xm \
	Tweak/ForceZoomToSystemAperture.xm \
	Tweak/HideFocusMode.xm \
	Tweak/HideHomeBar.xm \
	Tweak/HideLockScreenButtons.xm \
	Tweak/HideLockScreenGrabber.xm \
	Tweak/HidePageDots.xm \
	Tweak/HideSettingsSeparators.xm \
	Tweak/HideStatusBarBreadcrumb.xm \
	Tweak/MsTimer.xm \
	Tweak/ScreenshotPreview.xm \
	Tweak/TapVideoConfig.xm \
	Tweak/TransparentDock.xm \
	Tweak/VideoFlash.xm \
	Tweak/VideoPauseResume.xm \
	Tweak/ZeroWakeAnimation.xm \
	SSTConfig.m
SST_CFLAGS := -fobjc-arc $(SST_PAC_CFLAGS)
SST_CXXFLAGS := -fobjc-arc $(SST_PAC_CFLAGS)
SST_FRAMEWORKS := UIKit QuartzCore CoreText CoreGraphics

SSTShutterSound_FILES := ShutterSound.xm \
	SSTConfig.m
SSTShutterSound_CFLAGS := -fobjc-arc $(SST_PAC_CFLAGS)
SSTShutterSound_CXXFLAGS := -fobjc-arc $(SST_PAC_CFLAGS)

include $(THEOS_MAKE_PATH)/tweak.mk

SUBPROJECTS += SSTPrefs
include $(THEOS_MAKE_PATH)/aggregate.mk

before-package::
	$(TARGET_CODESIGN) -S $(THEOS_STAGING_DIR)/Library/MobileSubstrate/DynamicLibraries/SST.dylib
	$(TARGET_CODESIGN) -S $(THEOS_STAGING_DIR)/Library/MobileSubstrate/DynamicLibraries/SSTShutterSound.dylib
	$(TARGET_CODESIGN) -S $(THEOS_STAGING_DIR)/Library/PreferenceBundles/SSTPrefs.bundle/SSTPrefs

ifeq ($(THEOS_PACKAGE_SCHEME),roothide)
before-package::
	perl -i -pe 's{^Icon: file:///var/jb/}{Icon: file:///}' $(THEOS_STAGING_DIR)/DEBIAN/control
endif
