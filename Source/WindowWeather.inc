// Other materials share the snow strip's window geometry and z-order mask.
// Particles use local coordinates so a resting petal travels with its window.
typedef struct {
    CGFloat x,y,dx,dy,size,age,life,angle;
    BOOL landed, incoming;
} RimParticle;
@interface WeatherStrip : SnowStrip {
    RimParticle pieces[96];
    NSUInteger cursor;
    CGFloat remaining;
    NSPoint previousPointer;
    BOOL trackedPointer;
}
@property Season material;
-(void)strikeAt:(CGFloat)x size:(CGFloat)size;
@end
@implementation WeatherStrip
-(void)strikeAt:(CGFloat)x size:(CGFloat)r {
    NSUInteger count=_material==Star?8:_material==Rain?3:1;
    for(NSUInteger i=0;i<count;i++) {
        BOOL debris=_material==Rain || _material==Star;
        CGFloat speed=_material==Star?26+rand01()*50:12+rand01()*22;
        CGFloat direction=(.12+rand01()*.76)*M_PI;
        pieces[cursor++%96]=(RimParticle){.x=x,.y=[self baseAt:x]+.1,.angle=rand01()*M_PI,
            .size=debris?.6+rand01()*.65:r,.landed=!debris,
            .dx=debris?speed*cos(direction):0,.dy=debris?speed*sin(direction):0,
            .life=debris?(_material==Star?.8:.38):12+rand01()*24};
    }
}
-(void)advance:(double)dt intensity:(CGFloat)intensity {
    CGFloat w=NSWidth(self.bounds), h=NSHeight(self.bounds);
    if(w<=0 || h<=0) return;
    CGFloat rate=_material==Rain?.014:_material==Star?.00016:.0014;
    remaining-=dt*w*intensity*rate;
    if(remaining<=0) {
        CGFloat x=rand01()*w;
        pieces[cursor++%96]=(RimParticle){.x=x,.y=h,.size=1.8+rand01()*1.7,
            .angle=rand01()*6,.incoming=YES,.dx=self.windSetting*10+(_material==Star?-55:0),
            .dy=_material==Rain?-185:_material==Star?-120:-18,.life=4};
        remaining=.6+rand01()*.9;
    }
    NSPoint pointer=NSZeroPoint; BOOL brush=NO;
    if(_material==Leaf && self.window) {
        pointer=[self convertPoint:[self.window convertPointFromScreen:NSEvent.mouseLocation] fromView:nil];
        brush=trackedPointer && hypot(pointer.x-previousPointer.x,pointer.y-previousPointer.y)>1;
        previousPointer=pointer; trackedPointer=YES;
    }
    for(int i=0;i<96;i++) {
        RimParticle *f=&pieces[i]; if(!f->life) continue;
        f->age+=dt; if(f->age>=f->life) {f->life=0;continue;}
        if(f->landed) {
            if(!brush || hypot(f->x-pointer.x,f->y-pointer.y)>26) continue;
            f->landed=NO; f->dy=20+rand01()*14; f->dx=(f->x-pointer.x)*2; f->life=f->age+.65;
        }
        BOOL inbound=f->incoming;
        if(!inbound) f->dy-=dt*95;
        CGFloat flutter=(_material==Leaf||_material==Blossom)?sin(f->angle+f->age*3)*12:0;
        f->x+=(f->dx+flutter)*dt; f->y+=f->dy*dt;
        if(f->x<0 || f->x>=w) {f->life=0; continue;}
        if(f->y<=[self baseAt:f->x] && f->dy<0) {
            CGFloat x=f->x,r=f->size; f->life=0;
            if(inbound) [self strikeAt:x size:r];
        }
    }
    if(self.window.visible) self.needsDisplay=YES;
}
-(void)drawRect:(NSRect)dirty {
    [NSColor.clearColor setFill]; NSRectFillUsingOperation(dirty,NSCompositingOperationCopy);
    [NSGraphicsContext saveGraphicsState]; [self clipFrontWindows];
    for(int i=0;i<96;i++) {
        RimParticle f=pieces[i]; if(!f.life) continue;
        CGFloat alpha=MIN(1,(f.life-f.age)*3),r=f.size;
        if(_material==Rain || _material==Star) {
            BOOL star=_material==Star;
            NSPoint p=NSMakePoint(f.x,f.y),tail=NSMakePoint(f.x-f.dx*.046,f.y-f.dy*.046);
            line(tail,p,star?1.2:.8,rgb(star?0xffdbab:0xadcbd9,alpha*.69));
            if(star) oval(NSMakeRect(f.x-.7,f.y-.7,1.4,1.4),rgb(0xfff8e8,alpha));
        } else {
            [NSGraphicsContext saveGraphicsState];
            NSAffineTransform *t=[NSAffineTransform transform]; [t translateXBy:f.x yBy:f.y];
            [t rotateByDegrees:f.landed?7*sin(f.angle):34*sin(f.age*3+f.angle)]; [t concat];
            NSBezierPath *blade=[NSBezierPath bezierPath]; [blade moveToPoint:NSMakePoint(-r*1.4,0)];
            [blade curveToPoint:NSMakePoint(r*1.4,.4) controlPoint1:NSMakePoint(-r*.6,r*1.3) controlPoint2:NSMakePoint(r*.7,r)];
            [blade curveToPoint:NSMakePoint(-r*1.4,0) controlPoint1:NSMakePoint(r*.8,-r*.3) controlPoint2:NSMakePoint(-r*.5,-r*.5)];
            [rgb(_material==Leaf?(i%2?0xc08039:0xad5c31):(i%2?0xf3bbd2:0xe8a2b7),alpha*.94) setFill]; [blade fill];
            [NSGraphicsContext restoreGraphicsState];
        }
    }
    [NSGraphicsContext restoreGraphicsState];
}
@end
