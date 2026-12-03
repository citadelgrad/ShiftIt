#import <XCTest/XCTest.h>
#import "SIShortcuts.h"

static NSString *const kDomain = @"org.shiftitapp.ShiftIt.SIShortcutsTests";
static const NSUInteger kMods = NSEventModifierFlagControl | NSEventModifierFlagOption | NSEventModifierFlagCommand;

// Stands for Carbon, which also refuses a hotkey that is already registered
@interface FakeRegistrar : NSObject <SIHotKeyRegistrar>
@property (retain) NSMutableDictionary *registered;
@property (retain) FMTHotKey *refused;
@end

@implementation FakeRegistrar

- (id)init {
    if ((self = [super init])) {
        self.registered = [NSMutableDictionary dictionary];
    }
    return self;
}

- (BOOL)registerHotKey:(FMTHotKey *)hotKey identifier:(NSString *)identifier {
    if ([hotKey isEqual:self.refused] || [[self.registered allValues] containsObject:hotKey]) {
        return NO;
    }
    [self.registered setObject:hotKey forKey:identifier];
    return YES;
}

- (void)unregisterIdentifier:(NSString *)identifier {
    [self.registered removeObjectForKey:identifier];
}

@end

@interface SIShortcutsTests : XCTestCase
@end

@implementation SIShortcutsTests {
    NSUserDefaults *defaults_;
    FakeRegistrar *registrar_;
    SIShortcuts *shortcuts_;
}

- (void)setUp {
    defaults_ = [[NSUserDefaults alloc] initWithSuiteName:kDomain];
    [defaults_ removePersistentDomainForName:kDomain];
    // a -> 1, b -> 2, c has none
    [defaults_ registerDefaults:@{@"aKeyCode" : @1, @"aModifiers" : @(kMods), @"bKeyCode" : @2, @"bModifiers" : @(kMods)}];
    registrar_ = [[FakeRegistrar alloc] init];
    [self relaunch];
}

- (void)tearDown {
    [defaults_ removePersistentDomainForName:kDomain];
}

- (void)relaunch {
    [registrar_.registered removeAllObjects];
    shortcuts_ = [[SIShortcuts alloc] initWithIdentifiers:@[@"a", @"b", @"c"] defaults:defaults_ domainName:kDomain registrar:registrar_];
    [shortcuts_ activate];
}

- (FMTHotKey *)key:(NSInteger)keyCode {
    return [FMTHotKey hotKeyWithKeyCode:keyCode modifiers:kMods];
}

- (BOOL)set:(NSInteger)keyCode for:(NSString *)identifier {
    return [shortcuts_ setShortcut:[self key:keyCode] forIdentifier:identifier conflict:NULL];
}

// what is in effect has to be what the system delivers
- (void)assertShortcuts:(NSDictionary *)expected {
    XCTAssertEqualObjects(registrar_.registered, expected);
    for (NSString *identifier in @[@"a", @"b", @"c"]) {
        XCTAssertEqualObjects([shortcuts_ shortcutForIdentifier:identifier], [expected objectForKey:identifier]);
    }
}

- (void)testActivatesDefaultsWithoutStoringThem {
    [self assertShortcuts:@{@"a" : [self key:1], @"b" : [self key:2]}];
    XCTAssertEqual([[defaults_ persistentDomainForName:kDomain] count], 0);
}

- (void)testChangeReplacesPreviousAndSurvivesRelaunch {
    XCTAssertTrue([self set:5 for:@"a"]);
    [self assertShortcuts:@{@"a" : [self key:5], @"b" : [self key:2]}];
    [self relaunch];
    [self assertShortcuts:@{@"a" : [self key:5], @"b" : [self key:2]}];
}

- (void)testNoStaleShortcutAfterChangingBackAndForth {
    XCTAssertTrue([self set:5 for:@"a"]);
    XCTAssertTrue([self set:1 for:@"a"]);
    XCTAssertTrue([self set:6 for:@"a"]);
    [self assertShortcuts:@{@"a" : [self key:6], @"b" : [self key:2]}];
}

- (void)testClearSurvivesRelaunch {
    XCTAssertTrue([shortcuts_ setShortcut:nil forIdentifier:@"a" conflict:NULL]);
    [self relaunch];
    [self assertShortcuts:@{@"b" : [self key:2]}];
}

- (void)testConflictKeepsBothAndNamesTheOther {
    NSString *conflict = nil;
    XCTAssertFalse([shortcuts_ setShortcut:[self key:2] forIdentifier:@"a" conflict:&conflict]);
    XCTAssertEqualObjects(conflict, @"b");
    [self assertShortcuts:@{@"a" : [self key:1], @"b" : [self key:2]}];
    [self relaunch];
    [self assertShortcuts:@{@"a" : [self key:1], @"b" : [self key:2]}];
}

