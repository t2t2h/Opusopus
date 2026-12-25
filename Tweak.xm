#import <Foundation/Foundation.h>
#import "SHMenuManager.h"
#import "SHAudioEngine.h"
#import "SHSettingsManager.h"

%ctor {
    NSLog(@"[SayyidHusseinMenu] Loaded ✅ © Sayyid Hussein");

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 1 * NSEC_PER_SEC),
                   dispatch_get_main_queue(), ^{
        [[SHSettingsManager shared] load];
        [[SHMenuManager shared] showFloatingButton];
        [[SHAudioEngine shared] setup];
        if ([[SHSettingsManager shared] audioEnabled]) {
            [[SHAudioEngine shared] start];
        }
    });
}
