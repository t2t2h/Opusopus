#import "SHMenuManager.h"
#import "SHAudioEngine.h"
#import "SHSettingsManager.h"

@interface SHMenuManager ()
@property (nonatomic, strong) UIWindow *floatingWindow;
@property (nonatomic, strong) UIButton *floatingButton;
@property (nonatomic, strong) UIView *menuPanel;
@property (nonatomic, strong) UISlider *volumeSlider;
@property (nonatomic, strong) UISwitch *audioSwitch;
@property (nonatomic, strong) UILabel *latencyLabel;
@property (nonatomic, strong) NSTimer *statusTimer;
@end

@implementation SHMenuManager

+ (instancetype)shared {
    static SHMenuManager *inst = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ inst = [[self alloc] init]; });
    return inst;
}

- (void)showFloatingButton {
    self.floatingWindow = [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
    self.floatingWindow.windowLevel = UIWindowLevelAlert + 10000;
    self.floatingWindow.backgroundColor = [UIColor clearColor];

    UIViewController *vc = [[UIViewController alloc] init];
    vc.view.backgroundColor = [UIColor clearColor];
    self.floatingWindow.rootViewController = vc;

    self.floatingButton = [UIButton buttonWithType:UIButtonTypeCustom];
    self.floatingButton.frame = CGRectMake(20, 100, 56, 56);
    self.floatingButton.backgroundColor = [UIColor colorWithWhite:0.08 alpha:0.95];
    self.floatingButton.layer.cornerRadius = 28;
    self.floatingButton.layer.borderWidth = 1;
    self.floatingButton.layer.borderColor = [UIColor colorWithRed:0.79 green:0.66 blue:0.42 alpha:1.0].CGColor;
    [self.floatingButton setTitle:@"SH" forState:UIControlStateNormal];
    [self.floatingButton setTitleColor:[UIColor colorWithRed:0.79 green:0.66 blue:0.42 alpha:1.0] forState:UIControlStateNormal];
    [self.floatingButton addTarget:self action:@selector(toggleMenu) forControlEvents:UIControlEventTouchUpInside];

    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePan:)];
    [self.floatingButton addGestureRecognizer:pan];

    [vc.view addSubview:self.floatingButton];
    self.floatingWindow.hidden = NO;

    // مراقبة عدم اختفاء النافذة
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(reattachWindow)
                                                 name:UIWindowDidBecomeKeyNotification
                                               object:nil];
}

- (void)reattachWindow {
    if (self.floatingWindow && !self.floatingWindow.isKeyWindow) {
        [self.floatingWindow makeKeyAndVisible];
    }
}

- (void)handlePan:(UIPanGestureRecognizer *)pan {
    CGPoint translation = [pan translationInView:pan.view.superview];
    pan.view.center = CGPointMake(pan.view.center.x + translation.x, pan.view.center.y + translation.y);
    [pan setTranslation:CGPointZero inView:pan.view.superview];
}

- (void)toggleMenu {
    if (self.menuPanel) {
        [self.menuPanel removeFromSuperview];
        self.menuPanel = nil;
        [self.statusTimer invalidate];
        self.statusTimer = nil;
        return;
    }
    [self buildMenuPanel];
}

