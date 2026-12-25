
TARGET := iphone:clang:latest:14.0
ARCHS := arm64 arm64e

include $(THEOS)/makefiles/common.mk

TWEAK_NAME := SayyidHusseinMenu

SayyidHusseinMenu_FILES := \
    Tweak.xm \
    SHMenuManager.m \
    SHAudioEngine.m \
    SHOpusDecoder.m \
    SHSettingsManager.m \
    fishhook.c

SayyidHusseinMenu_CFLAGS := -fobjc-arc -Wno-deprecated-declarations

SayyidHusseinMenu_FRAMEWORKS := \
    Foundation \
    UIKit \
    AVFoundation \
    AudioToolbox \
    CoreAudio

SayyidHusseinMenu_LIBRARIES := opus

include $(THEOS_MAKE_PATH)/tweak.mk
