#import <Foundation/Foundation.h>

@interface SHSettingsManager : NSObject
+ (instancetype)shared;
- (void)load;
- (void)save;
- (BOOL)audioEnabled;
- (void)setAudioEnabled:(BOOL)v;
- (float)volume;
- (void)setVolume:(float)v;
- (int)ringSize;
- (void)setRingSize:(int)v;
@end
