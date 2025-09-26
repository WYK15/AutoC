#import "simulator.h"
#import "AutoTouch.h"
#import <IOKit/hid/IOHIDEvent.h>
#import <IOKit/hid/IOHIDEventSystemClient.h>
#include <mach/mach.h>
#include <mach/mach_time.h>

#import <UIKit/UIKit.h>
#import <unistd.h>

// device screen size
static CGFloat device_screen_width = 0;
static CGFloat device_screen_height = 0;

#define NOT_VALID 0
#define VALID 1
#define VALID_AT_NEXT_APPEND 2

#define MAX_FINGER_INDEX 20

// valid type x y
static int eventsToAppend[MAX_FINGER_INDEX][4];

#define EVENT_VALID_INDEX 0
#define EVENT_TYPE_INDEX 1
#define EVENT_X_INDEX 2
#define EVENT_Y_INDEX 3

#define TOUCH_UP 0
#define TOUCH_DOWN 1
#define TOUCH_MOVE 2

NSArray* generateTouch(struct CGPoint point, int fingerId, unsigned long long touchType)
{
    AutoTouch* touch = [[AutoTouch alloc] init];
    touch.point = point;
    touch.fingerId = fingerId;
    touch.touchType = touchType;

    NSLog(@"com.rainl.autoc point.x = %f, point.y = %f", point.x, point.y);

    return @[touch];
}


/*
Get the child event of touching down.
index: index of the finger
x: coordinate x of the screen (before conversion)
y: coordinate y of the screen (before conversion)
*/
IOHIDEventRef generateChildEventTouchDown(int index, float x, float y)
{
    uint64_t abTime = mach_absolute_time();
    AbsoluteTime timeStamp = *(AbsoluteTime *) &abTime;

	IOHIDEventRef child = IOHIDEventCreateDigitizerFingerEvent(kCFAllocatorDefault, timeStamp, index, 3, 3, x/device_screen_width, y/device_screen_height, 0.0f, 0.0f, 0.0f, 1, 1, 0);

    NSLog(@"com.rainl.autoc generateChildEventTouchDown index = %d, x = %f, y = %f", index, x/device_screen_width, y/device_screen_height);

    IOHIDEventSetFloatValue(child, 0xb0014, 0.04f); //set the major index getRandomNumberFloat(0.03, 0.05)
    IOHIDEventSetFloatValue(child, 0xb0015, 0.04f); //set the minor index
	return child;
}

/*
Get the child event of touching move. 
index: index of the finger
x: coordinate x of the screen (before conversion)
y: coordinate y of the screen (before conversion)
*/
IOHIDEventRef generateChildEventTouchMove(int index, float x, float y)
{
    uint64_t abTime = mach_absolute_time();
    AbsoluteTime timeStamp = *(AbsoluteTime *) &abTime;

	IOHIDEventRef child = IOHIDEventCreateDigitizerFingerEvent(kCFAllocatorDefault, timeStamp, index, 3, 4, x/device_screen_width, y/device_screen_height, 0.0f, 0.0f, 0.0f, 1, 1, 0);
    IOHIDEventSetFloatValue(child, 0xb0014, 0.04f); //set the major index
    IOHIDEventSetFloatValue(child, 0xb0015, 0.04f); //set the minor index
	return child;
}

/*
Get the child event of touching up.
index: index of the finger
x: coordinate x of the screen (before conversion)
y: coordinate y of the screen (before conversion)
*/
IOHIDEventRef generateChildEventTouchUp(int index, float x, float y)
{
    uint64_t abTime = mach_absolute_time();
    AbsoluteTime timeStamp = *(AbsoluteTime *) &abTime;

	IOHIDEventRef child = IOHIDEventCreateDigitizerFingerEvent(kCFAllocatorDefault, timeStamp, index, 3, 2, x/device_screen_width, y/device_screen_height, 0.0f, 0.0f, 0.0f, 0, 0, 0);

    NSLog(@"com.rainl.autoc generateChildEventTouchUp index = %d, x = %f, y = %f", index, x/device_screen_width, y/device_screen_height);

    IOHIDEventSetFloatValue(child, 0xb0014, 0.04f); //set the major index
    IOHIDEventSetFloatValue(child, 0xb0015, 0.04f); //set the minor index
	return child;
}

