// WindowServer reports windows front to back. Use those rectangles only for geometry.
enum { SnowStep=3, SnowRelief=36, CornerInset=9, Shoulder=18, Footroom=4 };

static NSRect snowSupportWithDepth(NSRect owner, NSRect usable, CGFloat scale) {
    CGFloat inset=MIN(CornerInset,NSWidth(owner)*.25);
    CGFloat y=NSMaxY(owner);
    if(y<=NSMinY(usable) || y>NSMaxY(usable)+1 || NSWidth(owner)<=2*inset) return NSZeroRect;
    // At a maximized window there is no air gap below the menu bar. Settle
    // into its top lip, leaving the title and traffic lights clear.
    CGFloat lip=MAX(.5,7-MAX(0,NSMaxY(usable)-y));
    return NSIntersectionRect(usable,NSMakeRect(NSMinX(owner)+inset,y-lip-Footroom,NSWidth(owner)-2*inset,SnowRelief*scale+Footroom));
}

static NSRect snowSupport(NSRect owner, NSRect usable) { return snowSupportWithDepth(owner,usable,1); }

typedef struct {CGFloat x, y, speed, radius, drift; BOOL active;} LandingFlake;
@interface SnowStrip : NSView {
    LandingFlake arriving[64];
    NSUInteger nextFlake;
}
@property(strong) NSMutableData *depths;
@property(copy) NSArray<NSValue *> *covers;
@property NSInteger windSetting;
@property BOOL deepSnow;
@property CGFloat pending, originOnWindow, windPhase, bankSeed;
-(void)collect:(CGFloat)x mass:(CGFloat)mass;
@end

@implementation SnowStrip
-(BOOL)isOpaque { return NO; }
-(void)setFrameSize:(NSSize)size {
    [super setFrameSize:size];
    if(!_depths) _depths=[NSMutableData data];
    _depths.length=(2+(NSUInteger)ceil(MAX(0,size.width)/SnowStep))*sizeof(float);
}
-(BOOL)maskBehind:(NSArray<NSValue *> *)frontWindows inFrame:(NSRect)strip {
    NSMutableArray *mask=[NSMutableArray array]; BOOL covered=NO;
    for(NSValue *v in frontWindows) {
        NSRect overlap=NSIntersectionRect(v.rectValue,strip);
        if(NSIsEmptyRect(overlap)) continue;
        if(NSContainsRect(v.rectValue,strip)) covered=YES;
        [mask addObject:[NSValue valueWithRect:NSOffsetRect(overlap,-NSMinX(strip),-NSMinY(strip))]];
    }
    if(![_covers isEqual:mask]) { self.covers=mask; self.needsDisplay=YES; }
    return covered;
}
-(void)collect:(CGFloat)x mass:(CGFloat)mass {
    if(x<0 || x>=NSWidth(self.bounds)) return;
    float *h=_depths.mutableBytes; NSInteger n=_depths.length/sizeof(float);
    NSInteger center=lround(x/SnowStep);
    // Spread each impact over its neighbours; full columns gradually accept less snow.
    for(NSInteger j=MAX(0,center-4);j<MIN(n,center+5);j++) {
        CGFloat u=(j*SnowStep-x)/15;
        CGFloat kernel=MAX(0,1-u*u);
        CGFloat capacity=(SnowRelief-7+2.5*sin(j*.037+_bankSeed)+1.8*cos(j*.081-_bankSeed))*(_deepSnow?1.65:1);
        h[j]+=mass*kernel*kernel*MAX(0,1-h[j]/capacity);
    }
}
-(CGFloat)baseAt:(CGFloat)x {
    CGFloat edge=MIN(x,NSWidth(self.bounds)-x)+CornerInset;
    CGFloat inward=MAX(0,Shoulder-edge);
    return Footroom-(Shoulder-sqrt(Shoulder*Shoulder-inward*inward));
}
-(CGFloat)heightAt:(CGFloat)x depth:(CGFloat)depth {
    CGFloat taper=MAX(0,MIN(1,MIN(x,NSWidth(self.bounds)-x)/8));
    CGFloat verticalScale=MIN(1,MAX(0,NSHeight(self.bounds)-Footroom)/(SnowRelief*(_deepSnow?1.65:1)));
    return depth*verticalScale*taper*taper*(3-2*taper);
}
-(void)advance:(double)dt intensity:(CGFloat)intensity {
    _windPhase+=dt*.23;
    _pending+=dt*intensity*NSWidth(self.bounds)*.013;
    NSInteger impacts=floor(_pending); _pending-=impacts;
    for(NSInteger i=0;i<impacts;i++) {
        CGFloat x=rand01()*NSWidth(self.bounds);
        // Each window occupies a different depth plane. Foreground windows
        // hide the bank behind them without intercepting its precipitation.
        NSUInteger slot=nextFlake++%64;
        if(arriving[slot].active) [self collect:arriving[slot].x mass:arriving[slot].radius];
        arriving[slot]=(LandingFlake){.x=x,.y=NSHeight(self.bounds),.speed=22+rand01()*24,
            .radius=.55+rand01()*1.1,.drift=_windSetting*16+4*sin(_windPhase)+(rand01()-.5)*7,.active=YES};
        // Move a little loose powder down the local slope, biased by the gust.
        float *depth=_depths.mutableBytes;
        NSInteger n=_depths.length/sizeof(float), j=lround(x/SnowStep);
        if(j>0 && j+1<n) {
            CGFloat wind=sin(_windPhase)*.6+_windSetting*.45;
            NSInteger lower=depth[j-1]+wind<depth[j+1]-wind ? j-1:j+1;
            CGFloat transfer=MIN(depth[j]*.12, MAX(0,depth[j]-depth[lower]-.8)*.28);
            depth[j]-=transfer; depth[lower]+=transfer;
        }
    }
    const float *profile=_depths.bytes; BOOL changed=impacts>0;
    for(int i=0;i<64;i++) {
        LandingFlake *f=&arriving[i]; if(!f->active) continue;
        changed=YES; f->y-=f->speed*dt; f->x+=f->drift*dt;
        if(f->x<0 || f->x>=NSWidth(self.bounds)) {f->active=NO; continue;}
        CGFloat surface=[self baseAt:f->x]+[self heightAt:f->x depth:profile[lround(f->x/SnowStep)]];
        if(f->y<=surface) { [self collect:f->x mass:f->radius]; f->active=NO; }
    }
    if(changed && self.window.visible) self.needsDisplay=YES;
}
-(void)clipFrontWindows {
    CGContextRef cg=NSGraphicsContext.currentContext.CGContext;
    for(NSValue *v in _covers) {
        CGContextBeginPath(cg); CGContextAddRect(cg,self.bounds);
        CGContextAddRect(cg,NSIntersectionRect(self.bounds,v.rectValue)); CGContextEOClip(cg);
    }
}
-(void)drawRect:(NSRect)dirty {
    [NSColor.clearColor setFill]; NSRectFillUsingOperation(dirty,NSCompositingOperationCopy);
    const float *h=_depths.bytes; NSUInteger n=_depths.length/sizeof(float);
    CGFloat w=NSWidth(self.bounds);
    if(n<2 || w<1) return;
    [NSGraphicsContext saveGraphicsState];
    [self clipFrontWindows];
    NSBezierPath *bank=[NSBezierPath bezierPath];
    NSPoint previous=NSMakePoint(0,[self baseAt:0]); [bank moveToPoint:previous];
    for(NSUInteger j=0;j<n;j++) {
        CGFloat x=MIN(w,j*SnowStep);
        NSPoint pt=NSMakePoint(x,[self baseAt:x]+[self heightAt:x depth:h[j]]);
        NSPoint mid=NSMakePoint((previous.x+x)*.5,(previous.y+pt.y)*.5);
        [bank curveToPoint:mid controlPoint1:previous controlPoint2:previous];
        previous=pt;
        if(x>=w) break;
    }
    [bank lineToPoint:NSMakePoint(w,[self baseAt:w])];
    for(CGFloat x=w;x>MAX(0,w-Shoulder);x-=1) [bank lineToPoint:NSMakePoint(x,[self baseAt:x])];
    for(CGFloat x=MIN(Shoulder,w);x>=0;x-=1) [bank lineToPoint:NSMakePoint(x,[self baseAt:x])];
    [bank closePath];
    [NSGraphicsContext saveGraphicsState];
    [bank addClip];
    static NSGradient *snow;
    if(!snow) snow=[[NSGradient alloc] initWithColors:@[rgb(0xadbecb,.97),rgb(0xe1eaf0,.99),rgb(0xf9fcff,.99)]];
    [snow drawInRect:NSMakeRect(0,0,w,MAX(2,NSMaxY(bank.bounds))) angle:90];
    [NSGraphicsContext restoreGraphicsState];
    for(int i=0;i<64;i++) {
        LandingFlake f=arriving[i]; if(!f.active) continue;
        CGFloat opacity=.65*MIN(1,MAX(0,NSHeight(self.bounds)-f.y)/9);
        oval(NSMakeRect(f.x-f.radius/2,f.y,f.radius,f.radius*.85),rgb(0xf6faff,opacity));
    }
    [NSGraphicsContext restoreGraphicsState];
}
@end

