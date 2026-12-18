#import "SSTConfig.h"

static void SSTPreferencesChangedCallback(CFNotificationCenterRef center, void *observer, CFStringRef name, const void *object, CFDictionaryRef userInfo) {
    SSTConfig *config = (__bridge SSTConfig *)observer;
    dispatch_async(config.reloadQueue, ^{
        [config sst_reload];
    });
}

@implementation SSTConfig

+ (instancetype)sst_shared {
    static SSTConfig *shared;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        shared = [[self alloc] init];
    });
    return shared;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _reloadQueue = dispatch_queue_create("com.iosdump.sst.preferences", NULL);
        [self sst_reload];
        CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(),
                                        (__bridge const void *)self,
                                        SSTPreferencesChangedCallback,
                                        CFSTR("com.iosdump.sst.preferences-changed"),
                                        NULL,
                                        CFNotificationSuspensionBehaviorDeliverImmediately);
        dispatch_async(_reloadQueue, ^{
            [self sst_reload];
        });
    }
    return self;
}

- (void)sst_reload {
    NSDictionary *preferences = nil;
    if (@"/var/mobile/Library/Preferences/com.iosdump.sst.plist".length) {
        preferences = [NSDictionary dictionaryWithContentsOfFile:@"/var/mobile/Library/Preferences/com.iosdump.sst.plist"];
    }
    if (![preferences isKindOfClass:[NSDictionary class]]) {
        NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:@"com.iosdump.sst"];
        [defaults synchronize];
        preferences = [defaults persistentDomainForName:@"com.iosdump.sst"] ?: @{};
    }
    self.snapshot = preferences;
}

- (id)sst_valueForKey:(NSString *)key defaultValue:(id)defaultValue {
    id value = self.snapshot[key];
    return value ?: defaultValue;
}

- (BOOL)sst_isEnabled {
    id value = [self sst_valueForKey:@"enabled" defaultValue:@NO];
    return [value isKindOfClass:[NSNumber class]] ? [value boolValue] : NO;
}

- (void)dealloc {
    CFNotificationCenterRemoveEveryObserver(CFNotificationCenterGetDarwinNotifyCenter(),
                                            (__bridge const void *)self);
}

@end
