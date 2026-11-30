package extension.language;

enum abstract PluralCategory(String) to String
{
	var ZERO = 'zero';
	var ONE = 'one';
	var TWO = 'two';
	var FEW = 'few';
	var MANY = 'many';
	var OTHER = 'other';

	public static function fromString(value:String):Null<PluralCategory>
	{
		return switch (value)
		{
			case 'zero': ZERO;
			case 'one': ONE;
			case 'two': TWO;
			case 'few': FEW;
			case 'many': MANY;
			case 'other': OTHER;
			default: null;
		}
	}

	public static final all:Array<PluralCategory> = [ZERO, ONE, TWO, FEW, MANY, OTHER];
}

typedef PluralRule = Float->PluralCategory;

class Plural
{
	static final custom:Map<String, PluralRule> = [];

	public static function define(language:String, rule:PluralRule):Void
	{
		custom.set(language, rule);
	}

	public static function categoryOf(locale:Locale, count:Float):PluralCategory
	{
		for (candidate in locale.fallbacks())
		{
			var rule:Null<PluralRule> = custom.get(candidate);
			if (rule != null) return rule(count);
		}

		var n:Float = Math.abs(count);
		var integer:Bool = n == Math.ffloor(n);
		var i:Int = Std.int(n);
		var mod10:Int = i % 10;
		var mod100:Int = i % 100;

		return switch (locale.language)
		{
			case 'ja' | 'zh' | 'ko' | 'th' | 'vi' | 'id' | 'ms' | 'lo' | 'my' | 'km':
				OTHER;
			case 'pt' if (locale.region == 'PT'):
				integer && i == 1 ? ONE : OTHER;
			case 'pt' | 'fr' | 'hy' | 'kab':
				i == 0 || i == 1 ? ONE : OTHER;
			case 'es' | 'it' | 'ca':
				if (integer && i == 1) ONE else if (integer && i != 0 && i % 1000000 == 0) MANY else OTHER;
			case 'ru' | 'uk' | 'be':
				if (!integer) OTHER else if (mod10 == 1 && mod100 != 11) ONE else if (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14)) FEW else MANY;
			case 'pl':
				if (!integer) OTHER else if (i == 1) ONE else if (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14)) FEW else MANY;
			case 'cs' | 'sk':
				if (!integer) MANY else if (i == 1) ONE else if (i >= 2 && i <= 4) FEW else OTHER;
			case 'hr' | 'sr' | 'bs':
				if (!integer) OTHER else if (mod10 == 1 && mod100 != 11) ONE else if (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14)) FEW else OTHER;
			case 'lt':
				if (!integer) MANY else if (mod10 == 1 && (mod100 < 11 || mod100 > 19)) ONE else if (mod10 >= 2 && (mod100 < 11 || mod100 > 19)) FEW else OTHER;
			case 'lv':
				if (mod10 == 0 || (mod100 >= 11 && mod100 <= 19)) ZERO else if (mod10 == 1 && mod100 != 11) ONE else OTHER;
			case 'ro':
				if (integer && i == 1) ONE else if (!integer || i == 0 || (mod100 >= 2 && mod100 <= 19)) FEW else OTHER;
			case 'ar':
				if (!integer) OTHER else if (i == 0) ZERO else if (i == 1) ONE else if (i == 2) TWO else if (mod100 >= 3 && mod100 <= 10) FEW else if (mod100 >= 11) MANY else OTHER;
			case 'he':
				if (integer && i == 1) ONE else if (integer && i == 2) TWO else OTHER;
			case 'ga':
				if (n == 1) ONE else if (n == 2) TWO else if (integer && i >= 3 && i <= 6) FEW else if (integer && i >= 7 && i <= 10) MANY else OTHER;
			case 'cy':
				if (n == 0) ZERO else if (n == 1) ONE else if (n == 2) TWO else if (n == 3) FEW else if (n == 6) MANY else OTHER;
			case 'hi' | 'bn' | 'fa' | 'zu' | 'am':
				i == 0 || n == 1 ? ONE : OTHER;
			case 'fil' | 'tl':
				if (integer && (i == 1 || i == 2 || i == 3 || (mod10 != 4 && mod10 != 6 && mod10 != 9))) ONE else OTHER;
			default:
				integer && i == 1 ? ONE : OTHER;
		}
	}

	public static function pick(forms:Map<String, String>, locale:Locale, count:Float):Null<String>
	{
		if (forms == null) return null;
		var exact:Null<String> = forms.get('=' + formatCount(count));
		if (exact != null) return exact;
		var category:PluralCategory = categoryOf(locale, count);
		if (count == 0 && forms.exists(ZERO)) return forms.get(ZERO);
		if (forms.exists(category)) return forms.get(category);
		if (forms.exists(OTHER)) return forms.get(OTHER);
		if (forms.exists(MANY)) return forms.get(MANY);
		if (forms.exists(ONE)) return forms.get(ONE);
		for (value in forms)
			return value;
		return null;
	}

	static function formatCount(count:Float):String
	{
		return count == Math.ffloor(count) && Math.abs(count) < 2147483647 ? Std.string(Std.int(count)) : Std.string(count);
	}

	public static function isPluralKey(key:String):Bool
	{
		return PluralCategory.fromString(key) != null || (key.length > 1 && key.charAt(0) == '=' && Std.parseFloat(key.substr(1)) == Std.parseFloat(key.substr(1)));
	}
}
