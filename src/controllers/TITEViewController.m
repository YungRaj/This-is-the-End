//
//  TITEViewController.m
//  This is the End
//
//  Created by Ilhan Raja on 7/5/15.
//  Copyright (c) 2015 Ilhan-Parker. All rights reserved.
//

#import "TITEViewController.h"
#import "GameAPI.h"
#import "GameData.h"
#import "MainMenuViewController.h"

@interface TITEViewController ()

@end

@implementation TITEViewController

- (void)setGameDataSelected:(GameData *)gameDataSelected
{
    _gameDataSelected = gameDataSelected;
}

- (void)save
{
    if (self.gameDataSelected) {
        [self.gameDataSelected saveToState:self.gameDataSelected.state];
    }
}

- (void)viewDidLoad
{
    [super viewDidLoad];

    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(save)
                                                 name:kGameNotificationSave
                                               object:nil];

    self.view.userInteractionEnabled = YES;
    self.view.multipleTouchEnabled = YES;

    MainMenuViewController *mainMenuViewController = [[MainMenuViewController alloc] init];

    [self addChildViewController:mainMenuViewController];
    [self.view addSubview:mainMenuViewController.view];

    [mainMenuViewController didMoveToParentViewController:self];
}

- (void)dealloc
{
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)didReceiveMemoryWarning
{
    [super didReceiveMemoryWarning];
    // Dispose of any resources that can be recreated.
}

@end
