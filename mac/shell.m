// The window of Idam for the Mac: AppKit's own controls around the functions of calls.blood (idam.h, made by Blood).
// Nothing is read before Scan is pressed. `move` is the only place that changes files: to the Trash, after a question.
#import <Cocoa/Cocoa.h>
#include <sys/mount.h>
#include <sys/resource.h>
#include <sys/stat.h>
#include "idam.h"

// Where people's files are; "/" itself is macOS' sealed part and leads here.
#define DATA @"/System/Volumes/Data"
static NSString *root = DATA;
static BOOL practice;                                  // --practice FOLDER: a made-up disk, which has a file .practice
static uint64_t handle;
static BOOL ready, busy;
static uint64_t total, space_free, files, bytes, closed;    // what the scan has found so far

static NSColor *ink(uint32_t c) { return [NSColor colorWithSRGBRed:(c >> 16 & 255) / 255.0 green:(c >> 8 & 255) / 255.0 blue:(c & 255) / 255.0 alpha:(c >> 24) / 255.0]; }
static NSString *amount(uint64_t n) { return [NSByteCountFormatter stringFromByteCount:(long long)n countStyle:NSByteCountFormatterCountStyleFile]; }
static NSString *count(uint64_t n) { return [NSNumberFormatter localizedStringFromNumber:@(n) numberStyle:NSNumberFormatterDecimalStyle]; }
static NSString *of_files(uint64_t n) { return [count(n) stringByAppendingString:n == 1 ? @" file" : @" files"]; }
static NSString *text(const uint8_t *b, uint64_t n) { return [[NSString alloc] initWithBytes:b length:n encoding:NSUTF8StringEncoding] ?: @""; }
static NSString *part_text(uint64_t n, int about) { uint8_t b[256]; return text(b, idam_part_text(n, about, b, sizeof b)); }
/// Path of file `n` of the list as people know it: /Users, not /System/Volumes/Data/Users.
static NSString *file_at(NSUInteger n, uint64_t *size) {
    uint8_t b[8192];
    NSString *p = text(b, idam_file(handle, n, size, b, sizeof b));
    return [p hasPrefix:DATA @"/"] ? [p substringFromIndex:DATA.length] : p;
}

