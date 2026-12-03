#import <XCTest/XCTest.h>
#import "SIPreferences.h"

static NSString *const kDomain = @"org.shiftitapp.ShiftIt.SIPreferencesTests";

// The source folder, so that the tests examine the files that ship with the app
static NSString *SourcePath(NSString *name) {
    return [[[@__FILE__ stringByDeletingLastPathComponent] stringByDeletingLastPathComponent] stringByAppendingPathComponent:name];
}

@interface SIPreferencesTests : XCTestCase
@end

@implementation SIPreferencesTests {
    NSUserDefaults *defaults_;
    SIPreferences *preferences_;
}

- (void)setUp {
    defaults_ = [[NSUserDefaults alloc] initWithSuiteName:kDomain];
    [defaults_ removePersistentDomainForName:kDomain];
    preferences_ = [[SIPreferences alloc] initWithDefaults:defaults_];
}

- (void)tearDown {
    [defaults_ removePersistentDomainForName:kDomain];
    [preferences_ release];
    [defaults_ release];
}

- (NSDictionary *)builtInDefaults {
    NSDictionary *d = [NSDictionary dictionaryWithContentsOfFile:SourcePath(@"ShiftIt-defaults.plist")];
    XCTAssertNotNil(d);
    return d;
}

- (void)testKeysAreUnique {
    NSArray *keys = [SIPreferences keys];
    XCTAssertEqual([[NSSet setWithArray:keys] count], [keys count]);
}

// a misspelled key in the plist is silently never read
- (void)testEveryBuiltInDefaultIsAKnownKey {
    for (NSString *key in [self builtInDefaults]) {
        if ([key hasSuffix:@"KeyCode"] || [key hasSuffix:@"Modifiers"]) {
            continue; // shortcuts, owned by SIShortcuts
        }
        XCTAssertTrue([[SIPreferences keys] containsObject:key], @"%@", key);
    }
}

- (void)testEveryBindingUsesAKnownKey {
    NSString *xib = [NSString stringWithContentsOfFile:SourcePath(@"Base.lproj/PreferencesWindow.xib") encoding:NSUTF8StringEncoding error:NULL];
    XCTAssertNotNil(xib);
    NSRegularExpression *re = [NSRegularExpression regularExpressionWithPattern:@"keyPath=\"values\\.(\\w+)\"" options:0 error:NULL];
    NSArray *matches = [re matchesInString:xib options:0 range:NSMakeRange(0, [xib length])];
    XCTAssertGreaterThan([matches count], 0);
    for (NSTextCheckingResult *m in matches) {
        NSString *key = [xib substringWithRange:[m rangeAtIndex:1]];
        XCTAssertTrue([[SIPreferences keys] containsObject:key], @"%@", key);
    }
}

- (void)testSizeCyclingIsOffByDefault {
    [defaults_ registerDefaults:[self builtInDefaults]];
    XCTAssertFalse(preferences_.cyclesWindowSizes);
    [defaults_ setBool:YES forKey:kCycleWindowSizesPrefKey];
    XCTAssertTrue(preferences_.cyclesWindowSizes);
}

- (void)testMoveDistanceIsAFractionOfTheScreen {
    [defaults_ setDouble:6.25 forKey:kMoveScreenDeltaPrefKey];
    XCTAssertEqualWithAccuracy(preferences_.moveDistance, 0.0625, 1e-9);
    [defaults_ setDouble:-5 forKey:kMoveScreenDeltaPrefKey];
    XCTAssertEqual(preferences_.moveDistance, 0);
}

- (void)testSizeChangeForEachType {
    NSSize window = NSMakeSize(800, 600);
    NSSize screen = NSMakeSize(2000, 1000);
    [defaults_ setInteger:50 forKey:kFixedSizeWidthDeltaPrefKey];
    [defaults_ setInteger:28 forKey:kFixedSizeHeightDeltaPrefKey];
    [defaults_ setDouble:10 forKey:kWindowSizeDeltaPrefKey];
    [defaults_ setDouble:5 forKey:kScreenSizeDeltaPrefKey];

    [defaults_ setInteger:kFixedSizeDeltaType forKey:kSizeDeltaTypePrefKey];
    XCTAssertTrue(NSEqualSizes([preferences_ sizeChangeForWindowSize:window screenSize:screen], NSMakeSize(50, 28)));
    [defaults_ setInteger:kWindowSizeDeltaType forKey:kSizeDeltaTypePrefKey];
    XCTAssertTrue(NSEqualSizes([preferences_ sizeChangeForWindowSize:window screenSize:screen], NSMakeSize(80, 60)));
    [defaults_ setInteger:kScreenSizeDeltaType forKey:kSizeDeltaTypePrefKey];
    XCTAssertTrue(NSEqualSizes([preferences_ sizeChangeForWindowSize:window screenSize:screen], NSMakeSize(100, 50)));
}

- (void)testInvalidSizeChangeIsZero {
    NSSize window = NSMakeSize(800, 600);
    [defaults_ setInteger:1234 forKey:kSizeDeltaTypePrefKey];
    XCTAssertTrue(NSEqualSizes([preferences_ sizeChangeForWindowSize:window screenSize:window], NSZeroSize));
    [defaults_ setInteger:kWindowSizeDeltaType forKey:kSizeDeltaTypePrefKey];
    [defaults_ setDouble:-10 forKey:kWindowSizeDeltaPrefKey];
    XCTAssertTrue(NSEqualSizes([preferences_ sizeChangeForWindowSize:window screenSize:window], NSZeroSize));
}

- (void)testMargins {
    [defaults_ setBool:YES forKey:kMarginsEnabledPrefKey];
    [defaults_ setInteger:1 forKey:kLeftMarginPrefKey];
    [defaults_ setInteger:2 forKey:kTopMarginPrefKey];
    [defaults_ setInteger:3 forKey:kBottomMarginPrefKey];
    [defaults_ setInteger:4 forKey:kRightMarginPrefKey];
    Margins m = preferences_.margins;
    XCTAssertTrue(preferences_.marginsEnabled);
    XCTAssertEqual(m.left, 1);
    XCTAssertEqual(m.top, 2);
    XCTAssertEqual(m.bottom, 3);
    XCTAssertEqual(m.right, 4);
}

- (void)testHasStartedBeforeIsStored {
    XCTAssertFalse(preferences_.hasStartedBefore);
    preferences_.hasStartedBefore = YES;
    XCTAssertTrue([defaults_ boolForKey:kHasStartedBeforePrefKey]);
}

@end
