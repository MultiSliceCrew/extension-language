# extension-language

Translations for Haxe games. Works on every target, with extra support for Lime.

## Install

```
haxelib git extension-language https://github.com/MultiSliceCrew/extension-language
```

```xml
<haxelib name="extension-language" />
```

## Usage

```haxe
import extension.language.Language;
using extension.language.Tr;

Language.loadFolder('assets/languages');
Language.useSystem('en');

trace('menu.play'.tr());
trace(Language.get('hello', {name: 'Boyfriend'}));
trace(Language.plural('songs', 3));

Language.onChange.add(locale -> refreshTexts());
Language.set('pt-BR');
```

Files can also be embedded at compile time:

```haxe
Language.loadFiles(extension.language.macro.Embed.folder('languages'));
```

## Folder layout

```
languages/
  en.json             keys as written
  pt-BR.properties    keys as written
  es/menu.json        keys prefixed with "menu."
  all.csv             one column per locale
```

## File formats

JSON:

```json
{
  "menu": { "play": "Play" },
  "hello": "Hello {name}!",
  "songs": { "one": "{count} song", "other": "{count} songs" }
}
```

Properties, INI and Apple `.strings`:

```
[menu]
play = Jogar
[]
songs[one] = {count} música
songs[other] = {count} músicas
```

CSV and TSV:

```
key,en,es
menu.play,Play,Jugar
```

Gettext PO files are also supported, including `msgctxt` and plural forms.

## Placeholders

| Syntax | Result |
| --- | --- |
| `{name}` | a field of the params object or map |
| `{0}` | an item of the params array |
| `{score:number}` | number with locale separators |
| `{score:number:2}` | number with 2 decimals |
| `{ratio:percent}` | percentage |
| `{name:upper}` / `{name:lower}` / `{name:capitalize}` | case |
| `{count:plural:songs}` | plural of another key |
| `@{menu.play}` | another translation |
| `{{` / `}}` | literal braces |

## More

- `Language.fallback` decides where missing keys come from.
- `Language.foldOutput = true` removes accents for fonts that only have ASCII.
- `Language.missingList()`, `Language.untranslated(locale)` and `Language.coverage(locale)` help to find missing translations.
- `Language.reader` and `Language.lister` can be replaced to read from mods or archives.
- `Plural.define` and `Languages.define` add rules and names for new languages.
- `Language.useSystem(default)` follows the device language: `Language.followingSystem` stays on until `Language.set` picks one by hand, and `Language.refreshSystem()` (call it when the app comes back to the front) switches if the device language changed. `Language.systemMatch()` tells which language the device would get, and `Language.systemProvider` can be replaced.
- `Language.formatList(['A', 'B', 'C'])` joins words the local way ("A, B, and C", "A, B e C", "A、B、C"), with `disjunction` for "or", and `Language.ordinal(2)` gives "2nd", "2º", "2e" or "第2".

## License

MIT