/// The logo, the ring and its five parts.
@interface Ring : NSView
@end
@implementation Ring
- (BOOL)isFlipped { return YES; }
- (void)viewDidChangeEffectiveAppearance { self.needsDisplay = YES; }
static void say(NSString *s, double x, double y, int side, NSFont *font, NSColor *color) {       // side: -1 left, 0 middle, 1 right of x
    NSDictionary *look = @{NSFontAttributeName: font, NSForegroundColorAttributeName: color};
    double w = [s sizeWithAttributes:look].width;
    [s drawAtPoint:NSMakePoint(side < 0 ? x : side ? x - w : x - w / 2, y) withAttributes:look];
}
- (void)drawRect:(NSRect)dirty {
    int dark = [[self.effectiveAppearance bestMatchFromAppearancesWithNames:@[NSAppearanceNameAqua, NSAppearanceNameDarkAqua]] isEqual:NSAppearanceNameDarkAqua];
    double top = self.safeAreaInsets.top + 8, mid = NSMidX(self.bounds), left = 24, right = NSMaxX(self.bounds) - 24;
    uint8_t row[64];
    for (uint64_t j = 0; j < 9; j++) {
        uint64_t n = idam_logo(j, row, sizeof row);
        for (uint64_t i = 0; i < n; i++) {
            uint32_t c = idam_logo_ink(row[i], dark);
            if (!c) continue;
            [ink(c) setFill];
            [[NSBezierPath bezierPathWithRoundedRect:NSMakeRect(left + i * 5.0, top + j * 5.0, 4.35, 4.35) xRadius:0.65 yRadius:0.65] fill];
        }
    }
    double y = top + 76 + 92, r = 92, hole = 60, gap = 1.5;
    if (!ready) { [ink(idam_ink(4, dark)) setFill]; NSBezierPath *p = [NSBezierPath bezierPath]; [p appendBezierPathWithArcWithCenter:NSMakePoint(mid, y) radius:r startAngle:0 endAngle:360]; [p closePath]; [p moveToPoint:NSMakePoint(mid + hole, y)]; [p appendBezierPathWithArcWithCenter:NSMakePoint(mid, y) radius:hole startAngle:360 endAngle:0 clockwise:YES]; [p closePath]; p.windingRule = NSWindingRuleEvenOdd; [p fill]; }
    for (uint64_t n = 0; ready && n < 5; n++) {
        double from = 0, to = 0;
        if (!idam_part(handle, n, &from, &to)) continue;
        // turns from the top, clockwise, become degrees from the right; the sides stay parallel to their neighbours'
        double a = from * 360 - 90, b = to * 360 - 90, o = asin(gap / r) * 180 / M_PI, i = asin(gap / hole) * 180 / M_PI;
        if (to - from > 0.9999) o = i = 0;
        NSBezierPath *p = [NSBezierPath bezierPath];
        [p appendBezierPathWithArcWithCenter:NSMakePoint(mid, y) radius:r startAngle:a + o endAngle:b - o clockwise:NO];
        [p appendBezierPathWithArcWithCenter:NSMakePoint(mid, y) radius:hole startAngle:b - i endAngle:a + i clockwise:YES];
        [p closePath];
        [ink(idam_ink(n, dark)) setFill];
        [p fill];
    }
    NSFont *small = [NSFont systemFontOfSize:NSFont.smallSystemFontSize], *body = [NSFont systemFontOfSize:NSFont.systemFontSize];
    if (ready || busy) {
        say(amount(ready ? total - space_free : bytes), mid, y - 19, 0, [NSFont systemFontOfSize:20 weight:NSFontWeightSemibold], NSColor.labelColor);
        say(ready ? [@"used of " stringByAppendingString:amount(total)] : of_files(files), mid, y + 6, 0, small, NSColor.secondaryLabelColor);
    }
    y += r + 24;
    for (uint64_t n = 0; n < 5; n++, y += 40) {
        double a, b;
        [ink(idam_ink(n, dark)) setFill];
        [[NSBezierPath bezierPathWithRoundedRect:NSMakeRect(left, y + 3, 11, 11) xRadius:3 yRadius:3] fill];
        say(part_text(n, 0), left + 20, y, -1, body, NSColor.labelColor);
        say(part_text(n, 1), left + 20, y + 17, -1, small, NSColor.secondaryLabelColor);
        if (ready) say(amount(idam_part(handle, n, &a, &b)), right, y, 1, [NSFont monospacedDigitSystemFontOfSize:NSFont.systemFontSize weight:NSFontWeightRegular], NSColor.labelColor);
    }
}
- (BOOL)isAccessibilityElement { return YES; }
- (NSAccessibilityRole)accessibilityRole { return NSAccessibilityImageRole; }
- (NSString *)accessibilityLabel {
    if (!ready) return @"Idam";
    NSMutableArray *all = [NSMutableArray array];
    double a, b;
    for (uint64_t n = 0; n < 5; n++) [all addObject:[NSString stringWithFormat:@"%@ %@", part_text(n, 0), amount(idam_part(handle, n, &a, &b))]];
    return [all componentsJoinedByString:@", "];
}
@end

