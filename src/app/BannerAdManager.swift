//
//  BannerAdManager.swift
//  This is the End
//

import UIKit

/// Placeholder banner ad manager.
///
/// Currently implemented as a deliberate no-op so menu and gameplay layouts remain uncluttered
/// while keeping a clean integration point ready if banner ads are enabled in the future.
@MainActor
final class BannerAdManager {
    static let shared = BannerAdManager()

    /// Google AdMob official iOS test Banner Ad Unit ID.
    static let testAdUnitID = "ca-app-pub-3940256099942544/2934735716"

    /// Whether banner ads are currently active (`false` while no-op).
    let isEnabled: Bool = false

    private init() {}

    /// No-op: attaches a banner view to `viewController`.
    func attachBanner(to viewController: UIViewController) {}

    /// No-op: displays the banner ad if attached.
    func showBanner() {}

    /// No-op: hides the banner ad if attached.
    func hideBanner() {}

    /// No-op: removes any attached banner ad.
    func removeBanner() {}
}
