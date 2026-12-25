#import "SHOpusDecoder.h"
#import <opus/opus.h>

@interface SHOpusDecoder ()
@property (nonatomic, assign) OpusDecoder *dec;
@end

@implementation SHOpusDecoder

- (instancetype)initWithSampleRate:(int)rate channels:(int)ch {
    self = [super init];
    if (self) {
        int err;
        self.dec = opus_decoder_create(rate, ch, &err);
        if (err != OPUS_OK) {
            NSLog(@"[SHOpus] decoder create error: %d", err);
            return nil;
        }
    }
    return self;
}

- (int)decode:(uint8_t *)data length:(int)len outPCM:(float *)pcm maxSamples:(int)max {
    int got = opus_decode_float(self.dec, data, len, pcm, max, 0);
    if (got < 0) {
        NSLog(@"[SHOpus] decode error: %d", got);
        return 0;
    }
    return got;
}

- (void)dealloc {
    if (self.dec) opus_decoder_destroy(self.dec);
}

@end
