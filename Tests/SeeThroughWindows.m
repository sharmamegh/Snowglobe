// GUI integration test. Run the compiled executable inside a logged-in Mac session.
#define main SnowglobeMain
#import "../Source/Snowglobe.m"
#undef main
#import <assert.h>

@interface Card : NSView
@end
@implementation Card
-(void)drawRect:(NSRect)dirty { [NSColor.clearColor setFill]; NSRectFillUsingOperation(dirty,NSCompositingOperationCopy);
    [NSColor.systemBlueColor setFill]; NSRectFill(NSMakeRect(80,20,200,120)); }
@end

static NSWindow *overlay(NSRect frame, BOOL card) {
    NSWindow *w=[[NSWindow alloc] initWithContentRect:frame styleMask:NSWindowStyleMaskBorderless backing:NSBackingStoreBuffered defer:NO];
    w.opaque=NO; w.backgroundColor=NSColor.clearColor; w.hasShadow=NO;
    if(card) w.contentView=[[Card alloc] initWithFrame:NSMakeRect(0,0,NSWidth(frame),NSHeight(frame))];
    [w orderFrontRegardless]; return w;
}
static CGRect serverBounds(NSWindow *w) {
    CGFloat top=NSMaxY(NSScreen.screens.firstObject.frame);
    return CGRectMake(NSMinX(w.frame),top-NSMaxY(w.frame),NSWidth(w.frame),NSHeight(w.frame));
}
int main(void) { @autoreleasepool {
    [NSApplication sharedApplication]; [NSApp setActivationPolicy:NSApplicationActivationPolicyAccessory];
    NSRect screen=NSScreen.mainScreen.visibleFrame;
    NSWindow *withCard=overlay(NSMakeRect(NSMidX(screen)-180,NSMidY(screen)-134,360,268),YES);
    NSWindow *empty=overlay(NSMakeRect(NSMidX(screen)-180,NSMidY(screen)+150,360,120),NO);
    [NSRunLoop.currentRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:.5]];
    CGRect bounds=serverBounds(withCard), body=visibleBody((CGWindowID)withCard.windowNumber,bounds);
    // The card's top edge is 268-140=128 points below the window's top edge.
    assert(!CGRectIsNull(body) && fabs(body.origin.y-bounds.origin.y-128)<=1.5 && fabs(body.origin.x-bounds.origin.x-80)<=1.5 && fabs(body.size.width-200)<=1.5);
    assert(CGRectIsNull(visibleBody((CGWindowID)empty.windowNumber,serverBounds(empty))));
    puts("See-through margins are skipped and a fully transparent window is ignored.");
} }
