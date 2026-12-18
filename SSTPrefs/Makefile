TARGET := iphone:clang:latest:15.0
ARCHS := arm64 arm64e
THEOS_PACKAGE_SCHEME ?= rootless
export THEOS_PACKAGE_SCHEME

SST_PAC_CFLAGS := $(shell clang -fno-ptrauth-objc-class-ro -fsyntax-only -x objective-c /dev/null >/dev/null 2>&1 && echo -fno-ptrauth-objc-class-ro)

include $(THEOS)/makefiles/common.mk

BUNDLE_NAME := SSTPrefs

SSTPrefs_FILES := SSTRootListController.m
SSTPrefs_CFLAGS := -fobjc-arc $(SST_PAC_CFLAGS)
SSTPrefs_FRAMEWORKS := UIKit
SSTPrefs_PRIVATE_FRAMEWORKS := Preferences
SSTPrefs_INSTALL_PATH := /Library/PreferenceBundles

include $(THEOS_MAKE_PATH)/bundle.mk
