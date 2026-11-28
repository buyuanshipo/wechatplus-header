export THEOS_PACKAGE_SCHEME = rootless
export ARCHS = arm64 arm64e
export TARGET = iphone:clang:latest:15.0

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = WeChatPlus
WeChatPlus_FILES = Tweak.xm
WeChatPlus_FRAMEWORKS = UIKit Foundation

include $(THEOS)/makefiles/tweak.mk
