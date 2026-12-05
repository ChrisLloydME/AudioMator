# Metadata Field Guide

Choose **Help → Metadata Field Guide** to open the bundled, reusable reference window. The guide is available without opening a file or connecting to a service. It covers all 100 `TagLibAudioMetadata` package metadata fields plus Credits and five technical display values (Duration, Bitrate, Sample Rate, Channels, Format).

Search in the sidebar by a field name, a word in its explanation or editing guidance, or a storage name such as `©day` or `TDRL`. Choose a result to read what the field is for. Date and time entries also show selectable examples, format notes, and AudioMator editing details before the storage table. **Where This Field Is Stored** shows a padded, two-column table of tag formats, storage locations, and editing requirements for package metadata fields. **Learn More** opens fixed official references in the default browser when selected.

The guide uses system appearance, a standard resizable window, a searchable list, split-view selection and native GroupBox/Grid controls. It uses system text styles, accessible section headings, selectable text and examples, and descriptive link labels. Technical mappings follow the explanation and remain visible without a disclosure control. It is a reference, not another editor: it does not select music files, create drafts or change metadata. Inspector visibility remains controlled by Settings → Interface.

## Meaning and mapping

Explanations are editorial paraphrases of ID3.org, Xiph.Org (including XiphWiki), Apple Developer, Microsoft Learn, TagLib, MusicBrainz/Picard, AcoustID, and RFC Editor (RFC 3339) references. The [complete developer table](../Reference/METADATA_FIELD_MAPPING_TABLE.md) includes purposes, sources and cross-layer identities. Other editors and standards may use different names. AudioMator-specific date separation, grouping ownership and advisory choices are explicitly distinguished from the references.

Descriptions and field guidance are bundled in `MetadataFieldGuide`; mappings are read from the installed package registry, not duplicated in the help content or downloaded from the web. A listed storage location shows that a mapping exists, not that every file or operation is editable. Read-only RIFF INFO and ID3v2.3 date locations, role-qualified fields, and unavailable Matroska registrations are labeled accordingly. Opaque playback values are described for recognition, not as instructions to manufacture an encoding.

The reference layout follows Apple's [Offering help](https://developer.apple.com/design/human-interface-guidelines/offering-help), [Writing](https://developer.apple.com/design/human-interface-guidelines/writing) and [Windows](https://developer.apple.com/design/human-interface-guidelines/windows) guidance: task-related help, a standard independent window, plain-language explanations with the field's meaning first, selectable examples, and optional reference links. Visual and keyboard interaction acceptance remain maintainer work; no interactive launch is implied by automated verification.

## iTunes Genre ID lookup

Select **iTunes Genre ID** in the sidebar to see the **iTunes Store Genre IDs** section above **Where This Field Is Stored**. The section explains the numeric Store identifier and its separate text **Genre** field, and embeds the 2,922-entry offline genre catalog across 14 media types directly in the guide without a separate JSON resource file.

The section shows a grouped list of 14 media types with entry counts. Selecting a media type pushes a two-column list of genre names and IDs into the same detail pane. **Search by genre or ID** filters that media type by exact numeric ID or by words in the name or parent categories. The ID text is selectable for copying. Back returns to the field page, and changing the selected sidebar field clears the media navigation path.

