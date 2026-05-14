#ifdef __APPLE__

#import <AppKit/AppKit.h>
#import <Foundation/Foundation.h>
#include "cocoaHelpers.hpp"
#include <sys/stat.h>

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
