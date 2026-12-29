#import <Preferences/PSListController.h>
#import <Preferences/PSSpecifier.h>
#import <notify.h>

#define PREFS_NOTIFY "com.dra.aodenabler/prefsChanged"

@interface AODEnablerRootListController : PSListController
@end

@implementation AODEnablerRootListController

- (NSArray *)specifiers {
    if (!_specifiers) {
        _specifiers = [self loadSpecifiersFromPlistName:@"Root" target:self];
    }
    return _specifiers;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.navigationItem.rightBarButtonItem =
        [[UIBarButtonItem alloc] initWithTitle:@"Respring"
                                         style:UIBarButtonItemStylePlain
                                        target:self
                                        action:@selector(rebootDevice)];
}

- (void)rebootDevice {   // nama harus sama dengan @selector di atas
    notify_post("com.dra.aodenabler/reboot");
}

- (void)setPreferenceValue:(id)value specifier:(PSSpecifier *)specifier {
    [super setPreferenceValue:value specifier:specifier];
    notify_post(PREFS_NOTIFY);
}

- (void)resetGestalt {
    UIAlertController *alert = [UIAlertController
        alertControllerWithTitle:@"Reset Gestalt?"
                         message:@"Puts back original gestalt cache. You will need to respring after this."
                  preferredStyle:UIAlertControllerStyleAlert];

    [alert addAction:[UIAlertAction actionWithTitle:@"Batal" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Reset" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) {
        // matikan toggle dulu, supaya daemon ga nambah key lagi
        CFPreferencesSetAppValue(CFSTR("enableAOD"), kCFBooleanFalse, CFSTR("com.dra.aodenabler"));
        CFPreferencesAppSynchronize(CFSTR("com.dra.aodenabler"));
        notify_post("com.dra.aodenabler/resetMG");
        [self reloadSpecifiers];
    }]];

    [self presentViewController:alert animated:YES completion:nil];
}

@end