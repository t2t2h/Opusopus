#import "SHAudioEngine.h"
#import "SHOpusDecoder.h"
#import "SHSettingsManager.h"
#import <sys/socket.h>
#import <netinet/in.h>
#import <arpa/inet.h>
#import <unistd.h>
#import <stdlib.h>
#import <AVFoundation/AVFoundation.h>

#define UDP_PORT 48102
#define RING_SIZE 4096

static OSStatus renderCallback(void *inRefCon, AudioUnitRenderActionFlags *ioActionFlags,
                               const AudioTimeStamp *inTimeStamp, UInt32 inBusNumber,
                               UInt32 inNumberFrames, AudioBufferList *ioData);

@interface SHAudioEngine ()
@property (nonatomic, assign) int sockfd;
@property (nonatomic, assign) BOOL running;
@property (nonatomic, assign) AudioUnit audioUnit;
@property (nonatomic, strong) SHOpusDecoder *decoder;
@property (nonatomic, assign) float *ringBuffer;
@property (nonatomic, assign) int ringWriteIdx;
@property (nonatomic, assign) int ringReadIdx;
@property (nonatomic, assign) float volume;
@property (nonatomic, assign) int latencyMs;
@end

static OSStatus renderCallback(void *inRefCon, AudioUnitRenderActionFlags *ioActionFlags,
                               const AudioTimeStamp *inTimeStamp, UInt32 inBusNumber,
                               UInt32 inNumberFrames, AudioBufferList *ioData) {
    SHAudioEngine *engine = (__bridge SHAudioEngine *)inRefCon;
    float *out = (float *)ioData->mBuffers[0].mData;

    for (UInt32 i = 0; i < inNumberFrames; i++) {
        if (engine.ringReadIdx != engine.ringWriteIdx) {
            out[i] = engine.ringBuffer[engine.ringReadIdx] * engine.volume;
            engine.ringReadIdx = (engine.ringReadIdx + 1) % RING_SIZE;
        } else {
            out[i] = 0.0f;
        }
    }
    return noErr;
}

@implementation SHAudioEngine

+ (instancetype)shared {
    static SHAudioEngine *inst = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ inst = [[self alloc] init]; });
    return inst;
}

- (void)setup {
    self.volume = [[SHSettingsManager shared] volume];
    self.decoder = [[SHOpusDecoder alloc] initWithSampleRate:48000 channels:1];
    self.ringBuffer = calloc(RING_SIZE, sizeof(float));
    [self setupSession];
    [self setupAudioUnit];
}

- (void)setupSession {
    AVAudioSession *s = [AVAudioSession sharedInstance];
    [s setCategory:AVAudioSessionCategoryPlayAndRecord
       withOptions:AVAudioSessionCategoryOptionMixWithOthers | AVAudioSessionCategoryOptionDefaultToSpeaker
             error:nil];
    [s setPreferredIOBufferDuration:0.005 error:nil];
    [s setActive:YES error:nil];
}

- (void)setupAudioUnit {
    AudioComponentDescription desc = {
        .componentType = kAudioUnitType_Output,
        .componentSubType = kAudioUnitSubType_RemoteIO,
        .componentManufacturer = kAudioUnitManufacturer_Apple,
    };
    AudioComponent comp = AudioComponentFindNext(NULL, &desc);
    AudioComponentInstanceNew(comp, &_audioUnit);

    AudioStreamBasicDescription format = {0};
    format.mSampleRate = 48000;
    format.mFormatID = kAudioFormatLinearPCM;
    format.mFormatFlags = kAudioFormatFlagIsFloat | kAudioFormatFlagIsPacked;
    format.mFramesPerPacket = 1;
    format.mChannelsPerFrame = 1;
    format.mBitsPerChannel = 32;
    format.mBytesPerPacket = 4;
    format.mBytesPerFrame = 4;

    AudioUnitSetProperty(_audioUnit, kAudioUnitProperty_StreamFormat,
                         kAudioUnitScope_Input, 0, &format, sizeof(format));

    AURenderCallbackStruct cb = {
        .inputProc = renderCallback,
        .inputProcRefCon = (__bridge void *)self,
    };
    AudioUnitSetProperty(_audioUnit, kAudioUnitProperty_SetRenderCallback,
                         kAudioUnitScope_Input, 0, &cb, sizeof(cb));

    AudioUnitInitialize(_audioUnit);
}



- (void)start {
    if (self.running) return;
    self.running = YES;

    self.sockfd = socket(AF_INET, SOCK_DGRAM, 0);
    int opt = 1;
    setsockopt(self.sockfd, SOL_SOCKET, SO_REUSEADDR, &opt, sizeof(opt));

    struct sockaddr_in addr = {0};
    addr.sin_family = AF_INET;
    addr.sin_port = htons(UDP_PORT);
    addr.sin_addr.s_addr = INADDR_ANY;
    bind(self.sockfd, (struct sockaddr *)&addr, sizeof(addr));

    dispatch_async(dispatch_get_global_queue(0, 0), ^{
        uint8_t buf[1500];
        while (self.running) {
            ssize_t n = recvfrom(self.sockfd, buf, sizeof(buf), 0, NULL, NULL);
            if (n > 0) {
                [self decodeAndPush:buf length:(int)n];
            }
        }
    });

    AudioOutputUnitStart(self.audioUnit);
}

- (void)decodeAndPush:(uint8_t *)data length:(int)len {
    float pcm[960];
    int samples = [self.decoder decode:data length:len outPCM:pcm maxSamples:960];
    if (samples > 0) {
        for (int i = 0; i < samples; i++) {
            int next = (self.ringWriteIdx + 1) % RING_SIZE;
            if (next != self.ringReadIdx) {
                self.ringBuffer[self.ringWriteIdx] = pcm[i];
                self.ringWriteIdx = next;
            }
        }
        // حساب التأخير التقريبي حسب امتلاء المخزن الحلقي
        int fill = (self.ringWriteIdx - self.ringReadIdx + RING_SIZE) % RING_SIZE;
        self.latencyMs = (int)((fill / 48.0)); // 48000 samples/sec → ms
    }
}

- (void)stop {
    self.running = NO;
    AudioOutputUnitStop(self.audioUnit);
    if (self.sockfd > 0) close(self.sockfd);
    self.sockfd = -1;
}

- (BOOL)isRunning { return self.running; }
- (void)setVolume:(float)v { self.volume = v; }
- (int)currentLatencyMs { return self.latencyMs; }

@end
