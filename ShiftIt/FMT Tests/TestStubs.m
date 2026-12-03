// Stub definitions for extern constants needed by the test target.
// These are normally defined in ShiftItAppDelegate.m and SIWindowManager.m,
// which have too many dependencies to compile into the test bundle.

#import <Foundation/Foundation.h>

// From ShiftItAppDelegate.m - error domain
NSString *const SIAErrorDomain = @"org.shiftitapp.app.error";

// From SIWindowManager.m - error domain and codes
NSString *const SIErrorDomain = @"org.shiftitapp.shifit.error";
NSInteger const kShiftItManagerFailureErrorCode = 2014;
NSInteger const kWindowManagerFailureErrorCode = 20101;
NSInteger const kShiftItActionFailureErrorCode = 20103;
