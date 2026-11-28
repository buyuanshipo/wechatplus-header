#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <Foundation/Foundation.h>

static NSString *const kWPCCaption = @"chat by qwe";
static const NSInteger kWPCHeaderTag = 0x57504331; // 'WPC1'

static UIImage *WPCImageFromSearchPaths(void) {
    static UIImage *cached = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        NSArray<NSString *> *paths = @[
            @"/var/jb/Library/Application Support/WeChatPlus/header.jpg",
            @"/var/jb/Library/Application Support/WeChatPlus/header.png",
            @"/var/mobile/Documents/header.jpg",
            @"/var/mobile/Documents/header.png",
            @"/var/mobile/Media/WeChatPlus/header.jpg",
            @"/var/mobile/Library/WeChatPlus/header.jpg",
        ];
        for (NSString *path in paths) {
            UIImage *img = [UIImage imageWithContentsOfFile:path];
            if (img) { cached = img; break; }
        }
    });
    return cached;
}

@interface WPCHeaderView : UIView
@end

@implementation WPCHeaderView

- (instancetype)initWithWidth:(CGFloat)width {
    self = [super initWithFrame:CGRectMake(0, 0, width, 0)];
    if (!self) return nil;

    self.backgroundColor = UIColor.clearColor;
    self.tag = kWPCHeaderTag;

    CGFloat side = MIN(width - 100.0, 210.0);
    if (side < 80.0) side = 80.0;
    CGFloat topInset = 18.0;
    CGFloat captionGap = 12.0;
    CGFloat captionHeight = 18.0;
    CGFloat bottomInset = 22.0;

    UIImageView *imageView = [[UIImageView alloc] initWithFrame:CGRectMake((width - side) / 2.0, topInset, side, side)];
    imageView.image = WPCImageFromSearchPaths();
    imageView.contentMode = UIViewContentModeScaleAspectFill;
    imageView.clipsToBounds = YES;
    imageView.layer.cornerRadius = 18.0;
    imageView.layer.cornerCurve = kCACornerCurveContinuous;
    imageView.layer.masksToBounds = YES;
    imageView.backgroundColor = [UIColor secondarySystemBackgroundColor];
    [self addSubview:imageView];

    UILabel *caption = [[UILabel alloc] initWithFrame:CGRectMake(0, CGRectGetMaxY(imageView.frame) + captionGap, width, captionHeight)];
    caption.text = kWPCCaption;
    caption.textAlignment = NSTextAlignmentCenter;
    caption.font = [UIFont systemFontOfSize:13.0 weight:UIFontWeightMedium];
    caption.textColor = [UIColor secondaryLabelColor];
    [self addSubview:caption];

    CGFloat height = CGRectGetMaxY(caption.frame) + bottomInset;
    self.frame = CGRectMake(0, 0, width, height);
    return self;
}

@end

@interface UIViewController (WeChatPlusHeader)
- (void)wpc_installHeaderIfNeeded;
- (BOOL)wpc_isTargetSettingsPage;
- (void)wpc_applyHeaderToTableView:(UITableView *)tableView;
@end

@implementation UIViewController (WeChatPlusHeader)

- (BOOL)wpc_isTargetSettingsPage {
    NSString *name = NSStringFromClass(self.class);
    if (!name.length) return NO;
    return [name containsString:@"AFNSettingController"] ||
           [name containsString:@"LUISettingsPageController"] ||
           [name containsString:@"LUIGlobalAvatarSettingsController"] ||
           [name isEqualToString:@"SettingRoot"];
}

- (void)wpc_applyHeaderToTableView:(UITableView *)tableView {
    if (!tableView) return;
    UIView *existing = tableView.tableHeaderView;
    if (existing && existing.tag == kWPCHeaderTag) {
        if (fabs(existing.frame.size.width - tableView.bounds.size.width) < 1.0) return;
    }
    WPCHeaderView *header = [[WPCHeaderView alloc] initWithWidth:tableView.bounds.size.width];
    tableView.tableHeaderView = header;
}

- (void)wpc_installHeaderIfNeeded {
    if (![self wpc_isTargetSettingsPage]) return;

    if ([self isKindOfClass:[UITableViewController class]]) {
        [self wpc_applyHeaderToTableView:((UITableViewController *)self).tableView];
        return;
    }

    UITableView *found = nil;
    for (UIView *subview in self.view.subviews) {
        if ([subview isKindOfClass:[UITableView class]]) { found = (UITableView *)subview; break; }
    }
    if (!found) {
        for (UIView *subview in self.view.subviews) {
            for (UIView *deep in subview.subviews) {
                if ([deep isKindOfClass:[UITableView class]]) { found = (UITableView *)deep; break; }
            }
            if (found) break;
        }
    }
    if (found) [self wpc_applyHeaderToTableView:found];
}

@end

%hook UIViewController

- (void)viewDidAppear:(BOOL)animated {
    %orig;
    [self wpc_installHeaderIfNeeded];
}

- (void)viewDidLayoutSubviews {
    %orig;
    [self wpc_installHeaderIfNeeded];
}

%end