- (void)buildMenuPanel {
    CGFloat w = 300, h = 360;
    CGRect screen = [UIScreen mainScreen].bounds;
    self.menuPanel = [[UIView alloc] initWithFrame:CGRectMake((screen.size.width-w)/2,
                                                             (screen.size.height-h)/2, w, h)];
    self.menuPanel.backgroundColor = [UIColor colorWithWhite:0.08 alpha:0.96];
    self.menuPanel.layer.cornerRadius = 20;
    self.menuPanel.layer.borderWidth = 1;
    self.menuPanel.layer.borderColor = [UIColor colorWithRed:0.79 green:0.66 blue:0.42 alpha:0.4].CGColor;

    // إمكانية تحريك اللوحة
    UIPanGestureRecognizer *panelPan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePanelPan:)];
    [self.menuPanel addGestureRecognizer:panelPan];

    // العنوان
    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(20, 15, 220, 30)];
    title.text = @"Sayyid Hussein";
    title.textColor = [UIColor colorWithRed:0.79 green:0.66 blue:0.42 alpha:1.0];
    title.font = [UIFont boldSystemFontOfSize:18];
    [self.menuPanel addSubview:title];

    // زر الإغلاق X
    UIButton *closeBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    closeBtn.frame = CGRectMake(w-45, 12, 32, 32);
    [closeBtn setTitle:@"✕" forState:UIControlStateNormal];
    [closeBtn setTitleColor:[UIColor colorWithRed:0.79 green:0.66 blue:0.42 alpha:1.0] forState:UIControlStateNormal];
    [closeBtn addTarget:self action:@selector(toggleMenu) forControlEvents:UIControlEventTouchUpInside];
    [self.menuPanel addSubview:closeBtn];

    // سطر الحالة
    self.latencyLabel = [[UILabel alloc] initWithFrame:CGRectMake(20, 50, w-40, 24)];
    self.latencyLabel.text = @"● متوقف | Latency: -- ms";
    self.latencyLabel.textColor = [UIColor lightGrayColor];
    self.latencyLabel.font = [UIFont systemFontOfSize:13];
    [self.menuPanel addSubview:self.latencyLabel];

    // مفتاح تشغيل الصوت
    self.audioSwitch = [[UISwitch alloc] initWithFrame:CGRectMake(20, 90, 60, 30)];
    self.audioSwitch.onTintColor = [UIColor colorWithRed:0.79 green:0.66 blue:0.42 alpha:1.0];
    self.audioSwitch.on = [[SHSettingsManager shared] audioEnabled];
    [self.audioSwitch addTarget:self action:@selector(audioSwitchChanged:) forControlEvents:UIControlEventValueChanged];
    [self.menuPanel addSubview:self.audioSwitch];

    UILabel *swLabel = [[UILabel alloc] initWithFrame:CGRectMake(90, 90, 180, 30)];
    swLabel.text = @"الصوت اللحظي";
    swLabel.textColor = [UIColor whiteColor];
    swLabel.font = [UIFont systemFontOfSize:15];
    [self.menuPanel addSubview:swLabel];

    // شريط الصوت
    UILabel *volLabel = [[UILabel alloc] initWithFrame:CGRectMake(20, 140, 100, 24)];
    volLabel.text = @"مستوى الصوت";
    volLabel.textColor = [UIColor whiteColor];
    volLabel.font = [UIFont systemFontOfSize:14];
    [self.menuPanel addSubview:volLabel];

    self.volumeSlider = [[UISlider alloc] initWithFrame:CGRectMake(20, 165, w-40, 30)];
    self.volumeSlider.value = [[SHSettingsManager shared] volume];
    self.volumeSlider.minimumTrackTintColor = [UIColor colorWithRed:0.79 green:0.66 blue:0.42 alpha:1.0];
    [self.volumeSlider addTarget:self action:@selector(volumeChanged:) forControlEvents:UIControlEventValueChanged];
    [self.menuPanel addSubview:self.volumeSlider];

    // زر إعادة تعيين
    UIButton *resetBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    resetBtn.frame = CGRectMake(20, h-60, w-40, 40);
    [resetBtn setTitle:@"إعادة تعيين الإعدادات" forState:UIControlStateNormal];
    [resetBtn setTitleColor:[UIColor colorWithRed:0.79 green:0.66 blue:0.42 alpha:1.0] forState:UIControlStateNormal];
    [resetBtn addTarget:self action:@selector(resetSettings) forControlEvents:UIControlEventTouchUpInside];
    [self.menuPanel addSubview:resetBtn];

    // حقوق
    UILabel *footer = [[UILabel alloc] initWithFrame:CGRectMake(20, h-25, w-40, 16)];
    footer.text = @"© Sayyid Hussein";
    footer.textColor = [UIColor grayColor];
    footer.font = [UIFont systemFontOfSize:10];
    footer.textAlignment = NSTextAlignmentCenter;
    [self.menuPanel addSubview:footer];

    [self.floatingWindow.rootViewController.view addSubview:self.menuPanel];

    // تحديث الحالة دورياً
    self.statusTimer = [NSTimer scheduledTimerWithTimeInterval:0.5
                                                        target:self
                                                      selector:@selector(updateStatus)
                                                      userInfo:nil
                                                       repeats:YES];
}

- (void)handlePanelPan:(UIPanGestureRecognizer *)pan {
    CGPoint translation = [pan translationInView:pan.view.superview];
    pan.view.center = CGPointMake(pan.view.center.x + translation.x, pan.view.center.y + translation.y);
    [pan setTranslation:CGPointZero inView:pan.view.superview];
}

- (void)audioSwitchChanged:(UISwitch *)sw {
    [[SHSettingsManager shared] setAudioEnabled:sw.isOn];
    if (sw.isOn) [[SHAudioEngine shared] start];
    else [[SHAudioEngine shared] stop];
}

- (void)volumeChanged:(UISlider *)sl {
    [[SHSettingsManager shared] setVolume:sl.value];
    [[SHAudioEngine shared] setVolume:sl.value];
}

- (void)resetSettings {
    [[SHSettingsManager shared] setAudioEnabled:NO];
    [[SHSettingsManager shared] setVolume:0.8f];
    [[SHSettingsManager shared] setRingSize:20];
    [[SHAudioEngine shared] stop];
    self.audioSwitch.on = NO;
    self.volumeSlider.value = 0.8f;
}

- (void)updateStatus {
    BOOL running = [[SHAudioEngine shared] isRunning];
    int latency = [[SHAudioEngine shared] currentLatencyMs];
    self.latencyLabel.text = [NSString stringWithFormat:@"%@ | Latency: %d ms",
                              running ? @"● يعمل" : @"● متوقف", latency];
    self.latencyLabel.textColor = running ? [UIColor colorWithRed:0.79 green:0.66 blue:0.42 alpha:1.0]
                                          : [UIColor lightGrayColor];
}

@end
