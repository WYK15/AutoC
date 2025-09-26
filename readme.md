# 自动化操作



## 签名
签名提取自按键精灵的MQEngine

## 使用
- 点击
AutoC click x y

- 滑动
AutoC swipe x1 y1 x2 y2

- 双指操作还没有测试

## 编译
- 无根越狱
rm -rf ./packages &&  make clean && make package  FINALPACKAGE=1 THEOS_PACKAGE_SCHEME=rootless

- 有根越狱
rm -rf ./packages &&  make clean && make package  FINALPACKAGE=1 

## refer:
https://github.com/xuan32546/IOS13-SimulateTouch/blob/master/pccontrol/Touch.xm