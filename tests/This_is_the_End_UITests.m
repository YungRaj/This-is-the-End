//
//  This_is_the_End_UITests.m
//  This is the End
//

#import <XCTest/XCTest.h>

@interface This_is_the_End_UITests : XCTestCase
@end

@implementation This_is_the_End_UITests

- (void)saveScreenshot:(NSString *)name
{
    NSString *dir = @"/tmp/tite_playtest";
    [[NSFileManager defaultManager] createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
    NSData *png = [[XCUIScreen mainScreen] screenshot].PNGRepresentation;
    [png writeToFile:[dir stringByAppendingPathComponent:name] atomically:YES];
}

- (void)tapNormalized:(XCUIApplication *)app x:(CGFloat)x y:(CGFloat)y
{
    XCUICoordinate *coord = [app coordinateWithNormalizedOffset:CGVectorMake(x, y)];
    [coord tap];
}

- (void)pressNormalized:(XCUIApplication *)app x:(CGFloat)x y:(CGFloat)y duration:(NSTimeInterval)duration
{
    XCUICoordinate *coord = [app coordinateWithNormalizedOffset:CGVectorMake(x, y)];
    [coord pressForDuration:duration];
}

- (void)testFullGameFlowAndPlaytest
{
    self.continueAfterFailure = NO;

    XCUIApplication *app = [[XCUIApplication alloc] init];
    [app launch];
    XCTAssertTrue([app waitForState:XCUIApplicationStateRunningForeground timeout:10.0]);
    [NSThread sleepForTimeInterval:1.5];
    [self saveScreenshot:@"01_main_menu.png"];

    // 1. Open Help menu and go back
    [self tapNormalized:app x:0.528 y:0.832];
    [NSThread sleepForTimeInterval:1.0];
    [self saveScreenshot:@"02_help_menu.png"];
    [self tapNormalized:app x:0.1125 y:0.125];
    [NSThread sleepForTimeInterval:1.0];

    // 2. Open Settings menu and go back
    [self tapNormalized:app x:0.773 y:0.832];
    [NSThread sleepForTimeInterval:1.0];
    [self saveScreenshot:@"03_settings_menu.png"];
    [self tapNormalized:app x:0.1125 y:0.125];
    [NSThread sleepForTimeInterval:1.0];

    // 3. Tap Play -> Select Game Menu
    [self tapNormalized:app x:0.283 y:0.814];
    [NSThread sleepForTimeInterval:1.0];
    [self saveScreenshot:@"04_select_game_menu.png"];

    // 4. Open Store overlay and close it
    [self tapNormalized:app x:0.90 y:0.125];
    [NSThread sleepForTimeInterval:1.0];
    [self saveScreenshot:@"05_store_menu.png"];
    [self tapNormalized:app x:0.216 y:0.225];
    [NSThread sleepForTimeInterval:1.2];

    // 5. Create game slot 0 (if not already created)
    [self tapNormalized:app x:0.819 y:0.294];
    [NSThread sleepForTimeInterval:0.8];
    // If an alert popped up because slot 0 already existed, tap "No" to keep it
    XCUIElement *noButton = app.alerts.buttons[@"No"];
    if (noButton.exists) {
        [noButton tap];
        [NSThread sleepForTimeInterval:0.5];
    }
    [self saveScreenshot:@"06_slot_created.png"];

    // 6. Tap Play on slot 0 -> Loading screen -> Gameplay
    [self tapNormalized:app x:0.653 y:0.294];
    [NSThread sleepForTimeInterval:1.5];
    [self saveScreenshot:@"07_loading_screen.png"];

    // Wait for loading screen (5s timer + transition) to enter GameScene
    [NSThread sleepForTimeInterval:5.5];
    [self saveScreenshot:@"08_gameplay_start.png"];

    // 7. Playtest controls: fire at enemy, jump, walk right briefly, walk left
    [self pressNormalized:app x:0.125 y:0.917 duration:0.6];
    [NSThread sleepForTimeInterval:0.4];
    [self saveScreenshot:@"09_gameplay_fired.png"];

    [self tapNormalized:app x:0.286 y:0.917];
    [NSThread sleepForTimeInterval:0.3];
    [self saveScreenshot:@"10_gameplay_jumped.png"];
    [NSThread sleepForTimeInterval:1.0];

    [self pressNormalized:app x:0.854 y:0.917 duration:0.4];
    [self saveScreenshot:@"11_gameplay_walked_right.png"];

    [self pressNormalized:app x:0.667 y:0.917 duration:0.4];
    [self saveScreenshot:@"12_gameplay_walked_left.png"];

    // 8. Pause game -> inspect pause menu -> Resume -> Pause -> Save and Quit
    [self tapNormalized:app x:0.083 y:0.091];
    [NSThread sleepForTimeInterval:1.0];
    [self saveScreenshot:@"13_pause_menu.png"];

    // Resume
    [self tapNormalized:app x:0.289 y:0.569];
    [NSThread sleepForTimeInterval:1.0];

    // Pause again & Save and Quit
    [self tapNormalized:app x:0.083 y:0.091];
    [NSThread sleepForTimeInterval:1.0];
    [self tapNormalized:app x:0.50 y:0.569];
    [NSThread sleepForTimeInterval:1.0];
    [self saveScreenshot:@"14_back_to_select_menu.png"];

    XCTAssertEqual(app.state, XCUIApplicationStateRunningForeground);
}

@end
