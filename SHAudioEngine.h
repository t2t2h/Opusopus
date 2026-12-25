#import <Foundation/Foundation.h>
#import <AudioToolbox/AudioToolbox.h>

@interface SHAudioEngine : NSObject
+ (instancetype)shared;
- (void)setup;
- (void)start;
- (void)stop;
- (BOOL)isRunning;
- (void)setVolume:(float)v;
- (int)currentLatencyMs;
@end
