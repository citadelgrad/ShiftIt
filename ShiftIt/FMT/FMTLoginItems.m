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

#import "FMTLoginItems.h"
#import <ServiceManagement/ServiceManagement.h>

@implementation FMTLoginItems

+ (BOOL)isMainAppLoginItem {
    return [SMAppService mainAppService].status == SMAppServiceStatusEnabled;
}

+ (BOOL)setMainAppLoginItem:(BOOL)enabled error:(NSError **)error {
    SMAppService *service = [SMAppService mainAppService];

    if (!enabled) {
        if (service.status == SMAppServiceStatusNotRegistered) {
            return YES;
        }
        return [service unregisterAndReturnError:error];
    }

    BOOL registered = service.status == SMAppServiceStatusEnabled || [service registerAndReturnError:error];
    if (service.status == SMAppServiceStatusRequiresApproval) {
        [SMAppService openSystemSettingsLoginItems];
        return YES;
    }
    return registered;
}

@end
