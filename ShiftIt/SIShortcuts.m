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

#import "SIShortcuts.h"
#import "FMTDefines.h"

NSString *const kShortcutsDidChangeNotification = @"org.shiftitapp.shiftit.notifications.shortcutsDidChange";

// what is stored for an action without a shortcut; must not be absent as that means the built-in default
static const NSInteger kNoKeyCode = -1;

static NSString *KeyCodeKey(NSString *identifier) {
    return [identifier stringByAppendingString:@"KeyCode"];
}

static NSString *ModifiersKey(NSString *identifier) {
    return [identifier stringByAppendingString:@"Modifiers"];
}

@implementation SIShortcuts {
@private
    NSArray *identifiers_;
    NSUserDefaults *defaults_;
    NSString *domainName_;
    id <SIHotKeyRegistrar> registrar_;

    // identifier -> FMTHotKey in effect
    NSMutableDictionary *shortcuts_;
    BOOL suspended_;
}

- (id)initWithIdentifiers:(NSArray *)identifiers
                 defaults:(NSUserDefaults *)defaults
               domainName:(NSString *)domainName
                registrar:(id <SIHotKeyRegistrar>)registrar {
    FMTAssertNotNil(identifiers);
    FMTAssertNotNil(defaults);
    FMTAssertNotNil(domainName);
    FMTAssertNotNil(registrar);

    if (!(self = [super init])) {
        return nil;
    }

    identifiers_ = [identifiers copy];
    defaults_ = [defaults retain];
    domainName_ = [domainName copy];
    registrar_ = [registrar retain];
    shortcuts_ = [[NSMutableDictionary alloc] init];

    return self;
}

- (void)dealloc {
    [identifiers_ release];
    [defaults_ release];
    [domainName_ release];
    [registrar_ release];
    [shortcuts_ release];

    [super dealloc];
}

- (void)activate {
    [self deactivate_];

    NSDictionary *chosen = [defaults_ persistentDomainForName:domainName_];
    NSMutableArray *chosenIdentifiers = [NSMutableArray array];
    NSMutableArray *otherIdentifiers = [NSMutableArray array];
    for (NSString *identifier in [identifiers_ sortedArrayUsingSelector:@selector(compare:)]) {
        [([chosen objectForKey:KeyCodeKey(identifier)] ? chosenIdentifiers : otherIdentifiers) addObject:identifier];
    }

    for (NSString *identifier in [chosenIdentifiers arrayByAddingObjectsFromArray:otherIdentifiers]) {
        FMTHotKey *hotKey = [FMTHotKey hotKeyWithKeyCode:[defaults_ integerForKey:KeyCodeKey(identifier)]
                                               modifiers:(NSUInteger) [defaults_ integerForKey:ModifiersKey(identifier)]];
        if (!hotKey) {
            continue;
        }

        NSString *conflict = [self identifierUsing_:hotKey except:identifier];
        if (conflict) {
            FMTLogInfo(@"Shortcut of %@ is already used by %@", identifier, conflict);
        } else if ([self tryRegister_:hotKey identifier:identifier]) {
            [shortcuts_ setObject:hotKey forKey:identifier];
        }
    }

    [self notify_];
}

- (FMTHotKey *)shortcutForIdentifier:(NSString *)identifier {
    return [shortcuts_ objectForKey:identifier];
}

- (BOOL)setShortcut:(FMTHotKey *)hotKey forIdentifier:(NSString *)identifier conflict:(NSString **)conflict {
    FMTAssert([identifiers_ containsObject:identifier], @"Unknown action: %@", identifier);

    NSString *other = hotKey ? [self identifierUsing_:hotKey except:identifier] : nil;
    if (conflict) {
        *conflict = other;
    }
    if (other) {
        return NO;
    }

    FMTHotKey *previous = [shortcuts_ objectForKey:identifier];
    [registrar_ unregisterIdentifier:identifier];

    if (hotKey && ![self tryRegister_:hotKey identifier:identifier]) {
        if (previous) {
            [self tryRegister_:previous identifier:identifier];
        }
        return NO;
    }

    if (hotKey) {
        [shortcuts_ setObject:hotKey forKey:identifier];
    } else {
        [shortcuts_ removeObjectForKey:identifier];
    }
    [defaults_ setInteger:(hotKey ? hotKey.keyCode : kNoKeyCode) forKey:KeyCodeKey(identifier)];
    [defaults_ setInteger:(hotKey ? (NSInteger) hotKey.modifiers : 0) forKey:ModifiersKey(identifier)];

    [self notify_];
    return YES;
}

- (void)restoreDefaults {
    for (NSString *identifier in identifiers_) {
        [defaults_ removeObjectForKey:KeyCodeKey(identifier)];
        [defaults_ removeObjectForKey:ModifiersKey(identifier)];
    }
    [self activate];
}

- (void)suspend {
    if (suspended_) {
        return;
    }
    suspended_ = YES;
    for (NSString *identifier in shortcuts_) {
        [registrar_ unregisterIdentifier:identifier];
    }
}

- (void)resume {
    if (!suspended_) {
        return;
    }
    suspended_ = NO;
    for (NSString *identifier in shortcuts_) {
        [self tryRegister_:[shortcuts_ objectForKey:identifier] identifier:identifier];
    }
}

#pragma mark Private

- (void)deactivate_ {
    for (NSString *identifier in shortcuts_) {
        [registrar_ unregisterIdentifier:identifier];
    }
    [shortcuts_ removeAllObjects];
}

// While suspended it only finds out whether the system accepts the hotkey
- (BOOL)tryRegister_:(FMTHotKey *)hotKey identifier:(NSString *)identifier {
    BOOL accepted = [registrar_ registerHotKey:hotKey identifier:identifier];
    if (!accepted) {
        FMTLogError(@"Unable to register the shortcut of %@: %@", identifier, hotKey);
    } else if (suspended_) {
        [registrar_ unregisterIdentifier:identifier];
    }
    return accepted;
}

- (NSString *)identifierUsing_:(FMTHotKey *)hotKey except:(NSString *)identifier {
    for (NSString *other in shortcuts_) {
        if (![other isEqualToString:identifier] && [[shortcuts_ objectForKey:other] isEqual:hotKey]) {
            return other;
        }
    }
    return nil;
}

- (void)notify_ {
    [[NSNotificationCenter defaultCenter] postNotificationName:kShortcutsDidChangeNotification object:self];
}

@end
