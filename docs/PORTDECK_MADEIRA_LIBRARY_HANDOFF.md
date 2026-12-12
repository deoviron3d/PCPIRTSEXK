# PortDeck–Madeira library handoff contract

Status: version 1 PortDeck JSON export is implemented in the app and covered by unit tests; Madeira import, preview, explicit association UI, and end-to-end validation remain outstanding.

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
2. Show a preview and require user confirmation before any persistent changes.
3. Never auto-associate by title, developer, artwork, executable name, or path.
4. Let the user explicitly select an existing Madeira library entry for each PortDeck record.
5. Preserve the PortDeck UUID as external identity and the Madeira UUID as the runtime/library identity.
6. Reject duplicate PortDeck IDs, already-mapped Madeira entries, and conflicting associations with a clear message; do not overwrite silently.
7. Do not add a new launchable Madeira entry from metadata alone. A game must already exist in Madeira's own library or be installed through Madeira's supported flow.
8. Unknown future format versions fail closed with an actionable message; malformed records are reported without partially applying the batch.

## Implementation sequence

1. [x] Add deterministic PortDeck JSON export, an in-app file export action, and unit tests for metadata-only contents, null optional fields, stable UUID preservation, and deterministic ordering. Xcode build/test verification is pending.
2. Add Madeira import preview and explicit per-record association UI using the existing overlay adapter.
3. Persist only the PortDeck identity and approved metadata on the corresponding Madeira entry (or a documented Madeira-owned sidecar if upstream model compatibility requires it).
4. Add tests for duplicate IDs, remapping, unknown versions, malformed payloads, cancellation, and partial failures.
5. Validate the overlay, then compile the Madeira app before claiming the handoff works.
6. Verify a real export/share/import/associate flow on an iPhone before calling the library integration complete.

## Acceptance boundary

A passing JSON/unit test proves only the file contract. Patch application proves only that the overlay applies. The feature is complete only after the app builds and the user-mediated import, explicit mapping, persistence, and Madeira-owned launch path are verified.
