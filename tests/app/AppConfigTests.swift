//
//  AppConfigTests.swift
//  This is the End
//

import Foundation
import XCTest

final class AppConfigTests: XCTestCase {
    func testInfoPlistDisplayNameIsThisIsTheEnd() {
        let displayName = Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String
        XCTAssertEqual(displayName, "This is the End")
    }
}
