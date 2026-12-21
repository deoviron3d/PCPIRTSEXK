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
- artworkReference is an optional PortDeck-owned reference. Do not assume the receiving app can resolve a private URL or local file path.
- Dates use ISO-8601 UTC strings; absent optional values are JSON null.
- Export only metadata required for library presentation and explicit association.

## Data that must not cross this boundary

Do not export security-scoped bookmarks, absolute file paths, Wine prefix paths, executable paths, launch arguments, runtime process state, credentials, tokens, save data, or game binaries. Bookmarks are app-container/user-grant specific and cannot be treated as valid in Madeira.

## Import and association behavior

1. Validate the format identifier, supported version, UUIDs, required title fields, and payload size before presenting records.
2. Show a review screen and require user confirmation before any persistent changes. The current review lists game identity and descriptive labels; it does not import executable data or automatically create Madeira entries.
3. Never auto-associate by title, developer, artwork, executable name, or path.
4. Let the user explicitly select an existing Madeira library entry for each PortDeck record. The importer requires a complete one-to-one mapping before it will save.
5. Preserve the PortDeck UUID as external identity and the Madeira UUID as the runtime/library identity.
6. Reject duplicate PortDeck IDs, duplicate Madeira selections, already-mapped Madeira entries, and conflicting associations with a clear message; do not overwrite silently. The current overlay validates the whole mapping and persists it in one Madeira library snapshot.
7. Do not add a new launchable Madeira entry from metadata alone. A game must already exist in Madeira's own library or be installed through Madeira's supported flow.
8. Unknown future format versions fail closed with an actionable message; malformed records are reported without partially applying the batch.

## Implementation sequence

1. [x] Add deterministic PortDeck JSON export, an in-app file export action, and unit tests for metadata-only contents, null optional fields, stable UUID preservation, and deterministic ordering. Xcode build/test verification is pending.
2. [x] Add bounded version-1 JSON decoding, an in-app file importer, review UI, explicit per-record association, conflict checks, and atomic UUID persistence in the Madeira overlay. Patch-application validation is pending; compilation and device behavior are not yet verified.
3. [x] Persist the stable PortDeck UUID on the corresponding existing Madeira entry. Descriptive metadata is currently preview-only and is not copied into Madeira's library.
4. Add dedicated tests for duplicate IDs, remapping, unknown versions, malformed payloads, cancellation, and persistence failures; static overlay checks are not a substitute for these tests.
5. Validate the overlay, then compile the Madeira app before claiming the handoff works.
6. Verify a real export/share/import/associate flow on an iPhone before calling the library integration complete.

## Acceptance boundary

A passing JSON/unit test proves only the file contract. Patch application proves only that the overlay applies. The feature is complete only after the app builds and the user-mediated import, explicit mapping, persistence, and Madeira-owned launch path are verified.


## Madeira-to-PortDeck discovery snapshot

PortDeck's MadeiraDiscoveryImport decoder reads the version-1 app.madeira.library-snapshot
envelope produced by Madeira's native file exporter. It rejects payloads larger than
10 MiB before JSON decoding, unsupported format identifiers/versions, empty or
oversized game lists, blank/overlong titles, and duplicate Madeira or PortDeck UUIDs.
The result is validated metadata-only review data; decoding does not mutate the
library, infer identity from titles, or create launchable entries. The next slice
must add explicit review/association UI and persist the chosen Madeira UUID while
preserving the PortDeck UUID.
