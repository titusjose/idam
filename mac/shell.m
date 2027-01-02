// The window of Idam for the Mac: AppKit's own controls around the functions of calls.blood (idam.h, made by Blood).
// Nothing is read before Scan is pressed. `move` is the only place that changes files: to the Trash, after a question.
#import <Cocoa/Cocoa.h>
#include <sys/attr.h>
#include <sys/mount.h>
#include <sys/resource.h>
#include <sys/stat.h>
#include <unistd.h>
#include "idam.h"

// Where people's files are; "/" itself is macOS' sealed part and leads here.
#define DATA @"/System/Volumes/Data"
static NSString *root = DATA, *start = DATA;           // the disk that is shown, and the one that macOS starts from
static BOOL practice;                                  // --practice FOLDER: a made-up disk, which has a file .practice
static uint64_t handle;
static BOOL ready, busy;
enum { FILES, FOLDERS, SUM, PART, STEPS };             // the views; PART is what a press on the ring opens, STEPS what can be cleared
static int view;
static uint32_t at;                                    // the folder or the part that is shown
static uint64_t lines;                                 // of the view, but for FILES
static uint64_t total, space_free, files, bytes, closed;    // what the scan has found so far

static NSColor *ink(uint32_t c) { return [NSColor colorWithSRGBRed:(c >> 16 & 255) / 255.0 green:(c >> 8 & 255) / 255.0 blue:(c & 255) / 255.0 alpha:(c >> 24) / 255.0]; }
/// Apple's own colours for the parts: they follow light, dark and "Increase contrast" by themselves.
static NSColor *part_ink(uint64_t n) { return @[NSColor.systemGreenColor, NSColor.systemOrangeColor, NSColor.systemBlueColor, NSColor.systemPurpleColor, NSColor.tertiaryLabelColor][n]; }
static NSString *amount(uint64_t n) { return [NSByteCountFormatter stringFromByteCount:(long long)n countStyle:NSByteCountFormatterCountStyleFile]; }
static NSString *count(uint64_t n) { return [NSNumberFormatter localizedStringFromNumber:@(n) numberStyle:NSNumberFormatterDecimalStyle]; }
static NSString *of_files(uint64_t n) { return [count(n) stringByAppendingString:n == 1 ? @" file" : @" files"]; }
static NSString *text(const uint8_t *b, uint64_t n) { return [[NSString alloc] initWithBytes:b length:n encoding:NSUTF8StringEncoding] ?: @""; }
static NSString *part_text(uint64_t n, int about) { uint8_t b[256]; return text(b, idam_part_text(n, about, b, sizeof b)); }
static NSString *known(NSString *p) { return [p isEqual:DATA] ? @"/" : [p hasPrefix:DATA @"/"] ? [p substringFromIndex:DATA.length] : p; }
/// Path of file `n` of the list as people know it: /Users, not /System/Volumes/Data/Users.
static NSString *file_at(NSUInteger n, uint64_t *size) {
    uint8_t b[8192];
    return known(text(b, idam_file(handle, n, size, b, sizeof b)));
}
static NSString *row_text(NSUInteger n, uint32_t what) { uint8_t b[8192]; return text(b, idam_row_text(handle, n, what, b, sizeof b)); }
static NSString *advice(uint32_t n, uint32_t what) { uint8_t b[2048]; return text(b, idam_advice(n, what, b, sizeof b)); }
static NSString *folder(uint32_t id, uint64_t *size, uint32_t *up) { uint8_t b[2048]; return text(b, idam_folder(handle, id, size, up, b, sizeof b)); }

/// Words for About: name (0), version (1), what it is (2), license (3), home page (4).
static NSString *about_text(uint32_t what) { uint8_t b[4096]; return text(b, idam_about(what, b, sizeof b)); }
/// Bytes that a disk uses itself. Disks in one container share their free space, so its total would count the others too. 0: macOS does not say.
static uint64_t used_by(NSString *p) {
    struct attrlist a = {.bitmapcount = ATTR_BIT_MAP_COUNT, .volattr = ATTR_VOL_INFO | ATTR_VOL_SPACEUSED};
    struct { uint32_t length; uint64_t used; } __attribute__((packed, aligned(4))) b = {0, 0};
    return getattrlist(p.fileSystemRepresentation, &a, &b, sizeof b, 0) == 0 && b.length == sizeof b ? b.used : 0;
}
/// Draws the logo in blocks of `one`, its middle at `mid`.
static void draw_logo(NSView *v, double mid, double top, double one) {
    int dark = [[v.effectiveAppearance bestMatchFromAppearancesWithNames:@[NSAppearanceNameAqua, NSAppearanceNameDarkAqua]] isEqual:NSAppearanceNameDarkAqua];
    uint8_t row[64];
    uint64_t wide = 0;
    for (uint64_t j = 0; j < 9; j++) for (uint64_t i = 0, n = idam_logo(j, row, sizeof row); i < n; i++) if (idam_logo_ink(row[i], dark) && i >= wide) wide = i + 1;
    double from = round(mid - wide * one / 2);
    for (uint64_t j = 0; j < 9; j++) {
        uint64_t n = idam_logo(j, row, sizeof row);
        for (uint64_t i = 0; i < n; i++) {
            uint32_t c = idam_logo_ink(row[i], dark);
            if (!c) continue;
            [ink(c) setFill];
            [[NSBezierPath bezierPathWithRoundedRect:NSMakeRect(from + i * one, top + j * one, one * 0.87, one * 0.87) xRadius:one * 0.13 yRadius:one * 0.13] fill];
        }
    }
}
/// The logo alone, for About.
@interface Logo : NSView
@end
@implementation Logo
- (BOOL)isFlipped { return YES; }
- (NSSize)intrinsicContentSize { return NSMakeSize(210, 64); }
- (void)viewDidChangeEffectiveAppearance { self.needsDisplay = YES; }
- (void)drawRect:(NSRect)dirty { draw_logo(self, NSMidX(self.bounds), 0, 7); }
@end

