# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.2.0] - 2026-11-28

### Added

- **`issue(at:)`**: the issue whose Comic Vine page is a URL, such as one a person pasted, read with no search. It's `nil` for any other URL. Needs ComicInfo.swift 1.11.0.

## [0.1.1] - 2026-11-28

### Added

- **Live API tests**, run against the real Comic Vine API when `COMIC_VINE_API_KEY` is set and skipped when it isn't.

## [0.1.0] - 2026-11-26

### Added

- **`ComicVine`**, a `ComicInfo.MetadataSource` for [Comic Vine](https://comicvine.gamespot.com). `matches(for:)` finds the issue with the comic's number in every series whose name matches, ranked by series name then cover year. `issue(for:)` reads the picked issue and its series into a `ComicInfo.Issue`: title, cover year and month, publisher, issue count, summary as plain text, credits by role, characters, teams, locations, story arcs, and its Comic Vine page.
- **`ComicVineError`**: an HTTP error status, or an error Comic Vine reports itself, such as an invalid API key.
