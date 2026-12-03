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

#import <Foundation/Foundation.h>

typedef struct _Margins {
    int left;
    int top;
    int bottom;
    int right;
} Margins;

typedef enum {
    kFixedSizeDeltaType = 3001,
    kWindowSizeDeltaType = 3002,
    kScreenSizeDeltaType = 3003
} SizeDeltaType;

// The keys are also used by the bindings in the xib files. Built-in defaults are in ShiftIt-defaults.plist.
extern NSString *const kHasStartedBeforePrefKey;
extern NSString *const kShowMenuPrefKey;
extern NSString *const kMarginsEnabledPrefKey;
extern NSString *const kLeftMarginPrefKey;
extern NSString *const kTopMarginPrefKey;
extern NSString *const kBottomMarginPrefKey;
extern NSString *const kRightMarginPrefKey;
extern NSString *const kSizeDeltaTypePrefKey;
extern NSString *const kFixedSizeWidthDeltaPrefKey;
extern NSString *const kFixedSizeHeightDeltaPrefKey;
extern NSString *const kWindowSizeDeltaPrefKey;
extern NSString *const kScreenSizeDeltaPrefKey;
extern NSString *const kMoveScreenDeltaPrefKey;
extern NSString *const kCycleWindowSizesPrefKey;
extern NSString *const kAXIncludeDrawersPrefKey;
extern NSString *const kAXDriverConvergePrefKey;
extern NSString *const kAXDriverDelayBetweenOperationsPrefKey;

/**
 * All settings other than shortcuts, with their meaning and units.
 * Values are read when asked, so changes in the preferences window apply immediately.
 */
@interface SIPreferences : NSObject

/** Every key above */
+ (NSArray *)keys;

- (id)initWithDefaults:(NSUserDefaults *)defaults;

/** The same action again changes the window to the next size (half, third, two thirds) */
@property (readonly) BOOL cyclesWindowSizes;

/** How far Move Left/Right goes, as a fraction of the screen width; 0 when not valid */
@property (readonly) double moveDistance;

/** How much Increase/Reduce changes the size; zero width or height when not valid */
- (NSSize)sizeChangeForWindowSize:(NSSize)windowSize screenSize:(NSSize)screenSize;

/** Windows this close to a screen edge are anchored to it, if enabled */
@property (readonly) BOOL marginsEnabled;
@property (readonly) Margins margins;

@property (readonly) BOOL axIncludeDrawers;
@property (readonly) BOOL axConverge;
@property (readonly) NSTimeInterval axDelayBetweenOperations;

@property BOOL hasStartedBefore;

@end