/// The logo and the ring.
@interface Ring : NSView
@property (copy) void (^pressed)(int part);
@end
@implementation Ring
- (BOOL)isFlipped { return YES; }
- (void)viewDidChangeEffectiveAppearance { self.needsDisplay = YES; }
static void say(NSString *s, double x, double y, int side, NSFont *font, NSColor *color) {       // side: -1 left, 0 middle, 1 right of x
    NSDictionary *look = @{NSFontAttributeName: font, NSForegroundColorAttributeName: color};
    double w = [s sizeWithAttributes:look].width;
    [s drawAtPoint:NSMakePoint(side < 0 ? x : side ? x - w : x - w / 2, y) withAttributes:look];
}
enum { R = 92, HOLE = 60, TALL = 8 + 76 + 2 * 92 + 12 };     // the ring's radius, that of its hole, the height of it all
- (double)middle { return self.safeAreaInsets.top + 8 + 76 + R; }
/// The part at this place, -1 for none.
- (int)part_at:(NSPoint)p {
    double y = [self middle], dx = p.x - NSMidX(self.bounds), dy = p.y - y, far = hypot(dx, dy), turn = atan2(dx, -dy) / (2 * M_PI), from, to;
    if (turn < 0) turn += 1;
    for (int n = 0; far >= HOLE && far <= R && n < 5; n++) if (idam_part(handle, (uint64_t)n, &from, &to) && turn >= from && turn < to) return n;
    return -1;
}
- (BOOL)acceptsFirstMouse:(NSEvent *)e { return YES; }      // looking is harmless, so one press is enough in a window behind others
- (void)mouseDown:(NSEvent *)e { }
- (void)mouseUp:(NSEvent *)e { int n = ready ? [self part_at:[self convertPoint:e.locationInWindow fromView:nil]] : -1; if (n >= 0) self.pressed(n); }
- (void)drawRect:(NSRect)dirty {
    double mid = NSMidX(self.bounds);
    draw_logo(self, mid, self.safeAreaInsets.top + 8, 5);      // over the middle of the ring
    double y = [self middle], r = R, hole = HOLE, gap = 1.5;
    int shown = ready && view == PART ? (int)at : -1;      // the others step back
    if (!ready) { [part_ink(4) setFill]; NSBezierPath *p = [NSBezierPath bezierPath]; [p appendBezierPathWithArcWithCenter:NSMakePoint(mid, y) radius:r startAngle:0 endAngle:360]; [p closePath]; [p moveToPoint:NSMakePoint(mid + hole, y)]; [p appendBezierPathWithArcWithCenter:NSMakePoint(mid, y) radius:hole startAngle:360 endAngle:0 clockwise:YES]; [p closePath]; p.windingRule = NSWindingRuleEvenOdd; [p fill]; }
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
        [(shown >= 0 && shown != (int)n && n != 4 ? [part_ink(n) colorWithAlphaComponent:0.35] : part_ink(n)) setFill];
        [p fill];
    }
    NSFont *small = [NSFont systemFontOfSize:NSFont.smallSystemFontSize];
    if (ready || busy) {
        say(amount(ready ? total - space_free : bytes), mid, y - 19, 0, [NSFont systemFontOfSize:20 weight:NSFontWeightSemibold], NSColor.labelColor);
        say(ready ? [@"used of " stringByAppendingString:amount(total)] : of_files(files), mid, y + 6, 0, small, NSColor.secondaryLabelColor);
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

/// The second column: the folder that something is in, or what is inside.
static NSString *row_note(NSInteger r, uint32_t kind, uint64_t size, uint64_t n, NSString *path) {
    if (view == FILES || view == PART) { if (path.length) return path.stringByDeletingLastPathComponent.stringByAbbreviatingWithTildeInPath; }
    if (view == FOLDERS && kind < 3) {
        uint64_t whole = 0;
        uint32_t up;
        folder(at, &whole, &up);
        if (!at) whole = total - space_free;
        return [NSString stringWithFormat:@"%.0f %%, %@", whole ? size * 100.0 / whole : 0, kind == 2 ? [count(n) stringByAppendingString:n == 1 ? @" folder" : @" folders"] : of_files(n)];
    }
    return row_text((NSUInteger)r, 1);
}
@interface Idam : NSObject <NSApplicationDelegate, NSTableViewDataSource, NSTableViewDelegate, NSMenuDelegate, NSMenuItemValidation>
@property NSWindow *window;
@property Ring *ring;
@property NSTableView *table, *parts;                  // the parts are the sidebar's list
@property NSTextField *note;
@property NSSegmentedControl *views;
@property NSPopover *pop;                              // advice
@property NSPopUpButton *disks;
@property NSWindow *card;                              // About, made when it is asked for
@property NSTextField *words;
@property NSPathControl *crumbs;                       // the folder that is shown, and those above it
@property NSButton *scanButton, *trashButton, *allowButton;
@property NSMutableIndexSet *ticked;
@end
@implementation Idam
- (void)applicationDidFinishLaunching:(NSNotification *)n {
    self.ticked = [NSMutableIndexSet indexSet];
    self.ring = [Ring new];
    __weak Idam *me = self;
    self.ring.pressed = ^(int n) { if (view == PART && at == (uint32_t)n) [me show:FILES at:0]; else [me show:PART at:(uint32_t)n]; };     // once more: back
    self.table = [NSTableView new];
    self.table.rowHeight = 28;
    self.table.floatsGroupRows = NO;
    self.table.allowsColumnReordering = NO;
    self.table.columnAutoresizingStyle = NSTableViewUniformColumnAutoresizingStyle;
    self.table.target = self;
    self.table.action = @selector(once:);
    self.table.doubleAction = @selector(twice:);
    self.table.menu = [NSMenu new];
    [self.table.menu addItemWithTitle:@"Open Folder" action:@selector(enter:) keyEquivalent:@""];
    [self.table.menu addItemWithTitle:@"Show in Finder" action:@selector(reveal:) keyEquivalent:@""];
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
    self.views = [NSSegmentedControl segmentedControlWithLabels:@[@"Biggest Files", @"Folders", @"Clear Space", @"Not Counted"] trackingMode:NSSegmentSwitchTrackingSelectOne target:self action:@selector(segment:)];
    self.views.selectedSegment = 0;
    self.views.enabled = NO;
    self.crumbs = [NSPathControl new];
    self.crumbs.target = self;
    self.crumbs.action = @selector(crumb:);
    self.crumbs.hidden = YES;
    [self.crumbs setContentCompressionResistancePriority:1 forOrientation:NSLayoutConstraintOrientationHorizontal];
    [self.crumbs setContentHuggingPriority:1 forOrientation:NSLayoutConstraintOrientationHorizontal];
    NSView *fill = [NSView new];                           // takes the room that the path leaves
    [fill setContentHuggingPriority:1 forOrientation:NSLayoutConstraintOrientationHorizontal];
    NSStackView *head = [NSStackView stackViewWithViews:@[self.views, self.crumbs, fill]];
    NSStackView *bar = [NSStackView stackViewWithViews:@[self.note, self.allowButton, self.trashButton, self.scanButton]];
    NSView *page = [NSView new];
    for (NSView *v in @[head, scroll, bar]) { v.translatesAutoresizingMaskIntoConstraints = NO; [page addSubview:v]; }
    [NSLayoutConstraint activateConstraints:@[
        [head.topAnchor constraintEqualToAnchor:page.safeAreaLayoutGuide.topAnchor constant:8], [head.leadingAnchor constraintEqualToAnchor:page.leadingAnchor constant:16], [head.trailingAnchor constraintEqualToAnchor:page.trailingAnchor constant:-16],
        [scroll.topAnchor constraintEqualToAnchor:head.bottomAnchor constant:8], [scroll.leadingAnchor constraintEqualToAnchor:page.leadingAnchor], [scroll.trailingAnchor constraintEqualToAnchor:page.trailingAnchor],
        [bar.topAnchor constraintEqualToAnchor:scroll.bottomAnchor constant:12], [bar.leadingAnchor constraintEqualToAnchor:page.leadingAnchor constant:16], [bar.trailingAnchor constraintEqualToAnchor:page.trailingAnchor constant:-16], [bar.bottomAnchor constraintEqualToAnchor:page.bottomAnchor constant:-12],
        [page.widthAnchor constraintGreaterThanOrEqualToConstant:480]]];
    NSSplitViewController *split = [NSSplitViewController new];
    NSViewController *side = [NSViewController new], *rest = [NSViewController new];
    self.parts = [NSTableView new];
    self.parts.style = NSTableViewStyleSourceList;
    self.parts.headerView = nil;
    self.parts.rowHeight = 40;
    [self.parts addTableColumn:[[NSTableColumn alloc] initWithIdentifier:@"part"]];
    self.parts.dataSource = self;
    self.parts.delegate = self;
    self.parts.accessibilityLabel = @"Parts of the disk";
    NSScrollView *list = [NSScrollView new];
    list.documentView = self.parts;
    list.drawsBackground = NO;
    list.hasVerticalScroller = YES;
    list.autohidesScrollers = YES;
    self.disks = [NSPopUpButton new];
    self.disks.menu.delegate = self;
    self.disks.target = self;
    self.disks.action = @selector(pick:);
    self.disks.accessibilityLabel = @"Disk";
    [self menuNeedsUpdate:self.disks.menu];
    NSView *both = [NSView new];
    for (NSView *v in @[self.ring, list, self.disks]) { v.translatesAutoresizingMaskIntoConstraints = NO; [both addSubview:v]; }
    [NSLayoutConstraint activateConstraints:@[
        [self.ring.topAnchor constraintEqualToAnchor:both.topAnchor], [self.ring.leadingAnchor constraintEqualToAnchor:both.leadingAnchor], [self.ring.trailingAnchor constraintEqualToAnchor:both.trailingAnchor], [self.ring.bottomAnchor constraintEqualToAnchor:both.safeAreaLayoutGuide.topAnchor constant:TALL],
        [list.topAnchor constraintEqualToAnchor:self.ring.bottomAnchor], [list.leadingAnchor constraintEqualToAnchor:both.leadingAnchor], [list.trailingAnchor constraintEqualToAnchor:both.trailingAnchor], [list.bottomAnchor constraintEqualToAnchor:self.disks.topAnchor constant:-8],
        [self.disks.leadingAnchor constraintEqualToAnchor:both.leadingAnchor constant:16], [self.disks.trailingAnchor constraintEqualToAnchor:both.trailingAnchor constant:-16], [self.disks.bottomAnchor constraintEqualToAnchor:both.bottomAnchor constant:-12]]];
    side.view = both;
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

/// The disks to choose from: the one that macOS starts from, and others that are connected here and can be changed.
/// In a test only made-up ones: with a file .practice at their top.
- (void)menuNeedsUpdate:(NSMenu *)m {
    [m removeAllItems];
    void (^add)(NSString *, NSString *, NSString *) = ^(NSString *name, NSString *path, NSString *picture) {
        NSMenuItem *i = [[NSMenuItem alloc] initWithTitle:name action:nil keyEquivalent:@""];
        i.representedObject = path;
        i.image = [NSImage imageWithSystemSymbolName:picture accessibilityDescription:nil];
        [m addItem:i];
    };
    add(practice ? @"Made-up disk" : [NSFileManager.defaultManager displayNameAtPath:@"/"], start, @"internaldrive");
    NSArray *keys = @[NSURLVolumeNameKey, NSURLVolumeIsLocalKey, NSURLVolumeIsReadOnlyKey];
    for (NSURL *u in [NSFileManager.defaultManager mountedVolumeURLsIncludingResourceValuesForKeys:keys options:NSVolumeEnumerationSkipHiddenVolumes]) {
        NSDictionary *v = [u resourceValuesForKeys:keys error:nil];
        if (![u.path hasPrefix:@"/Volumes/"] || ![v[NSURLVolumeIsLocalKey] boolValue] || [v[NSURLVolumeIsReadOnlyKey] boolValue]) continue;
        if (practice && ![NSFileManager.defaultManager fileExistsAtPath:[u.path stringByAppendingPathComponent:@".practice"]]) continue;
        add(v[NSURLVolumeNameKey] ?: u.lastPathComponent, u.path, @"externaldrive");
    }
    NSInteger n = [self.disks indexOfItemWithRepresentedObject:root];
    if (n < 0) { add([root.lastPathComponent stringByAppendingString:@" (not connected)"], root, @"externaldrive"); n = m.numberOfItems - 1; }
    [self.disks selectItemAtIndex:n];
}
/// Another disk: what was shown is let go, and nothing is read before Scan.
- (void)pick:(id)sender {
    NSString *p = self.disks.selectedItem.representedObject;
    if (busy || [p isEqual:root]) return;
    root = p;
    ready = NO;
    files = bytes = closed = 0;
    view = FILES;
    [self.ticked removeAllIndexes];
    [self.pop close];
    if (handle) idam_close(handle);
    handle = 0;
    [self lay_out];
    [self renew];
}
- (void)about:(id)sender {
    if (!self.card) {
        NSTextField *name = [NSTextField labelWithString:about_text(0)], *version = [NSTextField labelWithString:about_text(1)];
        name.font = [NSFont systemFontOfSize:20 weight:NSFontWeightSemibold];
        self.words = [NSTextField wrappingLabelWithString:about_text(2)];
        self.words.textColor = NSColor.secondaryLabelColor;
        self.words.preferredMaxLayoutWidth = 400;
        self.words.alignment = NSTextAlignmentCenter;
        [self.words.widthAnchor constraintEqualToConstant:400].active = YES;
        Logo *logo = [Logo new];
        logo.accessibilityLabel = name.stringValue;
        NSStackView *buttons = [NSStackView stackViewWithViews:@[[NSButton buttonWithTitle:@"Home Page" target:self action:@selector(home:)], [NSButton buttonWithTitle:@"License" target:self action:@selector(license:)]]];
        NSStackView *s = [NSStackView stackViewWithViews:@[logo, name, version, self.words, buttons]];
        s.orientation = NSUserInterfaceLayoutOrientationVertical;
        s.alignment = NSLayoutAttributeCenterX;
        s.edgeInsets = NSEdgeInsetsMake(24, 24, 20, 24);
        [s setCustomSpacing:18 afterView:logo];
        [s setCustomSpacing:2 afterView:name];
        [s setCustomSpacing:14 afterView:version];
        [s setCustomSpacing:18 afterView:self.words];
        [s.widthAnchor constraintEqualToConstant:400 + 2 * 24].active = YES;
        self.card = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, 0, 448, 300) styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable backing:NSBackingStoreBuffered defer:NO];
        self.card.releasedWhenClosed = NO;
        self.card.title = @"About Idam";
        self.card.contentView = s;
        [self.card setContentSize:s.fittingSize];
        [self.card center];
    }
    [self.card makeKeyAndOrderFront:nil];
}
- (void)license:(NSButton *)b {
    BOOL back = [b.title isEqual:@"Back"];
    self.words.stringValue = about_text(back ? 2 : 3);
    self.words.alignment = back ? NSTextAlignmentCenter : NSTextAlignmentNatural;
    b.title = back ? @"License" : @"Back";
    [self.card setContentSize:self.card.contentView.fittingSize];
}
- (void)home:(id)sender { [NSWorkspace.sharedWorkspace openURL:[NSURL URLWithString:about_text(4)]]; }
- (void)scan:(id)sender {
    if (busy || self.window.attachedSheet) return;
    busy = YES;
    ready = NO;
    files = bytes = closed = 0;
    [self.ticked removeAllIndexes];
    view = FILES;
    [self lay_out];
    if (handle) idam_close(handle);
    NSString *disk = root;
    NSData *where = [disk dataUsingEncoding:NSUTF8StringEncoding];
    uint64_t h = handle = idam_open(where.bytes, where.length);
    [self renew];
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        __block uint64_t f = 0, b = 0, c = 0;
        while (idam_read(h, 100, &f, &b, &c)) { uint64_t f1 = f, b1 = b; dispatch_async(dispatch_get_main_queue(), ^{ files = f1; bytes = b1; self.ring.needsDisplay = YES; }); }
        int bad = blood_last_trap_code();
        struct statfs s;
        uint64_t all = b * 2, empty = b * 8 / 10;              // what a made-up disk says
        BOOL other = ![disk isEqual:start], gone = access(disk.fileSystemRepresentation, F_OK) != 0;
        if ((!practice || other) && statfs(disk.fileSystemRepresentation, &s) == 0) {
            all = s.f_blocks * (uint64_t)s.f_bsize;
            empty = s.f_bavail * (uint64_t)s.f_bsize;
            uint64_t own = other ? used_by(disk) : 0;
            if (own) all = own + empty;
        }
        if (gone) bad = 1;
        if (!bad) { idam_done(h, all, empty); bad = blood_last_trap_code(); }
        uint64_t f1 = f, b1 = b, c1 = c;
        dispatch_async(dispatch_get_main_queue(), ^{
            files = f1; bytes = b1; closed = c1; total = all; space_free = empty;
            busy = NO;
            ready = !bad;
            [self.table reloadData];
            [self renew];
            if (bad) self.note.stringValue = gone ? @"This disk is not connected." : @"The scan failed. Nothing was changed.";
        });
    });
}
static const int ORDER[] = {FILES, FOLDERS, STEPS, SUM};    // of the buttons above the table
static BOOL following;                                 // the list follows the view, not the other way round
/// Another view: `n` is the folder or the part.
- (void)show:(int)v at:(uint32_t)n {
    if (!ready || self.window.attachedSheet) return;
    view = v;
    at = n;
    lines = v == FILES ? 0 : idam_show(handle, (uint32_t)v, n);
    [self lay_out];
    [self renew];
    if (self.table.numberOfRows) [self.table scrollRowToVisible:0];
}
/// The columns and the path follow the view.
- (void)lay_out {
    NSArray *of = @[@[@"Biggest files", @"Folder"], @[@"Name", @"Inside"], @[@"How the sum is made up", @""], @[@"Name", @"Folder"], @[@"What takes space", @"How safe"]][(NSUInteger)view], *columns = self.table.tableColumns;
    ((NSTableColumn *)columns[0]).hidden = view != FILES;
    for (NSUInteger i = 0; i < 2; i++) ((NSTableColumn *)columns[i + 1]).title = of[i];
    [self.table sizeToFit];
    [self.table deselectAll:nil];
    [self.table reloadData];
    for (NSInteger i = 0; i < 4; i++) [self.views setSelected:ORDER[i] == view forSegment:i];
    following = YES;
    if (view == PART) [self.parts selectRowIndexes:[NSIndexSet indexSetWithIndex:at] byExtendingSelection:NO]; else [self.parts deselectAll:nil];
    following = NO;
    self.crumbs.hidden = view != FOLDERS;
    if (view != FOLDERS) return;
    NSMutableArray *path = [NSMutableArray array];
    for (uint32_t id = at, up = 0;; id = up) {
        uint64_t size;
        NSPathControlItem *i = [NSPathControlItem new];
        i.title = folder(id, &size, &up);
        if (!id) i.title = self.disks.titleOfSelectedItem;
        [path insertObject:i atIndex:0];
        if (!id) break;
    }
    self.crumbs.pathItems = path;
}
- (void)segment:(id)sender { [self show:ORDER[self.views.selectedSegment] at:0]; }
- (void)tableViewSelectionDidChange:(NSNotification *)n {
    if (n.object != self.parts || following) return;
    if (self.parts.selectedRow >= 0) [self show:PART at:(uint32_t)self.parts.selectedRow]; else if (view == PART) [self show:FILES at:0];
}
- (BOOL)heading:(NSInteger)r { uint32_t id; uint64_t a, b; return view == STEPS && ready && idam_row(handle, (uint64_t)r, &id, &a, &b) == 8; }
- (BOOL)tableView:(NSTableView *)t shouldSelectRow:(NSInteger)r { return ready && (t == self.parts || ![self heading:r]); }
- (BOOL)tableView:(NSTableView *)t isGroupRow:(NSInteger)r { return t == self.table && [self heading:r]; }
- (void)crumb:(id)sender {
    NSUInteger n = [self.crumbs.pathItems indexOfObject:self.crumbs.clickedPathItem];
    if (n == NSNotFound) return;
    uint32_t id = at;
    uint64_t size;
    for (NSUInteger k = self.crumbs.pathItems.count - 1; k > n; k--) folder(id, &size, &id);
    [self show:FOLDERS at:id];
}
/// The line that a command is for: under the mouse in the table's own menu, else the chosen one.
- (NSInteger)line { return self.table.clickedRow >= 0 ? self.table.clickedRow : self.table.selectedRow; }
- (BOOL)can_enter:(NSInteger)r { uint32_t id; uint64_t a, b; if (!ready || r < 0 || view == FILES) return NO; uint32_t kind = idam_row(handle, (uint64_t)r, &id, &a, &b); return kind == 0 || kind == 7 || (kind == 3 && view != SUM) || (kind == 1 && view == PART); }
- (NSString *)path_of:(NSInteger)r {
    uint64_t size;
    if (!ready || r < 0 || r >= self.table.numberOfRows) return nil;
    NSString *p = view == FILES ? file_at((NSUInteger)r, &size) : known(row_text((NSUInteger)r, 2));
    return p.length ? p : nil;
}
- (void)enter:(id)sender {
    NSInteger r = [self line];
    if (![self can_enter:r]) return;
    uint32_t id;
    uint64_t a, b;
    uint32_t kind = idam_row(handle, (uint64_t)r, &id, &a, &b);
    if (kind == 7) [self tell:r about:id]; else if (kind == 3) [self show:SUM at:0]; else [self show:FOLDERS at:id];
}
/// The advice of a line, beside it.
- (void)tell:(NSInteger)r about:(uint32_t)n {
    NSMutableArray *all = [NSMutableArray array];
    NSFont *strong = [NSFont boldSystemFontOfSize:NSFont.systemFontSize], *plain = [NSFont systemFontOfSize:NSFont.systemFontSize];
    for (NSArray *l in @[@[row_text((NSUInteger)r, 0), strong], @[advice(n, 1), plain], @[@"Is it safe?", strong], @[advice(n, 2), plain], @[@"What to do", strong], @[advice(n, 3), plain]]) {
        NSTextField *f = [NSTextField wrappingLabelWithString:l[0]];
        f.font = l[1];
        f.preferredMaxLayoutWidth = 340;
        [f.widthAnchor constraintEqualToConstant:340].active = YES;
        [all addObject:f];
    }
    if ([self path_of:r]) [all addObject:[NSButton buttonWithTitle:@"Show in Finder" target:self action:@selector(reveal:)]];
    NSStackView *s = [NSStackView stackViewWithViews:all];
    s.orientation = NSUserInterfaceLayoutOrientationVertical;
    s.alignment = NSLayoutAttributeLeading;
    s.edgeInsets = NSEdgeInsetsMake(16, 16, 16, 16);
    [s.widthAnchor constraintEqualToConstant:340 + 2 * 16].active = YES;      // or the margins are given up
    for (NSUInteger i = 1; i < 5; i += 2) [s setCustomSpacing:14 afterView:all[i]];
    [self.pop close];
    self.pop = [NSPopover new];
    self.pop.behavior = NSPopoverBehaviorTransient;
    self.pop.contentViewController = [NSViewController new];
    self.pop.contentViewController.view = s;
    [self.pop showRelativeToRect:[self.table rectOfRow:r] ofView:self.table preferredEdge:NSRectEdgeMinY];
}
- (void)once:(id)sender { if (view == STEPS && self.table.clickedRow >= 0) [self enter:sender]; }
- (void)twice:(id)sender { if (self.table.clickedRow < 0 || view == STEPS) return; if ([self can_enter:self.table.clickedRow]) [self enter:sender]; else [self reveal:sender]; }
- (void)leave:(id)sender { uint32_t up; uint64_t size; if (view != FOLDERS || !at) return; folder(at, &size, &up); [self show:FOLDERS at:up]; }
- (void)reveal:(id)sender { NSString *p = [self path_of:[self line]]; if (p) [NSWorkspace.sharedWorkspace activateFileViewerSelectingURLs:@[[NSURL fileURLWithPath:p]]]; }
- (void)go:(NSMenuItem *)i { if (i.tag < 4) [self show:ORDER[i.tag] at:0]; else [self show:PART at:(uint32_t)i.tag - 4]; }
- (BOOL)validateMenuItem:(NSMenuItem *)i {
    if (i.action == @selector(enter:)) return [self can_enter:[self line]];
    if (i.action == @selector(reveal:)) return [self path_of:[self line]] != nil;
    if (i.action == @selector(leave:)) return ready && view == FOLDERS && at;
    if (i.action == @selector(go:)) { i.state = ready && (i.tag < 4 ? view == ORDER[i.tag] : view == PART && at == (uint32_t)i.tag - 4); return ready; }
    return YES;
}
/// The note, the buttons and the ring follow what there is.
- (void)renew {
    __block uint64_t sum = 0;
    [self.ticked enumerateIndexesUsingBlock:^(NSUInteger i, BOOL *stop) { uint64_t s = 0; file_at(i, &s); sum += s; }];
    self.note.stringValue = busy ? @"Reading…" : !ready ? @"Scan shows what uses this disk. It only reads." : self.ticked.count ? [NSString stringWithFormat:@"%@ ticked, %@", count(self.ticked.count), amount(sum)]
        : closed ? [NSString stringWithFormat:@"%@. %@ %@ closed to Idam.", of_files(files), count(closed), closed == 1 ? @"folder is" : @"folders are"] : of_files(files);
    uint64_t size = 0;
    uint32_t up;
    if (ready && view == FOLDERS) { folder(at, &size, &up); self.note.stringValue = [NSString stringWithFormat:@"%@ in %@", amount(at ? size : total - space_free), at ? @"this folder" : @"use"]; }
    if (ready && view == SUM) self.note.stringValue = @"What makes up the space in use.";
    if (ready && view == STEPS) { double x, y; self.note.stringValue = [NSString stringWithFormat:@"Advice only: Idam deletes none of this. Safe to clear: %@.", amount(idam_part(handle, 0, &x, &y))]; }
    if (ready && view == PART) self.note.stringValue = part_text(at, 1);
    self.views.enabled = ready;
    self.trashButton.hidden = view != FILES;
    self.allowButton.hidden = !ready || !closed || practice;
    self.scanButton.title = ready ? @"Scan Again" : @"Scan";
    self.scanButton.enabled = self.disks.enabled = !busy;
    self.trashButton.enabled = ready && self.ticked.count;
    self.ring.needsDisplay = YES;
    // not reloadData, which forgets the chosen line
    [self.parts reloadDataForRowIndexes:[NSIndexSet indexSetWithIndexesInRange:NSMakeRange(0, 5)] columnIndexes:[NSIndexSet indexSetWithIndex:0]];
}
- (void)allow:(id)sender { [NSWorkspace.sharedWorkspace openURL:[NSURL URLWithString:@"x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles"]]; }