/**
Post the parent event
*/
void postIOHIDEvent(IOHIDEventRef event)
{
    static IOHIDEventSystemClientRef ioSystemClient = NULL;
    if (!ioSystemClient){
        ioSystemClient = IOHIDEventSystemClientCreate(kCFAllocatorDefault);
    }
	// if (senderID != 0)
    // 	IOHIDEventSetSenderID(event, senderID);
	// else
	// {		
	// 	return;
	// }
    IOHIDEventSetSenderID(event, 0x8000000817319372LL);
    IOHIDEventSystemClientDispatchEvent(ioSystemClient, event);
}

/**
Append child event to parent
*/
static void appendChildEvent(IOHIDEventRef parent, int type, int index, float x, float y)
{
    NSLog(@"com.rainl.autoc appendChildEvent type = %d, index = %d, x = %f, y = %f", type, index, x, y);
    switch (type)
    {
        case TOUCH_MOVE:
			IOHIDEventAppendEvent(parent, generateChildEventTouchMove(index, x, y));
            break;
        case TOUCH_DOWN:
            IOHIDEventAppendEvent(parent, generateChildEventTouchDown(index, x, y));
            break;
        case TOUCH_UP:
            IOHIDEventAppendEvent(parent, generateChildEventTouchUp(index, x, y));
            break;
        default:
            NSLog(@"com.zjx.springboard: Unknown touch event type in appendChildEvent, type: %d", type);
    }
}

void initTouchGetScreenSize()
{
    // run once
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{

        //dispatch_async(dispatch_get_main_queue(), ^{
            CGFloat screen_scale = [[UIScreen mainScreen] scale];

            CGFloat width = [UIScreen mainScreen].bounds.size.width * screen_scale;
            CGFloat height = [UIScreen mainScreen].bounds.size.height * screen_scale;

            NSLog(@"com.rainl.autoc initTouchGetScreenSize width = %f, height = %f", width, height);

            device_screen_width = width<height?width:height;
            device_screen_height = width>height?width:height;

        //});
    });
}

// refer : https://github.com/xuan32546/IOS13-SimulateTouch
void assembleTouchAndDispatch(NSArray* touches)
{
    initTouchGetScreenSize();

    uint64_t abTime = mach_absolute_time();
    AbsoluteTime timeStamp = *(AbsoluteTime *) &abTime;

    IOHIDEventRef parent = IOHIDEventCreateDigitizerEvent(kCFAllocatorDefault,
    timeStamp,
    kIOHIDDigitizerTransducerTypeHand,
    99,
    1,
    0, 0, 0.0f, 0.0f, 0.0f, 0.0f, 0.0f, 0, 0, 0);

    IOHIDEventSetIntegerValue(parent , 0xb0019, 1); //set flags of parent event   flags: 0x20001 -> 0xa0001
    IOHIDEventSetIntegerValue(parent , 0x4, 1); //set flags of parent event   flags: 0xa0001 -> 0xa0011
    
    for (AutoTouch* touch in touches) {
        int index = touch.fingerId;
        unsigned long long touchType = touch.touchType;
        struct CGPoint point = touch.point;
        int x = (int)point.x;
        int y = (int)point.y;

        //
        appendChildEvent(parent, touchType, index, x, y); // append child event to parent

        switch (touchType)
        {
            case TOUCH_MOVE:
                eventsToAppend[index][EVENT_VALID_INDEX] = VALID_AT_NEXT_APPEND;
                eventsToAppend[index][EVENT_TYPE_INDEX] = TOUCH_MOVE;
                eventsToAppend[index][EVENT_X_INDEX] = (int)x;
                eventsToAppend[index][EVENT_Y_INDEX] = (int)y;
                break;
            case TOUCH_DOWN:
                eventsToAppend[index][EVENT_VALID_INDEX] = VALID_AT_NEXT_APPEND;
                eventsToAppend[index][EVENT_TYPE_INDEX] = TOUCH_DOWN;
                eventsToAppend[index][EVENT_X_INDEX] = (int)x; //!!!!!!directly converting to int may couse some precision problems
                eventsToAppend[index][EVENT_Y_INDEX] = (int)y; //!!!
                break;
            case TOUCH_UP:
                eventsToAppend[index][EVENT_VALID_INDEX] = NOT_VALID;
                break;
        }
    }

    for (int i = 0; i < MAX_FINGER_INDEX; i++)
    {
        if (eventsToAppend[i][EVENT_VALID_INDEX] == VALID)
        {
            //NSLog(@"com.zjx.springboard: appending event for finger: %d. type: %d. x: %d. y: %d", i, eventsToAppend[i][EVENT_TYPE_INDEX], eventsToAppend[i][EVENT_X_INDEX], eventsToAppend[i][EVENT_Y_INDEX]);
            appendChildEvent(parent, eventsToAppend[i][EVENT_TYPE_INDEX], i, eventsToAppend[i][EVENT_X_INDEX], eventsToAppend[i][EVENT_Y_INDEX]);
        }
        else if (eventsToAppend[i][EVENT_VALID_INDEX] == VALID_AT_NEXT_APPEND) // make it valid
        {
            //NSLog(@"com.zjx.springboard:  finger: %d to become valid. type: %d. x: %d. y: %d", i, eventsToAppend[i][EVENT_TYPE_INDEX], eventsToAppend[i][EVENT_X_INDEX], eventsToAppend[i][EVENT_Y_INDEX]);
            eventsToAppend[i][EVENT_VALID_INDEX] = VALID;
        }
    }

    IOHIDEventSetIntegerValue(parent, 0xb0007, 0x23);
    IOHIDEventSetIntegerValue(parent, 0xb0008, 0x1);
    IOHIDEventSetIntegerValue(parent, 0xb0009, 0x1);

//  按键精灵，
    // IOHIDEventSetIntegerValue(parent, 720903LL, 35LL);
    // IOHIDEventSetIntegerValue(parent, 720904LL, 1LL);
    // IOHIDEventSetIntegerValue(parent, 720905LL, 1LL);

    postIOHIDEvent(parent);
    CFRelease(parent);
}


