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

#import <Carbon/Carbon.h>
#import <ShortcutRecorder/SRCommon.h>

#import "FMTHotKeyManager.h"
#import "FMTDefines.h"

static const OSType kHotKeySignature = 'TFMT';

@interface FMTHotKeyManager ()
- (BOOL)handleHotKeyId_:(UInt32)hotKeyId;
@end

static OSStatus hotKeyHandler(EventHandlerCallRef callRef, EventRef event, void *userData) {
	EventHotKeyID hotKeyID;
	OSStatus status = GetEventParameter(event, kEventParamDirectObject, typeEventHotKeyID, NULL, sizeof(hotKeyID), NULL, &hotKeyID);
	if (status != noErr) {
		return status;
	}
	return [(FMTHotKeyManager *)userData handleHotKeyId_:hotKeyID.id] ? noErr : eventNotHandledErr;
}

@implementation FMTHotKeyManager {
@private
	void (^handler_)(NSString *);
	EventHandlerRef eventHandler_;
	UInt32 lastId_;
	// both by identifier
	NSMutableDictionary *ids_;
	NSMutableDictionary *refs_;
}

- (id)initWithHandler:(void (^)(NSString *identifier))handler {
	FMTAssertNotNil(handler);

	if (!(self = [super init])) {
		return nil;
	}

	handler_ = [handler copy];
	ids_ = [[NSMutableDictionary alloc] init];
	refs_ = [[NSMutableDictionary alloc] init];

	EventTypeSpec eventType = {kEventClassKeyboard, kEventHotKeyPressed};
	OSStatus status = InstallApplicationEventHandler(&hotKeyHandler, 1, &eventType, self, &eventHandler_);
	if (status != noErr) {
		FMTLogError(@"Unable to install the hotkey handler: %d", (int)status);
	}

	return self;
}

- (void)dealloc {
	for (NSString *identifier in [refs_ allKeys]) {
		[self unregisterIdentifier:identifier];
	}
	if (eventHandler_) {
		RemoveEventHandler(eventHandler_);
	}
	[handler_ release];
	[ids_ release];
	[refs_ release];

	[super dealloc];
}

- (BOOL)registerHotKey:(FMTHotKey *)hotKey identifier:(NSString *)identifier {
	FMTAssertNotNil(hotKey);
	FMTAssertNotNil(identifier);

	[self unregisterIdentifier:identifier];

	EventHotKeyID hotKeyID = {kHotKeySignature, ++lastId_};
	EventHotKeyRef ref = NULL;
	OSStatus status = RegisterEventHotKey((UInt32)hotKey.keyCode, (UInt32)SRCocoaToCarbonFlags(hotKey.modifiers), hotKeyID,
										  GetApplicationEventTarget(), 0, &ref);
	if (status != noErr || !ref) {
		FMTLogError(@"Unable to register hotkey: %@ error: %d", hotKey, (int)status);
		return NO;
	}

	[ids_ setObject:@(hotKeyID.id) forKey:identifier];
	[refs_ setObject:[NSValue valueWithPointer:ref] forKey:identifier];
	return YES;
}

- (void)unregisterIdentifier:(NSString *)identifier {
	NSValue *ref = [refs_ objectForKey:identifier];
	if (ref) {
		UnregisterEventHotKey((EventHotKeyRef)[ref pointerValue]);
		[refs_ removeObjectForKey:identifier];
		[ids_ removeObjectForKey:identifier];
	}
}

- (BOOL)handleHotKeyId_:(UInt32)hotKeyId {
	NSString *identifier = [[ids_ allKeysForObject:@(hotKeyId)] firstObject];
	if (!identifier) {
		return NO;
	}
	handler_(identifier);
	return YES;
}

@end
