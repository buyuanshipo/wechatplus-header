#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

static NSString *const kFCPrefsSuite = @"com.fish.fishchat";
static NSString *const kFCCaption = @"chat by qwe";
static const NSInteger kFCHeaderTag = 0x46434831;

static NSUserDefaults *FCPrefs(void) {
    static NSUserDefaults *defaults;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        defaults = [[NSUserDefaults alloc] initWithSuiteName:kFCPrefsSuite];
    });
    return defaults;
}

static BOOL FCPref(NSString *key) {
    id value = [FCPrefs() objectForKey:key];
    return value ? [value boolValue] : NO;
}

static void FCSetPref(NSString *key, BOOL on) {
    [FCPrefs() setBool:on forKey:key];
    [FCPrefs() synchronize];
}

static UIImage *FCHeaderImage(void) {
    static UIImage *image;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        NSArray<NSString *> *paths = @[
            @"/var/mobile/Documents/header.jpg",
            @"/var/mobile/Documents/header.png",
            @"/var/jb/Library/Application Support/FishChat/header.jpg",
        ];
        for (NSString *path in paths) {
            UIImage *found = [UIImage imageWithContentsOfFile:path];
            if (found) { image = found; break; }
        }
    });
    return image;
}


#pragma mark - 微信类声明（只声明，编译期用）

@interface NewSettingViewController : UIViewController
@end
@interface WCAccountInfoViewController : UIViewController
@end
@interface MessageRevokeMgr : NSObject
@end
@interface BaseMsgContentLogicController : NSObject
@end
@interface BaseMessageCellView : UIView
@end

#pragma mark - 设置页

@interface FCSwitchCell : UITableViewCell
@property (nonatomic, strong) UISwitch *toggle;
@property (nonatomic, copy) NSString *prefKey;
@end

@implementation FCSwitchCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
    if (self) {
        _toggle = [[UISwitch alloc] init];
        [_toggle addTarget:self action:@selector(switched:) forControlEvents:UIControlEventValueChanged];
        self.accessoryView = _toggle;
        self.selectionStyle = UITableViewCellSelectionStyleNone;
    }
    return self;
}

- (void)bindTitle:(NSString *)title detail:(NSString *)detail key:(NSString *)key {
    self.textLabel.text = title;
    self.detailTextLabel.text = detail;
    self.prefKey = key;
    self.toggle.on = FCPref(key);
}

- (void)switched:(UISwitch *)sender {
    FCSetPref(self.prefKey, sender.isOn);
}

@end

@interface FCSettingsController : UITableViewController
@end

@implementation FCSettingsController

- (instancetype)init {
    self = [super initWithStyle:UITableViewStyleInsetGrouped];
    if (self) {
        self.title = @"FishChat";
    }
    return self;
}