@interface Idam : NSObject <NSApplicationDelegate, NSTableViewDataSource, NSTableViewDelegate>
@property NSWindow *window;
@property Ring *ring;
@property NSTableView *table;
@property NSTextField *note;
@property NSButton *scanButton, *trashButton, *allowButton;
@property NSMutableIndexSet *ticked;
@end
@implementation Idam
- (void)applicationDidFinishLaunching:(NSNotification *)n {
    self.ticked = [NSMutableIndexSet indexSet];
    self.ring = [Ring new];
    self.table = [NSTableView new];
    self.table.rowHeight = 28;
    self.table.allowsColumnReordering = NO;
    self.table.columnAutoresizingStyle = NSTableViewUniformColumnAutoresizingStyle;
    self.table.selectionHighlightStyle = NSTableViewSelectionHighlightStyleNone;
    for (NSArray *c in @[@[@"on", @"", @26], @[@"name", @"Biggest files", @230], @[@"where", @"Folder", @230], @[@"size", @"Size", @80]]) {
        NSTableColumn *t = [[NSTableColumn alloc] initWithIdentifier:c[0]];
        t.title = c[1];
        t.width = [c[2] doubleValue];
        if ([c[0] isEqual:@"on"] || [c[0] isEqual:@"size"]) t.minWidth = t.maxWidth = t.width; else t.minWidth = 100;
        if ([c[0] isEqual:@"size"]) t.headerCell.alignment = NSTextAlignmentRight;
        [self.table addTableColumn:t];
    }
    self.table.dataSource = self;
    self.table.delegate = self;
    NSScrollView *scroll = [NSScrollView new];
    scroll.documentView = self.table;
    scroll.hasVerticalScroller = YES;
    scroll.autohidesScrollers = YES;
    self.note = [NSTextField labelWithString:@"Scan shows what uses this disk. It only reads."];
    self.note.textColor = NSColor.secondaryLabelColor;
    self.note.lineBreakMode = NSLineBreakByTruncatingTail;
    [self.note setContentCompressionResistancePriority:NSLayoutPriorityDefaultLow forOrientation:NSLayoutConstraintOrientationHorizontal];
    [self.note setContentHuggingPriority:1 forOrientation:NSLayoutConstraintOrientationHorizontal];
    self.allowButton = [NSButton buttonWithTitle:@"Allow Access…" target:self action:@selector(allow:)];
    self.allowButton.hidden = YES;
    self.scanButton = [NSButton buttonWithTitle:@"Scan" target:self action:@selector(scan:)];
    self.scanButton.keyEquivalent = @"\r";
    self.trashButton = [NSButton buttonWithTitle:@"Move to Trash…" target:self action:@selector(trash:)];
    self.trashButton.enabled = NO;
    NSStackView *bar = [NSStackView stackViewWithViews:@[self.note, self.allowButton, self.trashButton, self.scanButton]];
    NSView *page = [NSView new];
    for (NSView *v in @[scroll, bar]) { v.translatesAutoresizingMaskIntoConstraints = NO; [page addSubview:v]; }
    [NSLayoutConstraint activateConstraints:@[
        [scroll.topAnchor constraintEqualToAnchor:page.safeAreaLayoutGuide.topAnchor], [scroll.leadingAnchor constraintEqualToAnchor:page.leadingAnchor], [scroll.trailingAnchor constraintEqualToAnchor:page.trailingAnchor],
        [bar.topAnchor constraintEqualToAnchor:scroll.bottomAnchor constant:12], [bar.leadingAnchor constraintEqualToAnchor:page.leadingAnchor constant:16], [bar.trailingAnchor constraintEqualToAnchor:page.trailingAnchor constant:-16], [bar.bottomAnchor constraintEqualToAnchor:page.bottomAnchor constant:-12],
        [page.widthAnchor constraintGreaterThanOrEqualToConstant:480]]];
    NSSplitViewController *split = [NSSplitViewController new];
    NSViewController *side = [NSViewController new], *rest = [NSViewController new];
    side.view = self.ring;
    rest.view = page;
    NSSplitViewItem *s = [NSSplitViewItem sidebarWithViewController:side];
    s.minimumThickness = s.maximumThickness = 300;
    s.canCollapse = NO;
    [split addSplitViewItem:s];
    [split addSplitViewItem:[NSSplitViewItem splitViewItemWithViewController:rest]];
    self.window = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, 0, 940, 580) styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable | NSWindowStyleMaskMiniaturizable | NSWindowStyleMaskResizable | NSWindowStyleMaskFullSizeContentView backing:NSBackingStoreBuffered defer:NO];
    self.window.releasedWhenClosed = NO;
    self.window.title = practice ? @"Made-up disk" : @"Idam";
    self.window.contentViewController = split;
    self.window.contentMinSize = NSMakeSize(800, 560);
    [self.window setContentSize:NSMakeSize(940, 580)];
    [self.window layoutIfNeeded];
    [self.table sizeToFit];                            // name and folder share what the other columns leave
    [self.window center];
    [self.window makeKeyAndOrderFront:nil];
    [NSApp activate];
}
- (BOOL)applicationShouldTerminateAfterLastWindowClosed:(NSApplication *)a { return YES; }

