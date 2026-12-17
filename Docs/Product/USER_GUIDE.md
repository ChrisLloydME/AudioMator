# User Guide

This guide describes the workflows implemented in AudioMator for macOS. Button placement can change; behavior described here is tied to the current source.

AudioMator's interface is available in US English only. The iTunes catalog language is selected separately in [Online Metadata](#online-metadata-artwork-and-lyrics).

AudioMator edits metadata in place. It does not create a project file, and it does not keep a backup copy of the original audio file or an undo history. Work on copies, or make a backup, when testing unfamiliar formats or tools.

## Getting Files Into the App

AudioMator has two sources, shown in the sidebar.

### Current Session (Quick Import)

1. Choose **Add Files…** (or press Command-O). The command is in the Edit menu and available as a toolbar button.
2. Select one or more audio files.
3. Files are loaded into the session list. The session is not persisted; files disappear from the app when you remove them or quit.

Quick Import reads files concurrently in the background and adds them to the list in batches as they finish. By default, rows follow file name and path order even as new batches arrive. Dragging rows to a new position switches the list to manual order. Duplicate selections of the same path collapse to one row. Failures are reported per file. Selecting the same path again reuses the existing file identity and refreshes the loaded snapshot, keeping the row's position; removing or clearing rows cannot be undone by a read that was already in flight.

A file that is replaced, moved, or has its containing folder replaced while it is being read is skipped and reported, because the read can no longer be tied to the entry you selected. Select that file again to reload it; AudioMator does not silently retry or bind the result to a different file. Select the audio file itself when a symbolic link is rejected. Access to the files you add is held for the rows that need it and released when the row is removed or the session is cleared.

### Watched Folders

1. Choose **Add Folder…** in the sidebar, **Add Watched Folder…** from the Edit menu, or the add button in Settings → Folders.
2. Choose one or more folders.
3. AudioMator stores security-scoped bookmarks so the folders are restored on later launches. In Settings → File Access, reauthorize an unavailable folder or use Forget to remove its saved record.

Watched folders scan recursively, skipping hidden files and package descendants. In the sidebar, each watched folder expands to show its actual on-disk subfolder hierarchy (excluding hidden folders and packages), built from file paths so navigation works even when every track is untagged. Nested subfolders can be expanded and selected independently. Selecting a watched folder root shows all audio files under that root, including descendant folders; selecting a subfolder scopes the middle list to only the audio files inside that subfolder and its descendants. Current Session (Quick Import) and **All Watched Files** remain flat lists.

Selecting a sidebar folder changes the browsing scope without automatically selecting tracks. Track selection stays in the middle list; switching to a narrower folder prunes any previously selected tracks that are no longer visible so a batch edit cannot include tracks outside the selected folder. With focus in the track list, press **Command-A** (or choose **Edit → Select All**) to select all tracks currently shown for batch editing in the Inspector or other metadata tools.

AudioMator watches each folder's directory entries for added, removed and renamed items; a folder counts as actively monitored only while the open directory still matches the authorized path. Directory changes trigger a debounced rescan (350 ms) that keeps both the file list and the sidebar folder hierarchy in sync. If a subfolder disappears while selected or while an Inspector discard confirmation for switching to it is open, AudioMator falls back to the nearest surviving parent within the same watched root (up to the root itself). Edits inside a file that is already listed are not guaranteed to appear automatically. Use **Refresh Watched Folders** from the Edit menu or a watched folder's context menu, or **Refresh** for a folder in Settings → Folders, to rescan and reattach monitoring. On app activation, the selected files are checked for external changes as well.

If a folder contains too many directories (the monitoring limit is 128 per folder), becomes unavailable, or its path now refers to a different directory, the sidebar and Settings → Folders report degraded automatic refresh with the reason. Restore or reauthorize the folder, then refresh again; a folder that moved to a new path must be added again.

Removing a watched folder from AudioMator does not delete it from disk.

## Selecting Files

The middle list supports single and multiple selection. Selection drives:

- which Inspector, Metadata Editor, conversion, and online tools are active,
- which files Save applies to,
- which files the conversion and online tools operate on.

Changing selection or sidebar source can discard an unsaved Inspector draft. If the draft has changes, AudioMator asks before discarding; the warning can be suppressed in Settings → General.

Files appear in the middle list with configurable columns. Sorting is available by column, and the list also supports manual drag-and-drop ordering (used by track renumbering). Manual drag-and-drop ordering applies only within the current sidebar source view session and resets when you switch to another sidebar source. Visible columns, toolbar buttons, and Inspector fields are configured in Settings → Interface; each section has a restore action.

AudioMator uses a single main window (defaulting to 1,360 × 760 points). The middle list requests at least 680 points of width. To make the window narrower, hide the Inspector.

## Editing Common Metadata (Inspector)

