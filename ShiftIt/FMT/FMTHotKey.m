/*
 Copyright (c) 2010-2025 Filip Krikava
 
 Permission is hereby granted, free of charge, to any person obtaining a copy
 of this software and associated documentation files (the "Software"), to deal
 in the Software without restriction, including without limitation the rights
 to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
 copies of the Software, and to permit persons to whom the Software is
 furnished to do so, subject to the following conditions:
 
 The above copyright notice and this permission notice shall be included in
 all copies or substantial portions of the Software.
 
 THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
 IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
 FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
 AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
 LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
 OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
 THE SOFTWARE.
 */

#import "FMTHotKey.h"
#import "FMTDefines.h"

@implementation FMTHotKey

@synthesize keyCode = keyCode_;
@synthesize modifiers = modifiers_;

+ (FMTHotKey *)hotKeyWithKeyCode:(NSInteger)keyCode modifiers:(NSUInteger)modifiers {
	FMTHotKey *hotKey = [[[self alloc] initWithKeyCode:keyCode modifiers:modifiers] autorelease];
	return keyCode > 0 || (keyCode == 0 && hotKey.modifiers != 0) ? hotKey : nil;
}

- (id)initWithKeyCode:(NSInteger)keyCode modifiers:(NSUInteger)modifiers {
	
	if (![super init]) {
		return nil;
	}

	keyCode_ = keyCode;
	
	// the others, like the numeric pad flag that comes with arrows, do not matter
	modifiers_ = modifiers & (NSEventModifierFlagControl | NSEventModifierFlagOption | NSEventModifierFlagShift | NSEventModifierFlagCommand);
	
	return self;
}

- (NSString *)description {
	return FMTStr(@"code: %ld modifiers: %@ (%lu)", keyCode_, FMTStringForCocoaModifiers(modifiers_), modifiers_);
}

- (BOOL)isEqual:(id)object {

	if ([object isKindOfClass:[self class]] == NO) {
		return NO;
	}
	
	FMTHotKey *other = (FMTHotKey *) object;
	return (keyCode_ == [other keyCode]
			&& modifiers_ == [other modifiers]);
}

- (NSUInteger)hash {
	return (NSUInteger)keyCode_ ^ modifiers_;
}

@end

#pragma mark Key code and modifiers conversion methods

// this method is based on the SRStringForCocoaModifierFlags from SRCommon.m
// in the ShortcutRecorder. The reason why it is duplicated here is to not to
// have the dependency on ShortcutRecorder in FMTHotKey
NSString *FMTStringForCocoaModifiers(NSUInteger modifiers) {
    NSString *modifiersString = [NSString stringWithFormat:@"%@%@%@%@",
								 (modifiers & NSEventModifierFlagControl ? [NSString stringWithFormat:@"%d", kControlUnicode] : @""),
								 (modifiers & NSEventModifierFlagOption ? [NSString stringWithFormat:@"%d", kOptionUnicode] : @""),
								 (modifiers & NSEventModifierFlagShift ? [NSString stringWithFormat:@"%d", kShiftUnicode] : @""),
								 (modifiers & NSEventModifierFlagCommand ? [NSString stringWithFormat:@"%d", kCommandUnicode] : @"")];
	
	return modifiersString;
}
