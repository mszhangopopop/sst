#import "SSTRootListController.h"
#import <Preferences/PSSpecifier.h>
#import <UIKit/UIKit.h>

static NSDictionary *SSTLoadPreferences(void) {
    NSDictionary *preferences = nil;
    if (@"/var/mobile/Library/Preferences/com.iosdump.sst.plist".length) {
        preferences = [NSDictionary dictionaryWithContentsOfFile:@"/var/mobile/Library/Preferences/com.iosdump.sst.plist"];
    }
    if ([preferences isKindOfClass:[NSDictionary class]]) {
        return preferences;
    }
    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:@"com.iosdump.sst"];
    [defaults synchronize];
    NSDictionary *domain = [defaults persistentDomainForName:@"com.iosdump.sst"];
    return domain ?: @{};
}

@interface SSTRootListController ()

- (void)sst_addButton:(NSString *)title action:(SEL)action to:(NSMutableArray *)specifiers;
- (void)sst_openURL:(NSURL *)url fallback:(NSURL *)fallback;
- (void)sst_openRepository:(PSSpecifier *)specifier;
- (void)sst_openTelegram:(PSSpecifier *)specifier;

@end

@implementation SSTRootListController

- (NSMutableArray *)specifiers {
    if (!_specifiers) {
        NSMutableArray *specifiers = [[self loadSpecifiersFromPlistName:@"SSTRoot" target:self] mutableCopy];
        PSSpecifier *group = [PSSpecifier preferenceSpecifierNamed:@"关于我们"
                                                            target:self
                                                               set:NULL
                                                               get:NULL
                                                            detail:Nil
                                                              cell:PSGroupCell
                                                              edit:Nil];
        [specifiers addObject:group];
        [self sst_addButton:@"Sileo 越狱源" action:@selector(sst_openRepository:) to:specifiers];
        [self sst_addButton:@"TG分享频道" action:@selector(sst_openTelegram:) to:specifiers];
        _specifiers = specifiers;
    }
    return _specifiers;
}

- (void)sst_addButton:(NSString *)title action:(SEL)action to:(NSMutableArray *)specifiers {
    PSSpecifier *specifier = [PSSpecifier preferenceSpecifierNamed:title
                                                            target:self
                                                               set:NULL
                                                               get:NULL
                                                            detail:Nil
                                                              cell:PSButtonCell
                                                              edit:Nil];
    [specifier setButtonAction:action];
    [specifiers addObject:specifier];
}

- (id)readPreferenceValue:(PSSpecifier *)specifier {
    NSString *key = [specifier propertyForKey:@"key"];
    if (!key.length) {
        return nil;
    }
    NSDictionary *preferences = SSTLoadPreferences();
    id value = preferences[key];
    if (value) {
        return value;
    }
    return [specifier propertyForKey:@"default"];
}

- (void)setPreferenceValue:(id)value specifier:(PSSpecifier *)specifier {
    NSString *key = [specifier propertyForKey:@"key"];
    if (!key.length) {
        return;
    }

    NSError *error = nil;
    BOOL success = NO;
    NSString *path = @"/var/mobile/Library/Preferences/com.iosdump.sst.plist";

    if (!key.length || !path.length) {
        error = [NSError errorWithDomain:@"com.iosdump.sst"
                                    code:1
                                userInfo:@{NSLocalizedDescriptionKey: @"Invalid preference path or key"}];
        success = NO;
    } else {
        NSMutableDictionary *preferences = nil;
        NSFileManager *fileManager = [NSFileManager defaultManager];
        BOOL preferencesReady = YES;
        if ([fileManager fileExistsAtPath:path]) {
            NSData *data = [NSData dataWithContentsOfFile:path options:0 error:&error];
            id plist = nil;
            if (data) {
                plist = [NSPropertyListSerialization propertyListWithData:data
                                                                  options:NSPropertyListMutableContainers
                                                                   format:NULL
                                                                    error:&error];
            }
            if ([plist isKindOfClass:[NSDictionary class]]) {
                preferences = [plist mutableCopy];
            } else {
                if (!error) {
                    error = [NSError errorWithDomain:@"com.iosdump.sst"
                                                code:2
                                            userInfo:@{NSLocalizedDescriptionKey: @"Preferences are not a dictionary"}];
                }
                success = NO;
                preferencesReady = NO;
            }
        } else {
            preferences = [SSTLoadPreferences() mutableCopy];
        }

        if (preferencesReady) {
            if (value) {
                preferences[key] = value;
            } else {
                [preferences removeObjectForKey:key];
            }
            NSString *directory = [path stringByDeletingLastPathComponent];
            if (![fileManager createDirectoryAtPath:directory
                        withIntermediateDirectories:YES
                                         attributes:nil
                                              error:&error]) {
                success = NO;
            } else {
                NSData *data = [NSPropertyListSerialization dataWithPropertyList:preferences
                                                                          format:NSPropertyListBinaryFormat_v1_0
                                                                         options:0
                                                                           error:&error];
                if (!data || ![data writeToFile:path options:NSDataWritingAtomic error:&error]) {
                    success = NO;
                } else {
                    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:@"com.iosdump.sst"];
                    [defaults setPersistentDomain:preferences forName:@"com.iosdump.sst"];
                    [defaults synchronize];
                    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                                                         CFSTR("com.iosdump.sst.preferences-changed"),
                                                         NULL,
                                                         NULL,
                                                         true);
                    success = YES;
                }
            }
        }
    }

    if (!success) {
        NSString *message = error.localizedDescription ?: @"请检查配置文件路径和写入权限。";
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"设置未保存"
                                                                         message:message
                                                                  preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"确定"
                                                  style:UIAlertActionStyleDefault
                                                handler:nil]];
        [self presentViewController:alert animated:YES completion:nil];
        [self reloadSpecifiers];
    }
}

- (void)sst_openURL:(NSURL *)url fallback:(NSURL *)fallback {
    if (!url) {
        return;
    }
    [[UIApplication sharedApplication] openURL:url
                                       options:@{}
                             completionHandler:^(BOOL success) {
        if (success) {
            return;
        }
        if (fallback) {
            [self sst_openURL:fallback fallback:nil];
            return;
        }
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"无法打开链接"
                                                                         message:@"请确认已安装对应应用。"
                                                                  preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"确定"
                                                  style:UIAlertActionStyleDefault
                                                handler:nil]];
        [self presentViewController:alert animated:YES completion:nil];
    }];
}

- (void)sst_openRepository:(PSSpecifier *)specifier {
    NSString *encoded = [@"https://iosdumpzzz.github.io/iosdump.repo"
        stringByAddingPercentEncodingWithAllowedCharacters:[NSCharacterSet URLQueryAllowedCharacterSet]];
    NSString *urlString = [@"sileo://source/" stringByAppendingString:encoded ?: @"https://iosdumpzzz.github.io/iosdump.repo"];
    [self sst_openURL:[NSURL URLWithString:urlString]
                 fallback:[NSURL URLWithString:@"https://iosdumpzzz.github.io/iosdump.repo"]];
}

- (void)sst_openTelegram:(PSSpecifier *)specifier {
    [self sst_openURL:[NSURL URLWithString:@"tg://resolve?domain=iosdumpzzz"]
                 fallback:[NSURL URLWithString:@"https://t.me/iosdumpzzz"]];
}

@end
