#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>

static UIWindow *gDBWindow;
static UIView *gDBPanel;
static UIButton *gDBHandle;
static UILabel *gDBStatus;
static UILabel *gDBHoldValue;
static UILabel *gDBGapValue;
static CGFloat gDBHoldMs = 55.0;
static CGFloat gDBGapMs = 300.0;

@interface DBBoosterWindow : UIWindow
@end

@interface DBBoosterViewController : UIViewController
@end

@implementation DBBoosterViewController
- (UIInterfaceOrientationMask)supportedInterfaceOrientations {
    return UIInterfaceOrientationMaskLandscape;
}
- (UIInterfaceOrientation)preferredInterfaceOrientationForPresentation {
    return UIInterfaceOrientationLandscapeRight;
}
- (BOOL)shouldAutorotate {
    return NO;
}
@end

@implementation DBBoosterWindow
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    UIView *hit = [super hitTest:point withEvent:event];
    if (!hit || hit == self.rootViewController.view) return nil;
    return hit;
}
@end

static UILabel *DBLabel(NSString *text, CGRect frame, CGFloat size, UIColor *color) {
    UILabel *label = [[UILabel alloc] initWithFrame:frame];
    label.text = text;
    label.font = [UIFont systemFontOfSize:size weight:UIFontWeightSemibold];
    label.textColor = color;
    label.numberOfLines = 1;
    return label;
}

static void DBUpdateValues(void) {
    gDBHoldValue.text = [NSString stringWithFormat:@"%.0f ms", gDBHoldMs];
    gDBGapValue.text = [NSString stringWithFormat:@"%.0f ms", gDBGapMs];
}

static void DBSetPanelVisible(BOOL visible) {
    gDBPanel.hidden = !visible;
    gDBStatus.text = visible ? @"CONFIGURAÇÃO ABERTA" : @"Segure 3 dedos na tela para abrir";
}

@interface DBBoosterTarget : NSObject
- (void)handleHandleTap:(id)sender;
- (void)handleThreeFingerHold:(UILongPressGestureRecognizer *)gesture;
- (void)holdChanged:(UISlider *)slider;
- (void)gapChanged:(UISlider *)slider;
@end

@implementation DBBoosterTarget
- (void)handleHandleTap:(id)sender {
    (void)sender;
    // O botão DB fica reservado para executar o combo passe -> chute.
    // A integração dos toques nos controles do jogo ainda precisa ser ligada.
    gDBStatus.text = @"Combo passe → chute ainda não conectado";
}
- (void)handleThreeFingerHold:(UILongPressGestureRecognizer *)gesture {
    if (gesture.state == UIGestureRecognizerStateBegan) {
        DBSetPanelVisible(gDBPanel.hidden);
    }
}
- (void)holdChanged:(UISlider *)slider {
    gDBHoldMs = slider.value;
    DBUpdateValues();
}
- (void)gapChanged:(UISlider *)slider {
    gDBGapMs = slider.value;
    DBUpdateValues();
}
@end

static DBBoosterTarget *gDBTarget;

