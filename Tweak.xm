#import <UIKit/UIKit.h>
#import <objc/runtime.h>

static NSString *gToken = nil;
static void (*orig_didRegister)(id, SEL, UIApplication *, NSData *) = NULL;

#pragma mark - Token helpers

static NSString *HexFromData(NSData *data) {
    const unsigned char *b = data.bytes;
    NSMutableString *s = [NSMutableString stringWithCapacity:data.length * 2];
    for (NSUInteger i = 0; i < data.length; i++) [s appendFormat:@"%02x", b[i]];
    return s;
}

static void ShowToast(NSString *msg) {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIWindow *w = nil;
        for (UIScene *sc in UIApplication.sharedApplication.connectedScenes) {
            if ([sc isKindOfClass:UIWindowScene.class] && sc.activationState == UISceneActivationStateForegroundActive) {
                for (UIWindow *x in ((UIWindowScene *)sc).windows) if (x.isKeyWindow) { w = x; break; }
            }
        }
        UIAlertController *a = [UIAlertController alertControllerWithTitle:nil message:msg
                                                            preferredStyle:UIAlertControllerStyleAlert];
        [a addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
        UIViewController *top = w.rootViewController;
        while (top.presentedViewController) top = top.presentedViewController;
        [top presentViewController:a animated:YES completion:nil];
    });
}

static void CopyToken(NSString *token, NSString *note) {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIPasteboard.generalPasteboard.string = token;
        ShowToast([NSString stringWithFormat:@"%@\n\n%@", note, token]);
    });
}

#pragma mark - Hook app delegate's token callback (runtime swizzle)

static void new_didRegister(id self, SEL _cmd, UIApplication *app, NSData *deviceToken) {
    gToken = HexFromData(deviceToken);
    if (orig_didRegister) orig_didRegister(self, _cmd, app, deviceToken);
}

static void InstallDelegateHook(id delegate) {
    if (!delegate) return;
    Class cls = object_getClass(delegate);
    SEL sel = @selector(application:didRegisterForRemoteNotificationsWithDeviceToken:);
    Method m = class_getInstanceMethod(cls, sel);
    if (m) {
        if (method_getImplementation(m) == (IMP)new_didRegister) return;
        orig_didRegister = (void *)method_getImplementation(m);
        method_setImplementation(m, (IMP)new_didRegister);
    } else {
        class_addMethod(cls, sel, (IMP)new_didRegister, "v@:@@");
    }
}

#pragma mark - Floating button

@interface TokenButtonHelper : NSObject
+ (instancetype)shared;
- (void)install;
@end

@implementation TokenButtonHelper {
    UIButton *_btn;
}

+ (instancetype)shared {
    static TokenButtonHelper *h; static dispatch_once_t once;
    dispatch_once(&once, ^{ h = [TokenButtonHelper new]; });
    return h;
}

- (UIWindow *)activeWindow {
    for (UIScene *sc in UIApplication.sharedApplication.connectedScenes) {
        if (![sc isKindOfClass:UIWindowScene.class]) continue;
        for (UIWindow *w in ((UIWindowScene *)sc).windows) if (w.isKeyWindow) return w;
    }
    return UIApplication.sharedApplication.windows.firstObject;
}

- (void)install {
    if (_btn.superview) return;
    UIWindow *w = [self activeWindow];
    if (!w) return;

    InstallDelegateHook(UIApplication.sharedApplication.delegate);

    _btn = [UIButton buttonWithType:UIButtonTypeSystem];
    _btn.frame = CGRectMake(20, 120, 64, 64);
    _btn.layer.cornerRadius = 32;
    _btn.backgroundColor = [UIColor colorWithRed:0.1 green:0.5 blue:1 alpha:0.9];
    [_btn setTitle:@"Token" forState:UIControlStateNormal];
    [_btn setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    _btn.titleLabel.font = [UIFont boldSystemFontOfSize:13];
    _btn.layer.zPosition = 9999;
    [_btn addTarget:self action:@selector(tapped) forControlEvents:UIControlEventTouchUpInside];
    [_btn addGestureRecognizer:[[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(pan:)]];
    [w addSubview:_btn];
}

- (void)pan:(UIPanGestureRecognizer *)g {
    UIView *v = g.view;
    CGPoint t = [g translationInView:v.superview];
    v.center = CGPointMake(v.center.x + t.x, v.center.y + t.y);
    [g setTranslation:CGPointZero inView:v.superview];
}

- (void)tapped {
    // Already captured earlier
    if (gToken.length) { CopyToken(gToken, @"APNs device token copied:"); return; }

    // Ask the system for one
    InstallDelegateHook(UIApplication.sharedApplication.delegate);
    [UIApplication.sharedApplication registerForRemoteNotifications];

    // Wait up to ~5s for the callback
    __block int tries = 0;
    __weak typeof(self) weakSelf = self;
    dispatch_source_t timer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, dispatch_get_main_queue());
    dispatch_source_set_timer(timer, dispatch_time(DISPATCH_TIME_NOW, 0.25 * NSEC_PER_SEC), 0.25 * NSEC_PER_SEC, 0);
    dispatch_source_set_event_handler(timer, ^{
        tries++;
        if (gToken.length) {
            dispatch_source_cancel(timer);
            CopyToken(gToken, @"APNs device token copied:");
        } else if (tries >= 20) {
            dispatch_source_cancel(timer);
            // Fallback: no APNs entitlement (typical for re-signed apps)
            NSString *fallback = UIDevice.currentDevice.identifierForVendor.UUIDString ?: @"unavailable";
            CopyToken(fallback, @"APNs token unavailable (app likely lacks aps-environment entitlement).\nCopied identifierForVendor instead:");
        }
        (void)weakSelf;
    });
    dispatch_resume(timer);
}
@end

#pragma mark - Entry

%ctor {
    @autoreleasepool {
        [[NSNotificationCenter defaultCenter]
            addObserverForName:UIApplicationDidBecomeActiveNotification
                        object:nil queue:NSOperationQueue.mainQueue
                    usingBlock:^(NSNotification *n) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 1 * NSEC_PER_SEC),
                           dispatch_get_main_queue(), ^{
                [[TokenButtonHelper shared] install];
            });
        }];
    }
}
