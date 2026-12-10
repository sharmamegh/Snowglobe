#define main SnowglobeMain
#import "../Source/Snowglobe.m"
#undef main
#import <assert.h>

@interface TrialDefaults : Controller
@property(strong) NSUserDefaults *settings;
@end
@implementation TrialDefaults
-(NSUserDefaults *)prefs {return _settings;}
@end
int main(int argc,const char **argv) { @autoreleasepool {
    assert(argc==2);
    TrialDefaults *c=[TrialDefaults new];
    NSString *suite=[@"org.snowglobe.test." stringByAppendingString:NSUUID.UUID.UUIDString];
    c.settings=[[NSUserDefaults alloc] initWithSuiteName:suite]; c.paused=YES;
    c.snowRims=[NSMutableDictionary dictionary];
    NSMutableDictionary *initialRims=c.snowRims;
    Scene *scene=[[Scene alloc] initWithFrame:NSMakeRect(0,0,900,600)];
    [scene reset];
    NSInteger originalCount=scene.count;
    NSSlider *density=[NSSlider sliderWithValue:1.5 minValue:.6 maxValue:1.8 target:nil action:nil];
    [c intensityChanged:density];
    scene.intensity=density.doubleValue;
    assert(scene.count>originalCount && c.snowRims==initialRims);
    [c scenery:nil]; assert(c.snowRims==initialRims);
    NSMenuItem *choice=[NSMenuItem new]; choice.tag=Leaf; [c choose:choice];
    [c toggleShuffle:nil]; assert(c.selected==Leaf);
    [c.settings setDouble:0 forKey:@"NextSceneChange"]; Season next=c.selected; assert(next!=Leaf && c.selected==next);
    [c autoSeason:nil]; assert(![c.settings boolForKey:@"ShuffleScenes"]);
    [c choose:choice]; assert(![c.settings boolForKey:AutoKey]);
    NSMenuItem *display=[NSMenuItem new]; display.representedObject=@"trial-screen";
    [c toggleDisplay:display]; assert([[c.settings arrayForKey:@"DisabledScreens"] containsObject:@"trial-screen"]);
    [c toggleDisplay:display]; assert(![c.settings arrayForKey:@"DisabledScreens"].count);
    [c toggleAccumulation:nil]; assert([c.settings boolForKey:@"ClearWindows"]);
    [c toggleShedding:nil]; assert([c.settings boolForKey:@"HoldSnow"]);
    NSMenuItem *app=[NSMenuItem new]; app.representedObject=@"com.example.overlay";
    [c toggleWeatherFree:app]; assert([[c.settings arrayForKey:WeatherFreeKey] containsObject:@"com.example.overlay"]);
    [c toggleWeatherFree:app]; assert(![c.settings arrayForKey:WeatherFreeKey].count);
    choice.tag=-2; [c changeWind:choice]; assert([c.settings integerForKey:@"WindSetting"]==-2);
    assert([c application:NSApp openFile:[NSString stringWithUTF8String:argv[1]]]);
    assert(c.selected==Leaf && c.cardSeason==Snow);
    [c applyCardScene:nil]; assert(c.selected==Snow && [c.settings integerForKey:@"WindSetting"]==-2);
    [c.settings removePersistentDomainForName:suite];
    puts("Controls, shuffle timing, display selection, legacy postcard preview and apply passed.");
} }
