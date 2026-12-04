#import "../../InstagramHeaders.h"
#import "../../Settings/SCISettingsViewController.h"

// Show SCInsta tweak settings by holding on the settings/more icon under profile for ~1 second
%hook IGBadgedNavigationButton
- (void)didMoveToWindow {
    %orig;

    if ([self.accessibilityIdentifier isEqualToString:@"profile-more-button"]) {
        [self addLongPressGestureRecognizer];
    }

    return;
}

%new - (void)addLongPressGestureRecognizer {
    if ([self.gestureRecognizers count] == 0) {
        NSLog(@"[SCInsta] Adding tweak settings long press gesture recognizer");

        UILongPressGestureRecognizer *longPress = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(handleLongPress:)];
        [self addGestureRecognizer:longPress];
    }
}
%new - (void)handleLongPress:(UILongPressGestureRecognizer *)sender {
    if (sender.state != UIGestureRecognizerStateBegan) return;

    NSLog(@"[SCInsta] Tweak settings gesture activated");

    [SCIUtils showSettingsVC:[self window]];
}
%end

@interface IGLiquidGlassInteractiveTabBar : UIView
@end

@protocol SCISettingsTabBar <NSObject>
- (NSArray<UIView *> *)buttons;
@end

@interface SCIHomeSettingsPress : UILongPressGestureRecognizer <UIGestureRecognizerDelegate>
@end

@implementation SCIHomeSettingsPress

+ (void)openSettings:(UILongPressGestureRecognizer *)sender {
    if (sender.state == UIGestureRecognizerStateBegan && sender.view.window) {
        [SCIUtils showSettingsVC:sender.view.window];
    }
}

- (instancetype)init {
    self = [super initWithTarget:SCIHomeSettingsPress.class action:@selector(openSettings:)];
    if (self) {
        self.delegate = self;
        self.minimumPressDuration = 0.3;
    }
    return self;
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer shouldReceiveTouch:(UITouch *)touch {
    for (UIView *button in [(id<SCISettingsTabBar>)self.view buttons]) {
        if ([button.accessibilityIdentifier isEqualToString:@"mainfeed-tab"] &&
            !button.hidden && button.alpha > 0.01 &&
            CGRectContainsPoint(button.bounds, [touch locationInView:button])) {
            return YES;
        }
    }
    return NO;
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer
    shouldBeRequiredToFailByGestureRecognizer:(UIGestureRecognizer *)otherGestureRecognizer {
    return [otherGestureRecognizer isKindOfClass:UILongPressGestureRecognizer.class] &&
           [otherGestureRecognizer.view isDescendantOfView:self.view];
}

@end

// The Liquid Glass tab bar can disable recognizers attached to its buttons.
static void SCIInstallHomeSettingsPress(UIView *tabBar) {
    if (!tabBar.window || ![SCIUtils getBoolPref:@"settings_shortcut"]) return;

    for (UIGestureRecognizer *recognizer in tabBar.gestureRecognizers) {
        if ([recognizer isKindOfClass:SCIHomeSettingsPress.class]) return;
    }

    [tabBar addGestureRecognizer:[SCIHomeSettingsPress new]];
}

%hook IGTabBar
- (void)didMoveToWindow {
    %orig;
    SCIInstallHomeSettingsPress(self);
}
%end

%hook IGLiquidGlassInteractiveTabBar
- (void)didMoveToWindow {
    %orig;
    SCIInstallHomeSettingsPress(self);
}
%end
