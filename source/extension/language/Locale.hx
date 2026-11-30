package extension.language;

abstract Locale(String) to String
{
	public var language(get, never):String;
	public var script(get, never):Null<String>;
	public var region(get, never):Null<String>;

	inline function new(value:String)
	{
		this = value;
	}

	@:from
	public static function fromString(value:String):Locale
	{
		return new Locale(normalize(value));
	}

	public static function normalize(value:String):String
	{
		if (value == null) return 'en';

		var clean:String = StringTools.trim(value);
		var dot:Int = clean.indexOf('.');
		if (dot >= 0) clean = clean.substr(0, dot);
		var at:Int = clean.indexOf('@');
		if (at >= 0) clean = clean.substr(0, at);
		clean = StringTools.replace(clean, '_', '-');

		if (clean.length == 0 || clean == 'C' || clean == 'POSIX') return 'en';

		var parts:Array<String> = clean.split('-').filter(part -> part.length > 0);
		var out:Array<String> = [parts[0].toLowerCase()];

		for (i in 1...parts.length)
		{
			var part:String = parts[i];
			if (part.length == 4 && i == 1) out.push(part.charAt(0).toUpperCase() + part.substr(1).toLowerCase());
			else if (part.length == 2 || (part.length == 3 && Std.parseInt(part) != null)) out.push(part.toUpperCase());
			else out.push(part.toLowerCase());
		}

		return out.join('-');
	}

	function get_language():String
	{
		var dash:Int = this.indexOf('-');
		return dash < 0 ? this : this.substr(0, dash);
	}

	function get_script():Null<String>
	{
		for (part in this.split('-').slice(1))
			if (part.length == 4) return part;
		return null;
	}

	function get_region():Null<String>
	{
		for (part in this.split('-').slice(1))
			if (part.length == 2 || (part.length == 3 && Std.parseInt(part) != null)) return part;
		return null;
	}

	public function fallbacks():Array<Locale>
	{
		var list:Array<Locale> = [];
		var parts:Array<String> = this.split('-');
		while (parts.length > 0)
		{
			list.push(new Locale(parts.join('-')));
			parts.pop();
		}
		return list;
	}

	public function score(other:Locale):Int
	{
		if (other == null) return 0;
		var a:String = this;
		var b:String = other;
		if (a == b) return 100;
		var me:Locale = new Locale(a);
		if (me.language != other.language) return 0;
		var value:Int = 10;
		if (me.script == other.script) value += 20;
		if (me.region != null && me.region == other.region) value += 40;
		if (other.region == null || me.region == null) value += 5;
		return value;
	}

	public inline function equals(other:Locale):Bool
	{
		return this == (other : String);
	}

	public function sameLanguage(other:Locale):Bool
	{
		return other != null && new Locale(this).language == other.language;
	}

	public function displayName(?inLocale:Locale):String
	{
		return Languages.nameOf(new Locale(this), inLocale);
	}

	public function nativeName():String
	{
		return Languages.nativeNameOf(new Locale(this));
	}

	public function isRTL():Bool
	{
		return Languages.isRTL(new Locale(this));
	}

	public static function best(wanted:Array<Locale>, available:Array<Locale>):Null<Locale>
	{
		if (available == null || available.length == 0) return null;
		if (wanted != null)
		{
			for (want in wanted)
			{
				var bestLocale:Null<Locale> = null;
				var bestScore:Int = 0;
				for (option in available)
				{
					var value:Int = want.score(option);
					if (value > bestScore)
					{
						bestScore = value;
						bestLocale = option;
					}
				}
				if (bestLocale != null) return bestLocale;
			}
		}
		return null;
	}

	public static function system():Locale
	{
		var list:Array<Locale> = systemList();
		return list.length > 0 ? list[0] : fromString('en-US');
	}

	public static function systemList():Array<Locale>
	{
		var list:Array<Locale> = [];

		#if (lime && !macro && lime >= "8.3.0")
		for (locale in lime.system.System.getPreferredLocales())
		{
			if (locale == null || locale.language == null || locale.language.length == 0) continue;
			var code:String = locale.language;
			if (locale.country != null && locale.country.length > 0) code += '-' + locale.country;
			list.push(fromString(code));
		}
		#elseif (lime && !macro)
		var current:Null<String> = lime.system.Locale.currentLocale;
		if (current != null) list.push(fromString(current));
		#elseif js
		var nav:Dynamic = js.Browser.navigator;
		if (nav.languages != null) for (code in (nav.languages : Array<String>))
			list.push(fromString(code));
		else if (nav.language != null) list.push(fromString(nav.language));
		#end

		#if sys
		if (list.length == 0)
		{
			for (name in ['LC_ALL', 'LC_MESSAGES', 'LANGUAGE', 'LANG'])
			{
				var value:Null<String> = Sys.getEnv(name);
				if (value == null || value.length == 0) continue;
				for (code in value.split(':'))
					if (code.length > 0) list.push(fromString(code));
				if (list.length > 0) break;
			}
		}
		#end

		var unique:Array<Locale> = [];
		for (locale in list)
			if (!Lambda.exists(unique, other -> other.equals(locale))) unique.push(locale);
		return unique;
	}

	public inline function toString():String
	{
		return this;
	}
}
