#import <UIKit/UIKit.h>
#import <DeviceCheck/DeviceCheck.h>
#import <objc/runtime.h>

#pragma mark - UI helpers

static void ShowAlert(NSString *title, NSString *msg) {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIWindow *w = nil;
        for (UIScene *sc in UIApplication.sharedApplication.connectedScenes) {
            if ([sc isKindOfClass:UIWindowScene.class] &&
                sc.activationState == UISceneActivationStateForegroundActive) {
                for (UIWindow *x in ((UIWindowScene *)sc).windows) {
                    if (x.isKeyWindow) { w = x; break; }
                }
            }
        }
        if (!w) w = UIApplication.sharedApplication.windows.firstObject;

        UIAlertController *a = [UIAlertController alertControllerWithTitle:title
                                                                     message:msg
                                                              preferredStyle:UIAlertControllerStyleAlert];
        [a addAction:[UIAlertAction actionWithTitle:@"Copy Again" style:UIAlertActionStyleDefault
                                            handler:^(UIAlertAction *act) {
            UIPasteboard.generalPasteboard.string = msg;
        }]];
        [a addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleCancel handler:nil]];

        UIViewController *top = w.rootViewController;
        while (top.presentedViewController) top = top.presentedViewController;
        [top presentViewController:a animated:YES completion:nil];
    });
}

static void CopyAndShow(NSString *text, NSString *title) {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIPasteboard.generalPasteboard.string = text;
        ShowAlert(title, text);
    });
}

#pragma mark - DeviceCheck token generation

static void GenerateDeviceCheckToken(void) {
    if (![DCDevice.currentDevice isSupported]) {
        ShowAlert(@"Unsupported", @"DeviceCheck is not supported on this device/OS.");
        return;
    }

    [DCDevice.currentDevice generateTokenWithCompletionHandler:^(NSData *token, NSError *error) {
        if (error || !token) {
            NSString *msg = error ? error.localizedDescription : @"Unknown error";
            ShowAlert(@"DeviceCheck Error", msg);
            return;
        }
        NSString *b64 = [token base64EncodedStringWithOptions:0];
        CopyAndShow(b64, @"DeviceCheck token copied:");
    }];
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
    static TokenButtonHelper *h;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ h = [TokenButtonHelper new]; });
    return h;
}

- (UIWindow *)activeWindow {
    for (UIScene *sc in UIApplication.sharedApplication.connectedScenes) {
        if (![sc isKindOfClass:UIWindowScene.class]) continue;
        for (UIWindow *w in ((UIWindowScene *)sc).windows) {
            if (w.isKeyWindow) return w;
        }
    }
    return UIApplication.sharedApplication.windows.firstObject;
}

- (void)install {
    if (_btn.superview) return;
    UIWindow *w = [self activeWindow];
    if (!w) return;

    _btn = [UIButton buttonWithType:UIButtonTypeSystem];
    _btn.frame = CGRectMake(20, 120, 70, 70);
    _btn.layer.cornerRadius = 35;
    _btn.clipsToBounds = YES;
    _btn.backgroundColor = [UIColor colorWithRed:0.1 green:0.5 blue:1.0 alpha:0.9];
    [_btn setTitle:@"DCToken" forState:UIControlStateNormal];
    [_btn setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    _btn.titleLabel.font = [UIFont boldSystemFontOfSize:12];
    _btn.titleLabel.numberOfLines = 2;
    _btn.titleLabel.textAlignment = NSTextAlignmentCenter;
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
    GenerateDeviceCheckToken();
}

@end

#pragma mark - Entry

%ctor {
    @autoreleasepool {
        [[NSNotificationCenter defaultCenter]
            addObserverForName:UIApplicationDidBecomeActiveNotification
                        object:nil
                         queue:NSOperationQueue.mainQueue
                    usingBlock:^(NSNotification *n) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1 * NSEC_PER_SEC)),
                           dispatch_get_main_queue(), ^{
                [[TokenButtonHelper shared] install];
            });
        }];
    }
}