- (UIView *)fc_headerView {
    CGFloat width = self.view.bounds.size.width;
    if (width <= 0) width = [UIScreen mainScreen].bounds.size.width;

    UIView *container = [[UIView alloc] initWithFrame:CGRectMake(0, 0, width, 0)];
    container.tag = kFCHeaderTag;
    container.backgroundColor = UIColor.clearColor;

    CGFloat side = MIN(width - 150.0, 180.0);
    if (side < 72.0) side = 72.0;

    UIImageView *imageView = [[UIImageView alloc] initWithFrame:CGRectMake((width - side) / 2.0, 16.0, side, side)];
    imageView.image = FCHeaderImage();
    imageView.contentMode = UIViewContentModeScaleAspectFill;
    imageView.clipsToBounds = YES;
    imageView.layer.cornerRadius = 20.0;
    imageView.layer.cornerCurve = kCACornerCurveContinuous;
    imageView.layer.masksToBounds = YES;
    imageView.backgroundColor = self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark
        ? [UIColor colorWithWhite:0.18 alpha:1.0]
        : [UIColor colorWithWhite:0.92 alpha:1.0];
    [container addSubview:imageView];

    UILabel *caption = [[UILabel alloc] initWithFrame:CGRectMake(0, CGRectGetMaxY(imageView.frame) + 10.0, width, 18.0)];
    caption.text = kFCCaption;
    caption.textAlignment = NSTextAlignmentCenter;
    caption.font = [UIFont systemFontOfSize:13.0 weight:UIFontWeightMedium];
    caption.textColor = [UIColor secondaryLabelColor];
    [container addSubview:caption];

    container.frame = CGRectMake(0, 0, width, CGRectGetMaxY(caption.frame) + 18.0);
    return container;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.tableView.tableHeaderView = [self fc_headerView];
    self.tableView.keyboardDismissMode = UIScrollViewKeyboardDismissModeOnDrag;
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    UIView *header = self.tableView.tableHeaderView;
    CGFloat width = self.tableView.bounds.size.width;
    if (header && fabs(header.frame.size.width - width) > 1.0) {
        self.tableView.tableHeaderView = [self fc_headerView];
    }
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 2;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    return section == 0 ? @"聊天" : @"界面";
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return section == 0 ? 2 : 1;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString *identifier = @"FCSwitchCell";
    FCSwitchCell *cell = [tableView dequeueReusableCellWithIdentifier:identifier];
    if (!cell) {
        cell = [[FCSwitchCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:identifier];
        cell.detailTextLabel.textColor = [UIColor secondaryLabelColor];
        cell.detailTextLabel.font = [UIFont systemFontOfSize:12.0];
    }
    if (indexPath.section == 0 && indexPath.row == 0) {
        [cell bindTitle:@"防撤回" detail:@"对方撤回后消息仍留在聊天里" key:@"preventRevoke"];
    } else if (indexPath.section == 0 && indexPath.row == 1) {
        [cell bindTitle:@"头像下显示时间" detail:@"每条消息在头像下方显示发送时间" key:@"avatarTime"];
    } else {
        [cell bindTitle:@"隐藏我的页头像" detail:@"「我」页面顶部不显示头像" key:@"hideMeAvatar"];
    }
    return cell;
}

@end

#pragma mark - 入口

static char kFCCountKey;

%hook NewSettingViewController

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    NSInteger rows = %orig;
    if (section == 0) {
        NSMutableDictionary *counts = objc_getAssociatedObject(tableView, &kFCCountKey);
        if (!counts) {
            counts = [NSMutableDictionary dictionary];
            objc_setAssociatedObject(tableView, &kFCCountKey, counts, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        counts[@(section)] = @(rows);
        return rows + 1;
    }
    return rows;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.section != 0) return %orig;
    if (indexPath.row == 0) {
        static NSString *identifier = @"FCEntryCell";
        UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:identifier];
        if (!cell) {
            cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:identifier];
            cell.textLabel.text = @"FishChat";
            cell.imageView.image = [UIImage systemImageNamed:@"fish.fill"];
            cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        }
        return cell;
    }
    return %orig(tableView, [NSIndexPath indexPathForRow:indexPath.row - 1 inSection:indexPath.section]);
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.section == 0 && indexPath.row == 0) return 50.0;
    if (indexPath.section == 0) return %orig(tableView, [NSIndexPath indexPathForRow:indexPath.row - 1 inSection:indexPath.section]);
    return %orig;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.section == 0 && indexPath.row == 0) {
        [tableView deselectRowAtIndexPath:indexPath animated:YES];
        FCSettingsController *controller = [[FCSettingsController alloc] init];
        [self.navigationController pushViewController:controller animated:YES];
        return;
    }
    if (indexPath.section == 0) {
        %orig(tableView, [NSIndexPath indexPathForRow:indexPath.row - 1 inSection:indexPath.section]);
        return;
    }
    %orig;
}

%end

#pragma mark - 防撤回

%hook MessageRevokeMgr

- (void)HandleModifyMsg:(id)msg MsgWrap:(id)wrap {
    if (FCPref(@"preventRevoke")) return;
    %orig;
}

%end

%hook BaseMsgContentLogicController

- (void)onRevokeMsg:(id)msg {
    if (FCPref(@"preventRevoke")) return;
    %orig;
}

%end

#pragma mark - 头像下显示时间

%hook BaseMessageCellView

- (void)layoutSubviews {
    %orig;
    if (!FCPref(@"avatarTime")) return;

    UIView *avatar = nil;
    @try {
        avatar = [self valueForKey:@"m_avatarView"];
        if (!avatar) avatar = [self valueForKey:@"avatarView"];
    } @catch (NSException *exception) { avatar = nil; }
    if (!avatar || avatar.frame.size.width < 8.0) return;

    UILabel *label = [self viewWithTag:0x46435431];
    if (!label) {
        label = [[UILabel alloc] init];
        label.tag = 0x46435431;
        label.font = [UIFont systemFontOfSize:9.0];
        label.textColor = [UIColor secondaryLabelColor];
        label.textAlignment = NSTextAlignmentCenter;
        [self addSubview:label];
    }

    NSString *text = nil;
    @try {
        id wrap = [self valueForKey:@"m_messageWrap"];
        id uiMessage = [wrap valueForKey:@"m_uiMessage"];
        if (!uiMessage) uiMessage = wrap;
        unsigned int createTime = 0;
        @try { createTime = [[uiMessage valueForKey:@"m_uiCreateTime"] unsignedIntValue]; } @catch (NSException *e) {}
        if (createTime > 0) {
            NSDate *date = [NSDate dateWithTimeIntervalSince1970:createTime];
            NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
            formatter.dateFormat = @"HH:mm";
            text = [formatter stringFromDate:date];
        }
    } @catch (NSException *exception) { text = nil; }
    if (!text.length) { label.hidden = YES; return; }

    label.hidden = NO;
    label.text = text;
    CGFloat width = MAX(avatar.frame.size.width, 34.0);
    label.frame = CGRectMake(CGRectGetMidX(avatar.frame) - width / 2.0,
                             CGRectGetMaxY(avatar.frame) + 2.0,
                             width, 11.0);
}

%end

#pragma mark - 我的页隐藏头像

%hook WCAccountInfoViewController

- (void)viewDidLayoutSubviews {
    %orig;
    if (!FCPref(@"hideMeAvatar")) return;
    for (UIView *subview in self.view.subviews) {
        if ([subview isKindOfClass:[UIImageView class]] && subview.frame.size.width > 40.0) {
            subview.hidden = YES;
        }
    }
}

%end
