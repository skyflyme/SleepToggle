#import <Cocoa/Cocoa.h>
#import <IOKit/pwr_mgt/IOPMLib.h>
#include <assert.h>

static int disabled;
static FILE *fakeRead(const char *cmd, const char *mode) {
    assert(!strcmp(cmd, "/usr/bin/pmset -g"));
    return popen(disabled ? "echo SleepDisabled 1" : "echo SleepDisabled 0", mode);
}
@interface FakeScript : NSAppleScript
@end
@implementation FakeScript
- (NSAppleEventDescriptor *)executeAndReturnError:(NSDictionary<NSString *, id> **)error {
    assert([self compileAndReturnError:error]);
    assert([self.source containsString:disabled ? @"disablesleep 0" : @"disablesleep 1"]);
    disabled = !disabled;
    return [NSAppleEventDescriptor nullDescriptor];
}
@end

#define popen fakeRead
#define NSAppleScript FakeScript
#define main appMain
#import "main.m"
#undef main

int main(void) {
    @autoreleasepool {
        [NSApplication sharedApplication];
        SleepToggle *app = [SleepToggle new];
        [app applicationDidFinishLaunching:[NSNotification notificationWithName:NSApplicationDidFinishLaunchingNotification object:NSApp]];
        [app toggleLid:nil];
        assert(disabled);
        [app toggleLid:nil];
        assert(!disabled);
        [app toggleLid:nil];
        assert([app applicationShouldTerminate:NSApp] == NSTerminateNow && !disabled);
        disabled = 1;
        assert([app applicationShouldTerminate:NSApp] == NSTerminateNow && disabled);
        [app applicationWillTerminate:[NSNotification notificationWithName:NSApplicationWillTerminateNotification object:NSApp]];
    }
}
