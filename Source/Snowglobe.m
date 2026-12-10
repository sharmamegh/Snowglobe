#import <Cocoa/Cocoa.h>
#import <QuartzCore/QuartzCore.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

typedef NS_ENUM(NSInteger, Season) { Snow, Blossom, Rain, Firefly, Leaf, Star };
static NSArray *names(void) {
    return @[@"Christmas village", @"Cherry blossom", @"Monsoon", @"Firefly meadow", @"Autumn leaves", @"Meteor shower"];
}
static Season calendarSeason(void) {
    NSInteger month = [NSCalendar.currentCalendar component:NSCalendarUnitMonth fromDate:NSDate.date];
    const Season year[] = {Snow, Star, Blossom, Blossom, Firefly, Rain, Rain, Firefly, Leaf, Leaf, Star, Snow};
    return year[month-1];
}
static CGFloat rand01(void) { return arc4random_uniform(10000)/10000.; }
static NSColor *rgb(int hex, CGFloat alpha) {
    return [NSColor colorWithSRGBRed:((hex>>16)&255)/255. green:((hex>>8)&255)/255. blue:(hex&255)/255. alpha:alpha];
}
static void oval(NSRect r, NSColor *c) { [c setFill]; [[NSBezierPath bezierPathWithOvalInRect:r] fill]; }
static void rect(NSRect r, int c) { [rgb(c,1) setFill]; NSRectFill(r); }
static void triangle(CGFloat x,CGFloat y,CGFloat w,CGFloat h,int color) {
    NSBezierPath *p=[NSBezierPath bezierPath]; [p moveToPoint:NSMakePoint(x-w/2,y)];
    [p lineToPoint:NSMakePoint(x,y+h)]; [p lineToPoint:NSMakePoint(x+w/2,y)]; [p closePath]; [rgb(color,1) setFill]; [p fill];
}
static void line(NSPoint a, NSPoint b, CGFloat width, NSColor *color) {
    [color setStroke]; NSBezierPath *p=[NSBezierPath bezierPath]; [p moveToPoint:a]; [p lineToPoint:b]; p.lineWidth=width; [p stroke];
}
static NSInteger weatherLevel(void) {
    return CGWindowLevelForKey(kCGDesktopWindowLevelKey) + 1;
}
static NSImage *illustration(NSString *filename) {
    static NSMutableDictionary *images;
    if(!images) images=[NSMutableDictionary dictionary];
    NSImage *image=images[filename];
    if(!image) {
        NSString *path=[[NSBundle.mainBundle.resourcePath stringByAppendingPathComponent:@"Artwork"] stringByAppendingPathComponent:filename];
        image=[[NSImage alloc] initWithContentsOfFile:path];
        if(image) images[filename]=image;
    }
    return image;
}
static NSImage *sceneArt(Season season) {
    // Only the selected full-size scene needs to survive between draws.
    static NSImage *current;
    static Season currentSeason;
    if (!current || currentSeason != season) {
        NSString *name=[NSString stringWithFormat:@"Artwork/scene-%ld.jpg",(long)season];
        current=[[NSImage alloc] initWithContentsOfFile:[NSBundle.mainBundle.resourcePath stringByAppendingPathComponent:name]];
        currentSeason=season;
    }
    return current;
}
static NSImage *thumbnail(Season season) {
    return illustration([NSString stringWithFormat:@"thumb-%ld.jpg",(long)season]);
}
static void drawLandscape(NSRect rect, NSImage *image) {
    if(!image) return;
    NSSize size=image.size;
    CGFloat scale=MAX(rect.size.width/size.width,rect.size.height/size.height);
    NSRect crop=NSMakeRect((size.width-rect.size.width/scale)/2,(size.height-rect.size.height/scale)/2,rect.size.width/scale,rect.size.height/scale);
    [image drawInRect:rect fromRect:crop operation:NSCompositingOperationSourceOver fraction:1 respectFlipped:YES hints:@{NSImageHintInterpolation:@(NSImageInterpolationHigh)}];
}
typedef struct { CGFloat x,y,r,speed,phase; } Particle;
static BOOL landsOnSurfaces(Season s) { return s==Snow || s==Blossom || s==Leaf || s==Rain; }
@interface Ledge : NSObject
@property NSRect frame;
@property NSInteger owner;
@end
@implementation Ledge
@end
static Ledge *ledge(NSRect frame, NSInteger owner) {
    Ledge *e=[Ledge new]; e.frame=frame; e.owner=owner; return e;
}
typedef struct {
    NSPoint point,velocity;
    NSInteger owner;
    CGFloat size, tilt, age, lifetime;
    BOOL loose;
} Deposit;
enum { DepositLimit=640 };
@interface Scene : NSView {
    Particle particles[360];
    Deposit deposits[DepositLimit];
    NSUInteger nextDeposit;
    NSPoint lastPointer;
    CGFloat stillTime;
}
@property Season season;
@property NSInteger windSetting;
@property CGFloat floorY, leftInset, rightInset, artScale;
@property(nonatomic) CGFloat intensity;
@property NSInteger count;
@property double clock;
@property(strong) NSDictionary<NSNumber *,NSValue *> *windowFrames;
@property BOOL scenery;
@property BOOL backdrop;
@property(copy) NSArray<Ledge *> *ledges;
-(void)updateLedges:(NSArray<Ledge *> *)edges frames:(NSDictionary *)frames;
-(void)reset;
-(void)advance:(double)dt;
@end
@implementation Scene
-(BOOL)isOpaque { return NO; }
-(void)reset {
    memset(deposits,0,sizeof deposits); nextDeposit=0;
    if(!_intensity) _intensity=1;
    _count=0;
    self.intensity=_intensity;
}
-(void)setIntensity:(CGFloat)intensity {
    _intensity=intensity;
    NSInteger previousCount=_count;
    _count=MAX(32,MIN(360,self.bounds.size.width*self.bounds.size.height/6000*_intensity));
    for(NSInteger i=previousCount;i<_count;i++) {
        CGFloat distance=rand01();
        particles[i]=(Particle){rand01()*self.bounds.size.width, rand01()*self.bounds.size.height,
            1.25+4.1*distance, .48+distance, 2*M_PI*rand01()};
    }
    self.needsDisplay=YES;
}
-(void)updateLedges:(NSArray<Ledge *> *)edges frames:(NSDictionary *)frames {
    for(int i=0;i<DepositLimit;i++) {
        Deposit *d=&deposits[i];
        if(!d->lifetime || d->loose) continue;
        NSRect old=[_windowFrames[@(d->owner)] rectValue], now=[frames[@(d->owner)] rectValue];
        CGFloat dx=NSMinX(now)-NSMinX(old), dy=NSMaxY(now)-NSMaxY(old);
        if(d->owner && frames[@(d->owner)] && hypot(dx,dy)>2) {
            d->loose=YES; d->age=0; d->lifetime=.6+rand01()*.7;
            d->velocity=NSMakePoint(MAX(-140,MIN(140,dx))+(rand01()-.5)*24,12+rand01()*25+MAX(-18,MIN(45,dy)));
            continue;
        }
        BOOL supported=NO;
        for(Ledge *e in edges) if(e.owner==d->owner && fabs(NSMinY(e.frame)-d->point.y)<.1 &&
            d->point.x>=NSMinX(e.frame) && d->point.x<=NSMaxX(e.frame)) { supported=YES; break; }
        if(!supported) d->lifetime=0;
    }
    self.windowFrames=frames; self.ledges=edges;
}
-(void)shedAt:(NSPoint)point delta:(NSPoint)delta size:(CGFloat)size {
    deposits[nextDeposit++%DepositLimit]=(Deposit){.point=point,.size=MIN(3,.8+size*.2),
        .velocity=NSMakePoint(MAX(-140,MIN(140,delta.x*2))+(rand01()-.5)*28,12+rand01()*28),
        .tilt=rand01(),.loose=YES,.lifetime=.8+rand01()*.5};
}
-(void)land:(Particle)p at:(NSPoint)point owner:(NSInteger)owner {
    CGFloat size=(_season==Snow?.65:_season==Rain?.45:1)*p.r;
    if(_season==Snow || _season==Rain) {
        for(int i=0;i<DepositLimit;i++) {
            Deposit *d=&deposits[i];
            if(!d->lifetime || d->loose || d->owner!=owner || d->point.y!=point.y ||
                fabs(d->point.x-point.x)>d->size*.85) continue;
            d->size=MIN(_season==Rain?4:9,hypot(d->size,size)); d->age=0;
            if(_season==Rain && d->size>=3) {
                d->loose=YES; d->velocity=NSMakePoint(d->tilt*4,-12); d->lifetime=.65;
            }
            return;
        }
    }
    deposits[nextDeposit++%DepositLimit]=(Deposit){.point=point,.owner=owner,.size=size,
        .tilt=sin(p.phase),.lifetime=_season==Rain?1+rand01()*2:18+rand01()*30};
}
-(void)advance:(double)dt {
    _clock+=dt; CGFloat w=self.bounds.size.width,h=self.bounds.size.height;
    NSPoint pointer=NSMakePoint(-10000,-10000);
    if(self.window && (_season==Firefly || _season==Leaf)) {
        pointer=[self convertPoint:[self.window convertPointFromScreen:NSEvent.mouseLocation] fromView:nil];
        if(!NSPointInRect(pointer,self.bounds)) pointer=NSMakePoint(-10000,-10000);
    }
    CGFloat brush=hypot(pointer.x-lastPointer.x,pointer.y-lastPointer.y);
    stillTime=brush>2?0:stillTime+dt; lastPointer=pointer;
    for(int i=0;i<DepositLimit;i++) {
        Deposit *d=&deposits[i]; if(!d->lifetime) continue;
        d->age+=dt;
        if(d->age>=d->lifetime) { d->lifetime=0; continue; }
        if(_season==Leaf && !d->loose && brush>2 && brush<160 && NSPointInRect(pointer,self.bounds)) {
            CGFloat dx=d->point.x-pointer.x, dy=d->point.y-pointer.y;
            if(hypot(dx,dy)<28) {
                d->loose=YES; d->age=0; d->lifetime=1+rand01()*.5;
                d->velocity=NSMakePoint(dx*2+_windSetting*20,30+MIN(brush,30));
            }
        }
        if(d->loose) {
            d->velocity.y-=dt*(_season==Rain?280:78);
            d->point.y+=dt*d->velocity.y;
            d->point.x+=dt*(d->velocity.x+sin(_clock*4+d->tilt)*9);
        }
    }
    for(int i=0;i<_count;i++) {
        Particle *p=&particles[i]; CGFloat old=p->y,oldX=p->x;
        CGFloat flutter=sin(_clock*(.8+p->speed*.4)+p->phase);
        CGFloat wind=sin(_clock*.23)*13+sin(_clock*.51+p->y/170)*7+_windSetting*32;
        switch (_season) {
            case Snow: p->y-=dt*34*p->speed; p->x+=dt*(wind+8+flutter*15)*p->speed; break;
            case Blossom: p->y-=dt*(21+7*flutter)*p->speed; p->x+=dt*(wind+flutter*35+10); break;
            case Leaf: p->y-=dt*(32+17*cos(p->phase+_clock*1.5))*p->speed; p->x+=dt*(wind+flutter*53); break;
            case Rain: p->y-=dt*325*p->speed; p->x+=dt*(-50+_windSetting*36)*p->speed; break;
            case Firefly: p->y+=dt*(sin(_clock*.71+p->phase)*11+sin(p->x*.01)*3);
                p->x+=dt*(cos(_clock*.47+p->phase)*16+sin(p->y*.013)*7); break;
            case Star: break; // Meteors have separate timed flights and static stars.
        }
        if(_season==Firefly || _season==Leaf) {
            CGFloat dx=pointer.x-p->x,dy=pointer.y-p->y,distance=hypot(dx,dy);
            if(_season==Firefly && stillTime>1.2 && distance<115) {
                p->x+=(dx-22*cos(p->phase+_clock*.42))*dt*.65;
                p->y+=(dy-15*sin(p->phase+_clock*.52))*dt*.65;
            } else if(_season==Leaf && brush>2 && distance>1 && distance<66) {
                CGFloat kick=MIN(brush,30)*(1-distance/66);
                p->x-=kick*dx/distance; p->y-=kick*dy/distance;
            }
        }
        if(landsOnSurfaces(_season) && p->y<old) {
            Ledge *first=nil; CGFloat hitX=0;
            for(Ledge *e in _ledges) {
                NSRect edge=e.frame; CGFloat y=NSMinY(edge);
                if(old<y || p->y>=y || (first && y<=NSMinY(first.frame))) continue;
                CGFloat x=oldX+(p->x-oldX)*(old-y)/(old-p->y);
                if(x>=NSMinX(edge) && x<=NSMaxX(edge)) { first=e; hitX=x; }
            }
            if(first) {
                [self land:*p at:NSMakePoint(hitX,NSMinY(first.frame)) owner:first.owner];
                p->y=h+3; p->x=rand01()*w;
            }
        }
        if(p->y < -8 || p->y>h+9) { p->y=(_season==Firefly?rand01()*h:h+4); p->x=rand01()*w; }
        if(p->x < -8) p->x=w+3; if(p->x>w+8) p->x=-3;
    }
    self.needsDisplay=YES;
}
-(void)drawVillage {
    [NSGraphicsContext saveGraphicsState];
    NSAffineTransform *transform=[NSAffineTransform transform];
    [transform translateXBy:MAX(10,_leftInset+10) yBy:_floorY+8]; CGFloat scale=_artScale?:1.55;
    [transform scaleBy:scale]; [transform concat];
    NSImage *village=illustration(@"village.png"), *train=illustration(@"train.png");
    NSGraphicsContext.currentContext.imageInterpolation=NSImageInterpolationHigh;
    CGFloat span=(self.bounds.size.width-_leftInset-_rightInset)/scale;
    CGFloat villageWidth=MIN(330,span*.55);
    [village drawInRect:NSMakeRect(0,2,villageWidth,villageWidth*village.size.height/village.size.width) fromRect:NSZeroRect operation:NSCompositingOperationSourceOver fraction:1];
    CGFloat trainWidth=MIN(190,span*.30);
    CGFloat journey=span+trainWidth;
    CGFloat x=fmod(_clock*23+trainWidth+span*.32,journey+120)-trainWidth;
    // Slowly rising exhaust trails the engine while the wheels follow the desktop edge.
    for(int puff=0;puff<6;puff++) {
        CGFloat age=fmod(_clock*.65+puff/6.,1),diameter=2+8*age;
        oval(NSMakeRect(x+trainWidth*.83-age*22,trainWidth*.28+age*23,diameter,diameter),rgb(0xd2d6d7,.17*(1-age)));
    }
    [train drawInRect:NSMakeRect(x,0,trainWidth,trainWidth*train.size.height/train.size.width) fromRect:NSZeroRect operation:NSCompositingOperationSourceOver fraction:1];
    [NSGraphicsContext restoreGraphicsState];
}
-(void)drawRect:(NSRect)dirty {
    [[NSColor clearColor] setFill]; NSRectFillUsingOperation(dirty,NSCompositingOperationCopy);
    if(_season==Snow && _scenery) [self drawVillage];
    for(int i=0;i<DepositLimit;i++) {
        Deposit d=deposits[i]; if(!d.lifetime) continue;
        CGFloat x=d.point.x,y=d.point.y,r=d.size, fade=MIN(1,(d.lifetime-d.age)*2);
        if(_season==Snow) {
            if(d.loose) r=MIN(r,2);
            CGFloat h=r*(.48+.12*d.tilt);
            NSBezierPath *cap=[NSBezierPath bezierPath];
            [cap moveToPoint:NSMakePoint(x-r*1.65,y)];
            [cap curveToPoint:NSMakePoint(x+r*.27*d.tilt,y+h) controlPoint1:NSMakePoint(x-r*.9,y+h*.18) controlPoint2:NSMakePoint(x-r*.5,y+h*1.12)];
            [cap curveToPoint:NSMakePoint(x+r*1.6,y) controlPoint1:NSMakePoint(x+r*.8,y+h) controlPoint2:NSMakePoint(x+r,y+h*.2)];
            [cap closePath]; [rgb(0xe2edf5,fade*.87) setFill]; [cap fill];
        } else if(_season==Rain) {
            CGFloat spread=MIN(1,d.age*6);
            oval(NSMakeRect(x-r*(1+spread),y-.3,2*r*(1+spread),MAX(.7,r*(1-.5*spread))),rgb(0xb3d7df,.48*fade));
            if(d.age<.18) {
                CGFloat t=d.age/.18;
                for(int side=-1;side<=1;side+=2) oval(NSMakeRect(x+side*r*(1+t*2),y+r*3*sin(t*M_PI),1,1),rgb(0xe3f7ff,(1-t)*.7));
            }
        } else {
            BOOL pink=_season==Blossom;
            NSBezierPath *blade=[NSBezierPath bezierPath]; CGFloat tip=y+r*(.45+.3*d.tilt);
            [blade moveToPoint:NSMakePoint(x-r*1.2,y)];
            [blade curveToPoint:NSMakePoint(x+r,tip) controlPoint1:NSMakePoint(x-r*.7,y+r) controlPoint2:NSMakePoint(x+r*.4,tip+r*.5)];
            [blade curveToPoint:NSMakePoint(x-r*1.2,y) controlPoint1:NSMakePoint(x+r*.2,y) controlPoint2:NSMakePoint(x-r*.6,y-.25)];
            [rgb(pink?(d.tilt>0?0xf3b8c8:0xe79aaa):(d.tilt>0?0xc78136:0xaa592d),fade*.92) setFill]; [blade fill];
        }
    }
    for(int i=0;i<_count;i++) {
        Particle p=particles[i]; CGFloat x=p.x,y=p.y,r=p.r;
        switch (_season) {
            case Snow:
                // Near flakes have a soft halo; distant flakes resolve as fine specks.
                if(i%7==0) oval(NSMakeRect(x-r*.4,y-r*.4,r*1.8,r*1.8),rgb(0xe7eff8,.16));
                oval(NSMakeRect(x,y,r,r),rgb(0xf5fbff,.48+.22*p.speed/1.5));
                break;
            case Rain: {
                line(NSMakePoint(x,y),NSMakePoint(x+(2-_windSetting*1.44)*p.speed,y+13*p.speed),.55+.55*p.speed,rgb(0xb8d9e7,.48));
                break;
            }
            case Star: {
                CGFloat twinkle=.4+.27*sin(_clock*.65+p.phase);
                oval(NSMakeRect(x,y,r*.41,r*.41),rgb(0xffefcc,twinkle));
                if(i>=MAX(2,_count/50)) break;
                double cycle=6+p.phase, fraction=fmod(_clock+cycle*(i+.3)/MAX(2,_count/50),cycle);
                if(fraction>1) break;
                CGFloat headX=x-fraction*185,headY=y-fraction*105,alpha=sin(M_PI*fraction);
                for(int j=0;j<7;j++) line(NSMakePoint(headX+j*6,headY+j*3.4),NSMakePoint(headX+(j+1)*6,headY+(j+1)*3.4),1.6-j*.16,rgb(0xffeac7,alpha*(1-j/7.)));
                oval(NSMakeRect(headX-1,headY-1,2.8,2.8),rgb(0xfffcdd,alpha)); break;
            }
            case Firefly: {
                CGFloat glow=.5+.45*sin(_clock*1.3+p.phase);
                for(int halo=3;halo>=1;halo--){CGFloat d=halo*r*1.65;
                    oval(NSMakeRect(x-d/2,y-d/2,d,d),rgb(0xe1e877,glow*.04));} oval(NSMakeRect(x-1.5,y-1.5,3,3),rgb(0xffed95,glow)); break;
            }
            case Blossom: case Leaf: {
                [NSGraphicsContext saveGraphicsState]; NSAffineTransform *t=[NSAffineTransform transform];
                [t translateXBy:x yBy:y]; [t rotateByDegrees:40*sin(_clock+p.phase)+p.phase*50]; [t concat];
                BOOL pink=_season==Blossom;
                NSBezierPath *blade=[NSBezierPath bezierPath]; CGFloat fold=.38+.62*fabs(sin(_clock*.95+p.phase));
                [blade moveToPoint:NSMakePoint(-r*1.2,0)];
                [blade curveToPoint:NSMakePoint(r*1.5,0) controlPoint1:NSMakePoint(-r*.9,r*fold*1.8) controlPoint2:NSMakePoint(r,r*fold)];
                [blade curveToPoint:NSMakePoint(-r*1.2,0) controlPoint1:NSMakePoint(r*1.1,-r*fold) controlPoint2:NSMakePoint(-r*.5,-r*fold)];
                [rgb(pink?(i%2?0xffc7d9:0xec99ad):(i%2?0xe5a34a:0xbc623d),.92) setFill]; [blade fill];
                line(NSMakePoint(-r*1.2,0),NSMakePoint(r*.94,r*.09),.55,rgb(pink?0xf9e3de:0x794b30,.75));
                [NSGraphicsContext restoreGraphicsState]; break;
            }
        }
    }
}
@end
#include "Gallery.inc"
#include "WindowSnow.inc"
#include "WindowWeather.inc"
static NSString *displayKey(NSScreen *screen) {
    NSNumber *number=screen.deviceDescription[@"NSScreenNumber"];
    CFUUIDRef uuid=CGDisplayCreateUUIDFromDisplayID(number.unsignedIntValue);
    if(!uuid) return number.stringValue;
    NSString *key=CFBridgingRelease(CFUUIDCreateString(NULL,uuid)); CFRelease(uuid); return key;
}
static NSString *const ThemeKey=@"SnowglobeTheme";
static NSString *const AutoKey=@"FollowCalendar";
static NSString *const HideKey=@"HideVillage";
static NSString *const GiftType=@"org.snowglobe.card";
static NSString *const WeatherFreeKey=@"WeatherFreeApps";
static NSString *const VisibleEdgesKey=@"CheckVisibleEdges";
// The opaque part of a window's top 320 points, in WindowServer coordinates.
// Returns CGRectNull when that region is see-through, and the bounds when pixels are unavailable.
static CGRect visibleBody(CGWindowID wid, CGRect bounds) {
    CGRect strip=CGRectMake(bounds.origin.x,bounds.origin.y,bounds.size.width,MIN(bounds.size.height,320));
    CGImageRef image=CGWindowListCreateImage(strip,kCGWindowListOptionIncludingWindow,wid,kCGWindowImageBoundsIgnoreFraming|kCGWindowImageNominalResolution);
    if(!image) return bounds;
    size_t w=CGImageGetWidth(image),h=CGImageGetHeight(image);
    if(!w || !h) { CGImageRelease(image); return bounds; }
    CGColorSpaceRef cs=CGColorSpaceCreateDeviceRGB();
    CGContextRef ctx=CGBitmapContextCreate(NULL,w,h,8,w*4,cs,kCGImageAlphaPremultipliedLast|kCGBitmapByteOrder32Big);
    CGContextDrawImage(ctx,CGRectMake(0,0,w,h),image); CGImageRelease(image); CGColorSpaceRelease(cs);
    const unsigned char *px=CGBitmapContextGetData(ctx); CGFloat scale=w/strip.size.width; CGRect body=CGRectNull;
    for(size_t row=0;row<h;row++) {
        size_t opaque=0,left=w,right=0;
        for(size_t x=0;x<w;x++) if(px[(row*w+x)*4+3]>200) { opaque++; left=MIN(left,x); right=x; }
        // A real top edge is a mostly solid run, not scattered glyphs or a lone control.
        if(opaque>=40*scale && opaque*10>=(right-left+1)*8) {
            body=CGRectMake(bounds.origin.x+left/scale,bounds.origin.y+row/scale,(right-left+1)/scale,bounds.size.height-row/scale);
            break;
        }
    }
    CGContextRelease(ctx); return body;
}
@interface Controller : NSObject <NSApplicationDelegate,NSMenuDelegate>
@property(strong) NSWindow *studio;
@property(strong) Art *hero;
@property(strong) NSTextField *sceneTitle;
@property(strong) NSMutableArray<Tile *> *tiles;
@property(strong) NSButton *calendar,*village,*pauseButton,*artSwitch;
@property(strong) NSSlider *density;
@property(strong) NSTextField *playbackStatus;
@property(strong) NSStatusItem *status;
@property(strong) NSMutableArray<NSWindow *> *panels;
@property(strong) NSMutableDictionary<NSString *, RimWindow *> *snowRims;
@property(strong) NSMutableArray<RimWindow *> *falls;
@property(strong) NSMutableDictionary<NSNumber *,NSArray<NSValue *> *> *bodies;
@property(strong) NSTimer *timer;
@property double previous,nextSurvey,lastSurvey;
@property BOOL paused,asleep;
@property Season active;
@property(copy) NSString *pendingNote;
@property BOOL validPendingCard;
@property Season cardSeason;
@property(copy) NSDictionary *cardWeather;
@property(strong) NSWindow *postcardWindow;
-(void)choose:(id)sender;
@end
@implementation Controller
#include "Studio.inc"
-(void)applicationWillFinishLaunching:(NSNotification *)notification {
    NSMenu *bar=[[NSMenu alloc] initWithTitle:@""];
    NSMenu *application=[[NSMenu alloc] initWithTitle:@"Snowglobe"];
    [bar addItem:[NSMenuItem new]];
    bar.itemArray.firstObject.submenu=application;
    [application addItemWithTitle:@"About Snowglobe" action:@selector(orderFrontStandardAboutPanel:) keyEquivalent:@""];
    [application addItem:NSMenuItem.separatorItem];
    [application addItemWithTitle:@"Hide Snowglobe" action:@selector(hide:) keyEquivalent:@"h"];
    [application addItemWithTitle:@"Quit Snowglobe" action:@selector(terminate:) keyEquivalent:@"q"];
    NSMenu *controls=[[NSMenu alloc] initWithTitle:@"Desktop"];
    [bar addItemWithTitle:@"Desktop" action:nil keyEquivalent:@""].submenu=controls;
    controls.delegate=self;
    NSMenu *window=[[NSMenu alloc] initWithTitle:@"Window"];
    [bar addItemWithTitle:@"Window" action:nil keyEquivalent:@""].submenu=window;
    [self add:window title:@"Show Gallery" action:@selector(showStudio:)];
    [window addItemWithTitle:@"Minimize" action:@selector(performMiniaturize:) keyEquivalent:@"m"];
    [window addItemWithTitle:@"Close Window" action:@selector(performClose:) keyEquivalent:@"w"];
    NSApp.mainMenu=bar;
    NSApp.windowsMenu=window;
}
-(void)applicationDidFinishLaunching:(NSNotification *)n {
    self.status=[NSStatusBar.systemStatusBar statusItemWithLength:NSSquareStatusItemLength];
    self.status.button.image=[NSImage imageWithSystemSymbolName:@"snowflake" accessibilityDescription:@"Snowglobe"];
    if (!self.status.button.image) self.status.button.title=@"❄";
    [self.status.button setAccessibilityLabel:@"Snowglobe menu"];
    self.status.button.toolTip=@"Snowglobe";
    NSMenu *menu=[[NSMenu alloc] initWithTitle:@"Snowglobe"]; menu.delegate=self; self.status.menu=menu; self.status.button.image.template=YES;
    [self.prefs registerDefaults:@{@"IllustratedDesktop":@YES}];
    _paused=[self.prefs boolForKey:@"DesktopPaused"]; [self rebuild]; [self schedule]; [self showStudio:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(displayChanged:) name:NSApplicationDidChangeScreenParametersNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(powerModeChanged:) name:NSProcessInfoPowerStateDidChangeNotification object:nil];
    NSNotificationCenter *ws=NSWorkspace.sharedWorkspace.notificationCenter;
    [ws addObserver:self selector:@selector(sleep:) name:NSWorkspaceScreensDidSleepNotification object:nil];
    [ws addObserver:self selector:@selector(wake:) name:NSWorkspaceScreensDidWakeNotification object:nil];
    if(self.pendingNote) { if(_validPendingCard) [self presentPostcard:self.pendingNote]; else [self showNote:self.pendingNote]; self.pendingNote=nil; }
}
-(NSUserDefaults *)prefs {return NSUserDefaults.standardUserDefaults;}
-(Season)selected {
    NSInteger value=[self.prefs integerForKey:ThemeKey];
    if([self.prefs boolForKey:@"ShuffleScenes"]) {
        double now=NSDate.date.timeIntervalSince1970;
        if(now>=[self.prefs doubleForKey:@"NextSceneChange"]) {
            value=(MAX(0,value)+1+arc4random_uniform(5))%6;
            [self.prefs setInteger:value forKey:ThemeKey];
            [self.prefs setDouble:now+3*3600 forKey:@"NextSceneChange"];
        }
    }
    return [self.prefs boolForKey:AutoKey]?calendarSeason():(value>=0 && value<6?value:Snow);
}
-(void)rebuild {
    for(RimWindow *rim in _snowRims.allValues) [rim orderOut:nil];
    self.snowRims=[NSMutableDictionary dictionary];
    for(NSWindow *fall in _falls) [fall orderOut:nil];
    self.falls=[NSMutableArray array];
    for(NSWindow *w in _panels) [w orderOut:nil];
    self.panels=[NSMutableArray array]; _active=self.selected;
    if(_paused) { [self refreshStudio]; return; }
    for(NSScreen *screen in NSScreen.screens) {
        if([[self.prefs arrayForKey:@"DisabledScreens"] containsObject:displayKey(screen)]) continue;
        NSWindow *w=[[NSWindow alloc] initWithContentRect:screen.frame styleMask:NSWindowStyleMaskBorderless backing:NSBackingStoreBuffered defer:NO];
        w.opaque=NO; w.backgroundColor=NSColor.clearColor; w.hasShadow=NO; w.ignoresMouseEvents=YES;
        w.level=weatherLevel(); w.collectionBehavior=NSWindowCollectionBehaviorCanJoinAllSpaces|NSWindowCollectionBehaviorStationary|NSWindowCollectionBehaviorIgnoresCycle|NSWindowCollectionBehaviorFullScreenNone;
        Scene *v=[[Scene alloc] initWithFrame:NSMakeRect(0,0,screen.frame.size.width,screen.frame.size.height)];
        v.floorY=MAX(52,NSMinY(screen.visibleFrame)-NSMinY(screen.frame));
        v.leftInset=MAX(0,NSMinX(screen.visibleFrame)-NSMinX(screen.frame)); v.rightInset=MAX(0,NSMaxX(screen.frame)-NSMaxX(screen.visibleFrame));
        v.windSetting=[self.prefs integerForKey:@"WindSetting"];
        v.backdrop=[self.prefs boolForKey:@"IllustratedDesktop"]; v.intensity=[self.prefs doubleForKey:@"Intensity"]?:1; v.season=_active; v.scenery=![self.prefs boolForKey:HideKey]; [v reset];
        NSView *surface=[[NSView alloc] initWithFrame:v.frame]; surface.wantsLayer=YES;
        if(v.backdrop) {
            Art *backdrop=[[Art alloc] initWithFrame:surface.bounds];
            backdrop.season=_active; backdrop.wantsLayer=YES;
            backdrop.layerContentsRedrawPolicy=NSViewLayerContentsRedrawOnSetNeedsDisplay;
            [surface addSubview:backdrop];
        }
        v.wantsLayer=YES; [surface addSubview:v]; w.contentView=surface;
        [_panels addObject:w]; [w orderFrontRegardless];
    }
    _nextSurvey=0; [self refreshStudio];
}
-(void)powerModeChanged:(NSNotification *)n { [self schedule]; }
-(void)displayChanged:(NSNotification *)n { [self rebuild]; }
-(void)sleep:(NSNotification *)n { _asleep=YES; [self schedule]; }
-(void)wake:(NSNotification *)n { _asleep=NO; [self schedule]; }
-(void)schedule {
    [_timer invalidate]; self.timer=nil; _previous=CACurrentMediaTime();
    if(_paused || _asleep) return;
    double fps=NSProcessInfo.processInfo.lowPowerModeEnabled?16:24;
    self.timer=[NSTimer timerWithTimeInterval:1./fps target:self selector:@selector(tick:) userInfo:nil repeats:YES];
    self.timer.tolerance=.009; [NSRunLoop.mainRunLoop addTimer:_timer forMode:NSRunLoopCommonModes];
}
-(void)surveySnowWindow:(NSNumber *)wid frame:(NSRect)world display:(NSWindow *)desktop
                  covers:(NSArray<NSValue *> *)covers seen:(NSMutableSet *)seen scene:(Scene *)scene {
    NSScreen *screen=desktop.screen;
    BOOL deep=_active==Snow && [self.prefs boolForKey:@"DeepSnow"];
    NSRect strip=deep?snowSupportWithDepth(world,screen.visibleFrame,1.65):snowSupport(world,screen.visibleFrame);
    if(NSIsEmptyRect(strip)) return;
    NSString *key=[NSString stringWithFormat:@"%@/%@",screen.deviceDescription[@"NSScreenNumber"],wid];
    [seen addObject:key];
    RimWindow *rim=_snowRims[key];
    if(!rim) {
        rim=[[RimWindow alloc] initWithContentRect:strip styleMask:NSWindowStyleMaskBorderless|NSWindowStyleMaskNonactivatingPanel backing:NSBackingStoreBuffered defer:NO];
        rim.opaque=NO; rim.backgroundColor=NSColor.clearColor; rim.hasShadow=NO;
        rim.ignoresMouseEvents=YES; rim.hidesOnDeactivate=NO; rim.animationBehavior=NSWindowAnimationBehaviorNone;
        rim.excludedFromWindowsMenu=YES; rim.level=NSNormalWindowLevel+1;
        rim.collectionBehavior=desktop.collectionBehavior;
        NSRect bounds=NSMakeRect(0,0,NSWidth(strip),NSHeight(strip));
        SnowStrip *view;
        if(_active==Snow) view=[[SnowStrip alloc] initWithFrame:bounds];
        else {
            WeatherStrip *material=[[WeatherStrip alloc] initWithFrame:bounds]; material.material=_active; view=material;
        }
        [view setFrameSize:strip.size]; view.bankSeed=wid.integerValue*.73; view.windSetting=[self.prefs integerForKey:@"WindSetting"]; rim.contentView=view; rim.ownerFrame=world;
        _snowRims[key]=rim;
    }
    SnowStrip *view=(SnowStrip *)rim.contentView;
    if(view.deepSnow && !deep) {
        float *h=view.depths.mutableBytes;
        for(NSUInteger i=0;i<view.depths.length/sizeof(float);i++) h[i]/=1.65;
    }
    view.deepSnow=deep;
    NSPoint delta=NSMakePoint(NSMinX(world)-NSMinX(rim.ownerFrame),NSMaxY(world)-NSMaxY(rim.ownerFrame));
    CGFloat offset=NSMinX(strip)-NSMinX(world);
    double now=CACurrentMediaTime(), dt=MAX(.04,MIN(.35,now-rim.lastSeen));
    NSPoint velocity=NSMakePoint(delta.x/dt,delta.y/dt);
    CGFloat impulse=hypot(velocity.x-rim.lastVelocity.x,velocity.y-rim.lastVelocity.y);
    BOOL continuous=rim.lastSeen && now-rim.lastSeen<.4;
    if(_active==Snow && _falls.count<6 && ![self.prefs boolForKey:@"HoldSnow"] && continuous && hypot(delta.x,delta.y)>4 && impulse>140 && rim.visible) {
        CGFloat fraction=MIN(.38,(impulse-140)/1800);
        NSRect area=NSIntersectionRect(screen.frame,NSInsetRect(NSOffsetRect(rim.frame,0,-64),-100,-76));
        NSMutableData *flakes=[NSMutableData data]; float *depth=view.depths.mutableBytes;
        for(NSUInteger i=0;i<view.depths.length/sizeof(float);i+=3) {
            CGFloat x=i*SnowStep;
            if(x>=NSWidth(view.bounds) || depth[i]<.6) continue;
            CGFloat y=[view baseAt:x]+[view heightAt:x depth:depth[i]];
            NSPoint local=NSMakePoint(x,y); BOOL hidden=NO;
            for(NSValue *mask in view.covers) if(NSPointInRect(local,mask.rectValue)) {hidden=YES;break;}
            if(hidden || rand01()>.68) continue;
            CGFloat lost=depth[i]*fraction;
            for(NSUInteger j=i;j<MIN(i+3,view.depths.length/sizeof(float));j++) depth[j]*=1-fraction;
            LooseFlake f={.p=NSMakePoint(NSMinX(rim.frame)+x-NSMinX(area),NSMinY(rim.frame)+y-NSMinY(area)),
                .v=NSMakePoint(MAX(-118,MIN(118,rim.lastVelocity.x*.25))+(rand01()-.5)*30,12+rand01()*24),
                .radius=MIN(3,.55+sqrt(lost)*.6),.life=.65+rand01()*.45};
            [flakes appendBytes:&f length:sizeof f];
        }
        if(flakes.length && !NSIsEmptyRect(area)) {
            RimWindow *fall=[[RimWindow alloc] initWithContentRect:area styleMask:NSWindowStyleMaskBorderless|NSWindowStyleMaskNonactivatingPanel backing:NSBackingStoreBuffered defer:NO];
            fall.opaque=NO; fall.backgroundColor=NSColor.clearColor; fall.hasShadow=NO;
            fall.ignoresMouseEvents=YES; fall.hidesOnDeactivate=NO; fall.level=rim.level;
            fall.collectionBehavior=rim.collectionBehavior; fall.excludedFromWindowsMenu=YES;
            SnowFall *cloud=[[SnowFall alloc] initWithFrame:NSMakeRect(0,0,NSWidth(area),NSHeight(area))];
            cloud.flakes=flakes; fall.contentView=cloud; [_falls addObject:fall]; [fall orderFrontRegardless];
            view.needsDisplay=YES;
        }
    }
    rim.lastSeen=now; rim.lastVelocity=velocity;
    view.originOnWindow=offset; rim.ownerFrame=world;
    if(!NSEqualRects(strip,rim.frame)) [rim setFrame:strip display:NO];
    BOOL covered=[view maskBehind:covers inFrame:strip];
    if(covered && rim.visible) [rim orderOut:nil];
    if(!covered && !rim.visible) [rim orderFrontRegardless];
}
-(void)survey {
    NSArray *windows=CFBridgingRelease(CGWindowListCopyWindowInfo(kCGWindowListOptionOnScreenOnly|kCGWindowListExcludeDesktopElements,kCGNullWindowID));
    NSMutableSet *seen=[NSMutableSet set];
    CGFloat top=NSMaxY(NSScreen.screens.firstObject.frame);
    NSArray *weatherFree=[self.prefs arrayForKey:WeatherFreeKey];
    NSMutableSet<NSNumber *> *sheltered=[NSMutableSet set];
    if(weatherFree.count) for(NSRunningApplication *app in NSWorkspace.sharedWorkspace.runningApplications)
        if(app.bundleIdentifier && [weatherFree containsObject:app.bundleIdentifier]) [sheltered addObject:@(app.processIdentifier)];
    pid_t me=NSProcessInfo.processInfo.processIdentifier;
    BOOL probe=[self.prefs boolForKey:VisibleEdgesKey] && CGPreflightScreenCaptureAccess();
    if(!_bodies) self.bodies=[NSMutableDictionary dictionary];
    NSMutableSet<NSNumber *> *listed=[NSMutableSet set];
    for(NSWindow *w in _panels) {
        Scene *v=(Scene *)w.contentView.subviews.lastObject; NSMutableArray *edges=[NSMutableArray array];
        NSMutableArray<NSValue *> *occluders=[NSMutableArray array];
        NSMutableDictionary *frames=[NSMutableDictionary dictionary];
        for(NSDictionary *info in windows) {
            NSInteger layer=[info[(id)kCGWindowLayer] integerValue];
            if(layer!=0 || [info[(id)kCGWindowAlpha] doubleValue]<.1) continue;
            // Apps keep invisible helper windows in this list; WindowServer leaves them unmarked.
            if(![info[(id)kCGWindowIsOnscreen] boolValue]) continue;
            CGRect b;
            if(!CGRectMakeWithDictionaryRepresentation((__bridge CFDictionaryRef)info[(id)kCGWindowBounds],&b)) continue;
            NSNumber *wid=info[(id)kCGWindowNumber];
            if(!wid) continue;
            pid_t owner=[info[(id)kCGWindowOwnerPID] intValue];
            if(owner==me && wid.integerValue!=_studio.windowNumber && wid.integerValue!=_postcardWindow.windowNumber) continue;
            if(probe && owner!=me) {
                [listed addObject:wid];
                NSArray<NSValue *> *cached=_bodies[wid];
                NSValue *size=[NSValue valueWithSize:NSSizeFromCGSize(b.size)];
                if(![cached.firstObject isEqual:size]) {
                    CGRect body=visibleBody(wid.unsignedIntValue,b);
                    // Store the body relative to the window so moving it does not require another capture.
                    NSRect relative=CGRectIsNull(body)?NSZeroRect:NSMakeRect(body.origin.x-b.origin.x,body.origin.y-b.origin.y,body.size.width,body.size.height);
                    cached=@[size,[NSValue valueWithRect:relative]]; _bodies[wid]=cached;
                }
                NSRect relative=cached.lastObject.rectValue;
                if(NSIsEmptyRect(relative)) continue;
                b=CGRectMake(b.origin.x+relative.origin.x,b.origin.y+relative.origin.y,relative.size.width,relative.size.height);
            }
            NSRect world=NSMakeRect(b.origin.x,top-CGRectGetMaxY(b),b.size.width,b.size.height);
            NSRect visible=NSIntersectionRect(w.frame,world); if(NSIsEmptyRect(visible)) continue;
            NSRect local=NSOffsetRect(world,-NSMinX(w.frame),-NSMinY(w.frame));
            frames[wid]=[NSValue valueWithRect:local];
            if(NSWidth(world)>40 && ![sheltered containsObject:@(owner)]) [self surveySnowWindow:wid frame:world display:w covers:occluders seen:seen scene:v];
            [occluders addObject:[NSValue valueWithRect:visible]];
        }
        [edges addObject:ledge(NSMakeRect(0,0,w.frame.size.width,1),0)];
        [v updateLedges:edges frames:frames];
    }
    for(NSNumber *wid in _bodies.allKeys) if(![listed containsObject:wid]) [_bodies removeObjectForKey:wid];
    for(NSString *key in _snowRims.allKeys) if(![seen containsObject:key]) {
        RimWindow *missing=_snowRims[key]; if(missing.visible) [missing orderOut:nil];
        if(CACurrentMediaTime()-missing.lastSeen>1.2) [_snowRims removeObjectForKey:key];
    }
}
-(void)tick:(NSTimer *)t {
    double now=CACurrentMediaTime(),dt=MIN(.12,now-_previous); _previous=now;
    BOOL dragging=(NSEvent.pressedMouseButtons & 1)!=0;
    if(dragging && _active==Snow) _nextSurvey=MIN(_nextSurvey, _lastSurvey+.1);
    if(now>=_nextSurvey) {
        _lastSurvey=now;
        for(NSWindow *w in _panels) {
            NSScreen *screen=w.screen; if(!screen) continue; Scene *v=(Scene *)w.contentView.subviews.lastObject;
            v.floorY=MAX(52,NSMinY(screen.visibleFrame)-NSMinY(screen.frame));
            v.leftInset=MAX(0,NSMinX(screen.visibleFrame)-NSMinX(screen.frame));
            v.rightInset=MAX(0,NSMaxX(screen.frame)-NSMaxX(screen.visibleFrame));
        }
        if(_active!=self.selected) [self rebuild];
        if(_panels.count && _active!=Firefly && ![self.prefs boolForKey:@"ClearWindows"]) [self survey];
        _nextSurvey=now+(dragging && _active==Snow?.1:.32);
    }
    for(RimWindow *fall in _falls.reverseObjectEnumerator.allObjects)
        if(![(SnowFall *)fall.contentView step:dt]) { [fall orderOut:nil]; [_falls removeObject:fall]; }
    if(_snowRims.count) {
        CGFloat intensity=[self.prefs doubleForKey:@"Intensity"]?:1;
        for(RimWindow *rim in _snowRims.allValues) {
            if(rim.visible) [(SnowStrip *)rim.contentView advance:dt intensity:intensity];
        }
    }
    for(NSWindow *w in _panels) if(w.occlusionState & NSWindowOcclusionStateVisible) [(Scene *)w.contentView.subviews.lastObject advance:dt];
    if (_studio.isVisible && !_studio.isMiniaturized && (_studio.occlusionState & NSWindowOcclusionStateVisible)) [_hero.weather advance:dt];
}
-(NSMenuItem *)add:(NSMenu *)m title:(NSString *)title action:(SEL)action {
    NSMenuItem *i=[m addItemWithTitle:title action:action keyEquivalent:@""]; i.target=self; return i;
}
-(void)menuNeedsUpdate:(NSMenu *)m {
    [m removeAllItems];
    [self add:m title:_paused?@"Resume desktop effects":@"Pause desktop effects" action:@selector(pause:)];
    [self add:m title:@"Open Snowglobe…" action:@selector(showStudio:)]; [m addItem:NSMenuItem.separatorItem];
    for(NSInteger n=0;n<6;n++) {
        NSMenuItem *i=[self add:m title:names()[n] action:@selector(choose:)]; i.tag=n; i.state=n==_active;
    }
    [m addItem:NSMenuItem.separatorItem];
    [self add:m title:@"Follow the calendar" action:@selector(autoSeason:)].state=[self.prefs boolForKey:AutoKey];
    [self add:m title:@"Shuffle scenes every 3 hours" action:@selector(toggleShuffle:)].state=[self.prefs boolForKey:@"ShuffleScenes"];
    NSMenu *wind=[[NSMenu alloc] initWithTitle:@"Wind"];
    NSArray *directions=@[@"Strong left",@"Gentle left",@"Natural breeze",@"Gentle right",@"Strong right"];
    for(NSInteger k=-2;k<=2;k++){
        NSMenuItem *item=[self add:wind title:directions[k+2] action:@selector(changeWind:)];
        item.tag=k; item.state=k==[self.prefs integerForKey:@"WindSetting"];
    }
    [m addItemWithTitle:@"Wind" action:nil keyEquivalent:@""].submenu=wind;
    NSMenu *displays=[[NSMenu alloc] initWithTitle:@"Active displays"];
    for(NSScreen *screen in NSScreen.screens){
        NSMenuItem *item=[self add:displays title:screen.localizedName action:@selector(toggleDisplay:)];
        item.representedObject=displayKey(screen);
        item.state=![[self.prefs arrayForKey:@"DisabledScreens"] containsObject:item.representedObject];
    }
    [m addItemWithTitle:@"Active displays" action:nil keyEquivalent:@""].submenu=displays;
    [self add:m title:@"Accumulate on windows" action:@selector(toggleAccumulation:)].state=![self.prefs boolForKey:@"ClearWindows"];
    [self add:m title:@"Deeper snowbanks" action:@selector(toggleDepth:)].state=[self.prefs boolForKey:@"DeepSnow"];
    [self add:m title:@"Shake snow loose" action:@selector(toggleShedding:)].state=![self.prefs boolForKey:@"HoldSnow"];
    NSMenu *sheltered=[[NSMenu alloc] initWithTitle:@"Keep weather off"];
    NSArray *weatherFree=[self.prefs arrayForKey:WeatherFreeKey];
    NSMutableDictionary<NSString *,NSString *> *apps=[NSMutableDictionary dictionary];
    for(NSRunningApplication *app in NSWorkspace.sharedWorkspace.runningApplications)
        if(app.activationPolicy==NSApplicationActivationPolicyRegular && app.bundleIdentifier && app.localizedName &&
           ![app.bundleIdentifier isEqual:NSBundle.mainBundle.bundleIdentifier]) apps[app.bundleIdentifier]=app.localizedName;
    for(NSString *bundle in [apps keysSortedByValueUsingSelector:@selector(localizedCaseInsensitiveCompare:)]) {
        NSMenuItem *item=[self add:sheltered title:apps[bundle] action:@selector(toggleWeatherFree:)];
        item.representedObject=bundle; item.state=[weatherFree containsObject:bundle];
    }
    [m addItemWithTitle:@"Keep weather off" action:nil keyEquivalent:@""].submenu=sheltered;
    [self add:m title:@"Ignore see-through windows" action:@selector(toggleVisibleEdges:)].state=[self.prefs boolForKey:VisibleEdgesKey] && CGPreflightScreenCaptureAccess();
    [self add:m title:@"Use illustrated wallpaper" action:@selector(artwork:)].state=[self.prefs boolForKey:@"IllustratedDesktop"];
    [self add:m title:@"Show miniature village and train" action:@selector(scenery:)].state=![self.prefs boolForKey:HideKey];
    [m addItem:NSMenuItem.separatorItem];
    [self add:m title:@"Write a gift postcard…" action:@selector(writeGift:)];
    [self add:m title:@"Open a postcard…" action:@selector(readGift:)];
    [self add:m title:@"Quit Snowglobe" action:@selector(quit:)];
}
-(void)toggleDisplay:(NSMenuItem *)item {
    NSMutableArray *off=[[self.prefs arrayForKey:@"DisabledScreens"] mutableCopy]?:[NSMutableArray array];
    if([off containsObject:item.representedObject]) [off removeObject:item.representedObject]; else [off addObject:item.representedObject];
    [self.prefs setObject:off forKey:@"DisabledScreens"]; [self rebuild];
}
-(void)toggleAccumulation:(id)sender {
    [self.prefs setBool:![self.prefs boolForKey:@"ClearWindows"] forKey:@"ClearWindows"]; [self rebuild];
}
-(void)toggleDepth:(id)sender { [self.prefs setBool:![self.prefs boolForKey:@"DeepSnow"] forKey:@"DeepSnow"]; _nextSurvey=0; }
-(void)toggleWeatherFree:(NSMenuItem *)item {
    NSMutableArray *off=[[self.prefs arrayForKey:WeatherFreeKey] mutableCopy]?:[NSMutableArray array];
    if([off containsObject:item.representedObject]) [off removeObject:item.representedObject]; else [off addObject:item.representedObject];
    [self.prefs setObject:off forKey:WeatherFreeKey]; _nextSurvey=0;
}
-(void)toggleVisibleEdges:(id)sender {
    BOOL enable=!([self.prefs boolForKey:VisibleEdgesKey] && CGPreflightScreenCaptureAccess());
    [self.prefs setBool:enable forKey:VisibleEdgesKey]; [_bodies removeAllObjects]; _nextSurvey=0;
    if(enable && !CGPreflightScreenCaptureAccess() && !CGRequestScreenCaptureAccess())
        [self showNote:@"To keep snow off see-through windows, turn on Snowglobe in System Settings › Privacy & Security › Screen & System Audio Recording, then reopen Snowglobe.\n\nSnowglobe only checks the top edge of each window to see where it begins. Nothing is saved or sent anywhere."];
}
-(void)toggleShedding:(id)sender { [self.prefs setBool:![self.prefs boolForKey:@"HoldSnow"] forKey:@"HoldSnow"]; }
-(void)changeWind:(NSMenuItem *)item {
    [self.prefs setInteger:item.tag forKey:@"WindSetting"]; _hero.weather.windSetting=item.tag;
    for(NSWindow *w in _panels) [(Scene *)w.contentView.subviews.lastObject setWindSetting:item.tag];
    for(RimWindow *rim in _snowRims.allValues) [(SnowStrip *)rim.contentView setWindSetting:item.tag];
}
-(void)toggleShuffle:(id)sender {
    BOOL enable=![self.prefs boolForKey:@"ShuffleScenes"];
    [self.prefs setBool:enable forKey:@"ShuffleScenes"]; [self.prefs setBool:NO forKey:AutoKey];
    [self.prefs setInteger:_active forKey:ThemeKey];
    [self.prefs setDouble:NSDate.date.timeIntervalSince1970+10800 forKey:@"NextSceneChange"]; [self rebuild];
}
-(void)choose:(NSMenuItem *)i { [self.prefs setBool:NO forKey:@"ShuffleScenes"]; [self.prefs setBool:NO forKey:AutoKey]; [self.prefs setInteger:i.tag forKey:ThemeKey]; [self rebuild]; }
-(void)autoSeason:(id)i { [self.prefs setBool:NO forKey:@"ShuffleScenes"]; [self.prefs setBool:![self.prefs boolForKey:AutoKey] forKey:AutoKey]; [self rebuild]; }
-(void)artwork:(id)i { [self.prefs setBool:![self.prefs boolForKey:@"IllustratedDesktop"] forKey:@"IllustratedDesktop"]; [self rebuild]; }
-(void)scenery:(id)i {
    BOOL show=[self.prefs boolForKey:HideKey];
    [self.prefs setBool:!show forKey:HideKey];
    for(NSWindow *panel in _panels) {
        Scene *scene=(Scene *)panel.contentView.subviews.lastObject;
        scene.scenery=show; scene.needsDisplay=YES;
    }
    [self refreshStudio];
}
-(void)pause:(id)i { _paused=!_paused; [self.prefs setBool:_paused forKey:@"DesktopPaused"]; [self rebuild]; [self schedule]; }
-(void)quit:(id)i { [NSApp terminate:nil]; }
-(void)showNote:(NSString *)message {
    [NSApp activateIgnoringOtherApps:YES]; NSAlert *a=[NSAlert new]; a.messageText=@"Snowglobe"; a.informativeText=message; [a runModal];
}
-(void)presentPostcard:(NSString *)message {
    [_postcardWindow close];
    _postcardWindow=[[NSWindow alloc] initWithContentRect:NSMakeRect(0,0,530,440) styleMask:NSWindowStyleMaskTitled|NSWindowStyleMaskClosable backing:NSBackingStoreBuffered defer:NO];
    _postcardWindow.releasedWhenClosed=NO; _postcardWindow.title=@"A Snowglobe postcard";
    _postcardWindow.backgroundColor=rgb(0xfffbef,1);
    NSView *content=_postcardWindow.contentView; content.wantsLayer=YES;
    Art *picture=[[Art alloc] initWithFrame:NSMakeRect(0,216,530,224)]; picture.season=_cardSeason; [content addSubview:picture];
    NSTextField *title=label(content,names()[_cardSeason],24,NSFontWeightSemibold,0x284435,NSMakeRect(25,165,305,35));
    title.font=[NSFont fontWithName:@"Georgia-Bold" size:23]?:title.font;
    NSButton *apply=[NSButton buttonWithTitle:@"Use this scene" target:self action:@selector(applyCardScene:)];
    apply.frame=NSMakeRect(342,165,164,34); [content addSubview:apply];
    NSScrollView *scroll=[[NSScrollView alloc] initWithFrame:NSMakeRect(25,21,480,137)];
    scroll.drawsBackground=NO; scroll.hasVerticalScroller=YES; scroll.autohidesScrollers=YES;
    NSTextView *note=[[NSTextView alloc] initWithFrame:NSMakeRect(0,0,470,137)]; note.editable=NO; note.drawsBackground=NO; note.verticallyResizable=YES; note.horizontallyResizable=NO;
    note.textContainer.widthTracksTextView=YES; note.textContainer.lineFragmentPadding=0;
    note.font=[NSFont fontWithName:@"Georgia" size:17]; note.textColor=rgb(0x32493d,1); note.string=message;
    scroll.documentView=note; [content addSubview:scroll];
    if(_cardSeason==Snow && !NSWorkspace.sharedWorkspace.accessibilityDisplayShouldReduceMotion){
        NSImageView *train=[NSImageView imageViewWithImage:illustration(@"train.png")]; train.frame=NSMakeRect(350,218,150,45);
        [content addSubview:train]; train.wantsLayer=YES;
        CABasicAnimation *arrival=[CABasicAnimation animationWithKeyPath:@"transform.translation.x"]; arrival.fromValue=@(-515); arrival.toValue=@0; arrival.duration=2.2;
        arrival.timingFunction=[CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut]; [train.layer addAnimation:arrival forKey:@"arrival"];
    }
    [_postcardWindow center]; [_postcardWindow makeKeyAndOrderFront:nil]; [NSApp activateIgnoringOtherApps:YES];
}
-(void)applyCardScene:(NSButton *)button {
    [self.prefs setInteger:_cardSeason forKey:ThemeKey];
    [self.prefs setBool:NO forKey:AutoKey]; [self.prefs setBool:NO forKey:@"ShuffleScenes"];
    if(_cardWeather[@"wind"]) [self.prefs setInteger:[_cardWeather[@"wind"] integerValue] forKey:@"WindSetting"];
    if(_cardWeather[@"intensity"]) [self.prefs setDouble:[_cardWeather[@"intensity"] doubleValue] forKey:@"Intensity"];
    [self rebuild]; button.title=@"Scene applied"; button.enabled=NO;
}
-(void)writeGift:(id)sender {
    [NSApp activateIgnoringOtherApps:YES]; NSAlert *a=[NSAlert new]; a.messageText=@"Write a postcard";
    a.informativeText=[NSString stringWithFormat:@"Send %@ to someone’s Mac. Add a note of up to 500 characters, then save the card to share.",names()[_active]];
    NSTextField *f=[[NSTextField alloc] initWithFrame:NSMakeRect(0,0,320,60)]; f.stringValue=_active==Snow?@"A snowy little village for your desk. Merry Christmas!":@""; f.placeholderString=@"Write something for the person opening this scene…";
    f.cell.wraps=YES; f.cell.scrollable=NO; a.accessoryView=f; [a addButtonWithTitle:@"Continue"]; [a addButtonWithTitle:@"Cancel"];
    [a.window setInitialFirstResponder:f]; if([a runModal]!=NSAlertFirstButtonReturn) return;
    NSString *note=[f.stringValue stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if(!note.length || note.length>500){[self showNote:@"Please use a note between 1 and 500 characters."];return;}
    NSSavePanel *p=NSSavePanel.savePanel; p.allowedContentTypes=@[[UTType typeWithIdentifier:GiftType]]; p.nameFieldStringValue=@"A little season.snowglobe";
    if([p runModal]!=NSModalResponseOK) return;
    NSData *data=[NSJSONSerialization dataWithJSONObject:@{@"version":@1,@"theme":@(_active),@"note":note,@"wind":@([self.prefs integerForKey:@"WindSetting"]),@"intensity":@([self.prefs doubleForKey:@"Intensity"]?:1)} options:NSJSONWritingPrettyPrinted error:nil];
    NSError *error=nil; if(![data writeToURL:p.URL options:NSDataWritingAtomic error:&error]) [self showNote:error.localizedDescription];
}
-(void)readGift:(id)sender {
    [NSApp activateIgnoringOtherApps:YES]; NSOpenPanel *p=NSOpenPanel.openPanel; p.allowedContentTypes=@[[UTType typeWithIdentifier:GiftType],[UTType typeWithFilenameExtension:@"seasonpost"]];
    if([p runModal]==NSModalResponseOK) [self application:NSApp openFile:p.URL.path];
}
-(BOOL)application:(NSApplication *)app openFile:(NSString *)path {
    NSDictionary *attrs=[NSFileManager.defaultManager attributesOfItemAtPath:path error:nil];
    NSData *data=([attrs[NSFileType] isEqual:NSFileTypeRegular] && [attrs[NSFileSize] unsignedLongLongValue]<=8192)?[NSData dataWithContentsOfFile:path]:nil;
    id gift=data?[NSJSONSerialization JSONObjectWithData:data options:0 error:nil]:nil;
    NSString *msg=@"This file could not be opened as a Snowglobe postcard.";
    BOOL valid=[gift isKindOfClass:NSDictionary.class] && [gift[@"version"] isEqual:@1] && [gift[@"theme"] isKindOfClass:NSNumber.class] && [gift[@"note"] isKindOfClass:NSString.class] && [gift[@"note"] length]>0 && [gift[@"note"] length]<=500 && [gift[@"theme"] integerValue]>=0 && [gift[@"theme"] integerValue]<6;
    if(valid) {
        self.cardSeason=[gift[@"theme"] integerValue]; msg=gift[@"note"];
        NSMutableDictionary *weather=[NSMutableDictionary dictionary];
        NSNumber *wind=gift[@"wind"], *intensity=gift[@"intensity"];
        if([wind isKindOfClass:NSNumber.class] && wind.doubleValue==wind.integerValue && wind.integerValue>=-2 && wind.integerValue<=2) weather[@"wind"]=wind;
        if([intensity isKindOfClass:NSNumber.class] && intensity.doubleValue>=.6 && intensity.doubleValue<=1.8) weather[@"intensity"]=intensity;
        self.cardWeather=weather;
    }
    if(_status) { if(valid) [self presentPostcard:msg]; else [self showNote:msg]; }
    else {self.pendingNote=msg; _validPendingCard=valid;} return valid;
}
@end
int main(int argc,const char **argv) {
    @autoreleasepool {
        if(argc==3 && !strcmp(argv[1],"--preview")) {
            const size_t width=1100,height=420;
            CGColorSpaceRef cs=CGColorSpaceCreateDeviceRGB();
            CGContextRef ctx=CGBitmapContextCreate(NULL,width,height,8,width*4,cs,kCGImageAlphaPremultipliedLast|kCGBitmapByteOrder32Big);
            NSGraphicsContext.currentContext=[NSGraphicsContext graphicsContextWithCGContext:ctx flipped:NO];
            NSRect frame=NSMakeRect(0,0,width,height);
            Scene *view=[[Scene alloc] initWithFrame:frame]; view.season=Snow; view.scenery=YES; view.artScale=2.2; [view reset];
            // Render the actual particles and village onto a transparent layer above the gallery landscape.
            drawLandscape(frame,sceneArt(Snow)); CGContextBeginTransparencyLayer(ctx,NULL); [view drawRect:frame]; CGContextEndTransparencyLayer(ctx);
            CGImageRef image=CGBitmapContextCreateImage(ctx); NSBitmapImageRep *rep=[[NSBitmapImageRep alloc] initWithCGImage:image];
            BOOL ok=[[rep representationUsingType:NSBitmapImageFileTypePNG properties:@{}] writeToFile:[NSString stringWithUTF8String:argv[2]] atomically:YES];
            CGImageRelease(image);CGContextRelease(ctx);CGColorSpaceRelease(cs);return ok?0:1;
        }
        if(argc==2 && !strcmp(argv[1],"--smoke-test")) {
            for(Season s=Snow;s<=Star;s++) if(!sceneArt(s) || !thumbnail(s) || thumbnail(s).size.width>192) return 3;
            if(!illustration(@"village.png") || !illustration(@"train.png")) return 3;
            if(weatherLevel()>=CGWindowLevelForKey(kCGDesktopIconWindowLevelKey) || weatherLevel()>=NSNormalWindowLevel || weatherLevel()<=CGWindowLevelForKey(kCGDesktopWindowLevelKey)) return 2;
            NSLog(@"Wallpaper %d < artwork %ld < desktop icons %d < apps %ld",CGWindowLevelForKey(kCGDesktopWindowLevelKey),(long)weatherLevel(),CGWindowLevelForKey(kCGDesktopIconWindowLevelKey),(long)NSNormalWindowLevel);
            // A single impact must mark only its landing point and lift off when its window moves.
            for(Season s=Snow;s<=Leaf;s++) {
                if(!landsOnSurfaces(s)) continue;
                Scene *test=[[Scene alloc] initWithFrame:NSMakeRect(0,0,180,80)];
                test.season=s; [test reset]; test.count=0;
                NSRect window=NSMakeRect(10,0,160,40);
                [test updateLedges:@[ledge(NSMakeRect(10,40,160,1),1)] frames:@{@1:[NSValue valueWithRect:window]}];
                [test land:(Particle){.r=3,.phase=.4} at:NSMakePoint(70,40) owner:1];
                for(int moved=0;moved<=1;moved++) {
                    if(moved) {
                        [test updateLedges:@[] frames:@{@1:[NSValue valueWithRect:NSOffsetRect(window,110,0)]}];
                        [test advance:.12];
                    }
                    CGColorSpaceRef cs=CGColorSpaceCreateDeviceRGB();
                    CGContextRef ctx=CGBitmapContextCreate(NULL,180,80,8,720,cs,kCGImageAlphaPremultipliedLast|kCGBitmapByteOrder32Big);
                    [NSGraphicsContext saveGraphicsState];
                    NSGraphicsContext.currentContext=[NSGraphicsContext graphicsContextWithCGContext:ctx flipped:NO];
                    [test drawRect:test.bounds]; [NSGraphicsContext restoreGraphicsState];
                    unsigned char *pixels=CGBitmapContextGetData(ctx); int left=180,right=-1;
                    for(int i=0;i<180*80;i++) if(pixels[i*4+3]>8) {left=MIN(left,i%180);right=MAX(right,i%180);}
                    CGContextRelease(ctx);CGColorSpaceRelease(cs);
                    if(right<left || (!moved && (left<63 || right>77)) || (moved && right<=75)) return 4;
                }
            }
            for(Season s=Snow;s<=Star;s++) {
                Scene *v=[[Scene alloc] initWithFrame:NSMakeRect(0,0,680,400)]; v.season=s; v.scenery=YES; [v reset];
                v.ledges=@[ledge(NSMakeRect(0,120,680,1),1)];
                for(int i=0;i<180;i++) [v advance:1./24];
                CGColorSpaceRef cs=CGColorSpaceCreateDeviceRGB();
                CGContextRef ctx=CGBitmapContextCreate(NULL,680,400,8,680*4,cs,kCGImageAlphaPremultipliedLast|kCGBitmapByteOrder32Big);
                [NSGraphicsContext saveGraphicsState];
                NSGraphicsContext.currentContext=[NSGraphicsContext graphicsContextWithCGContext:ctx flipped:NO];
                [v drawRect:v.bounds];
                [NSGraphicsContext restoreGraphicsState];
                unsigned char *pixels=CGBitmapContextGetData(ctx); NSUInteger visible=0;
                for(int i=0;i<680*400;i++) if(pixels[i*4+3]>26) visible++;
                CGContextRelease(ctx); CGColorSpaceRelease(cs);
                if(!visible) return 1;
                NSLog(@"%@: %lu rendered pixels", names()[s],visible);
            }
            return 0;
        }
        [NSApplication sharedApplication]; [NSApp setActivationPolicy:NSApplicationActivationPolicyRegular]; __attribute__((objc_precise_lifetime)) Controller *delegate=[Controller new]; NSApp.delegate=delegate;
        [NSApp run]; (void)delegate; return 0;
    }
}
