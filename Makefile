TARGET := iphone:clang:latest:15.0
ARCHS := arm64
INSTALL_TARGET_PROCESSES = MamoBall

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = DBBooster
DBBooster_FILES = Tweak.x
DBBooster_FRAMEWORKS = UIKit QuartzCore
DBBooster_CFLAGS = -fobjc-arc
DBBooster_LDFLAGS = -undefined dynamic_lookup

include $(THEOS_MAKE_PATH)/tweak.mk
