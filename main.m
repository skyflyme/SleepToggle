#import <Cocoa/Cocoa.h>
#import <IOKit/pwr_mgt/IOPMLib.h>

@interface SleepToggle : NSObject <NSApplicationDelegate> {
    NSStatusItem *item;
    IOPMAssertionID assertion;
    NSInteger sleepDisabled;
    BOOL enabledHere;
    BOOL authorizing;
}
@end

@implementation SleepToggle
- (void)refresh {
    FILE *pipe = popen("/usr/bin/pmset -g", "r");
    int value = -1;
    if (pipe) {
        char line[512];
        while (fgets(line, sizeof line, pipe)) {
            int flag;
            if (sscanf(line, " SleepDisabled %d", &flag) == 1) value = flag;
        }
        if (pclose(pipe) != 0) value = -1;
    }
    sleepDisabled = value;
    if (value == 0) enabledHere = NO;
    NSStatusBarButton *button = item.button;
    button.title = value == 1 ? @" 合盖常醒" : value != 0 ? @" 状态未知" : assertion ? @" 常醒" : @" 自动";
    button.image = [NSImage imageWithSystemSymbolName:value == 1 ? @"laptopcomputer" : assertion ? @"sun.max.fill" : @"moon"
                             accessibilityDescription:button.title];
    button.imagePosition = NSImageLeading;
    button.toolTip = value == 0 ? @"点击切换空闲休眠，右键设置合盖或退出" : @"点击查看全局休眠设置";
}

- (void)toggleLid:(id)sender {
    if (authorizing) return;
    NSInteger previous = sleepDisabled;
    [self refresh];
    if (previous != sleepDisabled || (previous != 0 && previous != 1)) {
        NSBeep();
        return;
    }
    BOOL enable = previous == 0;
    NSString *source = enable
        ? @"do shell script \"/usr/bin/pmset -a disablesleep 1\" with administrator privileges"
        : @"do shell script \"/usr/bin/pmset -a disablesleep 0\" with administrator privileges";
    NSDictionary *error = nil;
    authorizing = YES;
    NSAppleEventDescriptor *reply = [[[NSAppleScript alloc] initWithSource:source] executeAndReturnError:&error];
    authorizing = NO;
    if (reply) enabledHere = enable;
    [self refresh];
    if ([error[NSAppleScriptErrorNumber] integerValue] == -128) return;
    if (!reply || sleepDisabled != enable) {
        NSAlert *alert = [NSAlert new];
        alert.messageText = @"未能确认全局休眠设置";
        alert.informativeText = error[NSAppleScriptErrorMessage] ?: @"请重新打开菜单检查状态。恢复系统睡眠可在终端执行 sudo pmset -a disablesleep 0";
        [alert runModal];
    }
}

- (void)toggle:(id)sender {
    IOPMAssertionID next = kIOPMNullAssertionID;
    IOReturn result = assertion
        ? IOPMAssertionRelease(assertion)
        : IOPMAssertionCreateWithName(kIOPMAssertionTypePreventUserIdleSystemSleep,
              kIOPMAssertionLevelOn, CFSTR("SleepToggle 防止空闲休眠"), &next);
    if (result == kIOReturnSuccess) assertion = next;

    [self refresh];
    if (result != kIOReturnSuccess) {
        NSAlert *alert = [NSAlert new];
        alert.messageText = @"切换休眠设置失败";
        alert.informativeText = [NSString stringWithFormat:@"系统错误 0x%08x，当前状态未改变。", result];
        [alert runModal];
    }
}

- (void)click:(id)sender {
    if (authorizing) return;
    [self refresh];
    NSEvent *event = NSApp.currentEvent;
    if (sleepDisabled || event.type == NSEventTypeRightMouseUp || (event.modifierFlags & NSEventModifierFlagControl)) {
        NSMenu *menu = [NSMenu new];
        menu.autoenablesItems = NO;
        NSMenuItem *lid = [menu addItemWithTitle:sleepDisabled < 0 ? @"无法读取合盖状态" : @"合盖不休眠（全局）"
                                          action:@selector(toggleLid:) keyEquivalent:@""];
        lid.target = self;
        lid.state = sleepDisabled == 1 ? NSControlStateValueOn : NSControlStateValueOff;
        lid.enabled = sleepDisabled == 0 || sleepDisabled == 1;
        [menu addItemWithTitle:@"也会阻止开盖自动睡眠和手动睡眠" action:nil keyEquivalent:@""].enabled = NO;
        [menu addItem:NSMenuItem.separatorItem];
        NSMenuItem *toggle = [menu addItemWithTitle:assertion ? @"恢复自动休眠" : @"开启防休眠"
                                             action:@selector(toggle:) keyEquivalent:@""];
        toggle.target = self;
        toggle.enabled = sleepDisabled == 0;
        [menu addItem:NSMenuItem.separatorItem];
        [menu addItemWithTitle:enabledHere ? @"恢复系统睡眠并退出" : @"退出休眠开关" action:@selector(terminate:) keyEquivalent:@"q"].target = NSApp;
        [menu popUpMenuPositioningItem:nil atLocation:NSZeroPoint inView:item.button];
    } else {
        [self toggle:sender];
    }
}

- (void)applicationDidFinishLaunching:(NSNotification *)notification {
    item = [NSStatusBar.systemStatusBar statusItemWithLength:NSVariableStatusItemLength];
    item.button.target = self;
    item.button.action = @selector(click:);
    [item.button sendActionOn:NSEventMaskLeftMouseUp | NSEventMaskRightMouseUp];
    [self toggle:nil];
}

- (BOOL)applicationShouldHandleReopen:(NSApplication *)app hasVisibleWindows:(BOOL)visible {
    [self click:nil];
    return NO;
}

- (NSApplicationTerminateReply)applicationShouldTerminate:(NSApplication *)app {
    if (authorizing) return NSTerminateCancel;
    [self refresh];
    if (enabledHere) [self toggleLid:nil];
    return enabledHere ? NSTerminateCancel : NSTerminateNow;
}

- (void)applicationWillTerminate:(NSNotification *)notification {
    if (assertion) IOPMAssertionRelease(assertion);
}
@end

int main(void) {
    @autoreleasepool {
        SleepToggle * __attribute__((objc_precise_lifetime)) delegate = [SleepToggle new];
        NSApplication.sharedApplication.delegate = delegate;
        [NSApp run];
    }
    return 0;
}
