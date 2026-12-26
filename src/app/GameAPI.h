//
//  GameAPI.h
//  This is the End
//
//  Created by Ilhan Raja on 9/16/15.
//  Copyright (c) 2015 Ilhan-Parker. All rights reserved.
//

#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>
#import <SpriteKit/SpriteKit.h>

#define FRAME_RATE 60.0

@class PowerUp;
@class Badge;
@class Coin;
@protocol CollectableItem;

static const uint32_t playerMask = 0x1 << 0;
static const uint32_t platformMask = 0x1 << 1;
static const uint32_t levelMask = 0x1 << 2;
static const uint32_t enemyMask = 0x1 << 3;
static const uint32_t blockMask = 0x1 << 4;
static const uint32_t itemMask = 0x1 << 5;
static const uint32_t bulletMask = 0x1 << 6;


extern NSString *const kPowerUpGod;
extern NSString *const kPowerUpCoin;
extern NSString *const kPowerUpAttack;
extern NSString *const kPowerUpRun;
extern NSString *const kPowerUpPortal;
extern NSString *const kPowerUpJump;
extern NSString *const kPowerUpDefense;
extern NSString *const kPowerUpHealth;

extern NSString *const kBadgeAttack;
extern NSString *const kBadgeAUpDDown;
extern NSString *const kBadgeDUpADown;
extern NSString *const kBadgeCloseCall;
extern NSString *const kBadgeDodgeAttack;
extern NSString *const kBadgeLastStand;
extern NSString *const kBadgeHealth;
extern NSString *const kBadgeRestoreHealth;
extern NSString *const kBadgeCoin;
extern NSString *const kBadgePlusPUpTime;
extern NSString *const kBadgeDownEnemyA;
extern NSString *const kBadgeRun;
extern NSString *const kBadgeJump;
extern NSString *const kBadgeJumpAttack;
extern NSString *const kBadgeGod;

extern NSString *const kGameNotificationPlayerState;
extern NSString *const kGameNotificationScore;
extern NSString *const kGameNotificationWorld;
extern NSString *const kGameNotificationLives;
extern NSString *const kGameNotificationCoins;
extern NSString *const kGameNotificationLevel;
extern NSString *const kGameNotificationHealth;
extern NSString *const kGameNotificationResume;
extern NSString *const kGameNotificationOver;
extern NSString *const kGameNotificationPause;
extern NSString *const kGameNotificationSave;
extern NSString *const kMainMenuPauseFrame;
extern NSString *const kMainMenuResumeFrame;

BOOL checkAllCollisions(SKNode *node);
BOOL checkCollision(SKNode *a, SKNode *b);

SKSpriteNode<CollectableItem> *randomItem(void);
PowerUp *randomPowerUp(void);
Badge *randomBadge(void);
Coin *newCoin(void);
NSInteger xScaleNegativeDirectionFromIOSVersion(void);
