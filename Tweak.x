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
static CGPoint gDBPanStart;
static BOOL gDBLongPressHandled = NO;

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
    gDBStatus.text = visible ? @"CONFIGURAÇÃO ABERTA" : @"Segure o DB para abrir o painel";
    if (visible && gDBHandle.superview) {
        CGRect buttonFrame = gDBHandle.frame;
        CGFloat panelX = buttonFrame.origin.x;
        CGFloat panelY = buttonFrame.origin.y + buttonFrame.size.height + 10;
        if (panelY + gDBPanel.frame.size.height > gDBWindow.bounds.size.height - 8) {
            panelY = buttonFrame.origin.y - gDBPanel.frame.size.height - 10;
        }
        panelX = MAX(8, MIN(panelX, gDBWindow.bounds.size.width - gDBPanel.frame.size.width - 8));
        gDBPanel.frame = CGRectMake(panelX, MAX(8, panelY), gDBPanel.frame.size.width, gDBPanel.frame.size.height);
        [gDBWindow.rootViewController.view bringSubviewToFront:gDBPanel];
    }
    [gDBWindow.rootViewController.view bringSubviewToFront:gDBHandle];
}

@interface DBBoosterTarget : NSObject
- (void)handleHandleTap:(id)sender;
- (void)handleHandleHold:(UILongPressGestureRecognizer *)gesture;
- (void)handleHandlePan:(UIPanGestureRecognizer *)gesture;
- (void)holdChanged:(UISlider *)slider;
- (void)gapChanged:(UISlider *)slider;
@end

@implementation DBBoosterTarget
- (void)handleHandleTap:(id)sender {
    (void)sender;
    // O toque curto fica reservado ao macro. A sequência de passe e chute
    // ainda não está conectada aos controles reais do MamoBall.
    gDBStatus.text = @"Macro passe → chute ainda não conectado";
}
- (void)handleHandleHold:(UILongPressGestureRecognizer *)gesture {
    if (gesture.state == UIGestureRecognizerStateBegan) {
        gDBLongPressHandled = YES;
        DBSetPanelVisible(gDBPanel.hidden);
    } else if (gesture.state == UIGestureRecognizerStateEnded ||
               gesture.state == UIGestureRecognizerStateCancelled ||
               gesture.state == UIGestureRecognizerStateFailed) {
        dispatch_async(dispatch_get_main_queue(), ^{
            gDBLongPressHandled = NO;
        });
    }
}
- (void)handleHandlePan:(UIPanGestureRecognizer *)gesture {
    if (gesture.state == UIGestureRecognizerStateBegan) {
        gDBPanStart = gDBHandle.center;
    } else if (gesture.state == UIGestureRecognizerStateChanged) {
        CGPoint translation = [gesture translationInView:gDBWindow];
        CGFloat halfW = gDBHandle.bounds.size.width / 2.0;
        CGFloat halfH = gDBHandle.bounds.size.height / 2.0;
        CGFloat x = MAX(halfW + 4, MIN(gDBPanStart.x + translation.x, gDBWindow.bounds.size.width - halfW - 4));
        CGFloat y = MAX(halfH + 4, MIN(gDBPanStart.y + translation.y, gDBWindow.bounds.size.height - halfH - 4));
        gDBHandle.center = CGPointMake(x, y);
        if (!gDBPanel.hidden) DBSetPanelVisible(YES);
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

    UILongPressGestureRecognizer *handleHold = [[UILongPressGestureRecognizer alloc] initWithTarget:gDBTarget action:@selector(handleHandleHold:)];
    handleHold.minimumPressDuration = 0.65;
    handleHold.numberOfTouchesRequired = 1;
    handleHold.cancelsTouchesInView = YES;
    [gDBHandle addGestureRecognizer:handleHold];

    UIPanGestureRecognizer *handlePan = [[UIPanGestureRecognizer alloc] initWithTarget:gDBTarget action:@selector(handleHandlePan:)];
    handlePan.minimumNumberOfTouches = 1;
    handlePan.maximumNumberOfTouches = 1;
    [gDBHandle addGestureRecognizer:handlePan];
    [root.view addSubview:gDBHandle];

    gDBPanel = [[UIView alloc] initWithFrame:CGRectMake(18, 158, 280, 224)];
    gDBPanel.backgroundColor = [UIColor colorWithWhite:0.08 alpha:0.97];
    gDBPanel.layer.cornerRadius = 16;
    gDBPanel.layer.borderWidth = 1;
    gDBPanel.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.18].CGColor;
    gDBPanel.hidden = YES;
    [root.view addSubview:gDBPanel];

    [gDBPanel addSubview:DBLabel(@"DB BOOSTER", CGRectMake(16, 12, 240, 25), 18, UIColor.whiteColor)];
    gDBStatus = DBLabel(@"Segure o DB para abrir o painel", CGRectMake(16, 39, 248, 18), 11, [UIColor colorWithWhite:0.75 alpha:1]);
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

    UILabel *note = DBLabel(@"Toque curto: macro (a integrar). Segure: painel. Arraste: mover botão.", CGRectMake(16, 187, 250, 26), 10, [UIColor colorWithWhite:0.72 alpha:1]);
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
