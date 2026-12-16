#import <AppKit/AppKit.h>
#include <signal.h>
#include <unistd.h>

// 本机 Finder 收到 SIGTERM 后由系统重新拉起并恢复窗口。
// 普通的应用退出请求会关闭所有窗口。只通知当前登录会话的 Finder 一次。
const char *refresh_finder(void) {
    @autoreleasepool {
        NSString *identifier = @"com.apple.finder";
        NSRunningApplication *finder =
            [NSRunningApplication runningApplicationsWithBundleIdentifier:identifier].firstObject;
        if (!finder) return "Finder not running; skipped";
        pid_t pid = finder.processIdentifier;
        if (pid <= 1 || getuid() == 0 || finder.terminated ||
            ![finder.bundleURL.path isEqualToString:@"/System/Library/CoreServices/Finder.app"])
            return "Finder identity check failed; skipped";
        if (kill(pid, SIGTERM) != 0) return "Finder restart request failed";
        NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:10];
        while (deadline.timeIntervalSinceNow > 0) {
            [NSRunLoop.currentRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.25]];
            for (NSRunningApplication *app in
                 [NSRunningApplication runningApplicationsWithBundleIdentifier:identifier]) {
                if (app.processIdentifier != pid && !app.terminated)
                    return "Finder restarted";
            }
        }
        return "Finder restart unconfirmed; no retry";
    }
}
