//
//  This_is_the_End_Tests.m
//  This is the End
//
//  Created by Ilhan Raja on 7/14/15.
//  Copyright (c) 2015 Ilhan-Parker. All rights reserved.
//

#import <SpriteKit/SpriteKit.h>
#import <UIKit/UIKit.h>
#import <XCTest/XCTest.h>
#import "Badge.h"
#import "GameAPI.h"
#import "GameData.h"
#import "Player.h"
#import "PlayerSettings.h"
#import "PowerUp.h"
#import "SKButton.h"
#import "SKNumberNode.h"

@interface This_is_the_End_Tests : XCTestCase

@end

@implementation This_is_the_End_Tests

- (void)testGameDataSaveAndLoadPreservesState
{
    int32_t testSlot = 4;
    GameData *data = [GameData loadInstanceWithState:testSlot];
    [data removefilePathAtState:testSlot];

    data.worlds = 3;
    data.levels = 2;
    data.lives = 7;
    data.health = 85;
    data.score = 12345;
    data.coins = 42;
    data.kills = 19;
    data.shotsFired = 100;

    Badge *badge = [[Badge alloc] initWithType:GodBadge];
    PowerUp *powerUp = [[PowerUp alloc] initWithType:Attack];
    [data addBadge:badge];
    [data addPowerUp:powerUp];

    [data saveToState:testSlot];

    GameData *reloaded = [GameData loadInstanceWithState:testSlot];
    XCTAssertTrue(reloaded.filePathExists);
    XCTAssertEqual(reloaded.worlds, 3);
    XCTAssertEqual(reloaded.levels, 2);
    XCTAssertEqual(reloaded.lives, 7);
    XCTAssertEqual(reloaded.health, 85);
    XCTAssertEqual(reloaded.score, 12345);
    XCTAssertEqual(reloaded.coins, 42);
    XCTAssertEqual(reloaded.kills, 19);
    XCTAssertEqual(reloaded.shotsFired, 100);
    XCTAssertEqual([reloaded numBadges], 1UL);
    XCTAssertEqual([reloaded numBadgesFromType:GodBadge], 1UL);
    XCTAssertEqual([reloaded numPowerUps], 1UL);
    XCTAssertEqual([reloaded numPowerUpsFromType:Attack], 1UL);

    [reloaded removefilePathAtState:testSlot];
}

- (void)testGameDataInvalidStateReturnsNil
{
    XCTAssertNil([GameData loadInstanceWithState:-1]);
    XCTAssertNil([GameData loadInstanceWithState:5]);
}

- (void)testPlayerSecureCodingInitializesBullets
{
    Player *player = [[Player alloc] init];
    player.highScore = 9999;

    NSError *error = nil;
    NSData *archived = [NSKeyedArchiver archivedDataWithRootObject:player requiringSecureCoding:YES error:&error];
    XCTAssertNil(error);
    XCTAssertNotNil(archived);

    NSSet *allowed = [NSSet setWithObjects:[Player class], [NSMutableArray class], [NSArray class], nil];
    Player *decoded = [NSKeyedUnarchiver unarchivedObjectOfClasses:allowed fromData:archived error:&error];
    XCTAssertNil(error);
    XCTAssertNotNil(decoded);
    XCTAssertEqual(decoded.highScore, 9999);
    XCTAssertNotNil(decoded.bullets);
}

- (void)testSKNumberNodeHandlesEdgeCasesWithoutCrashing
{
    SKNumberNode *node = [[SKNumberNode alloc] initWithNumber:0
                                                         size:CGSizeMake(100, 20)
                                                     position:CGPointZero
                                                  sizeOfDigit:CGSizeMake(20, 20)
                                               numberOfDigits:4
                               shouldFillEmptyDigitsWithZeros:NO];
    XCTAssertEqual(node.children.count, 4UL);

    node.number = 100;
    node.number = 9;
    node.number = 999999;
    node.number = -42;
    node.number = 0;

    SKNumberNode *zeroPadded = [[SKNumberNode alloc] initWithNumber:42
                                                               size:CGSizeMake(100, 20)
                                                           position:CGPointZero
                                                        sizeOfDigit:CGSizeMake(20, 20)
                                                     numberOfDigits:5
                                     shouldFillEmptyDigitsWithZeros:YES];
    zeroPadded.number = 7;
    XCTAssertEqual(zeroPadded.children.count, 5UL);
}

- (void)testCheckCollisionDetectsOverlap
{
    SKSpriteNode *a = [SKSpriteNode spriteNodeWithColor:[SKColor whiteColor] size:CGSizeMake(100, 100)];
    SKSpriteNode *b = [SKSpriteNode spriteNodeWithColor:[SKColor whiteColor] size:CGSizeMake(50, 50)];

    a.position = CGPointMake(0, 0);
    b.position = CGPointMake(10, 0);
    XCTAssertTrue(checkCollision(a, b));

    b.position = CGPointMake(200, 0);
    XCTAssertFalse(checkCollision(a, b));
}

- (void)testSKButtonResetsOnTouchCancel
{
    SKButton *button = [SKButton buttonWithTexture:nil
                                          withSize:CGSizeMake(50, 50)
                                      childTexture:nil
                                          withSize:CGSizeMake(30, 30)];
    button.isSelected = YES;
    XCTAssertTrue(button.isSelected);

    [button touchesCancelled:[NSSet set] withEvent:nil];
    XCTAssertFalse(button.isSelected);
}

@end
