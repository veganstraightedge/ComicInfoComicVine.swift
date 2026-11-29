import ComicInfo
import Foundation
import Testing

@testable import ComicInfoComicVine

/// The Comic Vine API key the live tests use, from `COMIC_VINE_API_KEY`.
enum LiveKey {
  static let comicVine = ProcessInfo.processInfo.environment["COMIC_VINE_API_KEY"].flatMap(ComicVine.nonBlank)
}

/// Calls the real Comic Vine API, and is skipped when `COMIC_VINE_API_KEY` isn't set.
@Suite(.enabled(if: LiveKey.comicVine != nil, "COMIC_VINE_API_KEY is not set"))
struct LiveComicVineTests {
  private let comicVine = ComicVine(apiKey: LiveKey.comicVine ?? "", userAgent: "ComicInfoComicVineTests/1.0")

  @Test func testSagaNumberOneIsFoundAndFilledIn() async throws {
    let issue = ComicInfo.Issue(number: "1", series: "Saga", year: 2012)

    let matches = try await comicVine.matches(for: issue)
    let match = try #require(matches.first)
    #expect(match.series == "Saga")
    #expect(match.number == "1")

    let found = try await comicVine.issue(for: match)
    #expect(found.series == "Saga")
    #expect(found.number == "1")
    #expect(found.year == 2012)
    #expect(found.publisher == "Image")
    #expect(found.writer?.contains("Brian K. Vaughan") == true)
  }

  @Test func testSagaNumberOneIsReadFromItsPage() async throws {
    let issue = ComicInfo.Issue(number: "1", series: "Saga", year: 2012)
    let page = try #require(try await comicVine.matches(for: issue).first?.siteURL)

    let found = try #require(try await comicVine.issue(at: page))
    #expect(found.series == "Saga")
    #expect(found.number == "1")
    #expect(found.webLinks == [page.absoluteString])
  }
}
