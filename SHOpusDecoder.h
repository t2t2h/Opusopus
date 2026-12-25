#import <Foundation/Foundation.h>

@interface SHOpusDecoder : NSObject
- (instancetype)initWithSampleRate:(int)rate channels:(int)ch;
- (int)decode:(uint8_t *)data length:(int)len outPCM:(float *)pcm maxSamples:(int)max;
@end
