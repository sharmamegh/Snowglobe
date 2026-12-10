@interface Art : NSView
@property Season season;
@property(strong) Scene *weather;
@end
@implementation Art
-(void)drawRect:(NSRect)dirty {drawLandscape(self.bounds,sceneArt(_season));}
@end
static NSTextField *label(NSView *parent,NSString *text,CGFloat size,NSFontWeight weight,int color,NSRect frame) {
    NSTextField *l=[NSTextField labelWithString:text]; l.frame=frame; l.font=[NSFont systemFontOfSize:size weight:weight]; l.textColor=rgb(color,1); [parent addSubview:l]; return l;
}
@interface Tile : NSButton
@property Season theme;
@property BOOL chosen;
@end
@implementation Tile
-(void)drawRect:(NSRect)dirty {
    NSRect row=NSInsetRect(self.bounds,1,2);
    NSBezierPath *shape=[NSBezierPath bezierPathWithRoundedRect:row xRadius:9 yRadius:9];
    [rgb(_chosen?0x343e42:0x191e21,1) setFill]; [shape fill];
    NSRect thumb=NSMakeRect(8,8,57,37);
    [NSGraphicsContext saveGraphicsState];
    [[NSBezierPath bezierPathWithRoundedRect:thumb xRadius:5 yRadius:5] addClip];
    drawLandscape(thumb,thumbnail(_theme));
    [NSGraphicsContext restoreGraphicsState];
    NSDictionary *attributes=@{NSFontAttributeName:[NSFont systemFontOfSize:13 weight:_chosen?NSFontWeightSemibold:NSFontWeightRegular],NSForegroundColorAttributeName:rgb(_chosen?0xffffff:0xd0d7d9,1)};
    [names()[_theme] drawAtPoint:NSMakePoint(76,18) withAttributes:attributes];
    if(self.window.firstResponder==self && self.window.isKeyWindow){
        [rgb(0xacc9bd,1) setFill]; [[NSBezierPath bezierPathWithRoundedRect:NSMakeRect(3,20,2,13) xRadius:1 yRadius:1] fill];
    }
    if(_chosen){[rgb(0x849f9c,1) setStroke]; shape.lineWidth=1; [shape stroke];}
}
@end