- (void)scan:(id)sender {
    if (busy || self.window.attachedSheet) return;
    busy = YES;
    ready = NO;
    files = bytes = closed = 0;
    [self.ticked removeAllIndexes];
    [self.table reloadData];
    if (handle) idam_close(handle);
    NSData *where = [root dataUsingEncoding:NSUTF8StringEncoding];
    uint64_t h = handle = idam_open(where.bytes, where.length);
    [self renew];
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        __block uint64_t f = 0, b = 0, c = 0;
        while (idam_read(h, 100, &f, &b, &c)) { uint64_t f1 = f, b1 = b; dispatch_async(dispatch_get_main_queue(), ^{ files = f1; bytes = b1; self.ring.needsDisplay = YES; }); }
        int bad = blood_last_trap_code();
        struct statfs s;
        uint64_t all = b * 2, empty = b * 8 / 10;              // what a made-up disk says
        if (!practice && statfs(root.fileSystemRepresentation, &s) == 0) { all = s.f_blocks * (uint64_t)s.f_bsize; empty = s.f_bavail * (uint64_t)s.f_bsize; }
        if (!bad) { idam_done(h, all, empty); bad = blood_last_trap_code(); }
        uint64_t f1 = f, b1 = b, c1 = c;
        dispatch_async(dispatch_get_main_queue(), ^{
            files = f1; bytes = b1; closed = c1; total = all; space_free = empty;
            busy = NO;
            ready = !bad;
            [self.table reloadData];
            [self renew];
            if (bad) self.note.stringValue = @"The scan failed. Nothing was changed.";
        });
    });
}
/// The note, the buttons and the ring follow what there is.
- (void)renew {
    __block uint64_t sum = 0;
    [self.ticked enumerateIndexesUsingBlock:^(NSUInteger i, BOOL *stop) { uint64_t s = 0; file_at(i, &s); sum += s; }];
    self.note.stringValue = busy ? @"Reading…" : self.ticked.count ? [NSString stringWithFormat:@"%@ ticked, %@", count(self.ticked.count), amount(sum)]
        : closed ? [NSString stringWithFormat:@"%@. %@ %@ closed to Idam.", of_files(files), count(closed), closed == 1 ? @"folder is" : @"folders are"] : of_files(files);
    self.allowButton.hidden = !ready || !closed || practice;
    self.scanButton.title = ready ? @"Scan Again" : @"Scan";
    self.scanButton.enabled = !busy;
    self.trashButton.enabled = ready && self.ticked.count;
    self.ring.needsDisplay = YES;
}
- (void)allow:(id)sender { [NSWorkspace.sharedWorkspace openURL:[NSURL URLWithString:@"x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles"]]; }

- (NSInteger)numberOfRowsInTableView:(NSTableView *)t { return ready ? (NSInteger)idam_files(handle) : 0; }
- (NSView *)tableView:(NSTableView *)t viewForTableColumn:(NSTableColumn *)c row:(NSInteger)r {
    uint64_t size = 0;
    NSString *path = file_at((NSUInteger)r, &size), *name = path.lastPathComponent;
    if ([c.identifier isEqual:@"on"]) {
        NSButton *b = [t makeViewWithIdentifier:c.identifier owner:nil];
        if (!b) { b = [NSButton checkboxWithTitle:@"" target:self action:@selector(tick:)]; b.identifier = c.identifier; }
        b.tag = r;
        b.state = [self.ticked containsIndex:(NSUInteger)r] ? NSControlStateValueOn : NSControlStateValueOff;
        b.accessibilityLabel = name;
        return b;
    }
    NSTableCellView *v = [t makeViewWithIdentifier:c.identifier owner:nil];
    if (!v) {
        v = [NSTableCellView new];
        v.identifier = c.identifier;
        NSTextField *f = [NSTextField labelWithString:@""];
        f.translatesAutoresizingMaskIntoConstraints = NO;
        f.lineBreakMode = NSLineBreakByTruncatingMiddle;
        [f setContentCompressionResistancePriority:1 forOrientation:NSLayoutConstraintOrientationHorizontal];
        if ([c.identifier isEqual:@"where"]) f.textColor = NSColor.secondaryLabelColor;
        if ([c.identifier isEqual:@"size"]) { f.alignment = NSTextAlignmentRight; f.font = [NSFont monospacedDigitSystemFontOfSize:NSFont.systemFontSize weight:NSFontWeightRegular]; }
        [v addSubview:f];
        v.textField = f;
        [NSLayoutConstraint activateConstraints:@[[f.leadingAnchor constraintEqualToAnchor:v.leadingAnchor], [f.trailingAnchor constraintEqualToAnchor:v.trailingAnchor], [f.centerYAnchor constraintEqualToAnchor:v.centerYAnchor]]];
    }
    v.textField.stringValue = [c.identifier isEqual:@"name"] ? name : [c.identifier isEqual:@"size"] ? amount(size) : path.stringByDeletingLastPathComponent.stringByAbbreviatingWithTildeInPath;
    v.toolTip = path;
    return v;
}
- (void)tick:(NSButton *)b {
    if (b.state == NSControlStateValueOn) [self.ticked addIndex:(NSUInteger)b.tag]; else [self.ticked removeIndex:(NSUInteger)b.tag];
    [self renew];
}

