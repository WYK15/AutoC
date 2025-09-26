#import <Foundation/Foundation.h>

@interface AutoTouch : NSObject

@property (nonatomic, assign) struct CGPoint point;
@property (nonatomic, assign) int fingerId;
@property (nonatomic, assign) unsigned long long touchType;

@end