// Run on macOS with: clang -fobjc-arc -framework Cocoa -framework QuartzCore
// -framework UniformTypeIdentifiers Tests/WindowSnow.m -o /tmp/window-snow-test
#define main SnowglobeMain
#import "../Source/Snowglobe.m"
#undef main
#import <assert.h>

static CGFloat averageDepth(SnowStrip *strip) {
    const float *h=strip.depths.bytes;
    NSUInteger n=strip.depths.length/sizeof(float); CGFloat sum=0;
    for(NSUInteger i=0;i<n;i++) sum+=h[i];
    return sum/n;
}

static NSUInteger renderedPixels(SnowStrip *view, NSRange columns) {
    size_t w=ceil(NSWidth(view.bounds)), h=ceil(NSHeight(view.bounds));
    CGColorSpaceRef cs=CGColorSpaceCreateDeviceRGB();
    CGContextRef ctx=CGBitmapContextCreate(NULL,w,h,8,w*4,cs,kCGImageAlphaPremultipliedLast|kCGBitmapByteOrder32Big);
    [NSGraphicsContext saveGraphicsState];
    NSGraphicsContext.currentContext=[NSGraphicsContext graphicsContextWithCGContext:ctx flipped:NO];
    [view drawRect:view.bounds]; [NSGraphicsContext restoreGraphicsState];
    unsigned char *rgba=CGBitmapContextGetData(ctx); NSUInteger filled=0;
    for(NSUInteger row=0;row<h;row++) for(NSUInteger x=columns.location;x<NSMaxRange(columns);x++)
        if(rgba[(row*w+x)*4+3]>20) filled++;
    CGContextRelease(ctx); CGColorSpaceRelease(cs); return filled;
}

static SnowStrip *surface(NSRect frame) {
    SnowStrip *s=[[SnowStrip alloc] initWithFrame:NSZeroRect];
    [s setFrameSize:frame.size]; return s;
}

int main(void) { @autoreleasepool {
    NSRect screen=NSMakeRect(0,0,800,600);
    NSRect rear=NSMakeRect(30,50,550,275), front=NSMakeRect(83,18,570,360);
    NSRect backStrip=snowSupport(rear,screen), frontStrip=snowSupport(front,screen);
    assert(NSMinX(backStrip)>=NSMinX(rear)+CornerInset && NSMaxX(backStrip)<=NSMaxX(rear)-CornerInset);
    SnowStrip *back=surface(backStrip), *top=surface(frontStrip);
    assert(![back maskBehind:@[[NSValue valueWithRect:front]] inFrame:backStrip]);
    NSUInteger exposed=NSMinX(front)-NSMinX(backStrip);
    assert(exposed==35);
    NSRange sliver=NSMakeRange(0,exposed);
    NSRange occluded=NSMakeRange(exposed,NSWidth(backStrip)-exposed);
    NSUInteger early=0;
    for(int tick=1;tick<=120*24;tick++) {
        [back advance:1./24 intensity:1]; [top advance:1./24 intensity:1];
        if(tick==10*24) early=renderedPixels(back,sliver);
    }
    NSUInteger late=renderedPixels(back,sliver);
    assert(late>early+50 && renderedPixels(back,occluded)==0);
    assert(renderedPixels(top,NSMakeRange(0,NSWidth(frontStrip)))>800);
    CGFloat before=averageDepth(back);
    assert([back maskBehind:@[[NSValue valueWithRect:screen]] inFrame:backStrip]);
    for(int tick=0;tick<60*24;tick++) [back advance:1./24 intensity:1];
    assert(averageDepth(back)>before);
    assert(renderedPixels(back,NSMakeRange(0,NSWidth(backStrip)))==0);
    [back maskBehind:@[] inFrame:backStrip];
    assert(renderedPixels(back,occluded)>1000);
    NSRect zoom=snowSupport(NSMakeRect(0,0,800,600),screen);
    assert(NSIsEmptyRect(zoom));
    for(int gap=1;gap<=40;gap++) {
        NSRect owner=NSMakeRect(0,0,800,600-gap);
        NSRect air=snowSupportWithDepth(owner,screen,1.65);
        assert(NSMinY(air)==NSMaxY(owner) && NSMaxY(air)<=NSMaxY(screen));
        assert(!NSIntersectsRect(owner,air));
    }
    NSRect deepSupport=snowSupportWithDepth(rear,screen,1.65);
    SnowStrip *deep=surface(deepSupport), *standard=surface(backStrip); deep.deepSnow=YES;
    for(int i=0;i<300;i++) { [deep collect:65 mass:1]; [standard collect:65 mass:1]; }
    assert(averageDepth(deep)>averageDepth(standard)*1.5);
    Season materials[]={Rain,Blossom,Leaf,Star};
    for(NSUInteger i=0;i<4;i++){
        WeatherStrip *weather=[[WeatherStrip alloc] initWithFrame:NSMakeRect(0,0,200,40)];
        weather.material=materials[i]; [weather strikeAt:80 size:3]; [weather advance:.03 intensity:1];
        assert(renderedPixels(weather,NSMakeRange(74,12))>0);
        [weather maskBehind:@[[NSValue valueWithRect:NSMakeRect(70,0,20,40)]] inFrame:weather.bounds];
        assert(renderedPixels(weather,NSMakeRange(74,12))==0);
    }
    NSLog(@"Rear exposed 35 points: %lu snow pixels at 10 seconds, %lu at 120 seconds. Covered pixels: zero. Front, reveal and flush-top checks passed.",early,late);
} }
