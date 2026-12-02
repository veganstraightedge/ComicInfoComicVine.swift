import ComicInfo
import Foundation
import Testing

@testable import ComicInfoComicVine

struct ComicVineTests {
  private let comicVine = ComicVine(
    apiKey: FixtureURLProtocol.apiKey, userAgent: FixtureURLProtocol.userAgent, session: FixtureURLProtocol.session)
  private let issue = ComicInfo.Issue(number: "1", series: "Futuristic Tales")

  @Test func testItIsCreditedAsComicVine() {
    #expect(comicVine.name == "Comic Vine")
    #expect(comicVine.homeURL.absoluteString == "https://comicvine.gamespot.com/")
  }

  @Test func testItNeedsASeriesAndANumber() {
    #expect(comicVine.missingDetails(for: issue) == nil)
    #expect(comicVine.missingDetails(for: ComicInfo.Issue(number: "1")) != nil)
    #expect(comicVine.missingDetails(for: ComicInfo.Issue(series: "Saga")) != nil)
    #expect(comicVine.missingDetails(for: ComicInfo.Issue(number: " ", series: "Saga")) != nil)
  }

  @Test func testMatchesAreTheNumberedIssueInEveryFoundSeriesOnce() async throws {
    let matches = try await comicVine.matches(for: issue)

    #expect(matches.count == 1)
    let match = try #require(matches.first)
    #expect(match.id == "140529")
    #expect(match.heading == "Cory Doctorow's Futuristic Tales of the Here and Now (2007) #1")
    #expect(match.series == "Cory Doctorow's Futuristic Tales of the Here and Now")
    #expect(match.number == "1")
    #expect(match.title == "Anda's Game")
    #expect(match.coverDate == "2007-10-01")
    #expect(match.details == "IDW Publishing · Cover date 2007-10-01")
    #expect(
      match.siteURL?.absoluteString
        == "https://comicvine.gamespot.com/cory-doctorows-futuristic-tales-of-the-here-and-no/4000-140529/")
  }

  @Test func testTheIssueHasEverythingComicVineKnows() async throws {
    let match = try #require(try await comicVine.matches(for: issue).first)
    let found = try await comicVine.issue(for: match)

    #expect(found.series == "Cory Doctorow's Futuristic Tales of the Here and Now")
    #expect(found.number == "1")
    #expect(found.title == "Anda's Game")
    #expect(found.count == 1)
    #expect(found.year == 2007)
    #expect(found.month == 10)
    #expect(found.day == nil)
    #expect(found.publisher == "IDW Publishing")
    #expect(found.summary?.hasPrefix("For 12-year-old Anda, getting paid real money") == true)
    #expect(found.summary?.contains("<i>") == false)
    #expect(found.webLinks == [match.siteURL!.absoluteString])
  }

  @Test func testAnIssuePageURLReadsTheIssue() async throws {
    let page = "https://comicvine.gamespot.com/cory-doctorows-futuristic-tales-of-the-here-and-no/4000-140529/"
    let url = try #require(URL(string: page))

    let found = try #require(try await comicVine.issue(at: url))

    #expect(found.series == "Cory Doctorow's Futuristic Tales of the Here and Now")
    #expect(found.number == "1")
    #expect(found.title == "Anda's Game")
    #expect(found.webLinks == [page])
  }

  @Test func testAnIssuePageURLIsReadWithoutItsSlashOrSlug() async throws {
    let unslashed = try #require(URL(string: "https://comicvine.gamespot.com/anything/4000-140529"))
    #expect(try await comicVine.issue(at: unslashed)?.number == "1")
  }

  @Test func testOtherURLsAreNotComicVinesIssues() async throws {
    let pages = [
      "https://comicvine.gamespot.com/cory-doctorows-futuristic-tales-of-the-here-and-no/4050-23437/",
      "https://comicvine.gamespot.com/cory-doctorows-futuristic-tales-of-the-here-and-no/4000-abc/",
      "https://comicvine.gamespot.com/",
      "https://example.org/cory-doctorows-futuristic-tales-of-the-here-and-no/4000-140529/",
    ]
    for page in pages {
      let url = try #require(URL(string: page))
      #expect(try await comicVine.issue(at: url) == nil, "\(page)")
    }
  }

  @Test func testAKeptResponseIsReadAsTheIssueWouldBe() async throws {
    let match = try #require(try await comicVine.matches(for: issue).first)
    let fetched = try await comicVine.issue(for: match)

    let kept = try ComicVine.issue(
      fromResponse: Self.fixture("issue_detail"), volumeResponse: Self.fixture("volume_detail"))

    #expect(kept.series == fetched.series)
    #expect(kept.number == fetched.number)
    #expect(kept.count == fetched.count)
    #expect(kept.publisher == fetched.publisher)
    #expect(kept.writer == fetched.writer)
    #expect(kept.summary == fetched.summary)
    #expect(kept.webLinks == fetched.webLinks)
  }

  @Test func testAKeptIssueWithoutItsVolumeHasNoPublisherOrCount() throws {
    let kept = try ComicVine.issue(fromResponse: Self.fixture("issue_detail"), volumeResponse: nil)

    #expect(kept.series == "Cory Doctorow's Futuristic Tales of the Here and Now")
    #expect(kept.title == "Anda's Game")
    #expect(kept.publisher == nil)
    #expect(kept.count == nil)
  }

  @Test func testAKeptErrorResponseIsComicVinesError() {
    #expect(throws: ComicVineError.api("Invalid API Key")) {
      try ComicVine.issue(fromResponse: Self.fixture("invalid_key"), volumeResponse: nil)
    }
  }

  private static func fixture(_ name: String) throws -> Data {
    let url = try #require(Bundle.module.url(forResource: name, withExtension: "json", subdirectory: "Fixtures"))
    return try Data(contentsOf: url)
  }

  @Test func testCreditsGoToTheirRoles() async throws {
    let match = try #require(try await comicVine.matches(for: issue).first)
    let found = try await comicVine.issue(for: match)

    #expect(found.writer == "Dara Naraghi, Esteve Polls")
    #expect(found.penciller == "Esteve Polls")
    #expect(found.inker == "Esteve Polls")
    #expect(found.colorist == nil)
    #expect(found.letterer == "Neil Uyetake")
    #expect(found.coverArtist == "Sam Kieth")
    #expect(found.editor == "Ted Adams")
  }

  @Test func testCharactersTeamsLocationsAndStoryArcs() async throws {
    let match = try #require(try await comicVine.matches(for: issue).first)
    let found = try await comicVine.issue(for: match)

    #expect(found.characters == ["Anda", "Lucy Kemp"])
    #expect(found.teams == ["The Fahrenheits"])
    #expect(found.locations == ["Coursegold"])
    #expect(found.storyArc == "Futuristic Tales")
  }

  @Test func testAWrongKeyIsComicVinesError() async {
    let wrongKey = ComicVine(
      apiKey: "wrong", userAgent: FixtureURLProtocol.userAgent, session: FixtureURLProtocol.session)
    await #expect(throws: ComicVineError.api("Invalid API Key")) {
      try await wrongKey.matches(for: issue)
    }
  }

  @Test func testAnHTTPErrorIsAnError() async {
    let unnamed = ComicVine(apiKey: FixtureURLProtocol.apiKey, userAgent: "", session: FixtureURLProtocol.session)
    await #expect(throws: ComicVineError.httpStatus(403)) {
      try await unnamed.matches(for: issue)
    }
  }
}