- (NSInteger)numberOfRowsInTableView:(NSTableView *)t { return t == self.parts ? 5 : ready ? (NSInteger)(view == FILES ? idam_files(handle) : lines) : 0; }
/// A line of the sidebar: colour, name and what it is, size.
- (NSView *)part_line:(NSInteger)r {
    NSTableCellView *v = [NSTableCellView new];
    NSImageView *i = [NSImageView imageViewWithImage:[NSImage imageWithSystemSymbolName:@"square.fill" accessibilityDescription:nil]];
    i.contentTintColor = part_ink((uint64_t)r);
    NSTextField *name = [NSTextField labelWithString:part_text((uint64_t)r, 0)], *about = [NSTextField labelWithString:part_text((uint64_t)r, 1)];
    double a, b;
    NSTextField *size = [NSTextField labelWithString:ready ? amount(idam_part(handle, (uint64_t)r, &a, &b)) : @""];
    about.font = [NSFont systemFontOfSize:NSFont.smallSystemFontSize];
    about.textColor = NSColor.secondaryLabelColor;
    size.font = [NSFont monospacedDigitSystemFontOfSize:NSFont.systemFontSize weight:NSFontWeightRegular];
    for (NSView *k in @[i, name, about, size]) { k.translatesAutoresizingMaskIntoConstraints = NO; [v addSubview:k]; }
    [NSLayoutConstraint activateConstraints:@[
        [i.leadingAnchor constraintEqualToAnchor:v.leadingAnchor], [i.centerYAnchor constraintEqualToAnchor:name.centerYAnchor], [name.leadingAnchor constraintEqualToAnchor:i.trailingAnchor constant:6], [name.topAnchor constraintEqualToAnchor:v.topAnchor constant:3],
        [about.leadingAnchor constraintEqualToAnchor:name.leadingAnchor], [about.topAnchor constraintEqualToAnchor:name.bottomAnchor], [size.trailingAnchor constraintEqualToAnchor:v.trailingAnchor], [size.centerYAnchor constraintEqualToAnchor:name.centerYAnchor]]];
    return v;
}
- (NSView *)tableView:(NSTableView *)t viewForTableColumn:(NSTableColumn *)c row:(NSInteger)r {
    if (t == self.parts) return [self part_line:r];
    if ([self heading:r]) {
        NSTextField *f = [NSTextField labelWithString:row_text((NSUInteger)r, 0)];
        f.font = [NSFont boldSystemFontOfSize:NSFont.systemFontSize];
        return f;
    }
    uint64_t size = 0, n = 0;
    uint32_t id = 0, kind = view == FILES ? 1 : idam_row(handle, (uint64_t)r, &id, &size, &n);
    NSString *path = view == FILES ? file_at((NSUInteger)r, &size) : known(row_text((NSUInteger)r, 2)), *name = view == FILES ? path.lastPathComponent : row_text((NSUInteger)r, 0);
    if ([c.identifier isEqual:@"on"]) {
        NSButton *b = [t makeViewWithIdentifier:c.identifier owner:nil];
        if (!b) { b = [NSButton checkboxWithTitle:@"" target:self action:@selector(tick:)]; b.identifier = c.identifier; }
        b.tag = r;
        b.state = [self.ticked containsIndex:(NSUInteger)r] ? NSControlStateValueOn : NSControlStateValueOff;
        b.accessibilityLabel = name;
        return b;
    }
    BOOL icon = view != FILES && [c.identifier isEqual:@"name"];
    NSString *kept = icon ? @"icon" : c.identifier;
    NSTableCellView *v = [t makeViewWithIdentifier:kept owner:nil];
    if (!v) {
        v = [NSTableCellView new];
        v.identifier = kept;
        NSTextField *f = [NSTextField labelWithString:@""];
        f.translatesAutoresizingMaskIntoConstraints = NO;
        f.lineBreakMode = NSLineBreakByTruncatingMiddle;
        [f setContentCompressionResistancePriority:1 forOrientation:NSLayoutConstraintOrientationHorizontal];
        if ([c.identifier isEqual:@"where"]) f.textColor = NSColor.secondaryLabelColor;
        if ([c.identifier isEqual:@"size"]) { f.alignment = NSTextAlignmentRight; f.font = [NSFont monospacedDigitSystemFontOfSize:NSFont.systemFontSize weight:NSFontWeightRegular]; }
        [v addSubview:f];
        v.textField = f;
        if (icon) {
            NSImageView *i = [NSImageView new];
            i.translatesAutoresizingMaskIntoConstraints = NO;
            [v addSubview:i];
            v.imageView = i;
            [NSLayoutConstraint activateConstraints:@[[i.leadingAnchor constraintEqualToAnchor:v.leadingAnchor], [i.centerYAnchor constraintEqualToAnchor:v.centerYAnchor], [i.widthAnchor constraintEqualToConstant:20], [f.leadingAnchor constraintEqualToAnchor:i.trailingAnchor constant:6], [f.trailingAnchor constraintEqualToAnchor:v.trailingAnchor], [f.centerYAnchor constraintEqualToAnchor:v.centerYAnchor]]];
        } else
        [NSLayoutConstraint activateConstraints:@[[f.leadingAnchor constraintEqualToAnchor:v.leadingAnchor], [f.trailingAnchor constraintEqualToAnchor:v.trailingAnchor], [f.centerYAnchor constraintEqualToAnchor:v.centerYAnchor]]];
    }
    if (view == PART && kind == 1) kind = 0;               // a folder too, less what other lines count
    v.imageView.image = [NSImage imageWithSystemSymbolName:kind == 7 ? advice(id, 0) : @[@"folder.fill", @"doc", @"square.stack", @"lock", @"sum", @"lock", @"number"][kind < 7 ? kind : 1] accessibilityDescription:nil];
    v.imageView.contentTintColor = kind == 7 ? part_ink(n) : kind == 0 ? NSColor.controlAccentColor : NSColor.secondaryLabelColor;
    NSString *note = row_note(r, kind, size, n, path);
    v.textField.stringValue = [c.identifier isEqual:@"name"] ? name : [c.identifier isEqual:@"where"] ? note : kind == 5 ? @"" : kind == 6 ? count(n) : amount(size);
    v.toolTip = path.length ? path : note;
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
    NSData *home = [NSHomeDirectory() dataUsingEncoding:NSUTF8StringEncoding];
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
        if (why) [stay addObject:[NSString stringWithFormat:@"%@: %@", p.lastPathComponent, why]]; else idam_gone(handle, i, home.bytes, home.length);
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
        for (int i = 1; i + 1 < argc; i++) if (!strcmp(argv[i], "--practice")) { root = start = [NSFileManager.defaultManager stringWithFileSystemRepresentation:argv[i + 1] length:strlen(argv[i + 1])]; practice = YES; }
        if (practice && ![NSFileManager.defaultManager fileExistsAtPath:[root stringByAppendingPathComponent:@".practice"]]) { fprintf(stderr, "Only a folder with a file named .practice in it.\n"); return 2; }
        NSApplication *app = NSApplication.sharedApplication;
        app.activationPolicy = NSApplicationActivationPolicyRegular;
        NSMenu *bar = [NSMenu new], *menu = [NSMenu new];
        [menu addItemWithTitle:@"About Idam" action:@selector(about:) keyEquivalent:@""];
        [menu addItem:NSMenuItem.separatorItem];
        [menu addItemWithTitle:@"Hide Idam" action:@selector(hide:) keyEquivalent:@"h"];
        [menu addItemWithTitle:@"Quit Idam" action:@selector(terminate:) keyEquivalent:@"q"];
        NSMenuItem *first = [NSMenuItem new];
        first.submenu = menu;
        [bar addItem:first];
        NSMenu *go = [[NSMenu alloc] initWithTitle:@"View"];
        NSArray *names = @[@"Biggest Files", @"Folders", @"Clear Space", @"Not Counted"];
        for (NSInteger i = 0; i < 9; i++) {
            if (i == 4) [go addItem:NSMenuItem.separatorItem];
            [go addItemWithTitle:i < 4 ? names[(NSUInteger)i] : part_text((uint64_t)i - 4, 0) action:@selector(go:) keyEquivalent:count((uint64_t)i + 1)].tag = i;
        }
        [go addItem:NSMenuItem.separatorItem];
        [go addItemWithTitle:@"Open Folder" action:@selector(enter:) keyEquivalent:@"\uF701"];          // the arrows, as in the Finder
        [go addItemWithTitle:@"Enclosing Folder" action:@selector(leave:) keyEquivalent:@"\uF700"];
        [go addItemWithTitle:@"Show in Finder" action:@selector(reveal:) keyEquivalent:@"R"];
        NSMenuItem *second = [NSMenuItem new];
        second.submenu = go;
        [bar addItem:second];
        app.mainMenu = bar;
        static Idam *idam;
        idam = [Idam new];
        app.delegate = idam;
        [app run];
    }
    return 0;
}
