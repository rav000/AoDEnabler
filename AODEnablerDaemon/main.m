#import <Foundation/Foundation.h>
#import <notify.h>
#import <sys/stat.h>
#import <unistd.h>
#import <spawn.h>

#define APP_ID          CFSTR("com.dra.aodenabler")
#define PREFS_NOTIFY    "com.dra.aodenabler/prefsChanged"
#define REBOOT_NOTIFY   "com.dra.aodenabler/reboot"
#define RESET_NOTIFY    "com.dra.aodenabler/resetMG"


#define MG_CACHE   @"/var/containers/Shared/SystemGroup/systemgroup.com.apple.mobilegestaltcache/Library/Caches/com.apple.MobileGestalt.plist"
#define MG_BACKUP  @"/var/mobile/Library/AODEnabler/com.apple.MobileGestalt.original.plist"
#define MG_KEY     @"j8/Omm6s1lsmTDFsXjsBfA"

#define BACKLIGHT  CFSTR("com.apple.BacklightServices")

// Membaca preference milik user mobile dari proses root
static BOOL prefBool(NSString *key) {
    CFPropertyListRef v = CFPreferencesCopyValue((__bridge CFStringRef)key, APP_ID,
                                                 CFSTR("mobile"), kCFPreferencesAnyHost);
    BOOL result = (v != NULL) && (CFGetTypeID(v) == CFBooleanGetTypeID()) && CFBooleanGetValue(v);
    if (v) CFRelease(v);
    return result;
}

extern char **environ;

static void userspaceReboot(void) {
    pid_t pid;
    char *argv[] = { "killall", "SpringBoard", NULL };
    posix_spawn(&pid, "/var/jb/usr/bin/killall", NULL, NULL, argv, environ);
}

static BOOL writeKeepingOwner(NSData *data, NSString *path) {
    struct stat st;
    if (stat(path.fileSystemRepresentation, &st) != 0) return NO;
    if (![data writeToFile:path atomically:YES]) return NO;
    chown(path.fileSystemRepresentation, st.st_uid, st.st_gid);
    chmod(path.fileSystemRepresentation, st.st_mode & 0777);
    return YES;
}

static BOOL setMGKey(BOOL on) {
    NSFileManager *fm = NSFileManager.defaultManager;
    NSMutableDictionary *root = [NSMutableDictionary dictionaryWithContentsOfFile:MG_CACHE];
    if (!root) return NO;

    NSMutableDictionary *extra = [root[@"CacheExtra"] mutableCopy] ?: [NSMutableDictionary dictionary];
    NSNumber *current = extra[MG_KEY];

    // Belum pernah di-enable: jangan sentuh apa-apa
    if (!on && !current) return YES;
    // Nilai sudah sesuai: ga perlu nulis ulang
    if (current && current.boolValue == on) return YES;

    // Backup sekali, tepat sebelum modifikasi pertama
    if (![fm fileExistsAtPath:MG_BACKUP]) {
        [fm createDirectoryAtPath:MG_BACKUP.stringByDeletingLastPathComponent
      withIntermediateDirectories:YES attributes:nil error:nil];
        if (![fm copyItemAtPath:MG_CACHE toPath:MG_BACKUP error:nil]) return NO;
    }

    extra[MG_KEY] = on ? @1 : @0;
    root[@"CacheExtra"] = extra;

    NSData *data = [NSPropertyListSerialization dataWithPropertyList:root
                                                              format:NSPropertyListBinaryFormat_v1_0
                                                             options:0
                                                               error:nil];
    return data && writeKeepingOwner(data, MG_CACHE);
}

static BOOL restoreMG(void) {
    NSData *orig = [NSData dataWithContentsOfFile:MG_BACKUP];
    if (!orig) return NO;

    // Jangan restore backup dari versi iOS lain
    NSDictionary *backup = [NSDictionary dictionaryWithContentsOfFile:MG_BACKUP];
    NSDictionary *now = [NSDictionary dictionaryWithContentsOfFile:MG_CACHE];
    if (now && ![backup[@"CacheVersion"] isEqual:now[@"CacheVersion"]]) return NO;

    return writeKeepingOwner(orig, MG_CACHE);
}

// Lewat cfprefsd, jangan tulis file plist langsung (bisa ketimpa / ga kebaca)
static void updateBacklightPref(NSString *key, BOOL on) {
    CFPreferencesSetValue((__bridge CFStringRef)key, on ? kCFBooleanTrue : NULL,
                          BACKLIGHT, CFSTR("mobile"), kCFPreferencesAnyHost);
    if (!CFPreferencesSynchronize(BACKLIGHT, CFSTR("mobile"), kCFPreferencesAnyHost))
        NSLog(@"[AODEnablerd] gagal menyimpan %@", key);
}

static void applyAll(void) {
    // buang cache lama supaya nilai toggle terbaru yang kebaca
    CFPreferencesSynchronize(APP_ID, CFSTR("mobile"), kCFPreferencesAnyHost);

    BOOL aod = prefBool(@"enableAOD");
    if (!setMGKey(aod)) NSLog(@"[AODEnablerd] gagal mengubah cache MobileGestalt");

    updateBacklightPref(@"disableFlipbook",            prefBool(@"disableFlipbookFix"));
    updateBacklightPref(@"backlightWatchdogsDisabled", prefBool(@"disableWatchdogsFix"));
}

int main(void) {
    @autoreleasepool {
        applyAll();

        int t1, t2, t3;
        notify_register_dispatch(PREFS_NOTIFY, &t1, dispatch_get_main_queue(), ^(int token) {
            applyAll();
        });
        notify_register_dispatch(RESET_NOTIFY, &t3, dispatch_get_main_queue(), ^(int token) {
            if (!restoreMG()) NSLog(@"[AODEnablerd] gagal restore MobileGestalt");
        });
        notify_register_dispatch(REBOOT_NOTIFY, &t2, dispatch_get_main_queue(), ^(int token) {
            applyAll();          // pastikan perubahan tertulis sebelum userspace reboot
            sync();
            userspaceReboot();
        });

        dispatch_main();
    }
    return 0;
}