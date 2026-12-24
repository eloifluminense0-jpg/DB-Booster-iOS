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


#import <dlfcn.h>
#import <stdint.h>
#import <string.h>

typedef struct {
    void *(*domain_get)(void);
    const void **(*domain_get_assemblies)(void *, size_t *);
    void *(*assembly_get_image)(const void *);
    const char *(*image_get_name)(const void *);
    void *(*class_from_name)(void *, const char *, const char *);
    void *(*class_get_field_from_name)(void *, const char *);
    void *(*class_get_method_from_name)(void *, const char *, int);
    uint32_t (*field_get_flags)(void *);
    void (*field_get_value)(void *, void *, void *);
    void (*field_static_get_value)(void *, void *);
    void *(*runtime_invoke)(const void *, void *, void **, void **);
    void *(*object_get_class)(void *);
    void *(*object_unbox)(void *);
    void (*runtime_class_init)(void *);
} DBIl2CppAPI;

static DBIl2CppAPI gDBIl2Cpp;
static BOOL gDBIl2CppLoaded = NO;
static BOOL gDBMacroRunning = NO;

typedef struct {
    void *kickButton;
    void *powerKickButton;
    void *kickDown;
    void *kickUp;
    void *powerDown;
    void *powerUp;
    void *getKickState;
    int32_t kickStateValue;
    int32_t powerKickStateValue;
} DBKickMacroContext;

static BOOL DBLoadIl2Cpp(void) {
    if (gDBIl2CppLoaded) return YES;
#define DB_RESOLVE(field, symbol) gDBIl2Cpp.field = dlsym(RTLD_DEFAULT, symbol)
    DB_RESOLVE(domain_get, "il2cpp_domain_get");
    DB_RESOLVE(domain_get_assemblies, "il2cpp_domain_get_assemblies");
    DB_RESOLVE(assembly_get_image, "il2cpp_assembly_get_image");
    DB_RESOLVE(image_get_name, "il2cpp_image_get_name");
    DB_RESOLVE(class_from_name, "il2cpp_class_from_name");
    DB_RESOLVE(class_get_field_from_name, "il2cpp_class_get_field_from_name");
    DB_RESOLVE(class_get_method_from_name, "il2cpp_class_get_method_from_name");
    DB_RESOLVE(field_get_flags, "il2cpp_field_get_flags");
    DB_RESOLVE(field_get_value, "il2cpp_field_get_value");
    DB_RESOLVE(field_static_get_value, "il2cpp_field_static_get_value");
    DB_RESOLVE(runtime_invoke, "il2cpp_runtime_invoke");
    DB_RESOLVE(object_get_class, "il2cpp_object_get_class");
    DB_RESOLVE(object_unbox, "il2cpp_object_unbox");
    DB_RESOLVE(runtime_class_init, "il2cpp_runtime_class_init");
#undef DB_RESOLVE
    gDBIl2CppLoaded =
        gDBIl2Cpp.domain_get &&
        gDBIl2Cpp.domain_get_assemblies &&
        gDBIl2Cpp.assembly_get_image &&
        gDBIl2Cpp.image_get_name &&
        gDBIl2Cpp.class_from_name &&
        gDBIl2Cpp.class_get_field_from_name &&
        gDBIl2Cpp.class_get_method_from_name &&
        gDBIl2Cpp.field_get_flags &&
        gDBIl2Cpp.field_get_value &&
        gDBIl2Cpp.field_static_get_value &&
        gDBIl2Cpp.runtime_invoke &&
        gDBIl2Cpp.object_get_class &&
        gDBIl2Cpp.object_unbox &&
        gDBIl2Cpp.runtime_class_init;
    return gDBIl2CppLoaded;
}

static void *DBFindGameClass(const char *className) {
    if (!DBLoadIl2Cpp()) return NULL;
    void *domain = gDBIl2Cpp.domain_get();
    if (!domain) return NULL;
    size_t count = 0;
    const void **assemblies = gDBIl2Cpp.domain_get_assemblies(domain, &count);
    if (!assemblies) return NULL;
    for (size_t i = 0; i < count; i++) {
        void *image = gDBIl2Cpp.assembly_get_image(assemblies[i]);
        if (!image) continue;
        void *klass = gDBIl2Cpp.class_from_name(image, "", className);
        if (klass) return klass;
    }
    return NULL;
}

static void *DBGetObjectField(void *object, const char *fieldName) {
    if (!object) return NULL;
    void *klass = gDBIl2Cpp.object_get_class(object);
    if (!klass) return NULL;
    void *field = gDBIl2Cpp.class_get_field_from_name(klass, fieldName);
    if (!field) return NULL;
    void *value = NULL;
    gDBIl2Cpp.field_get_value(object, field, &value);
    return value;
}

static BOOL DBGetStaticValue(void *klass, const char *fieldName, void *outValue) {
    if (!klass || !outValue) return NO;
    void *field = gDBIl2Cpp.class_get_field_from_name(klass, fieldName);
    if (!field || !(gDBIl2Cpp.field_get_flags(field) & 0x10)) return NO;
    gDBIl2Cpp.field_static_get_value(field, outValue);
    return YES;
}

static BOOL DBInvokeNoArgs(void *method, void *object) {
    if (!method || !object) return NO;
    void *exception = NULL;
    gDBIl2Cpp.runtime_invoke(method, object, NULL, &exception);
    return exception == NULL;
}

