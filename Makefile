APP := build/休眠开关.app
FLAGS := -fobjc-arc -Wall -framework Cocoa -framework IOKit

.PHONY: all test
all:
	plutil -lint Info.plist
	mkdir -p $(APP)/Contents/MacOS $(APP)/Contents/Resources
	clang $(FLAGS) main.m -o $(APP)/Contents/MacOS/SleepToggle
	cp Info.plist $(APP)/Contents/
	cp Sleep3D.icns $(APP)/Contents/Resources/
	codesign -f -s - $(APP)
	codesign --verify --strict $(APP)

test:
	mkdir -p build
	clang $(FLAGS) test.m -o build/test
	./build/test