The right Inspector is a curated common-field editor. Settings → Interface → Inspector Metadata Fields controls its rows for both single and multiple selection. Container-specific fields are not automatically appended; use Metadata Editor for additional PropertyMap and native MP4 fields and Tag Inspector for native inspection. New installations show Title, Artist, Album, Composer, Genre, Year, Track Number, Total Tracks, Disc Number, Total Discs, Comment, Album Artist, Release Date, Publisher, Copyright, Explicit and Credits; Date, Original Release Date, Content Group, Grouping and Work are optional. Existing saved field choices are preserved. Hiding a row changes presentation only: it neither deletes file metadata nor discards an existing draft. Save still applies all pending changes, including a draft entered before its row was hidden.

The Inspector edits the fields visible for the current selection. For a single file it is a direct draft of that file. For multiple files it shows shared values and marks mixed values; edited fields are applied to every selected file.

Click any editable value to edit it inline immediately, then press Return or click away to commit the inline edit, or press Escape to undo the current inline edit (including any paired track or disc total updated by that input) without discarding unrelated draft changes; returning from an unchanged value keeps its horizontal scroll position. Double-click a row or value to open the full-size **Edit Metadata Field** sheet. In multi-selection, untouched mixed fields remain unchanged unless you type a new value or explicitly choose **Clear for Selected Files** in **Edit Metadata Field**. Benign background refreshes keep an open **Edit Metadata Field** sheet and focused inline editor intact, while Cancel, selection changes, or pending-review suspension close them safely. Long unfocused values scroll horizontally with a horizontal trackpad swipe, Shift-scroll, or the mouse wheel over that row (handing off to the outer vertical pane at either edge for a mouse wheel, while vertical trackpad swipes continue scrolling the Inspector pane).

A background refresh (watched-folder rescan or imported-file reload) does not recreate or replace a dirty Inspector draft, and a save keeps the original expected revision until it succeeds. After a successful save, fields you did not edit again follow the value read back from disk; edits made while the save was in flight stay pending. If some files in a batch fail, Save retries only those files or your newer changes.

If a passive refresh, scope fallback or removal takes a dirty draft’s files out of the current view — even if the same files still appear in Quick Import or another watched root — AudioMator prunes the selection as usual but keeps your captured values in a review state. The Inspector explains which files are unavailable and shows the captured changes; **Save is suspended** until every captured file is available again in the current view and you choose **Resume Editing**, or you choose **Discard Edits**. Captured values are never applied to other files.

1. Select one or more files.
2. Edit fields in the Inspector.
3. Choose **Save** in the Inspector toolbar or **Save Edits** from the Edit menu to write pending changes, or **Cancel** in the Inspector toolbar (**Cancel Edits** in the Edit menu) to discard them. Both save commands apply to the current selection.

On macOS 26 and later, the Inspector toolbar controls align to the right edge of the pane. Use **Hide Inspector** in the Inspector toolbar to close the pane. Choose **View → Toggle Inspector** to reopen it or to close it from the menu.

Saves write only the fields that changed from the draft's baseline. Before writing, AudioMator checks that the format supports each requested field. If any requested field is unsupported, the file is not written and the unsupported fields are reported.

For multiple files, Inspector, MusicBrainz/iTunes plans, filename/CSV imports and related batch work process up to four independent files concurrently while still serializing operations that touch the same path. Results are per file; a batch can partially succeed. Cancelling stops files that have not started; already started saves finish and report their outcomes. The save issue log records save warnings and failures, plus per-file outcomes for incomplete batches (Settings → Logs). A single operation cancelled before writing does not create a save issue entry; an incomplete batch retains the unprocessed files as warning records so each selected file is accounted for.

### Date and time editing

You can type or paste date text such as `circa 1998`, `Spring 2024`, `2024/6/2`, or an ISO timestamp. AudioMator applies the same text handling as for other metadata values and performs no date-format validation, calendar correction, or time-zone conversion on this path. The Inspector trims leading and trailing whitespace and treats an empty value as a clear. Metadata Editor handles raw values as an ordered list, where an empty value is a distinct entry and **Delete Field** removes the key. Container support, writer verification, and conflict handling still apply. CSV, text, and filename imports likewise skip date-format validation, while their normal input and target checks still apply.

Year, Date, Release Date, and Original Release Date are independent. The Inspector shows a calendar button only on a visible row with a recognized writable route for every file in the selection. Metadata Editor shows **Choose Date…** only for the exact raw key it will write and requires the same field identity across the selection. The table lists eligible routes, subject to the concrete file's write capabilities and refresh state.

