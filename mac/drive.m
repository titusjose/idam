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
/// About when it is open, else the window.
static NSWindow *front(void) { return me().card.visible ? me().card : me().window; }
/// Two pictures of it: of the screen, and as the window draws itself, should the screen be closed to us.
static void shot(NSString *name) {
    __block NSRect f;
    on(^{
        f = front().frame;
        NSView *v = front().contentView.superview;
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
/// Windows of the Finder on the screen.
static int finder(void) {
    int n = 0;
    for (NSDictionary *w in CFBridgingRelease(CGWindowListCopyWindowInfo(kCGWindowListOptionOnScreenOnly, kCGNullWindowID))) if ([w[(id)kCGWindowOwnerName] isEqual:@"Finder"] && [w[(id)kCGWindowLayer] intValue] == 0) n++;
    return n;
}
/// What the lines of the view add up to.
static uint64_t shown(void) { uint64_t s = 0, a, b; uint32_t id; for (uint64_t n = 0; n < lines; n++) { idam_row(handle, n, &id, &a, &b); s += a; } return s; }
/// Chooses the line of this name and opens it, as the arrow key does.
static BOOL open_row(NSString *name) {
    __block BOOL found = NO;
    on(^{ for (NSUInteger n = 0; n < lines && !found; n++) if ([row_text(n, 0) isEqual:name]) { found = YES; [me().table selectRowIndexes:[NSIndexSet indexSetWithIndex:n] byExtendingSelection:NO]; [me() enter:nil]; } });
    return found;
}
/// Presses the ring here, with the mouse's own messages.
static void press_at(double x, double y) {
    on(^{
        NSPoint p = [me().ring convertPoint:NSMakePoint(x, y) toView:nil];
        for (NSNumber *t in @[@(NSEventTypeLeftMouseDown), @(NSEventTypeLeftMouseUp)]) [me().window sendEvent:[NSEvent mouseEventWithType:t.unsignedIntegerValue location:p modifierFlags:0 timestamp:0 windowNumber:me().window.windowNumber context:nil eventNumber:0 clickCount:1 pressure:1]];
    });
}
/// The views that only read: folders, parts, and how the sum is made up.
static void looks(NSString *when, BOOL pictures) {
    __block uint64_t n = 0, size = 0, whole = 0;
    __block BOOL ok = YES;
    on(^{ me().views.selectedSegment = FOLDERS; [me() segment:nil]; n = lines; size = shown(); });
    expect(view == FOLDERS && n > 2 && size == total - space_free, [when stringByAppendingString:@": the folders at the top add up to what is used"]);
    if (pictures) shot(@"light-folders");
    expect(open_row(@"Users") && open_row(@"tester"), [when stringByAppendingString:@": folders open"]);
    on(^{ uint32_t up; folder(at, &whole, &up); size = shown(); n = me().crumbs.pathItems.count; });
    expect(size == whole && n == 3, [when stringByAppendingString:@": a folder's lines add up to it, and the path leads there"]);
    if (pictures) {
        printf("folder tester %llu bytes\n", whole);
        shot(@"light-folder");
        __block NSString *p;
        on(^{ [me().table selectRowIndexes:[NSIndexSet indexSetWithIndex:0] byExtendingSelection:NO]; p = [me() path_of:[me() line]]; });
        expect(there(p), [@"the line leads to its folder: " stringByAppendingString:p.lastPathComponent]);
        on(^{ [me() leave:nil]; });
        on(^{ uint32_t up; uint64_t s; ok = [folder(at, &s, &up) isEqual:@"Users"]; });
        expect(ok, @"one folder up");
    }
    ok = YES;
    for (uint32_t i = 0; i < 4; i++) on(^{ double a, b; [me() show:PART at:i]; if (shown() != idam_part(handle, i, &a, &b)) ok = NO; });
    expect(ok, [when stringByAppendingString:@": each part's lines add up to it"]);
    on(^{ me().views.selectedSegment = 3; [me() segment:nil]; n = lines; });
    expect(view == SUM && n >= 5, [when stringByAppendingString:@": how the sum is made up"]);
    if (pictures) {
        __block NSString *last;
        on(^{ last = row_text(lines - 1, 0); });
        expect([last isEqual:@"closed"], @"the closed folder is named");
        shot(@"light-sum");
        on(^{ [me().parts selectRowIndexes:[NSIndexSet indexSetWithIndex:2] byExtendingSelection:NO]; });
        expect(view == PART && at == 2, @"choosing \"Your files\" in the sidebar opens them");
        shot(@"light-part");
        on(^{ [me().parts deselectAll:nil]; });
        expect(view == FILES, @"choosing none leads back");
        press_at(150 + 76, me().ring.safeAreaInsets.top + 8 + 76 + 92);
        expect(view == PART && at == 2, @"a press on its slice opens it too");
        on(^{ n = (uint64_t)me().parts.selectedRow; });
        expect(n == 2, @"and the sidebar shows it");
        press_at(150, me().ring.safeAreaInsets.top + 8 + 76 + 92);
        expect(view == PART && at == 2, @"a press into the hole does nothing");
        press_at(150 + 76, me().ring.safeAreaInsets.top + 8 + 76 + 92);
        expect(view == FILES, @"once more on the slice leads back");
        __block uint64_t safe = 0, part = 0;
        __block NSMutableArray *bare = [NSMutableArray array];
        on(^{
            me().views.selectedSegment = 2;
            [me() segment:nil];
            double x, y;
            part = idam_part(handle, 0, &x, &y);
            for (uint64_t i = 0, a, b; i < lines; i++) { uint32_t id; idam_row(handle, i, &id, &a, &b); if (b == 0) safe += a; printf("advice %s: %llu\n", row_text(i, 0).UTF8String, a); }
            uint8_t b[64];
            uint64_t k;
            for (uint32_t i = 0; (k = idam_advice(i, 0, b, sizeof b)); i++) if (![NSImage imageWithSystemSymbolName:text(b, k) accessibilityDescription:nil]) [bare addObject:text(b, k)];
        });
        expect(view == STEPS && lines >= 8 && safe == part, @"what is safe to clear adds up to its part");
        expect(!bare.count, [@"every piece of advice has its picture " stringByAppendingString:[bare componentsJoinedByString:@" "]]);
        __block NSString *best;
        __block BOOL heads = NO;
        on(^{ best = [NSString stringWithFormat:@"%@: %@, %@, %@; %@", row_text(0, 0), row_text(1, 0), row_text(2, 0), row_text(3, 0), row_text(4, 0)]; heads = [me() heading:0] && [me() heading:4] && ![me() heading:1] && ![me() tableView:me().table shouldSelectRow:0] && ![me() can_enter:0]; });
        expect(heads && [best isEqual:@"Start here: App caches, Xcode build data, Node.js packages; What else takes space"], best);
        shot(@"light-clear");
        expect(open_row(@"Xcode build data"), @"advice opens");
        on(^{ ok = me().pop.shown; });
        expect(ok, @"and is shown beside its line");
        on(^{ size = (uint64_t)me().pop.contentViewController.view.frame.size.width; });
        expect(size >= 360, [NSString stringWithFormat:@"wide enough to read: %llu", size]);
        shot(@"light-advice");
        on(^{ [me().pop close]; });
    }
    on(^{ [me() show:FILES at:0]; });
    expect(view == FILES && !me().trashButton.hidden, [when stringByAppendingString:@": back to the biggest files"]);
}
static uint64_t sums(void) { double a, b; uint64_t s = 0; for (uint64_t n = 0; n < 5; n++) s += idam_part(handle, n, &a, &b); return s; }

/// About, and the license in it.
static void about(void) {
    __block BOOL ok = NO;
    __block double high = 0;
    on(^{ [me() about:nil]; });
    on(^{ ok = me().card.visible && [me().words.stringValue containsString:@"MIT License"]; high = me().card.frame.size.height; });
    expect(ok, @"About opens");
    shot(@"light-about");
    on(^{ [button(me().card.contentView, @"License") performClick:nil]; });
    on(^{ ok = [me().words.stringValue containsString:@"WITHOUT WARRANTY OF ANY KIND"] && me().card.frame.size.height > high + 100; });
    expect(ok, @"and shows the license, in a higher window");
    shot(@"light-license");
    on(^{ [button(me().card.contentView, @"Back") performClick:nil]; });
    on(^{ ok = fabs(me().card.frame.size.height - high) < 2 && [[NSURL URLWithString:about_text(4)].scheme isEqual:@"https"]; });
    expect(ok, @"and goes back to its size");
    on(^{ NSApp.appearance = [NSAppearance appearanceNamed:NSAppearanceNameDarkAqua]; });
    shot(@"dark-about");
    on(^{ NSApp.appearance = [NSAppearance appearanceNamed:NSAppearanceNameAqua]; [me().card close]; });
}
/// Another disk: a made-up one that test.sh has connected.
static void other(void) {
    __block BOOL ok = NO;
    __block NSString *names;
    on(^{ [me() menuNeedsUpdate:me().disks.menu]; names = [me().disks.itemTitles componentsJoinedByString:@", "]; });
    expect([names isEqual:@"Made-up disk, Idam test"], [@"the disks to choose from: " stringByAppendingString:names]);
    if (![names hasSuffix:@"Idam test"]) return;
    on(^{ [me().disks selectItemWithTitle:@"Idam test"]; [me() pick:nil]; });
    on(^{ ok = !ready && !handle && !files && !me().table.numberOfRows && me().scanButton.enabled; });
    expect(ok, @"another disk: nothing is read before Scan");
    shot(@"light-disk-new");
    scan();
    printf("other %llu files %llu bytes, %llu used of %llu\n", files, bytes, total - space_free, total);
    expect(sums() == total && total - space_free >= bytes && total - space_free < bytes + 30000000, @"another disk: the parts add up, and used is its own");
    __block NSMutableArray<NSString *> *list = [NSMutableArray array];
    on(^{ for (NSUInteger i = 0; i < idam_files(handle); i++) { uint64_t s; [list addObject:file_at(i, &s)]; } });
    expect([[list componentsJoinedByString:@" "] isEqual:@"/Volumes/Idam test/Films/Long film.mov /Volumes/Idam test/loose.zip"], [@"another disk: listed for the Trash: " stringByAppendingString:[list componentsJoinedByString:@" "]]);
    shot(@"light-disk");
    on(^{ [me() show:FOLDERS at:0]; ok = shown() == total - space_free && [me().crumbs.pathItems[0].title isEqual:@"Idam test"]; });
    expect(ok, @"another disk: its folders add up, and its name is in the path");
    shot(@"light-disk-folders");
    on(^{ [me() show:FILES at:0]; });
    tick(1);
    on(^{ [me().trashButton performClick:nil]; });
    press(@"Move to Trash");
    sleep(2);
    NSString *bin = [NSString stringWithFormat:@"/Volumes/Idam test/.Trashes/%d/loose.zip", getuid()];
    on(^{ double a, b; ok = idam_files(handle) == 1 && sums() == total && idam_part(handle, 1, &a, &b) > 0; });
    expect(ok && !there(@"/Volumes/Idam test/loose.zip") && there(bin), @"another disk: a file goes to this disk's own Trash");
    on(^{ [me().disks selectItemAtIndex:0]; [me() pick:nil]; ok = [root isEqual:start] && !ready; });
    expect(ok, @"and back to the first disk");
}

/// A question of macOS that nobody answers, or a fault, must not hold the test for ever: after three minutes a picture of the whole screen, and the end.
static void limit(void) {
    sleep(180);
    printf("WRONG  the test hangs; the line above is the last that it reached\n");
    fflush(stdout);
    NSTask *t = [NSTask new];
    t.executableURL = [NSURL fileURLWithPath:@"/usr/sbin/screencapture"];
    t.arguments = @[@"-x", [out stringByAppendingString:@"/screen-hangs.png"]];
    if ([t launchAndReturnError:nil]) sleep(3);
    _exit(1);
}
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
    looks(@"scanned", YES);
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
    on(^{ [me() show:PART at:3]; });
    shot(@"dark-part");
    on(^{ [me() show:STEPS at:0]; });
    shot(@"dark-clear");
    on(^{ [me() show:FOLDERS at:0]; });
    shot(@"dark-folders");
    on(^{ [me() show:FILES at:0]; });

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
    looks(@"after the Trash", NO);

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
    about();
    other();
    scan();                                                // the Finder comes last: its window would cover the pictures
    int before = finder(), after = before;
    on(^{ [me().table selectRowIndexes:[NSIndexSet indexSetWithIndex:0] byExtendingSelection:NO]; [me() reveal:nil]; });
    for (int i = 0; i < 20 && after == before; i++) { usleep(500000); after = finder(); }
    expect(after > before, [NSString stringWithFormat:@"Show in Finder opens a window of it: %d, then %d", before, after]);
    printf("figure memory at the end %.1f MB, highest %.1f MB\n", memory(), peak());
    printf("%d wrong\n", bad);
    exit(bad != 0);
}
int main(int argc, const char **argv) {
    BOOL time_only = NO;
    for (int i = 1; i < argc; i++) { if (!strcmp(argv[i], "--out") && i + 1 < argc) out = @(argv[i + 1]); if (!strcmp(argv[i], "--time")) time_only = YES; }
    if (!out || argc < 3 || strcmp(argv[1], "--practice")) { fprintf(stderr, "drive --practice DISK --out FOLDER [--time]\n"); return 2; }
    [NSThread detachNewThreadWithBlock:^{ drive(time_only); }];
    [NSThread detachNewThreadWithBlock:^{ limit(); }];
    return idam_main(argc, argv);
}
