TARGET := iphone:clang:latest:15.0
ARCHS := arm64 arm64e
INSTALL_TARGET_PROCESSES := WeChat

include $(THEOS)/makefiles/common.mk

TWEAK_NAME := WeChatPlus

WeChatPlus_FILES := Tweak.xm
WeChatPlus_FRAMEWORKS := UIKit Foundation
WeChatPlus_CFLAGS := -fobjc-arc

include $(THEOS_MAKE_PATH)/tweak.mk
