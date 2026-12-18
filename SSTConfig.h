#import <Foundation/Foundation.h>

@interface SSTConfig : NSObject

@property (copy) NSDictionary *snapshot;
@property (nonatomic, strong) NSObject<OS_dispatch_queue> *reloadQueue;

+ (instancetype)sst_shared;
- (void)sst_reload;
- (id)sst_valueForKey:(NSString *)key defaultValue:(id)defaultValue;
- (BOOL)sst_isEnabled;

@end
