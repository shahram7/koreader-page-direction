# Book language page direction for KOReader

Sets a book's page-turning direction from its language metadata. Arabic, Hebrew, Persian, Yiddish, and other right-to-left languages get right-to-left page turning; recognized left-to-right languages get left-to-right page turning. You no longer have to switch the direction manually each time you open a book whose metadata disagrees with the current setting.

## Installation

1. Download **`bookpagedirection.koplugin.zip`** from the [Releases](../../releases) page — not the automatically generated **Source code (zip)** archive. The source archive's top-level folder is named after the repository and tag; the plugin zip's folder is already named `bookpagedirection.koplugin`.
2. Extract it into KOReader's `plugins` directory. On a PocketBook this is usually `applications/koreader/plugins/`.
3. Make sure the resulting folder is `plugins/bookpagedirection.koplugin/` and contains `_meta.lua` and `main.lua` directly. Avoid a nested `bookpagedirection.koplugin/bookpagedirection.koplugin/` folder.
4. Restart KOReader.

## How it works

When a document opens, the plugin reads its `language` metadata and checks whether that language is right-to-left. It then sets the book's page-turning direction accordingly.

- Direction is saved **per book** in that book's KOReader settings.
- The first time a book with a recognized language opens, the detected direction is applied.
- Once a book has been handled, the plugin does not automatically overwrite its stored direction on later opens. If you change the page direction manually, that choice is kept.
- If you change KOReader's interface layout direction, the plugin recalculates the stored direction for books whose metadata direction still matches, but leaves manually changed books alone.
- To apply the current metadata language again after changing it (or after a manual change), use the menu action described below.
- The plugin stores a small marker (`book_page_direction`) in the book's settings along with the detected language, RTL/LTR value, and resulting direction.

## Menu action

Open a book and look in the reader menu under the Navigation section for:

- **Page direction from book language: RTL**
- **Page direction from book language: LTR**
- or **Detect page direction from book language** when no direction has been recorded yet.

Tap it to reapply the direction from the book's metadata, even if you changed the direction manually. A notification reports the detected direction, for example:

```text
Page turning: RTL (ar).
```

If the language is missing or not recognized, the plugin leaves the current direction alone and shows:

```text
Book language is missing or not recognized.
```

You can then set the direction manually using KOReader's normal page-direction controls.

## Language handling

- Reads the book's `language` metadata (for example `ar`, `ar-SA`, `fa`, `he`, `yi`, or `en`).
- Uses the first 2- or 3-letter language token.
- Maps common legacy and bibliographic codes such as `arb` (Arabic), `iw` (Hebrew), `ji` (Yiddish), `per`/`pes` (Persian), and `prs` (Dari).
- Ignores undetermined/uncoded markers such as `und`, `zxx`, `mul`, and `mis`.
- Only recognized languages change the direction automatically. If no language is found, nothing is changed.

## Notes and limitations

- Automatic detection only works when the book actually contains recognizable language metadata. Many PDFs and some converted EPUBs do not.
- The plugin runs before the reader's initial page layout is ready, so the direction is correct from the first page rather than after a manual toggle.
- It is designed for reflowable documents whose metadata is exposed through KOReader's document properties.

## Development

Files:

- `_meta.lua` — plugin metadata shown in KOReader.
- `main.lua` — language detection, per-book direction storage, and the reader-menu action.

The release workflow in `.github/workflows/release.yml` packages this repository on any pushed tag and attaches `bookpagedirection.koplugin.zip` to a GitHub release. Push a tag such as:

```sh
git tag v1.0.0
git push origin v1.0.0
```

You can also publish an existing tag without creating a new one: open the repository's **Actions → Release KOReader plugin → Run workflow** and enter the tag name.

The workflow zip always contains a top-level folder named `bookpagedirection.koplugin`. GitHub's automatic **Source code (zip)** archive is separate and cannot be renamed by the workflow.

For the workflow to run, this folder must be the root of its GitHub repository so `.github/workflows/release.yml` is at the repository root.