void touchDown(struct CGPoint point, int fingerId)
{
    NSArray* touches = generateTouch(point, fingerId, TOUCH_DOWN);
    assembleTouchAndDispatch(touches);
}

void touchUp(struct CGPoint point, int fingerId)
{
    NSArray* touches = generateTouch(point, fingerId, TOUCH_UP);
    assembleTouchAndDispatch(touches);
}

void touchMove(struct CGPoint point, int fingerId, int duration)
{
    NSArray* touches = generateTouch(point, fingerId, TOUCH_MOVE);
    assembleTouchAndDispatch(touches);
    usleep(duration * 1000);
}

void tap(struct CGPoint point, int fingerId)
{
    touchDown(point, fingerId);
    usleep(1000);
    touchUp(point, fingerId);
}

NSArray<NSValue*>* generateContinuousPointsBetween(struct CGPoint point1, struct CGPoint point2, int count)
{
    NSMutableArray* points = [NSMutableArray array];
    for (int i = 0; i < count; i++) {
        struct CGPoint point = {point1.x + (point2.x - point1.x) * i / count, point1.y + (point2.y - point1.y) * i / count};
        [points addObject:[NSValue valueWithCGPoint:point]];
    }
    return points;
}

void swipe(struct CGPoint point1, struct CGPoint point2, int fingerId, int duration)
{
    touchDown(point1, fingerId);

    NSArray* points = generateContinuousPointsBetween(point1, point2, 10);
    for (NSValue* pointValue in points) {
        struct CGPoint point = [pointValue CGPointValue];
        touchMove(point, fingerId, 100);
    }
    
    touchUp(point2, fingerId);
}

// not test yet
void zoomIn(struct CGPoint point1, struct CGPoint point2, int duration)
{
    touchDown(point1, 14);
    touchDown(point2, 15);

    // calculate the mid point
    struct CGPoint midPoint = {point1.x + (point2.x - point1.x) / 2, point1.y + (point2.y - point1.y) / 2};
    swipe(point1, midPoint, 14, duration);
    swipe(point2, midPoint, 15, duration);

    touchUp(point1, 14);
    touchUp(point2, 15);
}

// not test yet
void zoomOut(struct CGPoint point1, struct CGPoint point2, int duration)
{
    touchDown(point1, 14);
    touchDown(point2, 15);

    // Swipe in the opposite direction
    struct CGPoint midPoint = {point1.x + (point2.x - point1.x) / 2, point1.y + (point2.y - point1.y) / 2};
    swipe(point1, midPoint, 14, duration);
    swipe(point2, midPoint, 15, duration);

    touchUp(point1, 14);
    touchUp(point2, 15);
}