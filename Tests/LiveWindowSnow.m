// GUI integration test. Run the compiled executable inside a logged-in Mac session.
#define main SnowglobeMain
#import "../Source/Snowglobe.m"
#undef main

@interface WindowTrial : Controller
@property(strong) NSWindow *frontWindow,*rearWindow;
@property(strong) NSMutableString *trace;
@end
@implementation WindowTrial
-(void)surveySnowWindow:(NSNumber *)wid frame:(NSRect)world display:(NSWindow *)desktop
                  covers:(NSArray *)covers seen:(NSMutableSet *)seen scene:(Scene *)scene {
    if(wid.integerValue==self.frontWindow.windowNumber || wid.integerValue==self.rearWindow.windowNumber)
    {
        [self.trace appendFormat:@"Window %@ actual %@ covers %@\n",wid,NSStringFromRect(world),covers];
        [super surveySnowWindow:wid frame:world display:desktop covers:covers seen:seen scene:scene];
    }
}
-(RimWindow *)rimFor:(NSWindow *)w {
    NSString *key=[NSString stringWithFormat:@"%@/%ld",w.screen.deviceDescription[@"NSScreenNumber"],(long)w.windowNumber];
    return self.snowRims[key];
}
-(NSWindow *)testWindow:(NSRect)frame title:(NSString *)title {
    NSWindow *w=[[NSWindow alloc] initWithContentRect:frame styleMask:NSWindowStyleMaskTitled backing:NSBackingStoreBuffered defer:NO];
    w.title=title; [w setFrame:frame display:NO]; [w orderFrontRegardless]; return w;
}
-(void)applicationDidFinishLaunching:(NSNotification *)n {
    NSRect screen=NSScreen.mainScreen.frame;
    CGFloat x=NSMidX(screen)-230,y=NSMidY(screen)-100;
    self.rearWindow=[self testWindow:NSMakeRect(x,y,430,170) title:@"Snowglobe test • rear"];
    self.frontWindow=[self testWindow:NSMakeRect(x+55,y-15,440,225) title:@"Snowglobe test • front"];
    self.falls=[NSMutableArray array]; self.active=Snow; self.snowRims=[NSMutableDictionary dictionary];
    NSWindow *desktop=[[NSWindow alloc] initWithContentRect:screen styleMask:NSWindowStyleMaskBorderless backing:NSBackingStoreBuffered defer:NO];
    desktop.level=weatherLevel(); desktop.opaque=NO; desktop.backgroundColor=NSColor.clearColor; desktop.ignoresMouseEvents=YES;
    desktop.collectionBehavior=NSWindowCollectionBehaviorStationary|NSWindowCollectionBehaviorIgnoresCycle;
    [desktop.contentView addSubview:[[Scene alloc] initWithFrame:desktop.contentView.bounds]];
    self.panels=[@[desktop] mutableCopy]; [desktop orderFrontRegardless];
    [NSApp activateIgnoringOtherApps:YES];
    [self.rearWindow makeKeyAndOrderFront:nil];
    [self.frontWindow makeKeyAndOrderFront:nil];
    [self.rearWindow orderWindow:NSWindowBelow relativeTo:self.frontWindow.windowNumber];
    [self performSelector:@selector(checkPartial) withObject:nil afterDelay:.6];
}
-(void)checkPartial {
    self.trace=[NSMutableString string];
    [self survey];
    RimWindow *rear=[self rimFor:self.rearWindow],*front=[self rimFor:self.frontWindow];
    SnowStrip *strip=(SnowStrip *)rear.contentView;
    BOOL ok=front.visible && rear.visible && rear.ignoresMouseEvents && front.level>self.frontWindow.level && strip.covers.count>0;
    NSMutableString *result=[NSMutableString stringWithFormat:@"Front and rear strips visible: %d / %d. Rear has %lu exclusion masks.\n",front.visible,rear.visible,(unsigned long)strip.covers.count];
    [result appendFormat:@"Window rectangles %@ / %@. Rim frames %@ / %@. Rear local masks %@.\n",
        NSStringFromRect(self.frontWindow.frame),NSStringFromRect(self.rearWindow.frame),
        NSStringFromRect(front.frame),NSStringFromRect(rear.frame),strip.covers];
    if(ok) {
        for(int i=0;i<120*24;i++) {
            [strip advance:1./24 intensity:1]; [(SnowStrip *)front.contentView advance:1./24 intensity:1];
        }
        [strip display]; [front.contentView display];
        CGFloat left=NSMinX(self.frontWindow.frame)-NSMinX(rear.frame);
        NSBitmapImageRep *rep=[strip bitmapImageRepForCachingDisplayInRect:strip.bounds]; [strip cacheDisplayInRect:strip.bounds toBitmapImageRep:rep];
        NSUInteger exposed=0, covered=0;
        CGFloat scale=rep.pixelsWide/NSWidth(strip.bounds);
        for(NSInteger col=0;col<rep.pixelsWide;col++) for(NSInteger row=0;row<rep.pixelsHigh;row++)
            if([rep colorAtX:col y:row].alphaComponent>.12) {
                if(col<left*scale) exposed++; else if(col>(left+1)*scale) covered++;
            }
        [result appendFormat:@"After 120 simulated seconds, visible snow pixels on rear: %lu. Pixels inside front window: %lu.\n",(unsigned long)exposed,(unsigned long)covered];
        ok=exposed>50 && covered==0;
        [self.frontWindow orderOut:nil];
        [self.rearWindow makeKeyAndOrderFront:nil];
        // Ordering changes reach WindowServer asynchronously.
        [NSRunLoop.currentRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:.4]];
        [self survey];
        ok=ok && [self rimFor:self.rearWindow]==rear && rear.visible && !strip.covers.count && ![self rimFor:self.frontWindow].visible;
        [result appendFormat:@"Same rear bank revealed after front ordered out: %d.\n",ok];
        NSData *settled=[strip.depths copy];
        [self.rearWindow makeKeyAndOrderFront:nil]; [self survey];
        ok=ok && [strip.depths isEqual:settled] && !self.falls.count;
        NSPoint pos=self.rearWindow.frame.origin;
        [self.rearWindow setFrameOrigin:NSMakePoint(pos.x+1,pos.y)];
        [NSRunLoop.currentRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:.11]]; [self survey];
        ok=ok && [strip.depths isEqual:settled] && !self.falls.count;
        [self.rearWindow setFrameOrigin:NSMakePoint(pos.x-64,pos.y)];
        [NSRunLoop.currentRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:.11]]; [self survey];
        SnowFall *cloud=(SnowFall *)self.falls.lastObject.contentView;
        ok=ok && cloud.window.visible && cloud.flakes.length && ![strip.depths isEqual:settled];
        const float *before=settled.bytes,*after=strip.depths.bytes;
        for(NSUInteger i=0;i<settled.length/sizeof(float);i++) if(after[i]<before[i]*.60) ok=NO;
        if(cloud.flakes.length) {
            const LooseFlake *f=cloud.flakes.bytes; CGFloat y=f[0].p.y;
            for(int i=0;i<12;i++) [cloud step:1./24];
            ok=ok && f[0].p.y<y;
        }
        [result appendFormat:@"Focus, gentle movement, partial release and falling trajectory: %d.\n",ok];
    }
    if(!ok) [result appendString:self.trace];
    [result appendString:ok?@"PASS\n":@"FAIL\n"];
    [result writeToFile:[NSTemporaryDirectory() stringByAppendingPathComponent:@"Snowglobe-live-test.txt"] atomically:YES encoding:NSUTF8StringEncoding error:nil];
    [NSApp terminate:nil];
}
@end
int main(void) { @autoreleasepool {
    [NSApplication sharedApplication]; [NSApp setActivationPolicy:NSApplicationActivationPolicyAccessory];
    __attribute__((objc_precise_lifetime)) WindowTrial *delegate=[WindowTrial new]; NSApp.delegate=delegate; [NSApp run];
} }
