TARGET := iphone:clang:latest:7.0

include $(THEOS)/makefiles/common.mk

TOOL_NAME = AutoC

AutoC_FILES = main.m simulator.m AutoTouch.m
AutoC_CFLAGS = -fobjc-arc -Wno-unused-variable
AutoC_CODESIGN_FLAGS = -Sentitlements.plist
AutoC_INSTALL_PATH = /usr/bin

AutoC_PRIVATE_FRAMEWORKS = IOKit


include $(THEOS_MAKE_PATH)/tool.mk
