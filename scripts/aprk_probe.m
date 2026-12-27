#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <dlfcn.h>
#include <stdio.h>
int main(void) {
    void *h = dlopen("/System/Library/PrivateFrameworks/AirPlayReceiverKit.framework/Versions/A/AirPlayReceiverKit", RTLD_NOW);
    if (!h) { printf("dlopen failed: %s\n", dlerror()); return 1; }
    Class c = objc_getClass("APRKStreamRenderingManager");
    id obj = ((id(*)(id,SEL))objc_msgSend)((id)c, sel_registerName("sharedInstance"));
    unsigned char r = ((unsigned char(*)(id,SEL))objc_msgSend)(obj, sel_registerName("isAirPlayReceiverSupported"));
    printf("supported=%d\n", r);
    return 0;
}
