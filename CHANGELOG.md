# Changelog

## 1.1.0

- `Language.useSystem` now keeps following the device language, `Language.refreshSystem()` updates it, `Language.followingSystem` and `Language.systemMatch()` tell the state, and `Language.systemProvider` can be swapped. `Language.set` stops following.
- `Language.formatList` joins items with the local "and" or "or".
- `Language.ordinal` gives local ordinal numbers.

## 1.0.0

- `Language` manager with current and fallback locales, change, load and missing signals.
- `Locale` type: normalizing, regions, scripts, fallback chains, best match and system detection through Lime, the browser or environment variables.
- Plural rules for more than 40 languages, exact `=N` forms and custom rules.
- Placeholders `{name}`, `{0}`, `{value:number}`, `{value:percent}`, `{value:upper}`, `{value:plural:key}` and links `@{key}`.
- JSON (with comments and trailing commas), properties, INI, Apple `.strings`, CSV, TSV and gettext PO files.
- Folder loading with namespaces, a custom reader and lister, and compile time embedding with `Embed.folder`.
- Locale aware number and percent formatting.
- `Text.fold` for fonts without accents, plus locale aware upper and lower case.
- Coverage and untranslated key reports.
