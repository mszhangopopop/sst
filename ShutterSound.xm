#import <Foundation/Foundation.h>
#import <substrate.h>
#import <dlfcn.h>
#import <stdint.h>
#import "SSTConfig.h"

static void (*orig_AudioServicesPlaySystemSoundWithOptions)(uint32_t soundID, void *options, void *context);

static void replacement_AudioServicesPlaySystemSoundWithOptions(uint32_t soundID, void *options, void *context) {
    if (soundID == 1108) {
        SSTConfig *config = [SSTConfig sst_shared];
        if ([config sst_isEnabled]) {
            BOOL disable = [[config sst_valueForKey:@"disableShutterSound" defaultValue:@NO] boolValue];
            soundID = disable ? 0 : 1108;
        }
    }
    orig_AudioServicesPlaySystemSoundWithOptions(soundID, options, context);
}

%ctor {
    void *target = dlsym(RTLD_DEFAULT, "AudioServicesPlaySystemSoundWithOptions");
    if (target) {
        MSHookFunction(target,
                       (void *)replacement_AudioServicesPlaySystemSoundWithOptions,
                       (void **)&orig_AudioServicesPlaySystemSoundWithOptions);
    }
}