static void DBInstallPanel(void) {
    if (gDBWindow || !UIApplication.sharedApplication) return;

    UIWindowScene *scene = nil;
    for (UIScene *candidate in UIApplication.sharedApplication.connectedScenes) {
        if ([candidate isKindOfClass:UIWindowScene.class] && candidate.activationState == UISceneActivationStateForegroundActive) {
            scene = (UIWindowScene *)candidate;
            break;
        }
    }
    CGRect screen = scene ? scene.coordinateSpace.bounds : UIScreen.mainScreen.bounds;
    gDBWindow = scene ? [[DBBoosterWindow alloc] initWithWindowScene:scene] : [[DBBoosterWindow alloc] initWithFrame:screen];
    gDBWindow.frame = screen;
    gDBWindow.windowLevel = UIWindowLevelAlert + 1;
    gDBWindow.backgroundColor = UIColor.clearColor;
    gDBWindow.userInteractionEnabled = YES;

    UIViewController *root = [DBBoosterViewController new];
    root.view.backgroundColor = UIColor.clearColor;
    gDBWindow.rootViewController = root;

    gDBTarget = [DBBoosterTarget new];

    gDBHandle = [UIButton buttonWithType:UIButtonTypeSystem];
    gDBHandle.frame = CGRectMake(18, 90, 58, 58);
    gDBHandle.backgroundColor = [UIColor colorWithRed:0.12 green:0.45 blue:0.95 alpha:0.96];
    gDBHandle.layer.cornerRadius = 29;
    [gDBHandle setTitle:@"DB" forState:UIControlStateNormal];
    [gDBHandle setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    gDBHandle.titleLabel.font = [UIFont boldSystemFontOfSize:19];
    [gDBHandle addTarget:gDBTarget action:@selector(handleHandleTap:) forControlEvents:UIControlEventTouchUpInside];
    [root.view addSubview:gDBHandle];

    UILongPressGestureRecognizer *threeFingerHold = [[UILongPressGestureRecognizer alloc] initWithTarget:gDBTarget action:@selector(handleThreeFingerHold:)];
    threeFingerHold.numberOfTouchesRequired = 3;
    threeFingerHold.minimumPressDuration = 0.45;
    threeFingerHold.cancelsTouchesInView = NO;
    [root.view addGestureRecognizer:threeFingerHold];

    gDBPanel = [[UIView alloc] initWithFrame:CGRectMake(18, 158, 280, 224)];
    gDBPanel.backgroundColor = [UIColor colorWithWhite:0.08 alpha:0.97];
    gDBPanel.layer.cornerRadius = 16;
    gDBPanel.layer.borderWidth = 1;
    gDBPanel.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.18].CGColor;
    gDBPanel.hidden = YES;
    [root.view addSubview:gDBPanel];

    [gDBPanel addSubview:DBLabel(@"DB BOOSTER", CGRectMake(16, 12, 240, 25), 18, UIColor.whiteColor)];
    gDBStatus = DBLabel(@"CONFIGURAÇÃO ABERTA", CGRectMake(16, 39, 248, 18), 11, [UIColor colorWithWhite:0.75 alpha:1]);
    [gDBPanel addSubview:gDBStatus];

    [gDBPanel addSubview:DBLabel(@"Duração do toque", CGRectMake(16, 69, 160, 20), 13, UIColor.whiteColor)];
    gDBHoldValue = DBLabel(@"55 ms", CGRectMake(205, 69, 58, 20), 13, UIColor.whiteColor);
    gDBHoldValue.textAlignment = NSTextAlignmentRight;
    [gDBPanel addSubview:gDBHoldValue];

    UISlider *holdSlider = [[UISlider alloc] initWithFrame:CGRectMake(14, 91, 250, 28)];
    holdSlider.minimumValue = 10;
    holdSlider.maximumValue = 150;
    holdSlider.value = gDBHoldMs;
    [holdSlider addTarget:gDBTarget action:@selector(holdChanged:) forControlEvents:UIControlEventValueChanged];
    [gDBPanel addSubview:holdSlider];

    [gDBPanel addSubview:DBLabel(@"Intervalo entre ações", CGRectMake(16, 128, 180, 20), 13, UIColor.whiteColor)];
    gDBGapValue = DBLabel(@"300 ms", CGRectMake(205, 128, 58, 20), 13, UIColor.whiteColor);
    gDBGapValue.textAlignment = NSTextAlignmentRight;
    [gDBPanel addSubview:gDBGapValue];

    UISlider *gapSlider = [[UISlider alloc] initWithFrame:CGRectMake(14, 150, 250, 28)];
    gapSlider.minimumValue = 50;
    gapSlider.maximumValue = 800;
    gapSlider.value = gDBGapMs;
    [gapSlider addTarget:gDBTarget action:@selector(gapChanged:) forControlEvents:UIControlEventValueChanged];
    [gDBPanel addSubview:gapSlider];

    UILabel *note = DBLabel(@"Segure 3 dedos para abrir/fechar. Combo ainda precisa integrar os controles do jogo.", CGRectMake(16, 187, 250, 26), 10, [UIColor colorWithWhite:0.72 alpha:1]);
    note.numberOfLines = 2;
    [gDBPanel addSubview:note];

    DBUpdateValues();
    [gDBWindow makeKeyAndVisible];
    [root.view bringSubviewToFront:gDBHandle];
}

__attribute__((constructor))
static void DBBoosterEntry(void) {
    @autoreleasepool {
        dispatch_async(dispatch_get_main_queue(), ^{
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.5 * NSEC_PER_SEC)),
                           dispatch_get_main_queue(), ^{
                DBInstallPanel();
            });
        });
    }
}