- (void)testSettingTheSameShortcutIsNotAConflict {
    XCTAssertTrue([self set:1 for:@"a"]);
    [self assertShortcuts:@{@"a" : [self key:1], @"b" : [self key:2]}];
}

- (void)testRefusedBySystemKeepsPrevious {
    registrar_.refused = [self key:9];
    NSString *conflict = @"unset";
    XCTAssertFalse([shortcuts_ setShortcut:[self key:9] forIdentifier:@"a" conflict:&conflict]);
    XCTAssertNil(conflict);
    [self assertShortcuts:@{@"a" : [self key:1], @"b" : [self key:2]}];
}

- (void)testChosenShortcutWinsOverDefaultAddedByUpdate {
    XCTAssertTrue([self set:7 for:@"c"]);
    // an update gives the same shortcut to an action that sorts first
    [defaults_ registerDefaults:@{@"aKeyCode" : @7, @"aModifiers" : @(kMods)}];
    [self relaunch];
    [self assertShortcuts:@{@"b" : [self key:2], @"c" : [self key:7]}];
}

- (void)testRestoreDefaultsWithSwappedShortcuts {
    XCTAssertTrue([self set:8 for:@"a"]);
    XCTAssertTrue([self set:1 for:@"b"]);
    XCTAssertTrue([self set:2 for:@"a"]);
    XCTAssertTrue([self set:9 for:@"c"]);
    [shortcuts_ restoreDefaults];
    [self assertShortcuts:@{@"a" : [self key:1], @"b" : [self key:2]}];
    XCTAssertEqual([[defaults_ persistentDomainForName:kDomain] count], 0);
}

- (void)testSuspendAndResume {
    [shortcuts_ suspend];
    [shortcuts_ suspend];
    XCTAssertEqual([registrar_.registered count], 0);
    XCTAssertEqualObjects([shortcuts_ shortcutForIdentifier:@"a"], [self key:1]);
    [shortcuts_ resume];
    [shortcuts_ resume];
    [self assertShortcuts:@{@"a" : [self key:1], @"b" : [self key:2]}];
}

- (void)testChangeWhileSuspended {
    registrar_.refused = [self key:9];
    [shortcuts_ suspend];
    XCTAssertTrue([self set:5 for:@"a"]);
    XCTAssertFalse([self set:9 for:@"b"]);
    XCTAssertFalse([self set:5 for:@"c"]);
    XCTAssertEqual([registrar_.registered count], 0);
    [shortcuts_ resume];
    [self assertShortcuts:@{@"a" : [self key:5], @"b" : [self key:2]}];
}

- (void)testRestoreDefaultsWhileSuspended {
    XCTAssertTrue([self set:5 for:@"a"]);
    [shortcuts_ suspend];
    [shortcuts_ restoreDefaults];
    XCTAssertEqual([registrar_.registered count], 0);
    [shortcuts_ resume];
    [self assertShortcuts:@{@"a" : [self key:1], @"b" : [self key:2]}];
}

- (void)testKeyAIsAShortcutOnlyWithModifiers {
    XCTAssertNotNil([FMTHotKey hotKeyWithKeyCode:0 modifiers:kMods]);
    XCTAssertNil([FMTHotKey hotKeyWithKeyCode:0 modifiers:0]);
    XCTAssertNil([FMTHotKey hotKeyWithKeyCode:-1 modifiers:kMods]);
    XCTAssertTrue([self set:0 for:@"a"]);
    [self relaunch];
    [self assertShortcuts:@{@"a" : [self key:0], @"b" : [self key:2]}];
}

- (void)testDeviceDependentModifiersAreIgnored {
    // stored this way by older versions for the arrows
    FMTHotKey *arrow = [FMTHotKey hotKeyWithKeyCode:123 modifiers:kMods | NSEventModifierFlagNumericPad];
    XCTAssertEqualObjects(arrow, [self key:123]);
    XCTAssertEqual([arrow hash], [[self key:123] hash]);
}

- (void)testNotifiesOnlyOnChange {
    __block int count = 0;
    id token = [[NSNotificationCenter defaultCenter] addObserverForName:kShortcutsDidChangeNotification object:shortcuts_ queue:nil
                                                             usingBlock:^(NSNotification *n) { count++; }];
    [self set:2 for:@"a"];
    XCTAssertEqual(count, 0);
    [self set:5 for:@"a"];
    XCTAssertEqual(count, 1);
    [[NSNotificationCenter defaultCenter] removeObserver:token];
}

@end