The guide uses native SwiftUI search placement for the field sidebar and the media detail toolbar. It requests soft vertical scroll edge effects on macOS 26 and later. [Apple HIG search fields](https://developer.apple.com/design/human-interface-guidelines/search-fields) · [Apple HIG scroll views](https://developer.apple.com/design/human-interface-guidelines/scroll-views)

## What you can save

Each supported tag format shows what to enter below the stored field name, naming the relevant entry point (Inspector or Metadata Editor) when behavior differs:

- **MP4 numbering pairs:** Inspector semantic writes accept `1` to `65,535` for **Track Number**, **Total Tracks**, **Disc Number**, and **Total Discs**. Metadata Editor edits the paired `trkn` (**Track Number**) or `disk` (**Disc Number**) row directly with `0` to `32,767` per part (for example `7/12`, `7` to keep the total, `7/0` to clear it, or `/12` for total only); totals are not separate writable rows in MP4 Metadata Editor. If an MP4 file also has legacy numbering tags (such as standalone `TRACKTOTAL` or `DISCTOTAL` freeforms), Metadata Editor rejects edits to those rows and prompts you to edit and save in the Inspector so the pair and its legacy tags are updated together.
- **MP4 integer and boolean fields:** Metadata Editor enforces `0` to `32,767` for MP4 **BPM**, **Movement Number**, and **Movement Count**, `0` to `2,147,483,647` for MP4 **TV Episode** and **TV Season**, and `0` to `4,294,967,295` for MP4 **iTunes Artist ID** and **iTunes Genre ID**. Boolean fields (**Compilation**, **Gapless Playback**, **HD Video**, **Show Work and Movement**) are edited in Metadata Editor using `1`/`0` (and `true`/`false`/`yes`/`no` on native MP4 `hdvd`), with **Delete Field** to remove them.
- **MP4 Grouping vs. Content Group:** To add a new MP4 **Grouping** (`----:com.apple.iTunes:GROUPING`), enable **Grouping** in **Settings → Interface** and edit it in the Inspector. Existing MP4 **Grouping** rows can also be edited or deleted in Metadata Editor unless a mixed-case freeform coexists with **Content Group** (`©grp`) or another spelling.
- **Read-only and restricted surfaces:** RIFF INFO fields, existing ID3v2.3 dates, and **Rating** (`rate`) are read-only; Matroska registrations are unavailable for editing; **Explicit** uses the Inspector selector or `0`/`1`/`2` in Metadata Editor; role-qualified fields are edited by role key in Metadata Editor.

The guide derives field types and common bounds from the package registry and matches app-enforced bounds in `AudioFormatNumberBounds` and `MetadataEditorDraftKey.MP4RawRule`. **Unverified in AudioMator fixtures:** WMA multi-value/total-requires-number restrictions and XM/S3M/IT tracker module header rules follow prior package write-validation guidance rather than committed WMA or tracker audio fixtures in `AudioMatorTests`. Search includes the editing notes.

## Date and time entries

Five entries — **Year**, **Date**, **Release Date**, **Original Release Date**, and **iTunes Purchase Date** — add **Format and Examples** and **Editing in AudioMator** sections before **Where This Field Is Stored**, while keeping `purpose` concise for Metadata Editor's Add Field suggestions.

Each entry keeps the decision order short and avoids repeating the storage table below:

- **What to enter:** directly copyable examples naming their applicable tag formats, distinguishing specification-defined syntax (such as ID3v2.4 `YYYY-MM`, `YYYY-MM-DD`, and UTC timestamps without `Z`, ID3v2.3 four-digit years and `DDMM` dates, and RIFF INFO `ICRD` `YYYY-MM-DD` only, read-only here) from practical conventions where a container leaves syntax unspecified (such as MP4 `©day`, Vorbis comments, APEv2, text tags using RFC 3339 UTC with `Z`, and native MP4 `purd`, which is kept separate from text-tag `ITUNESPURCHASEDATE` conventions). ID3v2.4 `TDRC` is defined as recording time by the ID3 specification and mapped to **Year** by AudioMator without assigning that meaning to **Year** in other formats.
- **Where to edit and field-specific exceptions:** whether the field appears in the Inspector (default for **Year** and **Release Date**, optional in **Settings → Interface** for **Date** and **Original Release Date**, or Metadata Editor only for **iTunes Purchase Date**), independence across date fields, and key picker exceptions (such as ID3v2.3, WAV **Year** needing a known ID3v2.4 tag, MP4 **Year** (`©day`) and existing MP4 standalone **Date** (`----:com.apple.iTunes:DATE`) rows, raw `RELEASEDATE` on ID3v2.4/MP4/Vorbis Comment/APEv2 vs. text-only `RELEASETIME`, raw `ORIGINALDATE` on ID3v2.4/MP4/Vorbis Comment/APEv2 vs. text-only ASF/WMA and `ORIGINAL YEAR`, raw `STANDALONEDATE`, mixed-family selections, and text-only ID3v2.3 `ITUNESPURCHASEDATE` and native MP4 `purd`).
- **Shared editing behavior:** distinguishes direct text entry (no format checks, date completion, or time-zone conversion, subject to tag support), picker generation (**Year**, **Year & Month**, **Full Date** with optional **Add Time** and **Time Zone**; pure dates stay as chosen; timed values convert to UTC in **Tag Value Preview**), and saving (**Apply** updates the draft only; changes write to disk when you save).

For the full date and time workflow and per-format eligibility matrix, see [Date and time editing](USER_GUIDE.md#date-and-time-editing) in the User Guide.

## Shared field names in Metadata Editor

The Field column, Edit Field sheet, and Add Field suggestions use the same plain field names as the guide and the [mapping table’s UI label column](../Reference/METADATA_FIELD_MAPPING_TABLE.md#complete-cross-layer-table), without format, atom, or role suffixes (for example, **Explicit**, **Track Number**, **Disc Number**, and **Performer** rather than appending `(rtng)`, `(MP4)`, or `(GUITAR)`). Suggestions show the field name and purpose. Choosing a suggestion fills the search box with that name. Hover over a field in the table to see its exact atom or raw key (such as `rtng`, `trkn`, or `PERFORMER:GUITAR`). Custom fields — and ambiguous raw keys across mixed extensions when no storage identity disambiguates them — display their original keys.

Existing rows keep their exact storage identity and use the [Metadata Editor's format scoping rules](USER_GUIDE.md#editing-raw-metadata-metadata-editor). On MP4 files, Metadata Editor separates **Year** (`©day`) from standalone **Date** (`----:com.apple.iTunes:DATE`) and **Content Group** (`©grp`) from **Grouping** (`----:com.apple.iTunes:GROUPING`) using the reviewed file's actual atoms; Vorbis raw `DATE` appears as **Date** and non-MP4 raw `GROUPING` appears as **Grouping**. A mixed selection shows separate rows for these fields. To add new MP4 **Grouping**, enable it in **Settings → Interface** and use the Inspector. Raw `RELEASETIME` appears as **Release Date** and keeps its original key.

## Settings and Inspector labels

Settings → Interface, single/batch Inspector rows, batch edit labels, technical information and list column labels use the same AudioMator name source as the guide and Metadata Editor. Track and Disc list headers say Track Number and Disc Number; their existing number/total display is unchanged. Stored preference identifiers, curated defaults, selection, order, visibility and native write targets are not changed by the display naming.

The field list's preferred width is measured from the longest displayed field name at the system body font size, including space for insets and a scrollbar. The list can be resized, and labels wrap when narrowed. The reference window opens wider to retain useful detail space alongside the list.

The detail pane contains the field name and purpose, format examples and AudioMator editing details for the five date and time fields, genre ID guidance for **iTunes Genre ID**, the storage and editing table for package metadata fields, and official reference links.
