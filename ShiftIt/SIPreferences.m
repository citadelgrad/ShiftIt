/*
 ShiftIt: Window Organizer for OSX
 Copyright (c) 2010-2026 Filip Krikava

 This program is free software: you can redistribute it and/or modify
 it under the terms of the GNU General Public License as published by
 the Free Software Foundation, either version 3 of the License, or
 (at your option) any later version.

 This program is distributed in the hope that it will be useful,
 but WITHOUT ANY WARRANTY; without even the implied warranty of
 MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 GNU General Public License for more details.

 You should have received a copy of the GNU General Public License
 along with this program.  If not, see <http://www.gnu.org/licenses/>.

 */

#import "SIPreferences.h"
#import "FMTDefines.h"

NSString *const kHasStartedBeforePrefKey = @"hasStartedBefore";
NSString *const kShowMenuPrefKey = @"shiftItshowMenu";
NSString *const kMarginsEnabledPrefKey = @"marginsEnabled";
NSString *const kLeftMarginPrefKey = @"leftMargin";
NSString *const kTopMarginPrefKey = @"topMargin";
NSString *const kBottomMarginPrefKey = @"bottomMargin";
NSString *const kRightMarginPrefKey = @"rightMargin";
NSString *const kSizeDeltaTypePrefKey = @"sizeDeltaType";
NSString *const kFixedSizeWidthDeltaPrefKey = @"fixedSizeWidthDelta";
NSString *const kFixedSizeHeightDeltaPrefKey = @"fixedSizeHeightDelta";
NSString *const kWindowSizeDeltaPrefKey = @"windowSizeDelta";
NSString *const kScreenSizeDeltaPrefKey = @"screenSizeDelta";
NSString *const kMoveScreenDeltaPrefKey = @"moveScreenDelta";
NSString *const kCycleWindowSizesPrefKey = @"multipleActionsCycleWindowSizes";
NSString *const kAXIncludeDrawersPrefKey = @"axdriver_includeDrawers";
NSString *const kAXDriverConvergePrefKey = @"axdriver_converge";
NSString *const kAXDriverDelayBetweenOperationsPrefKey = @"axdriver_delayBetweenOperations";

@implementation SIPreferences {
@private
    NSUserDefaults *defaults_;
}

+ (NSArray *)keys {
    return @[kHasStartedBeforePrefKey, kShowMenuPrefKey, kMarginsEnabledPrefKey, kLeftMarginPrefKey, kTopMarginPrefKey,
             kBottomMarginPrefKey, kRightMarginPrefKey, kSizeDeltaTypePrefKey, kFixedSizeWidthDeltaPrefKey,
             kFixedSizeHeightDeltaPrefKey, kWindowSizeDeltaPrefKey, kScreenSizeDeltaPrefKey, kMoveScreenDeltaPrefKey,
             kCycleWindowSizesPrefKey, kAXIncludeDrawersPrefKey, kAXDriverConvergePrefKey,
             kAXDriverDelayBetweenOperationsPrefKey];
}

- (id)initWithDefaults:(NSUserDefaults *)defaults {
    FMTAssertNotNil(defaults);

    if (!(self = [super init])) {
        return nil;
    }
    defaults_ = [defaults retain];
    return self;
}

- (void)dealloc {
    [defaults_ release];
    [super dealloc];
}

- (BOOL)cyclesWindowSizes {
    return [defaults_ boolForKey:kCycleWindowSizesPrefKey];
}

- (double)moveDistance {
    double percent = [defaults_ doubleForKey:kMoveScreenDeltaPrefKey];
    return percent > 0 ? percent / 100 : 0;
}

- (NSSize)sizeChangeForWindowSize:(NSSize)windowSize screenSize:(NSSize)screenSize {
    switch ([defaults_ integerForKey:kSizeDeltaTypePrefKey]) {
        case kFixedSizeDeltaType:
            return NSMakeSize(MAX([defaults_ integerForKey:kFixedSizeWidthDeltaPrefKey], 0),
                              MAX([defaults_ integerForKey:kFixedSizeHeightDeltaPrefKey], 0));
        case kWindowSizeDeltaType: {
            double coef = MAX([defaults_ doubleForKey:kWindowSizeDeltaPrefKey], 0) / 100;
            return NSMakeSize(windowSize.width * coef, windowSize.height * coef);
        }
        case kScreenSizeDeltaType: {
            double coef = MAX([defaults_ doubleForKey:kScreenSizeDeltaPrefKey], 0) / 100;
            return NSMakeSize(screenSize.width * coef, screenSize.height * coef);
        }
        default:
            return NSZeroSize;
    }
}

- (BOOL)marginsEnabled {
    return [defaults_ boolForKey:kMarginsEnabledPrefKey];
}

- (Margins)margins {
    Margins m = {
        (int) [defaults_ integerForKey:kLeftMarginPrefKey],
        (int) [defaults_ integerForKey:kTopMarginPrefKey],
        (int) [defaults_ integerForKey:kBottomMarginPrefKey],
        (int) [defaults_ integerForKey:kRightMarginPrefKey]
    };
    return m;
}

- (BOOL)axIncludeDrawers {
    return [defaults_ boolForKey:kAXIncludeDrawersPrefKey];
}

- (BOOL)axConverge {
    return [defaults_ boolForKey:kAXDriverConvergePrefKey];
}

- (NSTimeInterval)axDelayBetweenOperations {
    return [defaults_ doubleForKey:kAXDriverDelayBetweenOperationsPrefKey];
}

- (BOOL)hasStartedBefore {
    return [defaults_ boolForKey:kHasStartedBeforePrefKey];
}

- (void)setHasStartedBefore:(BOOL)flag {
    [defaults_ setBool:flag forKey:kHasStartedBeforePrefKey];
}

@end