- (void)trash:(id)sender {
    if (!ready || !self.ticked.count || self.window.attachedSheet) return;
    __block uint64_t sum = 0;
    [self.ticked enumerateIndexesUsingBlock:^(NSUInteger i, BOOL *stop) { uint64_t s = 0; file_at(i, &s); sum += s; }];
    uint64_t one = 0;
    NSAlert *a = [NSAlert new];
    a.messageText = self.ticked.count == 1 ? [NSString stringWithFormat:@"Move “%@” to the Trash?", file_at(self.ticked.firstIndex, &one).lastPathComponent] : [NSString stringWithFormat:@"Move %@ files to the Trash?", count(self.ticked.count)];
    a.informativeText = [NSString stringWithFormat:@"%@. The space comes free when you empty the Trash. Files that iCloud keeps go from your other devices too.", amount(sum)];
    [a addButtonWithTitle:@"Move to Trash"];
    [a addButtonWithTitle:@"Cancel"];
    [a beginSheetModalForWindow:self.window completionHandler:^(NSModalResponse r) { if (r == NSAlertFirstButtonReturn) [self move]; }];
}
- (void)move {
    NSMutableArray *stay = [NSMutableArray array];
    // from the last to the first, so that the numbers of the others hold
    [self.ticked enumerateIndexesWithOptions:NSEnumerationReverse usingBlock:^(NSUInteger i, BOOL *stop) {
        uint64_t size = 0;
        NSString *p = file_at(i, &size);
        struct stat s;
        NSError *e = nil;
        NSString *why = nil;
        if (lstat(p.fileSystemRepresentation, &s) != 0) why = @"it is no longer there";
        else if (!S_ISREG(s.st_mode)) why = @"something else is there now";
        else if (![NSFileManager.defaultManager trashItemAtURL:[NSURL fileURLWithPath:p isDirectory:NO] resultingItemURL:nil error:&e]) why = e.localizedDescription ?: @"macOS refused";
        if (why) [stay addObject:[NSString stringWithFormat:@"%@: %@", p.lastPathComponent, why]]; else idam_gone(handle, i);
    }];
    [self.ticked removeAllIndexes];
    [self.table reloadData];
    [self renew];
    if (!stay.count) return;
    NSAlert *a = [NSAlert new];
    a.messageText = stay.count == 1 ? @"One file was not moved" : [NSString stringWithFormat:@"%@ files were not moved", count(stay.count)];
    a.informativeText = [[stay subarrayWithRange:NSMakeRange(0, MIN(stay.count, 8))] componentsJoinedByString:@"\n"];
    [a beginSheetModalForWindow:self.window completionHandler:nil];
}
@end

int main(int argc, const char **argv) {
    @autoreleasepool {
        // looking into folders that are only in iCloud must not download them
        setiopolicy_np(IOPOL_TYPE_VFS_MATERIALIZE_DATALESS_FILES, IOPOL_SCOPE_PROCESS, IOPOL_MATERIALIZE_DATALESS_FILES_OFF);
        for (int i = 1; i + 1 < argc; i++) if (!strcmp(argv[i], "--practice")) { root = [NSFileManager.defaultManager stringWithFileSystemRepresentation:argv[i + 1] length:strlen(argv[i + 1])]; practice = YES; }
        if (practice && ![NSFileManager.defaultManager fileExistsAtPath:[root stringByAppendingPathComponent:@".practice"]]) { fprintf(stderr, "Only a folder with a file named .practice in it.\n"); return 2; }
        NSApplication *app = NSApplication.sharedApplication;
        app.activationPolicy = NSApplicationActivationPolicyRegular;
        NSMenu *bar = [NSMenu new], *menu = [NSMenu new];
        [menu addItemWithTitle:@"About Idam" action:@selector(orderFrontStandardAboutPanel:) keyEquivalent:@""];
        [menu addItem:NSMenuItem.separatorItem];
        [menu addItemWithTitle:@"Hide Idam" action:@selector(hide:) keyEquivalent:@"h"];
        [menu addItemWithTitle:@"Quit Idam" action:@selector(terminate:) keyEquivalent:@"q"];
        NSMenuItem *first = [NSMenuItem new];
        first.submenu = menu;
        [bar addItem:first];
        app.mainMenu = bar;
        static Idam *idam;
        idam = [Idam new];
        app.delegate = idam;
        [app run];
    }
    return 0;
}
