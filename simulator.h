#ifndef __SIMULATOR_H__
#define __SIMULATOR_H__

#import <Foundation/Foundation.h>

#if __cplusplus
extern "C" {
#endif

NSArray* generateTouch(struct CGPoint point, int fingerId, unsigned long long touchType);
void touchDown(struct CGPoint point, int fingerId);
void touchUp(struct CGPoint point, int fingerId);
void touchMove(struct CGPoint point, int fingerId, int duration);
void tap(struct CGPoint point, int fingerId);
void swipe(struct CGPoint point1, struct CGPoint point2, int fingerId, int duration);
void zoomIn(struct CGPoint point1, struct CGPoint point2, int duration);
void zoomOut(struct CGPoint point1, struct CGPoint point2, int duration);

#if __cplusplus
}
#endif

#endif
