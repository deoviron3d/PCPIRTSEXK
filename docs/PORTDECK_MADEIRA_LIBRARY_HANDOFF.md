# PortDeck–Madeira library handoff contract

Status: PortDeck version 1 JSON export is implemented and its Xcode simulator tests/build passed. Madeira now has an overlay implementation for bounded JSON validation, an import review screen, explicit one-to-one game selection, conflict checks, and a single-snapshot UUID association write. Overlay application validation passed at commit `11a78f2f66205f2fe6947b6eb35172c9d70ae596` (Actions run [49027919998](https://github.com/deoviron3d/PCPIRTSEXK/actions/runs/49027919998)); the decoder error-classification fix is also validated at commit `0fae69fa89142af0898867e63387188c948b2584` (Actions run [49028017073](https://github.com/deoviron3d/PCPIRTSEXK/actions/runs/49028017073)). Madeira compilation, dedicated importer unit tests, and physical-device handoff remain outstanding.

## Why a handoff is required

PortDeck and Madeira currently have separate iOS application entry points and separate app containers. A static Swift adapter inside Madeira cannot be called directly by the standalone PortDeck app, and one app cannot read the other app's private library files. The supported first connection therefore needs an explicit user-mediated file handoff unless a later, verified shared-app architecture replaces it.

Madeira remains the sole runtime and launch owner. The handoff transfers PortDeck-owned metadata and stable identity only; it does not transfer or start game binaries.

## Version 1 export envelope

The export is UTF-8 JSON with this top-level shape:

    {
      "format": "com.portdeck.library-export",
      "formatVersion": 1,
      "createdAt": "2026-12-12T00:00:00Z",
      "games": [
        {
          "portDeckID": "00000000-0000-0000-0000-000000000001",
          "title": "Example Game",
          "category": "Action",
          "tags": ["Single-player"],
          "artworkReference": null,
          "developer": null,
          "releaseYear": null,
          "summary": null,
          "isFavorite": false,
          "addedAt": "2026-12-12T00:00:00Z",
          "lastPlayed": null
        }
      ]
    }

The example UUID and game are placeholders, not real library data.

## Field rules

- portDeckID is the PortDeck GameEntry.id and must remain stable across exports.
- title and the metadata fields are descriptive only. They must never be used to silently match or launch a Madeira game.
- `artworkReference` is emitted as JSON null for version 1: artwork URLs, local keys, and paths remain in PortDeck. Reimporting may replace any previously imported artwork reference in Madeira with null; PortDeck's local artwork is unchanged.
- Dates use ISO-8601 UTC strings; absent optional values are JSON null.
- Export only metadata required for library presentation and explicit association.

## Data that must not cross this boundary

The exporter omits bookmarks, artwork references, game paths, launch arguments, runtime process state, save data, and game binaries. User-entered text fields (such as title, tags, developer, and summary) are exported verbatim and may contain sensitive information if the user placed it there. Review the JSON before sharing; no automatic redaction of arbitrary text is promised. Bookmarks are app-container/user-grant specific and cannot be treated as valid in Madeira.

## Import and association behavior

1. Validate the format identifier, supported version, UUIDs, required title fields, and payload size before presenting records.
2. Show a review screen and require user confirmation before any persistent changes. The current review lists game identity and descriptive labels; it does not import executable data or automatically create Madeira entries.
3. Never auto-associate by title, developer, artwork, executable name, or path.
4. Let the user select an existing Madeira library entry for each PortDeck record they want to import; existing associations may be preselected for review. The importer saves only selected mappings; unselected games are skipped. Selected mappings must be one-to-one.
5. Preserve the PortDeck UUID as external identity and the Madeira UUID as the runtime/library identity.
6. Reject duplicate PortDeck IDs, duplicate Madeira selections, already-mapped Madeira entries, and conflicting associations with a clear message; do not overwrite silently. The current overlay validates the whole mapping and persists it in one Madeira library snapshot.
7. Do not add a new launchable Madeira entry from metadata alone. A game must already exist in Madeira's own library or be installed through Madeira's supported flow.
8. Unknown future format versions fail closed with an actionable message; malformed records are reported without partially applying the batch.

## Implementation sequence

1. [x] Add deterministic PortDeck JSON export, an in-app file export action, and unit tests for metadata-only contents, null optional fields, stable UUID preservation, and deterministic ordering. The cited Xcode evidence is from an earlier development-branch commit; this branch still needs its own build/test verification.
2. [x] Add bounded version-1 JSON decoding, an in-app file importer, review UI, explicit per-record association, conflict checks, and atomic UUID persistence in the Madeira overlay. Patch application has been checked; compilation and device behavior on this branch are not yet verified.
3. [x] Persist the stable PortDeck UUID on the corresponding existing Madeira entry. Descriptive metadata is persisted with the association in the current overlay.
4. Add dedicated tests for duplicate IDs, remapping, unknown versions, malformed payloads, cancellation, and persistence failures; static overlay checks are not a substitute for these tests.
5. Validate the overlay, then compile the Madeira app before claiming the handoff works.
6. Verify a real export/share/import/associate flow on an iPhone before calling the library integration complete.

## Acceptance boundary

A passing JSON/unit test proves only the file contract. Patch application proves only that the overlay applies. The feature is complete only after the app builds and the user-mediated import, explicit mapping, persistence, and Madeira-owned launch path are verified.

## Reverse discovery handoff

The patched Madeira library can export a separate `app.madeira.library-snapshot` version 1 JSON with Madeira UUID, optional associated PortDeck UUID, and title only. PortDeck validates and reviews the file, lets the user select entries, rejects conflicting associations, preserves existing metadata/settings, and commits the batch atomically. Unassociated Madeira entries require a subsequent PortDeck export and explicit association in Madeira before launch. This file handoff is not live sync, runtime readiness, or a game-file transfer. Build and device validation remain outstanding.

## Import read limit

Madeira reads at most 10 MiB plus one byte from the selected file before decoding,
rather than trusting file-provider size metadata or reading the entire file first.
The security-scoped access remains active until reading completes. Oversized or
malformed files do not reach review or association. Focused host tests cover
file reads at and over the limit; they require Swift and must pass before this
change can be considered tested.

## PortDeck export validation and privacy

Before presenting the file exporter, PortDeck rejects an empty library, more than 1,000 games, duplicate IDs, metadata exceeding the pinned Madeira importer's field limits, and encoded JSON over 10 MiB. Artwork references are always encoded as null to avoid transferring private URLs or local paths; the on-device PortDeck game record is not changed. Other user-entered descriptive fields are exported as entered, so review them before sharing. Version-1 JSON and Madeira's import limits remain unchanged. A Foundation-only cross-contract test passed locally with Swift 6.4 targeting WebAssembly/WASI; PortDeck XCTest and the Xcode build remain unrun.


## Madeira discovery export size

Madeira's discovery exporter rejects encoded snapshots larger than PortDeck's 5 MiB
limit before presenting the file exporter. It reports the size error rather than
truncating titles or silently dropping games. This limit is checked on serialized
bytes; game titles remain user data. A Foundation-only cross-contract boundary test
was added. The new check still requires current Xcode and device validation.


## Conflicting local identities

Discovery import refuses to modify a PortDeck library with duplicate PortDeck
UUIDs or duplicate non-nil Madeira UUIDs. This also applies when the duplicate
entries are unrelated to the current selection. The import does not repair,
overwrite, or remove those entries; restore a valid library before importing.
