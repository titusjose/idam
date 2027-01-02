// Presses the buttons of the real window in a made-up disk, looks at the files, and takes pictures. Only for tests:
// this is the app's own source with a hand on it; the app is built without it.   drive --practice DISK --out FOLDER [--time]
#import <Cocoa/Cocoa.h>
#define main idam_main
#include "shell.m"
#undef main
#include <mach/mach.h>

static int bad;
static NSString *out;
static Idam *me(void) { return (Idam *)NSApp.delegate; }
static void on(void (^f)(void)) { dispatch_sync(dispatch_get_main_queue(), f); usleep(500000); }
static void expect(BOOL ok, NSString *what) { printf("%s %s\n", ok ? "ok    " : "WRONG ", what.UTF8String); fflush(stdout); if (!ok) bad++; }
static double memory(void) { task_vm_info_data_t i; mach_msg_type_number_t n = TASK_VM_INFO_COUNT; task_info(mach_task_self(), TASK_VM_INFO, (task_info_t)&i, &n); return i.phys_footprint / 1e6; }
static double peak(void) { task_vm_info_data_t i; mach_msg_type_number_t n = TASK_VM_INFO_COUNT; task_info(mach_task_self(), TASK_VM_INFO, (task_info_t)&i, &n); return i.ledger_phys_footprint_peak / 1e6; }
static BOOL there(NSString *p) { return [NSFileManager.defaultManager fileExistsAtPath:p]; }
/// Two pictures of the window: of the screen, and as the window draws itself, should the screen be closed to us.
static void shot(NSString *name) {
    __block NSRect f;
    on(^{
        f = me().window.frame;
        NSView *v = me().window.contentView.superview;
        NSBitmapImageRep *rep = [v bitmapImageRepForCachingDisplayInRect:v.bounds];
        [v cacheDisplayInRect:v.bounds toBitmapImageRep:rep];
        [[rep representationUsingType:NSBitmapImageFileTypePNG properties:@{}] writeToFile:[out stringByAppendingFormat:@"/drawn-%@.png", name] atomically:YES];
        f.origin.y = NSMaxY(NSScreen.screens[0].frame) - NSMaxY(f);
    });
    NSTask *t = [NSTask new];
    t.executableURL = [NSURL fileURLWithPath:@"/usr/sbin/screencapture"];
    t.arguments = @[@"-x", @"-R", [NSString stringWithFormat:@"%.0f,%.0f,%.0f,%.0f", f.origin.x, f.origin.y, f.size.width, f.size.height], [out stringByAppendingFormat:@"/screen-%@.png", name]];
    if ([t launchAndReturnError:nil]) [t waitUntilExit];
}
static NSButton *button(NSView *v, NSString *title) {
    if ([v isKindOfClass:NSButton.class] && [((NSButton *)v).title isEqual:title]) return (NSButton *)v;
    for (NSView *k in v.subviews) { NSButton *b = button(k, title); if (b) return b; }
    return nil;
}
static BOOL press(NSString *title) {                       // in the sheet
    __block BOOL found = NO;
    on(^{ NSButton *b = button(me().window.attachedSheet.contentView, title); found = b != nil; [b performClick:nil]; });
    usleep(500000);
    return found;
}
static void tick(NSInteger row) { on(^{ [me().table scrollRowToVisible:row]; [(NSButton *)[me().table viewAtColumn:0 row:row makeIfNecessary:YES] performClick:nil]; }); }
static double scan(void) {
    NSDate *from = [NSDate date];
    dispatch_sync(dispatch_get_main_queue(), ^{ [me().scanButton performClick:nil]; });
    __block BOOL over = NO;
    while (!over && -from.timeIntervalSinceNow < 60) { usleep(2000); dispatch_sync(dispatch_get_main_queue(), ^{ over = ready; }); }
    expect(over, @"the scan ends");
    return -from.timeIntervalSinceNow * 1000;
}
/// All columns can be seen, in a window of this width.
static void fits(double width) {
    __block double end = 0, room = 0, size = 0;
    on(^{ [me().window setContentSize:NSMakeSize(width, 580)]; });
    on(^{ NSTableView *t = me().table; end = NSMaxX([t rectOfColumn:3]); room = NSMaxX(t.enclosingScrollView.documentVisibleRect); size = [t frameOfCellAtColumn:3 row:0].size.width; });
    expect(size >= 70 && end <= room + 0.5, [NSString stringWithFormat:@"the sizes can be read in a window of %.0f: column to %.0f of %.0f, %.0f wide", width, end, room, size]);
}
static uint64_t sums(void) { double a, b; uint64_t s = 0; for (uint64_t n = 0; n < 5; n++) s += idam_part(handle, n, &a, &b); return s; }