| Tag family | Inspector | Metadata Editor raw keys |
| --- | --- | --- |
| ID3v2.4 | Year, Date, Release Date, Original Release Date | `RELEASEDATE`, `ORIGINALDATE`, `ITUNESPURCHASEDATE` |
| MP4 / M4A | Year, Date, Release Date, Original Release Date | Year (`©day`), existing standalone Date (`----:com.apple.iTunes:DATE`), `RELEASEDATE`, `ORIGINALDATE` |
| Vorbis comments | Year, Date, Release Date, Original Release Date | `YEAR`, `DATE`, `RELEASEDATE`, `ORIGINALDATE`, `ITUNESPURCHASEDATE` |
| APEv2 | Year, Date, Release Date, Original Release Date | `YEAR`, `RELEASEDATE`, `ORIGINALDATE`, `ITUNESPURCHASEDATE`. `DATE` is eligible for WavPack. |
| ASF / WMA | Year, Date, Original Release Date | `DATE` → Year |

An existing raw key stays the same when edited. Adding the named **Date** field uses raw `DATE` for verified Vorbis Comment and WavPack targets. Other targets use the text-only raw `STANDALONEDATE` key, separate from the Inspector's **Date** slot. ID3v2.4 raw `DATE` displays as **Year** and stays text-only. MP4 Year and Vorbis Date appear as separate rows when both formats are selected. The date picker is available for the Vorbis Date row. Metadata Editor uses the native `purd` row for MP4 iTunes Purchase Date. Existing legacy text rows remain separately visible. The native MP4 purchase date, legacy MP4 text rows, ID3v2.3 dates, and custom keys use direct text entry. The Inspector's WAV Year picker requires a known ID3v2.4 tag.

Every field that opens the picker offers **Year**, **Year & Month**, and **Full Date**. **Full Date** shows an open monthly calendar and lets you turn on **Add Time** with hour, minute, or second precision. The **Time Zone** dropdown uses the same search control as the Metadata Editor field selector, matches the width of the input, and scrolls vertically when needed. Search by city, region, or identifier, and choose the result with a click or the arrow keys and Return. The system time zone and UTC are quick choices. A recognized existing timestamp keeps its instant, including fractional seconds, when you change the display zone. After entering a new local time, the selected zone is used to interpret it. If daylight saving makes that time occur twice or skip ahead, compare the available choices and their tag previews. When hour precision cannot preserve the chosen time, select the finer precision offered before applying.

**Tag Value Preview** is the final row of the active group and shows the exact value that **Apply** will put in the active Inspector draft or raw value entry. The file is written only when you save the draft. Time values are converted to UTC and marked in the preview. Native ID3v2.4 timestamps omit the `Z`, and date-specific text tags use `Z` unless the same value must also fit an ID3v2.4 target in the batch. Pure dates keep their selected calendar values. Blank, mixed, or unrecognized values open with a starting date and remain untouched until Apply. The format writer still verifies each save and reports any rejected value. The title and grouped rows scroll together when needed, and the sheet buttons stay in the bottom action bar.

### Numbering compatibility

Older numbering values are handled internally and can appear in the normal Track Number, Total Tracks, Disc Number and Total Discs fields. Opening or importing files does not rewrite them. Saving a number change uses the intended field values and preserves the other pair; there is no separate Restore/Cleanup operation. If a number or total cannot be determined safely, enter its intended value in that ordinary field and save again. Unrelated edits preserve existing numbering data. Numeric components are required for semantic edits; text such as `A1` is preserved during unrelated edits but must be changed in Metadata Editor.

### Artwork

Artwork can be replaced from a local image, the photo library, or clipboard data, or cleared. The original embedded bytes are retained for unchanged files. Replacement bytes and MIME type are sent to the metadata pipeline as one artwork patch. Artwork write support is format-dependent and is preflighted like other fields. Single-file controls offer **Choose Artwork…** (Finder or Photo Library), **Fetch Online…**, and **Clear Artwork**; the context menu adds **Import from Clipboard**. Multi-selection controls offer the same actions with **Clear All**, and **Keep Current Artwork** in the context menu.

The Inspector manages the front cover. Back covers, booklets, and Other pictures have no individual preview or clear control. A file containing only those roles cannot be cleared through the Inspector. Clearing an available front cover submits the package’s all-artwork removal operation and can also remove other embedded pictures.

**Fetch Online…** reports search and download problems separately. Use the **Storefront** pop-up button in the sheet header to choose the iTunes storefront region (artwork is language-independent, so there is no language selector). Changing the storefront cancels any active search, clears the current results and any retryable candidate download error, and searches the chosen region immediately while preserving the captured Inspector draft. Your selected storefront is remembered for subsequent artwork lookups during the current app session, and switching storefronts is disabled while a candidate download is running. A failed search offers **Search Again**, which retries only the search in the current storefront. A failed, timed-out or cancelled candidate download keeps the result grid and selected candidate, shows the reason next to the preview, and changes the primary action to **Try Again**; you can also pick another candidate and apply it without searching again. While a download runs, applying and switching candidates are disabled, and **Stop Download** cancels it without closing the sheet. The selected preview falls back through Apple's preferred image URLs in order, and choosing another candidate starts again at the first URL. Press Escape or choose **Cancel** to close the sheet without applying artwork.

