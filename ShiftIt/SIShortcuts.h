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

#import <Cocoa/Cocoa.h>
#import "FMTHotKey.h"

/** Posted by SIShortcuts after the shortcut of any action has changed. */
extern NSString *const kShortcutsDidChangeNotification;

/** Delivers hotkeys from the system. */
@protocol SIHotKeyRegistrar <NSObject>

/** Returns NO when the system refuses the hotkey. An identifier has at most one hotkey. */
- (BOOL)registerHotKey:(FMTHotKey *)hotKey identifier:(NSString *)identifier;

/** Does nothing when the identifier has no hotkey. */
- (void)unregisterIdentifier:(NSString *)identifier;

@end

/**
 * The shortcuts of all actions: which are in effect, how they are stored and
 * when they are registered with the system. This is the only owner of that state.
 */
@interface SIShortcuts : NSObject

/**
 * domainName is the persistent domain of defaults that holds what the user chose;
 * anything else in defaults is considered to be a built-in default.
 */
- (id)initWithIdentifiers:(NSArray *)identifiers
                 defaults:(NSUserDefaults *)defaults
               domainName:(NSString *)domainName
                registrar:(id <SIHotKeyRegistrar>)registrar;

/**
 * Puts the stored shortcuts into effect. Those chosen by the user win over the
 * built-in defaults. The ones that lose are not in effect but stay stored.
 */
- (void)activate;

/** The shortcut in effect or nil */
- (FMTHotKey *)shortcutForIdentifier:(NSString *)identifier;

/**
 * Changes and stores the shortcut, nil clears it. Returns NO and keeps the
 * previous one when it is not available. If that is because of another
 * action, its identifier is put into conflict, otherwise it is set to nil.
 */
- (BOOL)setShortcut:(FMTHotKey *)hotKey forIdentifier:(NSString *)identifier conflict:(NSString **)conflict;

/** Forgets everything the user chose and puts the built-in defaults into effect. */
- (void)restoreDefaults;

/** While suspended no hotkeys are delivered. Both can be called repeatedly. */
- (void)suspend;
- (void)resume;

@end
