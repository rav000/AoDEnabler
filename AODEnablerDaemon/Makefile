TARGET := iphone:clang:latest:14.0
ARCHS := arm64 arm64e
THEOS_PACKAGE_SCHEME := rootless

include $(THEOS)/makefiles/common.mk

TOOL_NAME := AODEnablerd
AODEnablerd_FILES := main.m
AODEnablerd_CFLAGS := -fobjc-arc
AODEnablerd_INSTALL_PATH := /usr/libexec
AODEnablerd_CODESIGN_FLAGS := -Sentitlements.plist

include $(THEOS_MAKE_PATH)/tool.mk