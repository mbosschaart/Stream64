import XCTest
@testable import Stream64

final class FirmwareUpdateTests: XCTestCase {
    private func update(_ product: String?, _ version: String?) -> FirmwareUpdate? {
        FirmwareUpdate(info: .init(product: product, firmwareVersion: version,
                                    hostname: "C64U-FOUNDER", uniqueId: nil))
    }

    func testCommodoreReleaseLine() {
        for version in ["1.0.0", "1.1.9", "1.2", " v1.2.0 ", "1.2.1-RC1"] {
            XCTAssertEqual(update("C64 Ultimate", version)?.available, "1.2.1", version)
        }
        for version in ["1.2.1", "v1.2.1", "1.2.2", "1.10.0", "2.0.0"] {
            XCTAssertNil(update("C64 Ultimate Founder", version), version)
        }
        XCTAssertEqual(update("C64 Ultimate", "3.14")?.installed, "1.0.0")
        XCTAssertEqual(update("C64 Ultimate", "v3.14.0")?.installed, "1.0.0")
        XCTAssertEqual(update("C64U", "1.1.0")?.available, "1.2.1")
    }

    func testBoardReleaseLineAndLetterRevisions() {
        for product in ["Ultimate 64", "Ultimate 64-II", "Ultimate 64 Elite", "U64", "Ultimate-II+"] {
            for version in ["3.9", "3.14d", "3.15", "3.15.0", "3.15a-rc1", "3.15a", " v3.15A ", "3.15b", "3.15.1", "3.16-rc1"] {
                XCTAssertEqual(update(product, version)?.available, "3.16", "\(product) \(version)")
            }
            for version in ["3.16", "3.16a", "4.0"] {
                XCTAssertNil(update(product, version), "\(product) \(version)")
            }
        }
        XCTAssertEqual(update("Ultimate 64", "3.14d")?.installed, "3.14d")
    }

    func testDownloadSiteFollowsReportedProductEvenWithFounderHostname() {
        for product in ["C64 Ultimate", "Commodore 64 Ultimate", "C64U"] {
            XCTAssertEqual(update(product, "1.2.0")?.downloadURL.absoluteString,
                           "https://commodore.net/downloads", product)
        }
        XCTAssertEqual(update("C64 Ultimate", "3.14")?.downloadURL.absoluteString,
                       "https://commodore.net/downloads")
        for product in ["Ultimate 64", "Ultimate 64-II", "Ultimate 64 Elite", "U64", "Ultimate-II+"] {
            XCTAssertEqual(update(product, "3.15")?.downloadURL.absoluteString,
                           "https://ultimate64.com/Firmware", product)
        }
    }

    func testUnknownIdentityOrInvalidVersionShowsNothing() {
        XCTAssertNil(update(nil, "1.0.0"))
        XCTAssertNil(update("Unknown", "1.0.0"))
        for version in [nil, "", "1", "3..0", "1.0-custom", "3.14.invalid", "unknown"] {
            XCTAssertNil(update("C64 Ultimate", version))
        }
    }
}