@interface RimWindow : NSPanel
@property NSRect ownerFrame;
@property double lastSeen;
@property NSPoint lastVelocity;
@end
@implementation RimWindow
-(BOOL)canBecomeKeyWindow { return NO; }
-(BOOL)canBecomeMainWindow { return NO; }
-(NSRect)constrainFrameRect:(NSRect)frame toScreen:(NSScreen *)screen { return frame; }
@end

// A short-lived click-through panel keeps released snow in screen coordinates
// while the supporting window continues moving underneath it.
typedef struct { NSPoint p,v; CGFloat radius,life; } LooseFlake;
@interface SnowFall : NSView
@property(strong) NSMutableData *flakes;
@end
@implementation SnowFall
-(BOOL)isOpaque { return NO; }
-(BOOL)step:(CGFloat)dt {
    BOOL alive=NO; LooseFlake *f=self.flakes.mutableBytes;
    for(NSUInteger i=0;i<self.flakes.length/sizeof(*f);i++) {
        if((f[i].life-=dt)<=0) continue;
        f[i].v.y-=185*dt; f[i].v.x*=exp(-1.4*dt);
        f[i].p.x+=f[i].v.x*dt; f[i].p.y+=f[i].v.y*dt; alive=YES;
    }
    self.needsDisplay=YES; return alive;
}
-(void)drawRect:(NSRect)dirty {
    [NSColor.clearColor setFill]; NSRectFillUsingOperation(dirty,NSCompositingOperationCopy);
    const LooseFlake *f=self.flakes.bytes;
    for(NSUInteger i=0;i<self.flakes.length/sizeof(*f);i++) if(f[i].life>0)
        oval(NSMakeRect(f[i].p.x,f[i].p.y,f[i].radius*2,f[i].radius*1.7),rgb(0xeef6fc,MIN(.96,f[i].life*3)));
}
@end
