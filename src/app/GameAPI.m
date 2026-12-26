//
//  GameAPI.m
//  This is the End
//
//  Created by Ilhan Raja on 9/16/15.
//  Copyright (c) 2015 Ilhan-Parker. All rights reserved.
//

#import "GameAPI.h"
#import "Badge.h"
#import "Coin.h"
#import "GameScene.h"
#import "PowerUp.h"

NSString *const kPowerUpGod = @"God";
NSString *const kPowerUpCoin = @"Coin";
NSString *const kPowerUpAttack = @"Attack";
NSString *const kPowerUpRun = @"Run";
NSString *const kPowerUpPortal = @"Portal";
NSString *const kPowerUpJump = @"Jump";
NSString *const kPowerUpDefense = @"Defense";
NSString *const kPowerUpHealth = @"Health";

NSString *const kBadgeAttack = @"Attack";
NSString *const kBadgeAUpDDown = @"AUpDDown";
NSString *const kBadgeDUpADown = @"DUpADown";
NSString *const kBadgeCloseCall = @"CloseCall";
NSString *const kBadgeDodgeAttack = @"DodgeAttack";
NSString *const kBadgeLastStand = @"LastStand";
NSString *const kBadgeHealth = @"Health";
NSString *const kBadgeRestoreHealth = @"RestoreHealth";
NSString *const kBadgeCoin = @"Coin";
NSString *const kBadgePlusPUpTime = @"PlusPUpTime";
NSString *const kBadgeDownEnemyA = @"DownEnemyA";
NSString *const kBadgeRun = @"Run";
NSString *const kBadgeJump = @"Jump";
NSString *const kBadgeJumpAttack = @"JumpAttack";
NSString *const kBadgeGod = @"God";

NSString *const kGameNotificationPlayerState = @"playerState";
NSString *const kGameNotificationScore = @"score";
NSString *const kGameNotificationWorld = @"world";
NSString *const kGameNotificationLives = @"lives";
NSString *const kGameNotificationCoins = @"coins";
NSString *const kGameNotificationLevel = @"level";
NSString *const kGameNotificationHealth = @"health";
NSString *const kGameNotificationResume = @"resumeGame";
NSString *const kGameNotificationOver = @"gameOver";
NSString *const kGameNotificationPause = @"pauseGame";
NSString *const kGameNotificationSave = @"saveGame";
NSString *const kMainMenuPauseFrame = @"mainMenuPauseFrame";
NSString *const kMainMenuResumeFrame = @"mainMenuResumeFrame";


BOOL checkAllCollisions(SKNode *node)
{
    if ([node.scene isKindOfClass:[GameScene class]]) {
        GameScene *scene = (GameScene *)node.scene;
        for (SKNode *rectangle in scene.rectangles) {
            BOOL isColliding = checkCollision(node, rectangle);
            if (isColliding) {
                return true;
            }
        }
    }
    return false;
}

BOOL checkCollision(SKNode *a, SKNode *b)
{
    CGFloat aTopLeftX = a.position.x - a.frame.size.width * .15;
    CGFloat aTopLeftY = a.position.y + a.frame.size.height / 2;
    CGFloat aBottomRightX = a.position.x + a.frame.size.width * .15;
    CGFloat aBottomRightY = a.position.y - a.frame.size.height / 2;
    CGFloat bTopLeftX = b.position.x - b.frame.size.width / 2;
    CGFloat bTopLeftY = b.position.y + b.frame.size.height / 2;
    CGFloat bBottomRightX = b.position.x + b.frame.size.width / 2;
    CGFloat bBottomRightY = b.position.y - b.frame.size.height / 2;

    return !(bTopLeftX >= aBottomRightX || aTopLeftX >= bBottomRightX || aBottomRightY >= bTopLeftY ||
             bBottomRightY >= aTopLeftY);
}

NSInteger xScaleNegativeDirectionFromIOSVersion(void)
{
    return -1;
}

SKSpriteNode<CollectableItem> *randomItem(void)
{
    NSInteger random = arc4random() % ((numberOfBadges + numberOfPowerUps) * 2);

    if (random == 10) {
        return randomBadge();
    } else if (random % 2 == 0) {
        return randomPowerUp();
    } else {
        return newCoin();
    }
}

PowerUp *randomPowerUp(void)
{
    return [[PowerUp alloc] initWithType:arc4random() % numberOfPowerUps];
}

Badge *randomBadge(void)
{
    return [[Badge alloc] initWithType:arc4random() % numberOfBadges];
}

Coin *newCoin(void)
{
    return [[Coin alloc] init];
}
