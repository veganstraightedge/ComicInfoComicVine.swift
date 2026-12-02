//
// Client.swift
// ComicInfoComicVine
//

import ComicInfo
import Foundation

/// Calls the Comic Vine API with one API key.
struct Client: Sendable {
  static let baseURL = URL(string: "https://comicvine.gamespot.com/api/")!

  /// The fields asked for whenever a volume is read.
  private static let volumeFields = "count_of_issues,id,name,publisher,site_detail_url,start_year"

  /// The most volumes one list request returns.
  private static let volumeListLimit = 100

  let apiKey: String
  let userAgent: String
  let session: URLSession
  /// Handed each response read without error, with its URL without the API key, or `nil`.
  let recorder: (any ComicInfo.ResponseRecorder)?

  /// The series whose names match `query`, best first; Comic Vine stops at 10.
  func searchVolumes(_ query: String) async throws -> [Responses.Volume] {
    try await get(
      "search/",
      [
        "field_list": Self.volumeFields,
        "query": query,
        "resources": "volume",
      ])
  }

  /// Up to 100 volumes whose names contain `name`, newest first.
  ///
  /// Wider than `searchVolumes(_:)`, which can leave a recent series of a common name ("Archie") out.
  func listVolumes(_ name: String) async throws -> [Responses.Volume] {
    // The filter syntax separates filters with commas, so a name's own commas are left out of it.
    let filterName = name.replacingOccurrences(of: ",", with: " ")
    return try await get(
      "volumes/",
      [
        "field_list": Self.volumeFields,
        "filter": "name:\(filterName)",
        "limit": String(Self.volumeListLimit),
        "sort": "start_year:desc",
      ])
  }

  /// The issues numbered `number` in any of the volumes.
  func findIssues(inVolumes volumeIDs: [Int], number: String) async throws -> [Responses.IssueSummary] {
    let volumes = volumeIDs.map(String.init).joined(separator: "|")
    return try await get(
      "issues/",
      [
        "field_list": "cover_date,id,issue_number,name,site_detail_url,volume",
        "filter": "volume:\(volumes),issue_number:\(number)",
      ])
  }

  /// One issue, credits and all.
  func issue(_ id: Int) async throws -> Responses.Issue {
    try await get("issue/4000-\(id)/", [:])
  }

  /// One volume: its publisher, start year and issue count.
  func volume(_ id: Int) async throws -> Responses.Volume {
    try await get("volume/4050-\(id)/", ["field_list": Self.volumeFields])
  }

  /// Calls one API resource and decodes its results.
  private func get<Results: Decodable>(_ path: String, _ parameters: [String: String]) async throws -> Results {
    let asked = parameters.merging(["format": "json"]) { _, added in added }
    var request = URLRequest(url: Self.url(path, asked.merging(["api_key": apiKey]) { _, added in added }))
    request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
    let (data, response) = try await session.data(for: request)

    if let response = response as? HTTPURLResponse, response.statusCode != 200 {
      throw ComicVineError.httpStatus(response.statusCode)
    }
    let results: Results = try Self.results(data)
    // The URL as asked for, but without the API key: it's a secret.
    try recorder?.record(url: Self.url(path, asked), body: data)
    return results
  }

  /// The API URL of `path`, asking with `parameters`, sorted.
  private static func url(_ path: String, _ parameters: [String: String]) -> URL {
    var components = URLComponents(url: baseURL.appending(path: path), resolvingAgainstBaseURL: false)!
    components.queryItems = parameters.sorted { $0.key < $1.key }.map { URLQueryItem(name: $0.key, value: $0.value) }
    return components.url!
  }

  /// A Comic Vine response's results, decoded, or its error.
  static func results<Results: Decodable>(_ data: Data) throws -> Results {
    let decoder = JSONDecoder()
    decoder.keyDecodingStrategy = .convertFromSnakeCase
    // The status is read first: an error response's results are an empty list, whatever was asked for.
    let status = try decoder.decode(Responses.Status.self, from: data)
    guard status.statusCode == 1 else { throw ComicVineError.api(status.error) }
    return try decoder.decode(Responses.Envelope<Results>.self, from: data).results
  }
}
