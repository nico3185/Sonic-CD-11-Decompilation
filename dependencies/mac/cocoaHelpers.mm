#ifdef __APPLE__

#import <AppKit/AppKit.h>
#import <Foundation/Foundation.h>
#include "cocoaHelpers.hpp"
#include <sys/stat.h>
#include <string.h>

// Storage for the host-supplied resources-path override (set by
// RetroEngine_SetResourcesPath in Library.cpp when the engine is loaded as
// a dylib). Defining the storage here keeps the standalone .app build
// linkable without depending on Library.cpp.
extern "C" {
char gRetroEngineResourcesPathOverride[1024] = {0};
}

static BOOL folderHoldsGameData(NSString* folder)
{
    NSFileManager* fm = NSFileManager.defaultManager;
    return [fm fileExistsAtPath:[folder stringByAppendingPathComponent:@"Data.rsdk"]] ||
           [fm fileExistsAtPath:[folder stringByAppendingPathComponent:@"data.rsdk"]] ||
           [fm fileExistsAtPath:[folder stringByAppendingPathComponent:@"Data"]] ||
           [fm fileExistsAtPath:[folder stringByAppendingPathComponent:@"settings.ini"]];
}

void getResourcesPath(char* buffer, int bufferSize)
{
    if (gRetroEngineResourcesPathOverride[0] != 0) {
        strncpy(buffer, gRetroEngineResourcesPathOverride, (size_t)bufferSize);
        if (bufferSize > 0) buffer[bufferSize - 1] = 0;
        return;
    }

    @autoreleasepool
    {
        NSString* appFolder = [NSBundle.mainBundle.bundlePath stringByDeletingLastPathComponent];
        if (folderHoldsGameData(appFolder)) {
            [appFolder getCString:buffer maxLength:bufferSize encoding:NSUTF8StringEncoding];
            return;
        }

        NSString* bundleResources = NSBundle.mainBundle.resourcePath;
        if (bundleResources && folderHoldsGameData(bundleResources)) {
            [bundleResources getCString:buffer maxLength:bufferSize encoding:NSUTF8StringEncoding];
            return;
        }

        NSArray *paths = NSSearchPathForDirectoriesInDomains(NSApplicationSupportDirectory, NSUserDomainMask, YES);
        NSString *applicationSupportDirectory = [paths firstObject];
        NSString* gameData = [applicationSupportDirectory stringByAppendingString:@"/RSDKv3"];
        if(![NSFileManager.defaultManager fileExistsAtPath:gameData]){
            mkdir([gameData cStringUsingEncoding:NSUTF8StringEncoding], 0777);
        }
        [gameData getCString:buffer maxLength:bufferSize encoding:NSUTF8StringEncoding];
        return;
    }
}
#endif
