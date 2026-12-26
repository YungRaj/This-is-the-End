//
//  AppDelegate.swift
//  This is the End
//

import SpriteKit
import UIKit

/// Main UIKit application delegate responsible for window bootstrap, bundle resource staging,
/// and pausing/resuming active menus or gameplay across app lifecycle transitions.
public class AppDelegate: UIResponder, UIApplicationDelegate {
    /// The primary application window hosting ``TITEViewController``.
    public var window: UIWindow?

    /// Returns a landscape-normalized screen size unless the device is currently reported as portrait.
    private func screenSizeOrientationIndependent() -> CGSize {
        let screenSize = UIScreen.main.bounds.size
        if UIDevice.current.orientation.isPortrait {
            return screenSize
        }
        return CGSize(width: max(screenSize.width, screenSize.height),
                      height: min(screenSize.width, screenSize.height))
    }

    /// Walks the view controller hierarchy from ``window``'s root to find the currently active controller.
    /// - Returns: The top-most visible or child `UIViewController`, if one exists.
    func topViewController() -> UIViewController? {
        return topViewController(withRootViewController: window?.rootViewController)
    }

    /// Recursively resolves the active child or presented view controller.
    /// - Parameter rootViewController: Starting controller in the hierarchy.
    /// - Returns: The deepest active `UIViewController`.
    private func topViewController(withRootViewController rootViewController: UIViewController?) -> UIViewController? {
        guard let rootViewController else {
            return nil
        }
        if let nav = rootViewController as? UINavigationController {
            return topViewController(withRootViewController: nav.visibleViewController)
        } else if let presented = rootViewController.presentedViewController {
            return topViewController(withRootViewController: presented)
        } else if !rootViewController.children.isEmpty {
            return rootViewController.children.last
        } else {
            return rootViewController
        }
    }

    /// Copies the bundled `GameContents.plist` into a writable sandbox directory if missing or outdated.
    /// - Parameter directory: Target search-path directory (typically `.cachesDirectory`).
    private func createWorkingPlist(into directory: FileManager.SearchPathDirectory) {
        guard let bundlePath = Bundle.main.path(forResource: "GameContents", ofType: "plist"),
              let dirPath = NSSearchPathForDirectoriesInDomains(directory, .userDomainMask, true).first else {
            return
        }

        let writablePath = (dirPath as NSString).appendingPathComponent("GameContents.plist")
        let fileManager = FileManager.default
        let exists = fileManager.fileExists(atPath: writablePath)
        var isLatest = false

        if exists,
           let bundleAttrs = try? fileManager.attributesOfItem(atPath: bundlePath),
           let cachesAttrs = try? fileManager.attributesOfItem(atPath: writablePath),
           let bundleDate = bundleAttrs[.modificationDate] as? Date,
           let cachesDate = cachesAttrs[.modificationDate] as? Date {
            isLatest = cachesDate >= bundleDate
        }

        if !(exists && isLatest) {
            if exists {
                try? fileManager.removeItem(atPath: writablePath)
            }
            try? fileManager.copyItem(atPath: bundlePath, toPath: writablePath)
        }
    }

    /// Initializes the main `UIWindow`, attaches ``TITEViewController``, and stages `GameContents.plist`.
    public func application(
        _ application: UIApplication,
        willFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        if window == nil {
            var frame = UIScreen.main.bounds
            frame.size = screenSizeOrientationIndependent()
            let newWindow = UIWindow(frame: frame)
            newWindow.rootViewController = TITEViewController()
            newWindow.makeKeyAndVisible()
            window = newWindow
            createWorkingPlist(into: .cachesDirectory)
        }
        return true
    }

    /// Pauses the animated title screen timer when the app loses focus.
    public func applicationWillResignActive(_ application: UIApplication) {
        if topViewController() is MainMenuViewController {
            NotificationCenter.default.post(name: .mainMenuPauseFrame, object: nil)
        }
    }

    /// Automatically pauses ``GameScene`` when the app enters the background during gameplay.
    public func applicationDidEnterBackground(_ application: UIApplication) {
        if let gameVC = topViewController() as? GameInstanceVC,
           let skView = gameVC.view as? SKView,
           let scene = skView.scene as? GameScene {
            scene.pauseGame()
        }
    }

    /// Resumes the animated title screen timer when returning to the foreground.
    public func applicationWillEnterForeground(_ application: UIApplication) {
        if topViewController() is MainMenuViewController {
            NotificationCenter.default.post(name: .mainMenuResumeFrame, object: nil)
        }
    }
}
