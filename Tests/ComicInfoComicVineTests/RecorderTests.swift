import ComicInfo
import Foundation
import Testing

@testable import ComicInfoComicVine

/// Keeps each response it's handed in a folder, in a file named by its URL.
///
/// Comic Vine's searches are made at the same time, so the files aren't numbered in the order they
/// came: two responses could be given the same number.
private struct FolderRecorder: ComicInfo.ResponseRecorder {
  let folder = FileManager.default.temporaryDirectory.appending(path: "ComicVineRecorderTests-\(UUID().uuidString)")

  init() throws {
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
  }

  func record(url: URL, body: Data) throws {
    try body.write(to: file(for: url.absoluteString))
  }

  /// Each kept response's URL, sorted.
  func urls() throws -> [String] {
    try FileManager.default.contentsOfDirectory(atPath: folder.path).compactMap(\.removingPercentEncoding).sorted()
  }

  /// The body kept from `url`.
  func body(from url: String) throws -> Data {
    try Data(contentsOf: file(for: url))
  }

  private func file(for url: String) -> URL {
    folder.appending(path: url.addingPercentEncoding(withAllowedCharacters: .alphanumerics)!)
  }
}

struct RecorderTests {
  private let issue = ComicInfo.Issue(number: "1", series: "Futuristic Tales")

  private func comicVine(apiKey: String = FixtureURLProtocol.apiKey, recorder: FolderRecorder) -> ComicVine {
    ComicVine(
      apiKey: apiKey, userAgent: FixtureURLProtocol.userAgent, session: FixtureURLProtocol.session,
      recorder: recorder)
  }

  @Test func testEachResponseIsHandedToTheRecorderWithItsURLButNotTheKey() async throws {
    let recorder = try FolderRecorder()
    let comicVine = comicVine(recorder: recorder)

    let match = try #require(try await comicVine.matches(for: issue).first)
    _ = try await comicVine.issue(for: match)

    let urls = try recorder.urls()
    // The search, the list, the two issue lists, the issue and its volume.
    #expect(urls.count == 6)
    #expect(urls.allSatisfy { !$0.contains("api_key") && !$0.contains(FixtureURLProtocol.apiKey) })
    #expect(urls.allSatisfy { $0.contains("format=json") })
    #expect(urls.contains("https://comicvine.gamespot.com/api/issue/4000-140529/?format=json"))
    #expect(
      urls.contains(
        "https://comicvine.gamespot.com/api/volume/4050-23437/"
          + "?field_list=count_of_issues,id,name,publisher,site_detail_url,start_year&format=json"))
  }

  @Test func testTheBodyIsHandedOverAsComicVineSentIt() async throws {
    let recorder = try FolderRecorder()
    let comicVine = comicVine(recorder: recorder)
    let match = try #require(try await comicVine.matches(for: issue).first)
    _ = try await comicVine.issue(for: match)

    let fixture = try #require(
      Bundle.module.url(forResource: "issue_detail", withExtension: "json", subdirectory: "Fixtures"))
    let kept = try recorder.body(from: "https://comicvine.gamespot.com/api/issue/4000-140529/?format=json")
    #expect(kept == (try Data(contentsOf: fixture)))
  }

  @Test func testAnAPIErrorIsNotHandedOver() async throws {
    let recorder = try FolderRecorder()

    await #expect(throws: ComicVineError.api("Invalid API Key")) {
      try await comicVine(apiKey: "wrong", recorder: recorder).matches(for: issue)
    }
    #expect(try recorder.urls().isEmpty)
  }
}