static void drive(BOOL time_only) {
    __block BOOL open = NO;
    for (int i = 0; i < 60 && !open; i++) { usleep(500000); dispatch_sync(dispatch_get_main_queue(), ^{ open = me().window.visible; }); }
    expect(open, @"the window opens");
    if (!open) exit(1);
    sleep(1);
    if (time_only) {
        for (int i = 0; i < 5; i++) printf("figure scan %.0f ms, %llu files\n", scan(), files);
        printf("figure memory after five scans %.1f MB, highest %.1f MB\n", memory(), peak());
        exit(bad != 0);
    }
    printf("figure memory when opened %.1f MB\n", memory());
    __block BOOL dark = NO;
    on(^{ NSApp.appearance = [NSAppearance appearanceNamed:NSAppearanceNameAqua]; });
    expect(files == 0 && !ready && !busy, @"nothing is read before Scan");
    shot(@"light-opened");
    printf("figure scan %.0f ms\n", scan());
    printf("found %llu files %llu bytes %llu closed\n", files, bytes, closed);
    expect(sums() == total, @"the parts add up to the disk");
    __block NSMutableArray<NSString *> *list = [NSMutableArray array];
    on(^{ for (NSUInteger i = 0; i < idam_files(handle); i++) { uint64_t s; [list addObject:file_at(i, &s)]; } });
    [[list componentsJoinedByString:@"\n"] writeToFile:[out stringByAppendingString:@"/list.txt"] atomically:YES encoding:NSUTF8StringEncoding error:nil];
    expect(list.count >= 5, @"files are listed");
    if (list.count < 5) exit(1);
    __block NSString *note;
    on(^{ note = me().note.stringValue; });
    expect(closed == 1 && [note hasSuffix:@" 1 folder is closed to Idam."], [@"the note: " stringByAppendingString:note]);
    shot(@"light");
    fits(1300);
    shot(@"light-wide");
    on(^{ NSScrollView *s = me().table.enclosingScrollView; s.scrollerStyle = NSScrollerStyleLegacy; s.autohidesScrollers = NO; });
    fits(800);                                             // the smallest, with a scroll bar that takes room
    shot(@"light-narrow");
    on(^{ me().table.enclosingScrollView.autohidesScrollers = YES; });
    fits(940);
    on(^{ NSApp.appearance = [NSAppearance appearanceNamed:NSAppearanceNameDarkAqua]; });
    on(^{ dark = [[me().ring.effectiveAppearance bestMatchFromAppearancesWithNames:@[NSAppearanceNameAqua, NSAppearanceNameDarkAqua]] isEqual:NSAppearanceNameDarkAqua]; });
    expect(dark, @"the window follows dark mode");
    shot(@"dark");

    __block BOOL enabled = YES;
    on(^{ enabled = me().trashButton.enabled; });
    expect(!enabled, @"no Trash button before something is ticked");
    tick(0); tick(1);
    on(^{ enabled = me().trashButton.enabled; });
    expect(enabled && me().ticked.count == 2, @"two files ticked");
    on(^{ [me().trashButton performClick:nil]; });
    shot(@"dark-confirm");
    expect(there(list[0]) && there(list[1]), @"nothing moves before the answer");
    expect(press(@"Cancel"), @"Cancel is there");
    expect(there(list[0]) && there(list[1]) && me().ticked.count == 2, @"Cancel moves nothing and keeps the ticks");
    on(^{ NSApp.appearance = [NSAppearance appearanceNamed:NSAppearanceNameAqua]; });
    on(^{ [me().trashButton performClick:nil]; });
    shot(@"light-confirm");
    expect(press(@"Move to Trash"), @"Move to Trash is there");
    sleep(2);
    expect(!there(list[0]) && !there(list[1]), @"the two files left their places");
    for (NSUInteger i = 2; i < list.count; i++) if (!there(list[i])) expect(NO, [@"untouched: " stringByAppendingString:list[i]]);
    __block uint64_t now = 0;
    on(^{ now = idam_files(handle); });
    expect(now == list.count - 2 && sums() == total, @"the list and the ring follow");
    shot(@"light-moved");

    // one that vanished meanwhile, and one that became a link, are left alone and named
    [NSFileManager.defaultManager removeItemAtPath:list[2] error:nil];
    [NSFileManager.defaultManager removeItemAtPath:list[3] error:nil];
    [NSFileManager.defaultManager createSymbolicLinkAtPath:list[3] withDestinationPath:list[4] error:nil];
    tick(0); tick(1);
    on(^{ [me().trashButton performClick:nil]; });
    press(@"Move to Trash");
    sleep(1);
    shot(@"light-stayed");
    expect([NSFileManager.defaultManager destinationOfSymbolicLinkAtPath:list[3] error:nil] != nil && there(list[4]), @"a link in its place stays, and so does where it leads");
    expect(press(@"OK"), @"files that stay are named");
    printf("figure memory at the end %.1f MB, highest %.1f MB\n", memory(), peak());
    printf("%d wrong\n", bad);
    exit(bad != 0);
}
int main(int argc, const char **argv) {
    BOOL time_only = NO;
    for (int i = 1; i < argc; i++) { if (!strcmp(argv[i], "--out") && i + 1 < argc) out = @(argv[i + 1]); if (!strcmp(argv[i], "--time")) time_only = YES; }
    if (!out || argc < 3 || strcmp(argv[1], "--practice")) { fprintf(stderr, "drive --practice DISK --out FOLDER [--time]\n"); return 2; }
    [NSThread detachNewThreadWithBlock:^{ drive(time_only); }];
    return idam_main(argc, argv);
}
