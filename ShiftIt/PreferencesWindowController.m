/*
 ShiftIt: Window Organizer for OSX
 Copyright (c) 2010-2025 Filip Krikava
 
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

#import "PreferencesWindowController.h"
#import "ShiftItApp.h"
#import "ShiftItAppDelegate.h"
#import "SIShortcuts.h"

// Import Swift classes
// The generated header name is based on your target's Product Module Name
// Check Build Settings -> Packaging -> Product Module Name
// Common names: ShiftIt-Swift.h, ShiftItApp-Swift.h
#if __has_include("ShiftIt-Swift.h")
    #import "ShiftIt-Swift.h"
    #define SWIFT_IMPORTED 1
#elif __has_include("ShiftItApp-Swift.h")
    #import "ShiftItApp-Swift.h"
    #define SWIFT_IMPORTED 1
#else
    #warning "Could not find Swift generated header. Check your Product Module Name in Build Settings."
    #define SWIFT_IMPORTED 0
#endif

// Declare protocol conformance here after Swift header is imported
@interface PreferencesWindowController () <KeyboardShortcutRecorderDelegate>
@end

NSString *const kShiftItGithubIssueURL = @"https://github.com/citadelgrad/ShiftIt/issues";

@interface PreferencesWindowController (Private)

- (void)windowMainStatusChanged_:(NSNotification *)notification;
- (void)show_:(KeyboardShortcutRecorder *)recorder;
- (void)setUpMoveRecorders_;

@end


@implementation PreferencesWindowController

@dynamic shouldStartAtLogin;
@dynamic automaticallyChecksForUpdates;
@dynamic debugLogging;
@synthesize debugLoggingFile = debugLoggingFile_;

- (id)initWithShortcuts:(SIShortcuts *)shortcuts {
    FMTAssertNotNil(shortcuts);

    if (![super initWithWindowNibName:@"PreferencesWindow"]) {
        return nil;
    }

    shortcuts_ = [shortcuts retain];

    return self;
}

- (BOOL)acceptsFirstResponder {
    return YES;
}

- (void)awakeFromNib {
    [tabView_ selectTabViewItemAtIndex:0];

    NSString *versionString = [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleVersion"];
    [versionLabel_ setStringValue:versionString];

    NSNotificationCenter *notificationCenter = [NSNotificationCenter defaultCenter];
    [notificationCenter addObserver:self selector:@selector(windowMainStatusChanged_:) name:NSWindowDidResignMainNotification object:[self window]];
    [notificationCenter addObserver:self selector:@selector(windowMainStatusChanged_:) name:NSWindowDidBecomeMainNotification object:[self window]];

    // no debug logging by default
    [self setDebugLoggingFile:@""];

    [notificationCenter addObserver:self selector:@selector(updateRecorderCombos) name:kShortcutsDidChangeNotification object:shortcuts_];

    [self setUpMoveRecorders_];
    [self updateRecorderCombos];
}

- (IBAction)showPreferences:(id)sender {
    [[self window] center];
    [NSApp activateIgnoringOtherApps:YES];
    [[self window] makeKeyAndOrderFront:sender];
}

- (IBAction)revertDefaults:(id)sender {
    [shortcuts_ restoreDefaults];
}

-(IBAction)reportIssue:(id)sender {
    NSAlert *alert = [[NSAlert alloc] init];
    [alert setMessageText:NSLocalizedString(@"Before you report new issue", nil)];
    [alert setInformativeText:NSLocalizedString(@"Please make sure that you look at the other issues before you submit a new one.", nil)];
    [alert addButtonWithTitle:NSLocalizedString(@"Take me to github.com", nil)];
    [alert addButtonWithTitle:NSLocalizedString(@"Cancel", nil)];
    
    if ([alert runModal] == NSAlertFirstButtonReturn) {
        [[NSWorkspace sharedWorkspace] openURL:[NSURL URLWithString:kShiftItGithubIssueURL]];
    }
    
    [alert release];
}

- (IBAction)revealLogFileInFinder:(id)sender {
    if (debugLoggingFile_) {
        NSURL *fileURL = [NSURL fileURLWithPath:debugLoggingFile_];
        // Use modern API or pass empty string instead of nil
        if (@available(macOS 10.15, *)) {
            [[NSWorkspace sharedWorkspace] activateFileViewerSelectingURLs:@[fileURL]];
        } else {
            [[NSWorkspace sharedWorkspace] selectFile:[fileURL path] inFileViewerRootedAtPath:@""];
        }
    }
}

- (IBAction)showMenuBarIconAction:(id)sender {
    if (![showMenuIcon state]) {
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setMessageText:@"Disabling menu icon"];
        [alert setInformativeText:@"You chose to disable the menu icon. This means that you won't be able to easily open the Preferences window in the future.\n"
                   "\n"
                   "To open the Preferences window, while the menu icon is hidden, just relaunch the application."];
        [alert addButtonWithTitle:@"OK"];
        
        [alert runModal];
        [alert release];
    }
}


#pragma mark debugLogging dynamic property methods

- (BOOL)debugLogging {
    return !([[GTMLogger sharedLogger] writer] == [NSFileHandle fileHandleWithStandardOutput]);
}

- (void)setDebugLogging:(BOOL)flag {
    id <GTMLogWriter> writer = nil;

    if (flag) {
        NSString *logFile = FMTStr(@"%@/ShiftIt-debug-log-%@.txt",
                NSTemporaryDirectory(),
                [[NSDate date] stringWithFormat:@"yyyyMMdd-HHmm"]);

        FMTLogInfo(@"Enabling debug logging into file: %@", logFile);
        writer = [NSFileHandle fileHandleForLoggingAtPath:logFile mode:0644];
        [self setDebugLoggingFile:logFile];
    } else {
        FMTLogInfo(@"Enabling debug logging into stdout");
        writer = [NSFileHandle fileHandleWithStandardOutput];
        [self setDebugLoggingFile:@""];
    }

    [[GTMLogger sharedLogger] setWriter:writer];
}

#pragma mark shouldStartAtLogin dynamic property methods

- (BOOL)shouldStartAtLogin {
    return [FMTLoginItems isMainAppLoginItem];
}

- (void)setShouldStartAtLogin:(BOOL)flag {
    FMTLogDebug(@"ShiftIt should start at login: %d", flag);

    NSError *error = nil;
    if (![FMTLoginItems setMainAppLoginItem:flag error:&error]) {
        FMTLogError(@"Unable to change the login item: %@", [error localizedDescription]);
        NSBeep();
    }

    // show the actual state, the request could have failed or be waiting for an approval
    dispatch_async(dispatch_get_main_queue(), ^{
        [self willChangeValueForKey:@"shouldStartAtLogin"];
        [self didChangeValueForKey:@"shouldStartAtLogin"];
    });
}

#pragma mark Updates

- (BOOL)automaticallyChecksForUpdates {
    return [(ShiftItAppDelegate *)[NSApp delegate] automaticallyChecksForUpdates];
}

- (void)setAutomaticallyChecksForUpdates:(BOOL)flag {
    [(ShiftItAppDelegate *)[NSApp delegate] setAutomaticallyChecksForUpdates:flag];
}

- (IBAction)checkForUpdates:(id)sender {
    [(ShiftItAppDelegate *)[NSApp delegate] checkForUpdates:sender];
}

#pragma mark Shortcut Recorder methods

static NSString *hotkeyIdentifiers[] = {
    @"left",
    @"right",
    @"top",
    @"bottom",
    NULL,
    @"tl",
    @"tr",
    @"bl",
    @"br",
    NULL,
    @"ltt",
    @"ltb",
    @"ctt",
    @"ctb",
    @"rtt",
    @"rtb",
    NULL,
    @"lt",
    @"ct",
    @"rt",
    NULL,
    @"center",
    @"zoom",
    @"maximize",
    @"fullScreen",
    NULL,
    @"increase",
    @"reduce",
    NULL,
    @"moveleft",
    @"moveright",
    NULL,
    @"nextscreen",
    @"previousscreen"
};

- (NSInteger)numberOfRowsInTableView:(NSTableView *)tableView {
    return sizeof(hotkeyIdentifiers) / sizeof(hotkeyIdentifiers[0]);
}

- (BOOL)tableView:(NSTableView *)aTableView shouldSelectRow:(NSInteger)rowIndex {
    return NO;
}

- (CGFloat)tableView:(NSTableView *)tableView heightOfRow:(NSInteger)row {
    FMTAssert(row >= 0 && row < sizeof(hotkeyIdentifiers) / sizeof(hotkeyIdentifiers[0]), @"Row out of range");
    NSString* identifier = hotkeyIdentifiers[row];
    if (identifier == NULL)
        return 1;
    return 23;
}

- (NSView *)tableView:(NSTableView *)tableView
   viewForTableColumn:(NSTableColumn *)tableColumn
                  row:(NSInteger)row {
    FMTAssert(row >= 0 && row < sizeof(hotkeyIdentifiers) / sizeof(hotkeyIdentifiers[0]), @"Row out of range");
    NSString* identifier = hotkeyIdentifiers[row];
    if (identifier == NULL)
        return NULL;
    ShiftItAction *action = [allShiftActions objectForKey:identifier];
    FMTAssertNotNil(action);
    if (tableColumn == hotkeyLabelColumn_) {
        NSTextField* text = [[NSTextField alloc] initWithFrame:tableView.frame];
        text.alignment = NSTextAlignmentRight;
        text.drawsBackground = NO;
        text.stringValue = action.label;
        [text setBordered:NO];
        [text setEditable:NO];
        return text;
    }
    if (tableColumn == hotkeyColumn_) {
#if SWIFT_IMPORTED
        // Use modern KeyboardShortcutRecorder
        NSRect frame = NSMakeRect(0, 0, tableView.frame.size.width - 10, 22);
        KeyboardShortcutRecorder *recorder = [[[KeyboardShortcutRecorder alloc] initWithFrame:frame] autorelease];
        recorder.actionIdentifier = identifier;
        recorder.delegate = self;
        
        [self show_:recorder];
        
        return recorder;
#else
        // Fallback: Show message that Swift integration is needed
        NSTextField *placeholderText = [[NSTextField alloc] initWithFrame:tableView.frame];
        [placeholderText setStringValue:@"Setup required: Check KEYBOARD_SHORTCUT_INTEGRATION.md"];
        [placeholderText setEditable:NO];
        [placeholderText setFont:[NSFont systemFontOfSize:[NSFont smallSystemFontSize]]];
        [placeholderText setTextColor:[NSColor systemRedColor]];
        return placeholderText;
#endif
    }
    FMTFail(@"Unknown tableView or tableColumn");
    return NULL;
}

#if SWIFT_IMPORTED
// Modern KeyboardShortcutRecorder delegate method
- (void)shortcutRecorder:(KeyboardShortcutRecorder *)recorder
      didChangeKeyCode:(NSInteger)keyCode
             modifiers:(NSUInteger)modifiers {
    NSString *identifier = recorder.actionIdentifier;
    FMTAssertNotNil(identifier);
    
    ShiftItAction *action = [allShiftActions objectForKey:identifier];
    FMTAssertNotNil(action);
    
    FMTLogInfo(@"ShiftIt action %@ hotkey changed: keyCode=%ld modifiers=%lu", 
               [action identifier], (long)keyCode, (unsigned long)modifiers);
    
    NSString *conflict = nil;
    FMTHotKey *hotKey = [FMTHotKey hotKeyWithKeyCode:keyCode modifiers:modifiers];
    if (![shortcuts_ setShortcut:hotKey forIdentifier:identifier conflict:&conflict]) {
        // display the one that is still in effect
        [self show_:recorder];

        ShiftItAction *other = conflict ? [allShiftActions objectForKey:conflict] : nil;
        NSAlert *alert = [[[NSAlert alloc] init] autorelease];
        alert.messageText = NSLocalizedString(@"This shortcut is not available", nil);
        alert.informativeText = other
                ? [NSString stringWithFormat:NSLocalizedString(@"It is already used by %@.", nil), NSLocalizedString(other.label, nil)]
                : NSLocalizedString(@"macOS did not accept it. Choose a different shortcut.", nil);
        [alert runModal];
    }
}

- (void)show_:(KeyboardShortcutRecorder *)recorder {
    FMTHotKey *hotKey = [shortcuts_ shortcutForIdentifier:recorder.actionIdentifier];
    [recorder showWithKeyCode:(hotKey ? hotKey.keyCode : -1) modifiers:hotKey.modifiers];
}
#endif

// Shows the move shortcuts next to the move distance on the Size/Move tab
- (void)setUpMoveRecorders_ {
#if SWIFT_IMPORTED
    NSView *view = [[tabView_ tabViewItemAtIndex:[tabView_ indexOfTabViewItemWithIdentifier:@"incred"]] view];
    moveRecorders_ = [[NSMutableArray alloc] init];

    // distance from the top edge, below the move distance field
    CGFloat y = NSMaxY([view bounds]) - 236;
    for (NSString *identifier in @[@"moveleft", @"moveright"]) {
        ShiftItAction *action = [allShiftActions objectForKey:identifier];
        FMTAssertNotNil(action);

        NSTextField *label = [NSTextField labelWithString:NSLocalizedString(action.label, nil)];
        [label setFrame:NSMakeRect(40, y + 2, 92, 17)];
        [label setAutoresizingMask:NSViewMaxXMargin | NSViewMinYMargin];
        [view addSubview:label];

        KeyboardShortcutRecorder *recorder = [[[KeyboardShortcutRecorder alloc] initWithFrame:NSMakeRect(137, y, 180, 22)] autorelease];
        [recorder setAutoresizingMask:NSViewMaxXMargin | NSViewMinYMargin];
        recorder.actionIdentifier = identifier;
        recorder.delegate = self;
        [view addSubview:recorder];
        [moveRecorders_ addObject:recorder];

        y -= 30;
    }
#endif
}

- (void)updateRecorderCombos {
#if SWIFT_IMPORTED
    FMTLogInfo(@"Updating keyboard shortcut recorders");
    
    for (KeyboardShortcutRecorder *moveRecorder in moveRecorders_) {
        [self show_:moveRecorder];
    }

    // Reload all recorder views in the table
    for (int row = 0; row < sizeof(hotkeyIdentifiers) / sizeof(hotkeyIdentifiers[0]); ++row) {
        NSString* identifier = hotkeyIdentifiers[row];
        if (identifier == NULL)
            continue;
            
        KeyboardShortcutRecorder *recorder = (KeyboardShortcutRecorder *)[hotkeysView_ viewAtColumn:1 row:row makeIfNecessary:NO];
        if (recorder && [recorder isKindOfClass:[KeyboardShortcutRecorder class]]) {
            [self show_:recorder];
        }
    }
#else
    FMTLogInfo(@"Swift integration not available - cannot update recorders");
#endif
}

#pragma mark Recording

// the active hotkeys have to be off, otherwise the system never delivers their keys to the recorder
- (void)shortcutRecorderDidBeginRecording:(KeyboardShortcutRecorder *)recorder {
    activeRecorder_ = recorder;
    [shortcuts_ suspend];
}

- (void)shortcutRecorderDidEndRecording:(KeyboardShortcutRecorder *)recorder {
    activeRecorder_ = nil;
    [shortcuts_ resume];
}

#pragma mark Notification handling methods

- (void)windowMainStatusChanged_:(NSNotification *)notification {
    if ([[notification name] isEqualToString:NSWindowDidResignMainNotification]) {
#if SWIFT_IMPORTED
        [activeRecorder_ cancelRecording];
#endif
    } else {
        // can be changed in System Settings
        [self willChangeValueForKey:@"shouldStartAtLogin"];
        [self didChangeValueForKey:@"shouldStartAtLogin"];
    }
}

@end