Artwork is applied to the Inspector draft that was active when you chose the image or candidate. If the selection or draft changes, a captured file becomes unavailable, or a newer artwork command runs (including **Clear Artwork**, **Clear All**, **Keep Current Artwork** or another online result) before the image finishes loading, nothing is applied and a message explains what changed. A stale **Fetch Online…** result stays visible for reference but cannot be applied; select the intended files again and choose the artwork again. Artwork from one selection is never transferred to another selection implicitly, and staged artwork is not written to disk until you save the Inspector edits.

## Editing Raw Metadata (Metadata Editor)

The Metadata Editor shows TagLib PropertyMap fields as ordered value lists and supports editing 15 additional native fields in MP4-family files, including iTunes Store IDs and Explicit. PropertyMap values retain duplicates, blank entries, whitespace and embedded line breaks.

- Open it from the toolbar or from **Metadata Editor…** in the Edit menu. On macOS 15, the **Field** and **Value** header background is clipped to the table’s rounded top corners.
- **Add Field…** and **Edit Selected…** open a full-width text editor for one value at a time. If the field has multiple values, the **Value** pop-up above the editor selects which one to edit. **Add Value** appends a blank entry and selects it. **Remove Value** removes the selected entry when there are multiple values. To remove the last value and its key, use **Delete Field** in the main Metadata Editor. A blank entry is a real value.
- When files matched by the row disagree, or the field is missing from some of those files, the editor starts with no values. Enter the replacement list to apply to the matched files.
- **Utilities…** previews the ordered values per file and field, transforms each value independently, and applies exactly the values it showed. **Find & Replace** places its inputs side by side to leave room for the preview. The column headers stay visible as you scroll, and each row grows to fit its taller value column. If the draft changes, review the updated preview before applying again.
- **Done** saves only changed fields. Native edits and PropertyMap edits to the same MP4 file are saved together. An unchanged confirmation creates no change and no write. **Cancel** or closing the window discards the draft.
- On some legacy files, a save can be rejected to avoid rewriting an old tag or exposing a value from a secondary tag. The failed file keeps its original metadata and the draft stays available. See [dependency limitations](../Reference/DEPENDENCY_LIMITATIONS.md#explicit-capability-restrictions).
- Some containers reject a blank, duplicate or multiline array element. The save reports the failure and no substitute write is made; see [dependency limitations](../Reference/DEPENDENCY_LIMITATIONS.md).

The Field column and Add Field search show the same plain field names as the [Metadata Field Guide](METADATA_FIELD_GUIDE.md#shared-field-names-in-metadata-editor), without format, atom, or role suffixes; hover over a field name in the table to see its exact raw key or native atom. In a mixed selection, native rows apply to MP4 files whose native editor exposes the field. **Add Field…** routes supported named fields to the appropriate key or native field for each selected file.

In a mixed selection, common text fields such as **Title** and **Media Type** share one row across compatible tag formats (including MP3, MP4-family files, FLAC, Ogg Vorbis/Opus, AAC, AIFF, WAV, APE/WavPack, and WMA except **Sort Composer**); fixed-width tracker modules stay separate. Editing that row can fill a missing value unless a file already stores that field under a different alias key. Other raw rows apply within their format. For example, MP4 **Content Group** and FLAC **Grouping** have separate rows. Within MP4, native fields (including **Year** and **Content Group**) and canonical MP4 fields whose raw destination matches the canonical atom fill across selected MP4 files (skipping any file that already holds a competing alias), while legacy freeform duplicates, mismatched keys (such as `MUSICBRAINZ_ARTISTTYPE`), custom keys, and existing MP4 **Grouping** or standalone **Date** freeforms apply only to files that already have them. **Edit Selected…**, **Delete Field**, and **Utilities…** use the same row scope. **Utilities…** changes existing text values (including MP4 **Year**, **Date**, **Content Group**, and **Grouping**) and skips typed native MP4 values and blocked mixed-case freeforms.

MP4 **Content Group** (`©grp`) and **Grouping** (`----:com.apple.iTunes:GROUPING`) stay separate rows based on the file's actual atoms, as do **Year** (`©day`) and standalone **Date** (`----:com.apple.iTunes:DATE`), including any mixed-case spellings. To add a new MP4 **Grouping** value, enable the field in **Settings → Interface** and edit it in the Inspector; existing canonical uppercase **Grouping** and **Date** rows (and sole mixed-case freeforms) can be edited, transformed, or deleted in Metadata Editor without affecting **Content Group** or **Year**. A mixed-case **Grouping** or **Date** freeform that coexists with `©grp`/`©day` or another spelling is shown separately and kept read-only so no duplicate atom is created. Changing or deleting uppercase **Grouping** preserves a separate mixed-case **Grouping** and the native **Content Group**. Standard MP4 edits (such as Track Number, Disc Number, BPM, or Title without a coexisting freeform alias) save atomically alongside **Year**/**Date** or **Content Group**/**Grouping**; incompatible operations across **Add Field…**, **Edit Selected…**, **Delete Field**, and **Utilities…** (such as custom raw keys, fields with coexisting or mixed-case freeforms, adding or deleting **Content Group** while both a legacy `CONTENTGROUP` freeform and **Grouping** exist, or leading/trailing whitespace that the MP4 semantic writer cannot preserve) are rejected at the point of action with feedback while keeping your preceding draft intact. For **Explicit**, enter 0 for Not Explicit, 1 for Explicit, or 2 for Clean. **Delete Field** removes the value. Use Tag Inspector to inspect other native structures.

MP4 stores each track or disc number with its total. Enter just the number to retain each file's current total, an explicit pair such as `7/12` to replace both, `7/0` to clear the total, or `/12` to keep only a total. In Metadata Editor, MP4 track and disc components accept `0` to `32,767` (use the Inspector for values up to `65,535`), and MP4 TV Episode, TV Season, and iTunes Artist, Genre, Composer, and Country IDs accept `0` to `2,147,483,647`. The editor rejects invalid numeric or Boolean MP4 values when staging the change. Use the Inspector for MP4 pairs that have legacy numbering tags so the pair and its historical copies can be updated together.

The editor's draft is independent of the Inspector draft.

### Looking up field guidance

Choose **Help → Metadata Field Guide**. Search the sidebar by field name or a storage key, then select the field to see its purpose and format-specific editing guidance. To look up a Store genre number offline, select **iTunes Genre ID**, choose a media type, and search by genre name or ID before entering it in Metadata Editor. [Field Guide](METADATA_FIELD_GUIDE.md) · [iTunes Genre ID lookup](METADATA_FIELD_GUIDE.md#itunes-genre-id-lookup)

## Inspecting Raw Tags (Tag Inspector)

Tag Inspector is read-only. It opens as a Metadata Details sheet and shows:

- a TagLib properties section,
- ID3v2 frames when available,
- preserved bridge sections such as legacy ID3v1 data and the MP4 ItemMap,
- AudioMator compatibility notes when legacy and canonical values differ.

Tag Inspector can show the same lyrics in multiple sections. TagLib Properties shows the mapped value, ID3v2 Frames shows the native `USLT` frame, and AVFoundation Metadata shows Apple’s independent read. A standalone timestamp remains part of the lyrics.

For M4A and other MP4 files, the ItemMap lists the number of embedded covers and each image's size in bytes when a `covr` item is present. A single cover with a 17041015-byte payload appears as `covr = <CoverArt: 1 image, 17041015 bytes>`.

Use it when a value read back after saving differs from what you entered, or when you need to confirm what the dependency actually parses.

## Saving, Conflicts, and Reloading

### Conflict strategies

Settings → Conflicts controls what happens when a file changes on disk while an Inspector or Metadata Editor draft is open:

| Strategy | Behavior |
| --- | --- |
| Merge non-conflicting changes (Recommended; default) | Merge edits to untouched fields; keep the draft and stop when the same field changed on both sides. Exact single-field convergence is accepted. |
| Prefer my changes | Apply the draft to conflicting fields. |
| Prefer disk changes | Keep the disk value for conflicting fields and report the discarded draft fields. |
| Require manual reload | Stop if the revision changed and require a reload. |

Track number/total tracks, disc number/total discs, and artwork are handled as groups. Preview-based tools, online write plans, track renumbering, lyrics application, and Erase All Tags keep stricter revision requirements and are not affected by this setting.

Automatic conflict merging requires matching audio-content continuity tokens. Supported layouts include native and ID3v2-prefixed FLAC, MP3, MP4/M4A with AAC or ALAC, Ogg Vorbis and Opus, WAV, and AIFF. If the audio layout cannot be verified, or the file changes before the original token is captured for editing, use **Reload from Disk**.

### Reload from Disk

Use **Reload from Disk** in the list context menu to reread selected files. If the Inspector has unsaved changes, AudioMator asks before discarding them.

Returning to AudioMator also checks the selected files. Unchanged revisions are skipped; changed or missing files are reread. A clean draft follows the refreshed file. A dirty draft keeps its original baseline and pending edits.

The conflict setting does not continuously watch every open file. Watched-folder events and activation checks are the refresh triggers.

### Failure reporting

AudioMator distinguishes:

- nothing was written,
- written and refreshed successfully,
- written but the in-memory snapshot could not be refreshed,
- partial batch success,
- cancellation before the mutation started,
- manual recovery required after an incomplete rename rollback.

A "saved but could not refresh" result means the disk write succeeded. Do not retry it as though it failed; reload instead. A post-commit durability failure is also reported as saved with a warning.

## Filename, Text, CSV, and Field Conversion

Open **Filename & Metadata** from the toolbar or the Edit menu. The tool has seven modes:

1. **Metadata to Filename** — build a new base name from a template, keeping the extension.
2. **Filename to Metadata** — parse a filename stem with a match template and write the captured values.
3. **Metadata to Text** — render one record per file with a text template.
4. **Text to Metadata** — parse one record per line and write matched fields.
5. **Metadata to CSV** — export a column-based CSV.
6. **CSV to Metadata** — import CSV columns into selected files.
7. **Copy or Cut Metadata Fields** — copy or move one field into another for each selected file.

Templates use `{{field}}` placeholders. Filename and text templates support `{{title}}`, `{{artist}}`, `{{album}}`, `{{albumArtist}}`, `{{composer}}`, `{{genre}}`, `{{trackNumber}}`, `{{discNumber}}`, `{{year}}`, `{{date}}`, `{{releaseDate}}`, `{{originalReleaseDate}}`, `{{comment}}`, `{{publisher}}`, `{{copyright}}` and `{{credits}}`; unmatched parts can use `{{_ignore}}`.

### Preview before writing

Every mode builds a preview plan before applying changes. The preview identifies unmatched, ambiguous, invalid, unchanged, and writable rows. Files changed since the preview are rejected inside the file mutation reservation. There is no Refresh Preview button.

Scroll the conversion page to review the preview. Comparison tables and text output grow as rows are added or text wraps. The CSV export preview shows up to 24 rows and scrolls horizontally when its columns exceed the available width.

In **Filename to Metadata**, date fields accept freeform text such as `Spring 2024`. If the filename can be split in more than one valid way, its preview shows **Ambiguous Match** and skips that file. Adjust the template with more specific fixed text between fields, then review the new preview before applying.

### Text and CSV rules

- Text and CSV exports start with `# AudioMator-Metadata-Profile: 2`, which marks the exchange profile and lets reimports preserve independent Year, Date, Release Date and Original Release Date values. Files without the marker are read with the legacy v1 meanings; unknown newer profile versions are rejected.
- In a v2 export, an unquoted `<remove>` cell removes that field; a quoted `"<remove>"` is literal text. Text exports escape a literal leading `<remove>` and any leading backslash run so both values round-trip. Legacy or unmarked imports treat `<remove>` as literal text.
- Plain-text templates otherwise have no general escaping syntax. Use CSV when a value can contain a line break or the template's literal separators.
- CSV templates support comma, semicolon, pipe, and tab delimiters, quoted fields, doubled quotes, embedded line breaks, optional headers, and reversible spreadsheet-formula protection. Export is UTF-8 with CRLF rows.
- Imports can match by selection order or by unambiguous locators: File Name, Base Name, Path, Relative Path, or Index.
- Blank imported values are ignored unless **Clear blank imported values** is enabled.
- AudioMator can read UTF-8, UTF-16, Windows-1252, and Mac Roman text.
- Limits: 100,000 files/records, 32 MB of source or generated text, 256 KB per plain-text record, and 1 MB per CSV field.

Writes are verified per file and are not an all-or-nothing batch transaction.

### Copy or Cut Metadata Fields

Choose a source field, a destination field, and **Copy** or **Cut**. Each file uses its own source value. Copy keeps the source; Cut clears it in the same save. Transfers between multi-value fields (such as **Artist** → **Album Artist**) preserve all separate values in order instead of flattening them into a single string. When a source field contains multiple separate values and the destination stores only a single value (such as **Title** or **Comment**), **Cut** is blocked by default to avoid losing entries—use **Copy**, or explicitly check the confirmation option to flatten into one value and clear the source array. Files with an empty source are skipped. Files with invalid destinations or unverifiable revisions are skipped. Operations that leave a total without a number retain the total.

## Renumbering Tracks

1. Arrange files in the intended order in the middle list (or select a subset).
2. Choose **Renumber Tracks…**.
3. Choose ascending or descending direction and a start number from 1 to 9,999 (default 1). There is no zero-padding option; a blank or invalid start disables Apply.
4. Review the compact sequence/range preview (showing the leading numbers, assigned numeric range, target counts, and a **Not Written** summary of skipped, duplicate, or blocked items), then apply.

Renumbering applies the reviewed plan with the package revision captured at review time, then reloads each file from disk. Unsupported, refresh-required and duplicate targets are skipped without consuming numbers, and a file that already has the desired number is reported as unchanged with no write. Totals, disc numbers and unrelated fields are preserved. Failures and warnings are reported per file, and the operation is serialized with other file mutations.

## Online Metadata, Artwork, and Lyrics

Open **Online Metadata** from the toolbar or the Edit menu. Choose a source:

- **MusicBrainz** — recordings, releases, relationships, credits, identifiers.
- **iTunes** — Apple catalog metadata, UPC/link/store-ID lookup, artwork.
- **LRCLIB** — synced lyrics for the selected track metadata.

Opening Online Metadata or choosing a source only prepares the local query fields and shows the provider picker; no provider is contacted. Each provider starts network requests only from its own explicit action: the **Search** button (or Return) in the MusicBrainz or iTunes form, or **Auto Apply Best Matches** or **Search** in LRCLIB. Selecting a source tile, returning to Sources, reopening the window, and LRCLIB Previous/Next do not start requests; use Search to run a query for the current row or provider.

On the MusicBrainz and iTunes search pages, the search form or **Selected Files** summary, provider options, and results area scroll together. The results area shows one labeled progress indicator throughout each search, including when you search again from an existing results list. The window title and toolbar stay fixed above the scrolling content, with the native toolbar background separating the back button, search modes, **Search**, and **Clear** from the results as you scroll.

Review results and the write plan before applying. Provider results are written through the same metadata pipeline and revision guards as manual edits.

In the iTunes source, use **Storefront** to choose the catalog region and the adjacent language menu to choose the language of returned catalog metadata. Changing regions selects the new storefront's default language. Changing either selection clears the current results and navigation while preserving the search fields. Select **Search** to submit again. Album and track details, including tracks opened from an album detail, use the storefront and language that produced the result. The catalog determines which fields are localized. For example, a genre can change while the track title stays the same.

LRCLIB synced lyrics are bound to the file revision that was reviewed when the browser queued the file. Editing or replacing that file and reloading it while LRCLIB is open can reuse the same stable ID and path; applying the old lyrics result is then refused and asks you to close and reopen LRCLIB (or rerun Online Metadata) so the current values are reviewed again. Leaving LRCLIB with **Sources**, closing the Online Metadata window, or starting a new LRCLIB session cancels outstanding lookups and any lyrics write that has not started saving. A save that already started completes and is reported in the HUD and Settings → Logs. Returning to LRCLIB from Sources keeps the queued files so you can search again; it clears the previous results and review.

MusicBrainz requests are rate-limited to one request per 1.1 seconds and identify the app in the `User-Agent`; HTTP 503 responses are retried up to two times. Provider outages, rate limits, malformed responses, and cancellations are surfaced in the UI; partial provider failures are possible.

See [Online Metadata](../Architecture/ONLINE_METADATA.md) and [Acknowledgements and Privacy](../ACKNOWLEDGEMENTS_AND_PRIVACY.md) for data sent to each service.

## MuseAmp Compatibility IDs

With Settings → General → **MuseAmp Compatibility** enabled, the track list context menu shows **Create MuseAmp IDs…**. The operation writes a JSON payload into each selected file's Comment field:

```json
{"albumID":"…","trackID":"…","v":1}
```

This replaces the existing Comment value on those files. IDs are deterministic for the same album/track identity within a generation run. AudioMator is not affiliated with MuseAmp.

## Settings

Settings contains six tabs:

- **General** — welcome screen on launch, **Show Now** to reopen the welcome screen, warn before discarding Inspector edits, automatic update checks and automatic update downloads (packaged releases), MuseAmp compatibility.
- **Interface** — visible toolbar buttons, list columns, and Inspector metadata fields, each with a restore action.
- **Folders** — file-access authorizations and watched folders.
- **Conflicts** — Inspector/Metadata Editor conflict strategy.
- **Logs** — locally persisted save issue history, with copy and clear actions.
- **About** — version, build, contact link, release notes, acknowledgements, privacy, and the manual update check.

## Contacting AudioMator Support

Choose **Help → AudioMator Help** to see the support email address alongside your app version and build. Click the copy icon beside the address. A checkmark briefly confirms the copy. Paste the address into a message in your preferred email app or webmail.

## Checking for Updates

In a packaged release, choose **Check for Updates…** from the app menu or Settings → About. Sparkle checks the signed update feed and offers to download and install a compatible newer build.

Automatic updates are off by default. In a packaged release, you can opt in during the Welcome screen's **Automatic Software Updates** page or at any time in **Settings → General → Updates**: enable **Automatically Check for Updates** so Sparkle periodically checks GitHub Releases for signed updates in the background, and optionally enable **Automatically Download Updates** to download signed updates in the background and install them when AudioMator quits. Turning off **Automatically Download Updates** prevents future background downloads, though an update that has already finished preparing may still install when AudioMator quits (Sparkle retains the staged install-on-quit handoff). Development builds without Sparkle release configuration keep those switches disabled and open GitHub Releases from **Check for Updates…**.

Quit and update restarts are blocked while a save or rename is in progress. Wait for the operation to finish and retry. If the Inspector or Metadata Editor has unsaved changes, choose **Keep Editing** to stay in the app and save, or **Discard and Quit** to proceed.

From 3.0.2 or earlier, download and install the first Sparkle-enabled release from [GitHub Releases](https://github.com/ChrisLloydME/AudioMator/releases). Development builds without Sparkle release configuration open the same page.

## Where AudioMator Stores Data

- Watched-folder and file-access bookmarks: app preferences (`UserDefaults`).
- Interface preferences and conflict policy: app preferences.
- Save issue log: `Application Support/AudioMator/SaveIssueLog.json` inside the app sandbox container; the log keeps at most 200 entries.
- User-selected audio files: unchanged location; metadata is written in place.
- Rename recovery records: `Application Support/AudioMator/RenameJournal/` inside the app sandbox container. They contain the recorded original, temporary and new names plus local file-entry identity evidence, and are retained only until the interrupted rename is restored, acknowledged, or confirmed complete. They never contain metadata, drafts, or access bookmarks.
- Software update state (packaged releases): Sparkle update-check/skip preferences in `UserDefaults`, plus temporary downloaded and staged update archives under `Caches/<bundleID>/org.sparkle-project.Sparkle/` (pruned after 10 days); see [Configuration](../Reference/CONFIGURATION.md#local-persistence).

AudioMator does not store copies of audio files.

## Recovery and Unusual Number Text

After a rename, a file becomes editable again automatically only when the app can read its metadata in full and confirm it is the same file entry at the new location. If that check fails, or a different file now has the name, metadata editing stays disabled even if the app can still read basic file details. Automatic activation checks and watched-folder rescans never re-enable editing. Resolve any pending Inspector draft and choose **Reload from Disk**. If a different file has replaced the original, check the details and choose **Accept Replacement** to resume editing. If the replacement changes again before acceptance, reload and review it again. The recovery block also prevents renaming until resolved.

If a rename is interrupted before it finishes — for example the app quits or the Mac loses power — AudioMator keeps a local rename recovery record. If a rename completes on a volume that does not support folder durability sync (`fsync`), AudioMator also keeps the completed record marked **Completed (Durability Unverified)** until you explicitly acknowledge and remove it (without blocking editing or triggering rollback on restart). The next launch shows a warning and never moves files by itself. Open **Settings > Folders > Rename Recovery** to review the recorded original and new names and where each file was found. Choose **Restore Original Names** to put every verified file back (available only for interrupted records): restoration verifies each file entry, never overwrites another file, and stops if a conflicting file has appeared. Choose **Remove Record** when the app shows the rename completed (including durability-unverified records after you verify the renamed files) or that no files moved; removing a record does not move files. If another copy of AudioMator is using rename recovery, wait and check again. Renames are only allowed on volumes that support safe exclusive renaming; a folder on another volume is rejected before anything moves.

Inspector number-text edits require numeric components with the current metadata engine. Existing values such as `A1/12` remain intact during unrelated edits; use Metadata Editor for raw textual values. Renumbering excludes refresh-required files before assigning numbers. Cancelling a provider, filename, CSV/text, raw-map, or renumber batch preserves an in-progress commit and stops before the next file; the summary accounts for unprocessed files.

## Number Pairs and External Changes

Track and disc numbers can be blank while their totals remain set. Clearing an individual number preserves its total; clearing the complete pair clears both. After an external revision change, automatic conflict strategies require the package to verify unchanged audio. Formats or layouts without audio-content identity support require Reload from Disk before saving the draft. Review or discard the draft before reloading.

## Operation Result HUD

Success, warning, and failure results use a centered SF Symbol above the title, followed by a summary and any detailed reasons. Batch results use complete sentences, group file names with their reasons, and state when additional files have issues. Detail groups are kept together within the notification budget; omitted groups are identified with a total count and up to three shortened headings, and an oversized single reason has an explicit omitted-character count. The HUD contains no log-navigation link, remains noninteractive, and does not take keyboard focus. Success results stay visible for 3 seconds, warnings for 8 seconds, and failures for 10 seconds.

An error does not automatically mean that nothing was saved. A partial result identifies the files that succeeded; a save followed by a readback or durability warning is still reported as saved. Detailed reasons from macOS and TagLib remain available in the result or save logs. Automatic refresh, explicit Reload from Disk, and conflict handling retain their existing behavior. Reload from Disk is in the file list's context menu and asks before discarding unsaved Inspector edits.
