#import <UIKit/UIKit.h>

@interface SSTClearBackgroundGestureTarget : NSObject <UIGestureRecognizerDelegate>
- (void)sst_clearFromLongPress:(UILongPressGestureRecognizer *)recognizer;
@end
