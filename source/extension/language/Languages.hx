package extension.language;

typedef LanguageEntry =
{
	var english:String;
	var native:String;
	@:optional var rtl:Bool;
	@:optional var decimal:String;
	@:optional var group:String;
}

class Languages
{
	static final entries:Map<String, LanguageEntry> = [
		'en' => {english: 'English', native: 'English'},
		'en-US' => {english: 'English (United States)', native: 'English (United States)'},
		'en-GB' => {english: 'English (United Kingdom)', native: 'English (United Kingdom)'},
		'pt' => {english: 'Portuguese', native: 'Português', decimal: ',', group: '.'},
		'pt-BR' => {english: 'Portuguese (Brazil)', native: 'Português (Brasil)', decimal: ',', group: '.'},
		'pt-PT' => {english: 'Portuguese (Portugal)', native: 'Português (Portugal)', decimal: ',', group: ' '},
		'es' => {english: 'Spanish', native: 'Español', decimal: ',', group: '.'},
		'es-ES' => {english: 'Spanish (Spain)', native: 'Español (España)', decimal: ',', group: '.'},
		'es-419' => {english: 'Spanish (Latin America)', native: 'Español (Latinoamérica)', decimal: '.', group: ','},
		'es-MX' => {english: 'Spanish (Mexico)', native: 'Español (México)', decimal: '.', group: ','},
		'fr' => {english: 'French', native: 'Français', decimal: ',', group: ' '},
		'de' => {english: 'German', native: 'Deutsch', decimal: ',', group: '.'},
		'it' => {english: 'Italian', native: 'Italiano', decimal: ',', group: '.'},
		'nl' => {english: 'Dutch', native: 'Nederlands', decimal: ',', group: '.'},
		'pl' => {english: 'Polish', native: 'Polski', decimal: ',', group: ' '},
		'cs' => {english: 'Czech', native: 'Čeština', decimal: ',', group: ' '},
		'sk' => {english: 'Slovak', native: 'Slovenčina', decimal: ',', group: ' '},
		'ru' => {english: 'Russian', native: 'Русский', decimal: ',', group: ' '},
		'uk' => {english: 'Ukrainian', native: 'Українська', decimal: ',', group: ' '},
		'tr' => {english: 'Turkish', native: 'Türkçe', decimal: ',', group: '.'},
		'sv' => {english: 'Swedish', native: 'Svenska', decimal: ',', group: ' '},
		'fi' => {english: 'Finnish', native: 'Suomi', decimal: ',', group: ' '},
		'da' => {english: 'Danish', native: 'Dansk', decimal: ',', group: '.'},
		'no' => {english: 'Norwegian', native: 'Norsk', decimal: ',', group: ' '},
		'ro' => {english: 'Romanian', native: 'Română', decimal: ',', group: '.'},
		'hu' => {english: 'Hungarian', native: 'Magyar', decimal: ',', group: ' '},
		'el' => {english: 'Greek', native: 'Ελληνικά', decimal: ',', group: '.'},
		'ar' => {english: 'Arabic', native: 'العربية', rtl: true},
		'he' => {english: 'Hebrew', native: 'עברית', rtl: true},
		'fa' => {english: 'Persian', native: 'فارسی', rtl: true},
		'hi' => {english: 'Hindi', native: 'हिन्दी'},
		'id' => {english: 'Indonesian', native: 'Bahasa Indonesia', decimal: ',', group: '.'},
		'ms' => {english: 'Malay', native: 'Bahasa Melayu'},
		'fil' => {english: 'Filipino', native: 'Filipino'},
		'vi' => {english: 'Vietnamese', native: 'Tiếng Việt', decimal: ',', group: '.'},
		'th' => {english: 'Thai', native: 'ไทย'},
		'ja' => {english: 'Japanese', native: '日本語'},
		'ko' => {english: 'Korean', native: '한국어'},
		'zh' => {english: 'Chinese', native: '中文'},
		'zh-Hans' => {english: 'Chinese (Simplified)', native: '简体中文'},
		'zh-Hant' => {english: 'Chinese (Traditional)', native: '繁體中文'},
		'zh-CN' => {english: 'Chinese (China)', native: '简体中文'},
		'zh-TW' => {english: 'Chinese (Taiwan)', native: '繁體中文'},
	];

	public static function find(locale:Locale):Null<LanguageEntry>
	{
		if (locale == null) return null;
		for (candidate in locale.fallbacks())
		{
			var entry:Null<LanguageEntry> = entries.get(candidate);
			if (entry != null) return entry;
		}
		return null;
	}

	public static function define(locale:Locale, entry:LanguageEntry):Void
	{
		entries.set(locale, entry);
	}

	public static function known():Array<Locale>
	{
		return [for (key in entries.keys()) (key : Locale)];
	}

	public static function nameOf(locale:Locale, ?inLocale:Locale):String
	{
		var entry:Null<LanguageEntry> = find(locale);
		if (entry == null) return locale;
		if (inLocale != null && inLocale.sameLanguage(locale)) return entry.native;
		return entry.english;
	}

	public static function nativeNameOf(locale:Locale):String
	{
		var entry:Null<LanguageEntry> = find(locale);
		return entry == null ? locale : entry.native;
	}

	public static function isRTL(locale:Locale):Bool
	{
		var entry:Null<LanguageEntry> = find(locale);
		return entry != null && entry.rtl == true;
	}

	public static function decimalSeparator(locale:Locale):String
	{
		var entry:Null<LanguageEntry> = find(locale);
		return entry == null || entry.decimal == null ? '.' : entry.decimal;
	}

	public static function groupSeparator(locale:Locale):String
	{
		var entry:Null<LanguageEntry> = find(locale);
		return entry == null || entry.group == null ? ',' : entry.group;
	}
}
