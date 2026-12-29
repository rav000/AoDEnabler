TARGET := iphone:clang:16.5:14.0
ARCHS := arm64 arm64e
THEOS_PACKAGE_SCHEME := rootless

include $(THEOS)/makefiles/common.mk

BUNDLE_NAME := AODEnablerPrefs
AODEnablerPrefs_FILES := AODEnablerRootListController.m
AODEnablerPrefs_FRAMEWORKS := UIKit
AODEnablerPrefs_PRIVATE_FRAMEWORKS := Preferences
AODEnablerPrefs_INSTALL_PATH := /Library/PreferenceBundles
AODEnablerPrefs_CFLAGS := -fobjc-arc

include $(THEOS_MAKE_PATH)/bundle.mk