static BOOL DBReadKickState(const DBKickMacroContext *context, int32_t *state) {
    if (!context || !context->getKickState || !state) return NO;
    void *exception = NULL;
    void *boxedValue = gDBIl2Cpp.runtime_invoke(context->getKickState, NULL, NULL, &exception);
    if (exception || !boxedValue) return NO;
    void *unboxedValue = gDBIl2Cpp.object_unbox(boxedValue);
    if (!unboxedValue) return NO;
    memcpy(state, unboxedValue, sizeof(int32_t));
    return YES;
}

static BOOL DBResolveKickMacro(DBKickMacroContext *context) {
    if (!context || !DBLoadIl2Cpp()) return NO;
    memset(context, 0, sizeof(*context));

    void *layoutClass = DBFindGameClass("GamePadLayout");
    void *kickStateClass = DBFindGameClass("KickState");
    if (!layoutClass || !kickStateClass) return NO;

    gDBIl2Cpp.runtime_class_init(layoutClass);
    void *layoutInstance = NULL;
    if (!DBGetStaticValue(layoutClass, "instance", &layoutInstance) || !layoutInstance) return NO;

    void *kickLayout = DBGetObjectField(layoutInstance, "kickButtonsLayout");
    if (!kickLayout) return NO;
    context->kickButton = DBGetObjectField(kickLayout, "ibKick");
    context->powerKickButton = DBGetObjectField(kickLayout, "ibPowerKick");
    if (!context->kickButton || !context->powerKickButton) return NO;

    void *kickClass = gDBIl2Cpp.object_get_class(kickLayout);
    void *buttonClass = gDBIl2Cpp.object_get_class(context->kickButton);
    if (!kickClass || !buttonClass) return NO;

    context->kickDown = gDBIl2Cpp.class_get_method_from_name(buttonClass, "OnPointerDown", 0);
    context->kickUp = gDBIl2Cpp.class_get_method_from_name(buttonClass, "OnPointerUp", 0);
    context->powerDown = context->kickDown;
    context->powerUp = context->kickUp;
    context->getKickState = gDBIl2Cpp.class_get_method_from_name(kickClass, "GetKickState", 0);

    void *kickEnumValue = NULL;
    void *powerEnumValue = NULL;
    BOOL hasKick = DBGetStaticValue(kickStateClass, "KICK", &kickEnumValue);
    BOOL hasPowerKick = DBGetStaticValue(kickStateClass, "POWER_KICK", &powerEnumValue);
    if (!hasKick || !hasPowerKick || !context->kickDown || !context->kickUp || !context->getKickState) return NO;

    memcpy(&context->kickStateValue, &kickEnumValue, sizeof(int32_t));
    memcpy(&context->powerKickStateValue, &powerEnumValue, sizeof(int32_t));

    // Enum constants are value data, not object references. Read them through
    // the metadata-backed static field API into correctly sized storage.
    int32_t kickValue = 0;
    int32_t powerValue = 0;
    DBGetStaticValue(kickStateClass, "KICK", &kickValue);
    DBGetStaticValue(kickStateClass, "POWER_KICK", &powerValue);
    context->kickStateValue = kickValue;
    context->powerKickStateValue = powerValue;
    return YES;
}

static void DBFinishMacro(NSString *message) {
    gDBMacroRunning = NO;
    if (gDBStatus) gDBStatus.text = message;
}

static BOOL DBPressAndVerify(void *button, void *downMethod, const DBKickMacroContext *context, int32_t expectedState) {
    if (!DBInvokeNoArgs(downMethod, button)) return NO;
    int32_t actualState = 0;
    if (!DBReadKickState(context, &actualState) || actualState != expectedState) {
        DBInvokeNoArgs(context->kickUp, button);
        return NO;
    }
    return YES;
}

static void DBRunKickMacro(void) {
    if (gDBMacroRunning) {
        if (gDBStatus) gDBStatus.text = @"Macro já está em execução";
        return;
    }
    gDBMacroRunning = YES;

    DBKickMacroContext context;
    if (!DBResolveKickMacro(&context)) {
        DBFinishMacro(@"Controle do MamoBall não disponível nesta tela");
        return;
    }

    CGFloat holdMs = MAX(10.0, MIN(gDBHoldMs, 150.0));
    CGFloat gapMs = MAX(50.0, MIN(gDBGapMs, 800.0));

    if (!DBPressAndVerify(context.kickButton, context.kickDown, &context, context.kickStateValue)) {
        DBFinishMacro(@"Kick não foi confirmado pelo jogo");
        return;
    }
    if (gDBStatus) gDBStatus.text = @"Kick acionado";

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(holdMs * NSEC_PER_MSEC)), dispatch_get_main_queue(), ^{
        if (!DBInvokeNoArgs(context.kickUp, context.kickButton)) {
            DBFinishMacro(@"Falha ao liberar Kick");
            return;
        }
        if (gDBStatus) gDBStatus.text = @"Kick liberado — aguardando 300 ms";

        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(gapMs * NSEC_PER_MSEC)), dispatch_get_main_queue(), ^{
            if (!DBPressAndVerify(context.powerKickButton, context.powerDown, &context, context.powerKickStateValue)) {
                DBInvokeNoArgs(context.powerUp, context.powerKickButton);
                DBFinishMacro(@"Power Kick não foi confirmado pelo jogo");
                return;
            }
            if (gDBStatus) gDBStatus.text = @"Power Kick acionado";

            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(holdMs * NSEC_PER_MSEC)), dispatch_get_main_queue(), ^{
                BOOL released = DBInvokeNoArgs(context.powerUp, context.powerKickButton);
                DBFinishMacro(released ? @"Macro concluído" : @"Falha ao liberar Power Kick");
            });
        });
    });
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
    DBRunKickMacro();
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
