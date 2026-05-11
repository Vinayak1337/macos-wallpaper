import Foundation
import SQLite
@testable import Wallpaper
import XCTest

final class WallpaperTests: XCTestCase {
	func testResolvesDirectoryWallpaperForMatchingDisplay() throws {
		let databaseURL = try makeDesktopPictureDatabase(
			dataValues: [
				"left.jpg",
				"right.jpg"
			],
			displayUUIDs: [
				"left-display",
				"right-display"
			],
			pictures: [
				1,
				2
			],
			preferences: [
				(key: 16, dataID: 1, pictureID: 1),
				(key: 16, dataID: 2, pictureID: 2)
			]
		)

		let directory = URL(fileURLWithPath: "/Users/test/Pictures/Wallpapers", isDirectory: true)
		let resolvedURL = try Wallpaper.resolveDirectoryWallpaper(
			directory,
			displayUUID: "left-display",
			databaseURL: databaseURL
		)

		XCTAssertEqual(resolvedURL.path, "/Users/test/Pictures/Wallpapers/left.jpg")
	}

	func testFallsBackToLatestCurrentImagePreference() throws {
		let databaseURL = try makeDesktopPictureDatabase(
			dataValues: [
				"fallback.jpg",
				"ignored-folder"
			],
			displayUUIDs: [
				"known-display"
			],
			pictures: [
				1
			],
			preferences: [
				(key: 16, dataID: 1, pictureID: 1),
				(key: 10, dataID: 2, pictureID: 1)
			]
		)

		let directory = URL(fileURLWithPath: "/Users/test/Pictures/Wallpapers", isDirectory: true)
		let resolvedURL = try Wallpaper.resolveDirectoryWallpaper(
			directory,
			displayUUID: "missing-display",
			databaseURL: databaseURL
		)

		XCTAssertEqual(resolvedURL.path, "/Users/test/Pictures/Wallpapers/fallback.jpg")
	}

	func testKeepsAbsoluteWallpaperPathFromDatabase() throws {
		let databaseURL = try makeDesktopPictureDatabase(
			dataValues: [
				"/Library/Desktop Pictures/System.jpg"
			],
			displayUUIDs: [
				"display"
			],
			pictures: [
				1
			],
			preferences: [
				(key: 16, dataID: 1, pictureID: 1)
			]
		)

		let directory = URL(fileURLWithPath: "/Users/test/Pictures/Wallpapers", isDirectory: true)
		let resolvedURL = try Wallpaper.resolveDirectoryWallpaper(
			directory,
			displayUUID: "display",
			databaseURL: databaseURL
		)

		XCTAssertEqual(resolvedURL.path, "/Library/Desktop Pictures/System.jpg")
	}

	private func makeDesktopPictureDatabase(
		dataValues: [String],
		displayUUIDs: [String],
		pictures: [Int],
		preferences: [(key: Int, dataID: Int, pictureID: Int)]
	) throws -> URL {
		let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
		try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)

		let databaseURL = directory.appendingPathComponent("desktoppicture.db", isDirectory: false)
		let db = try Connection(databaseURL.path)

		try db.execute("CREATE TABLE data (value TEXT)")
		try db.execute("CREATE TABLE displays (display_uuid TEXT)")
		try db.execute("CREATE TABLE pictures (display_id INTEGER)")
		try db.execute("CREATE TABLE preferences (key INTEGER, data_id INTEGER, picture_id INTEGER)")

		for value in dataValues {
			try db.run("INSERT INTO data (value) VALUES (?)", value)
		}

		for displayUUID in displayUUIDs {
			try db.run("INSERT INTO displays (display_uuid) VALUES (?)", displayUUID)
		}

		for displayID in pictures {
			try db.run("INSERT INTO pictures (display_id) VALUES (?)", displayID)
		}

		for preference in preferences {
			try db.run(
				"INSERT INTO preferences (key, data_id, picture_id) VALUES (?, ?, ?)",
				preference.key,
				preference.dataID,
				preference.pictureID
			)
		}

		return databaseURL
	}
}
