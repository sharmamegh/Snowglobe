-(void)showStudio:(id)sender {
    if(!_studio) {
        _studio=[[NSWindow alloc] initWithContentRect:NSMakeRect(0,0,864,526) styleMask:NSWindowStyleMaskTitled|NSWindowStyleMaskClosable|NSWindowStyleMaskMiniaturizable backing:NSBackingStoreBuffered defer:NO];
        _studio.title=@"Snowglobe"; _studio.titlebarAppearsTransparent=YES; _studio.titleVisibility=NSWindowTitleHidden;
        _studio.releasedWhenClosed=NO; _studio.appearance=[NSAppearance appearanceNamed:NSAppearanceNameDarkAqua];
        _studio.backgroundColor=rgb(0x191e21,1);
        NSView *root=_studio.contentView;
        label(root,@"Snowglobe",25,NSFontWeightSemibold,0xf3f5f4,NSMakeRect(18,470,197,36));
        label(root,@"Scenes",12,NSFontWeightMedium,0xa8b6b5,NSMakeRect(20,429,160,20));
        _tiles=[NSMutableArray array];
        for(int i=0;i<6;i++) {
            Tile *tile=[[Tile alloc] initWithFrame:NSMakeRect(12,373-i*55,206,53)];
            tile.focusRingType=NSFocusRingTypeNone; tile.cell.focusRingType=NSFocusRingTypeNone;
            tile.theme=i; tile.tag=i; tile.title=names()[i]; tile.bordered=NO;
            tile.target=self; tile.action=@selector(choose:); [tile setAccessibilityLabel:names()[i]];
            [root addSubview:tile]; [_tiles addObject:tile];
        }
        _calendar=[NSButton checkboxWithTitle:@"Follow the calendar" target:self action:@selector(autoSeason:)];
        _calendar.frame=NSMakeRect(18,18,198,26); [root addSubview:_calendar];
        NSBox *rule=[[NSBox alloc] initWithFrame:NSMakeRect(228,18,1,485)]; rule.boxType=NSBoxSeparator; [root addSubview:rule];

        _sceneTitle=label(root,@"",30,NSFontWeightSemibold,0xf5f6f5,NSMakeRect(251,458,383,44));
        _playbackStatus=label(root,@"",12,NSFontWeightRegular,0xb1bfbe,NSMakeRect(253,435,340,22));
        NSButton *gift=[NSButton buttonWithTitle:@"Make postcard…" target:self action:@selector(writeGift:)];
        gift.image=[NSImage imageWithSystemSymbolName:@"gift" accessibilityDescription:nil]; gift.imagePosition=NSImageLeading;
        gift.frame=NSMakeRect(685,459,157,34); [root addSubview:gift];
        _hero=[[Art alloc] initWithFrame:NSMakeRect(252,127,587,295)]; _hero.wantsLayer=YES;
        _hero.layer.cornerRadius=12; _hero.layer.masksToBounds=YES; [root addSubview:_hero];
        Scene *v=[[Scene alloc] initWithFrame:_hero.bounds]; v.artScale=1; v.wantsLayer=YES; _hero.weather=v; [_hero addSubview:v];
        label(root,@"Weather intensity",14,NSFontWeightSemibold,0xe8edef,NSMakeRect(252,80,138,23));
        _density=[NSSlider sliderWithValue:1 minValue:.6 maxValue:1.8 target:self action:@selector(intensityChanged:)];
        _density.frame=NSMakeRect(393,79,199,25); [_density setAccessibilityLabel:@"Weather intensity"]; [root addSubview:_density];
        _artSwitch=[NSButton checkboxWithTitle:@"Scene wallpaper" target:self action:@selector(artwork:)];
        _artSwitch.frame=NSMakeRect(252,29,157,26); [root addSubview:_artSwitch];
        _village=[NSButton checkboxWithTitle:@"Village and train" target:self action:@selector(scenery:)];
        _village.frame=NSMakeRect(430,29,165,26); [root addSubview:_village];
        _pauseButton=[NSButton buttonWithTitle:@"Pause desktop" target:self action:@selector(pause:)];
        _pauseButton.frame=NSMakeRect(689,27,152,32); [root addSubview:_pauseButton];
        NSButton *quit=[NSButton buttonWithTitle:@"Quit Snowglobe" target:self action:@selector(quit:)];
        quit.frame=NSMakeRect(14,55,157,30); [root addSubview:quit];
        [_studio center];
    }
    [self refreshStudio]; [_studio makeKeyAndOrderFront:nil]; [NSApp activateIgnoringOtherApps:YES];
}
-(void)refreshStudio {
    if(!_studio) return;
    _sceneTitle.stringValue=names()[_active]; _hero.season=_active; _hero.needsDisplay=YES; Scene *v=_hero.weather; BOOL newScene=v.season!=_active || v.count==0; v.season=_active; v.scenery=![self.prefs boolForKey:HideKey];
    v.windSetting=[self.prefs integerForKey:@"WindSetting"];
    v.intensity=[self.prefs doubleForKey:@"Intensity"]?:1; if(newScene) [v reset];
    NSUInteger visible=0;
    for(NSWindow *panel in _panels) if(panel.isVisible && panel.level<NSNormalWindowLevel) visible++;
    _playbackStatus.stringValue=_paused?@"Desktop paused":[NSString stringWithFormat:@"Active on %lu display%@",(unsigned long)visible,visible==1?@"":@"s"];
    _artSwitch.state=[self.prefs boolForKey:@"IllustratedDesktop"]; _density.doubleValue=v.intensity; _village.state=v.scenery; _village.enabled=_active==Snow;
    _calendar.state=[self.prefs boolForKey:AutoKey]; _pauseButton.title=_paused?@"Resume desktop":@"Pause desktop";
    for(Tile *tile in _tiles) {tile.chosen=tile.theme==_active; tile.needsDisplay=YES; [tile setAccessibilityValue:tile.chosen?@"Selected":@""];}
}
-(void)intensityChanged:(NSSlider *)slider {
    CGFloat intensity=slider.doubleValue;
    [self.prefs setDouble:intensity forKey:@"Intensity"];
    _hero.weather.intensity=intensity;
    for(NSWindow *panel in _panels) [(Scene *)panel.contentView.subviews.lastObject setIntensity:intensity];
}
-(BOOL)applicationShouldHandleReopen:(NSApplication *)app hasVisibleWindows:(BOOL)flag {
    [self showStudio:nil]; return YES;
}
