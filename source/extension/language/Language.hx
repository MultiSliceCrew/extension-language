package extension.language;

import extension.language.Parser.Format;

class Language
{
	public static var current(default, null):Locale = 'en';
	public static var fallback(default, set):Locale = 'en';

	public static final onChange:Signal<Locale> = new Signal<Locale>();
	public static final onLoad:Signal<Locale> = new Signal<Locale>();
	public static final onMissing:Signal<String> = new Signal<String>();

	public static var followingSystem(default, null):Bool = false;
	public static var systemDefault(default, null):Null<Locale> = null;
	public static var systemProvider:Void->Array<Locale> = Locale.systemList;
	public static var foldOutput:Bool = false;
	public static var trackMissing:Bool = true;
	public static var missingText:String->String = key -> key;
	public static var reader:String->Null<String> = defaultReader;
	public static var lister:String->Array<String> = defaultLister;

	static final dictionaries:Map<String, Dictionary> = [];
	static final missingKeys:Map<String, Bool> = [];
	static var chain:Array<Dictionary> = [];

	static function set_fallback(value:Locale):Locale
	{
		fallback = value;
		rebuildChain();
		return value;
	}

	public static function add(dictionary:Dictionary, overwrite:Bool = true):Dictionary
	{
		if (dictionary == null) return null;
		var existing:Null<Dictionary> = dictionaries.get(dictionary.locale);
		if (existing == null)
		{
			existing = new Dictionary(dictionary.locale);
			dictionaries.set(dictionary.locale, existing);
		}
		existing.merge(dictionary, overwrite);
		rebuildChain();
		onLoad.dispatch(dictionary.locale);
		return existing;
	}

	public static function load(content:String, ?locale:Locale, ?format:Format, ?prefix:String, overwrite:Bool = true):Array<Locale>
	{
		var loaded:Array<Locale> = [];
		for (dictionary in Parser.parse(content, locale != null ? locale : current, format, prefix))
		{
			add(dictionary, overwrite);
			loaded.push(dictionary.locale);
		}
		return loaded;
	}

	public static function loadFile(path:String, ?locale:Locale, ?prefix:String, overwrite:Bool = true):Array<Locale>
	{
		var content:Null<String> = reader(path);
		if (content == null) return [];
		var info = describePath(path);
		var finalLocale:Null<Locale> = locale != null ? locale : info.locale;
		var finalPrefix:Null<String> = prefix != null ? prefix : info.prefix;
		return load(content, finalLocale, Format.fromPath(path), finalPrefix, overwrite);
	}

	public static function loadFolder(path:String, overwrite:Bool = true):Array<Locale>
	{
		var loaded:Array<Locale> = [];
		var root:String = normalizePath(path);
		for (file in lister(root))
		{
			if (Format.fromPath(file) == null) continue;
			var relative:String = normalizePath(file);
			if (StringTools.startsWith(relative, root + '/')) relative = relative.substr(root.length + 1);
			var content:Null<String> = reader(file);
			if (content == null) continue;
			var info = describeRelative(relative);
			for (locale in load(content, info.locale, Format.fromPath(file), info.prefix, overwrite))
				if (!Lambda.exists(loaded, other -> other.equals(locale))) loaded.push(locale);
		}
		return loaded;
	}

	public static function loadFiles(files:Map<String, String>, overwrite:Bool = true):Array<Locale>
	{
		var loaded:Array<Locale> = [];
		var names:Array<String> = [for (name in files.keys()) name];
		names.sort(Reflect.compare);
		for (name in names)
		{
			if (Format.fromPath(name) == null) continue;
			var info = describeRelative(normalizePath(name));
			for (locale in load(files.get(name), info.locale, Format.fromPath(name), info.prefix, overwrite))
				if (!Lambda.exists(loaded, other -> other.equals(locale))) loaded.push(locale);
		}
		return loaded;
	}

	public static function dictionary(locale:Locale, create:Bool = false):Null<Dictionary>
	{
		var found:Null<Dictionary> = dictionaries.get(locale);
		if (found == null && create)
		{
			found = new Dictionary(locale);
			dictionaries.set(locale, found);
			rebuildChain();
		}
		return found;
	}

	public static function available():Array<Locale>
	{
		var list:Array<Locale> = [for (key in dictionaries.keys()) (key : Locale)];
		list.sort((a, b) -> Reflect.compare((a : String), (b : String)));
		return list;
	}

	public static function supports(locale:Locale):Bool
	{
		return resolve(locale) != null;
	}

	public static function resolve(locale:Locale):Null<Locale>
	{
		if (locale == null) return null;
		if (dictionaries.exists(locale)) return locale;
		return Locale.best([locale], available());
	}

	public static function set(locale:Locale):Bool
	{
		followingSystem = false;
		return apply(locale);
	}

	static function apply(locale:Locale):Bool
	{
		var target:Locale = locale;
		var resolved:Null<Locale> = resolve(locale);
		if (resolved != null) target = resolved;
		if (current.equals(target) && chain.length > 0) return false;
		current = target;
		rebuildChain();
		onChange.dispatch(current);
		return true;
	}

	public static function useSystem(?defaultLocale:Locale):Locale
	{
		followingSystem = true;
		systemDefault = defaultLocale;
		apply(systemMatch(defaultLocale));
		return current;
	}

	public static function systemMatch(?defaultLocale:Locale):Locale
	{
		var best:Null<Locale> = Locale.best(systemProvider(), available());
		return best != null ? best : (defaultLocale != null ? defaultLocale : fallback);
	}

	public static function refreshSystem():Bool
	{
		if (!followingSystem) return false;
		return apply(systemMatch(systemDefault));
	}

	public static function formatList(items:Array<String>, ?locale:Locale, disjunction:Bool = false):String
	{
		if (items == null || items.length == 0) return '';
		if (items.length == 1) return items[0];
		var target:Locale = locale != null ? locale : current;
		var language:String = target.language;
		if (language == 'ja' || language == 'zh')
		{
			var joiner:String = disjunction ? (language == 'ja' ? 'または' : '或') : '、';
			return disjunction ? items.slice(0, -1).join('、') + joiner + items[items.length - 1] : items.join(joiner);
		}
		var word:String = disjunction ? switch (language)
		{
			case 'pt', 'es': language == 'pt' ? 'ou' : 'o';
			case 'fr': 'ou';
			case 'de': 'oder';
			case 'it': 'o';
			case 'ru', 'uk': 'или';
			case 'tr': 'veya';
			case 'ar': 'أو';
			case 'nl': 'of';
			case 'pl': 'lub';
			default: 'or';
		} : switch (language)
		{
			case 'pt', 'it': 'e';
			case 'es': 'y';
			case 'fr': 'et';
			case 'de': 'und';
			case 'ru', 'uk': 'и';
			case 'tr': 've';
			case 'ar': 'و';
			case 'nl': 'en';
			case 'pl': 'i';
			default: 'and';
		};
		var separator:String = language == 'ar' ? '، ' : ', ';
		var head:String = items.slice(0, -1).join(separator);
		var oxford:Bool = language == 'en' && items.length > 2;
		if (language == 'ar') return head + ' ' + word + items[items.length - 1];
		return head + (oxford ? ',' : '') + ' ' + word + ' ' + items[items.length - 1];
	}

	public static function ordinal(value:Int, ?locale:Locale):String
	{
		var target:Locale = locale != null ? locale : current;
		var text:String = Std.string(value);
		return switch (target.language)
		{
			case 'en':
				var tens:Int = Std.int(Math.abs(value)) % 100;
				var ones:Int = Std.int(Math.abs(value)) % 10;
				text + (tens >= 11 && tens <= 13 ? 'th' : (ones == 1 ? 'st' : (ones == 2 ? 'nd' : (ones == 3 ? 'rd' : 'th'))));
			case 'pt', 'it': text + 'º';
			case 'es': text + '.º';
			case 'fr': text + (value == 1 ? 'er' : 'e');
			case 'de', 'tr', 'pl', 'cs', 'da', 'no', 'fi': text + '.';
			case 'ru', 'uk': text + '-й';
			case 'ja': text + '番目';
			case 'zh': '第' + text;
			case 'nl': text + 'e';
			default: text;
		}
	}

	public static function next(step:Int = 1):Locale
	{
		var list:Array<Locale> = available();
		if (list.length == 0) return current;
		var index:Int = 0;
		for (i in 0...list.length)
			if (list[i].equals(current)) index = i;
		var target:Int = (index + step) % list.length;
		if (target < 0) target += list.length;
		set(list[target]);
		return current;
	}

	public static function watch(callback:Locale->Void):Void
	{
		onChange.add(callback);
		callback(current);
	}

	public static function unwatch(callback:Locale->Void):Void
	{
		onChange.remove(callback);
	}

	public static function has(key:String, ?locale:Locale):Bool
	{
		if (locale != null)
		{
			var dictionary:Null<Dictionary> = dictionaries.get(locale);
			return dictionary != null && dictionary.has(key);
		}
		for (dictionary in chain)
			if (dictionary.has(key)) return true;
		return false;
	}

	public static function raw(key:String, ?locale:Locale):Null<String>
	{
		for (dictionary in chainFor(locale))
		{
			var value:Null<String> = dictionary.get(key);
			if (value != null) return value;
		}
		return null;
	}

	public static function get(key:String, ?params:Dynamic, ?defaultText:String):String
	{
		if (key == null) return '';
		for (dictionary in chain)
		{
			var value:Null<String> = dictionary.get(key);
			if (value != null) return finish(format(value, params));
			var forms:Null<Map<String, String>> = dictionary.getPlural(key);
			if (forms != null)
			{
				var count:Float = countOf(params);
				return finish(format(Plural.pick(forms, dictionary.locale, count), withCount(params, count)));
			}
		}
		return finish(missing(key, defaultText, params));
	}

	public static inline function getOr(key:String, defaultText:String, ?params:Dynamic):String
	{
		return get(key, params, defaultText);
	}

	public static function plural(key:String, count:Float, ?params:Dynamic, ?defaultText:String):String
	{
		var merged:Dynamic = withCount(params, count);
		for (dictionary in chain)
		{
			var forms:Null<Map<String, String>> = dictionary.getPlural(key);
			if (forms != null) return finish(format(Plural.pick(forms, dictionary.locale, count), merged));
			var value:Null<String> = dictionary.get(key);
			if (value != null) return finish(format(value, merged));
		}
		return finish(missing(key, defaultText, merged));
	}

	public static function many(keys:Array<String>, ?params:Dynamic):Array<String>
	{
		return [for (key in keys) get(key, params)];
	}

	public static function first(keys:Array<String>, ?params:Dynamic, ?defaultText:String):String
	{
		for (key in keys)
			if (has(key)) return get(key, params);
		return finish(missing(keys.length > 0 ? keys[0] : '', defaultText, params));
	}

	public static function format(text:String, ?params:Dynamic):String
	{
		if (text == null) return '';
		if (text.indexOf('{') < 0 && text.indexOf('}') < 0) return text;

		var buf:StringBuf = new StringBuf();
		var i:Int = 0;
		var length:Int = text.length;
		while (i < length)
		{
			var c:String = text.charAt(i);
			if (c == '{' && i + 1 < length && text.charAt(i + 1) == '{')
			{
				buf.add('{');
				i += 2;
				continue;
			}
			if (c == '}' && i + 1 < length && text.charAt(i + 1) == '}')
			{
				buf.add('}');
				i += 2;
				continue;
			}
			if (c == '@' && i + 1 < length && text.charAt(i + 1) == '{')
			{
				var close:Int = text.indexOf('}', i + 2);
				if (close > 0)
				{
					buf.add(get(text.substring(i + 2, close), params));
					i = close + 1;
					continue;
				}
			}
			if (c == '{')
			{
				var close:Int = text.indexOf('}', i + 1);
				if (close > 0)
				{
					buf.add(placeholder(text.substring(i + 1, close), params));
					i = close + 1;
					continue;
				}
			}
			buf.add(c);
			i++;
		}
		return buf.toString();
	}

	static function placeholder(body:String, params:Dynamic):String
	{
		var parts:Array<String> = body.split(':');
		var name:String = StringTools.trim(parts[0]);
		var value:Dynamic = param(params, name);
		if (value == null) return '{' + body + '}';
		var kind:String = parts.length > 1 ? StringTools.trim(parts[1]) : '';
		var arg:String = parts.length > 2 ? parts.slice(2).join(':') : '';

		return switch (kind)
		{
			case 'number':
				formatNumber(toFloat(value), arg.length > 0 ? Std.parseInt(arg) : -1);
			case 'percent':
				formatPercent(toFloat(value), arg.length > 0 ? Std.parseInt(arg) : 0);
			case 'upper':
				Text.upper(Std.string(value), current);
			case 'lower':
				Text.lower(Std.string(value), current);
			case 'capitalize':
				Text.capitalize(Std.string(value), current);
			case 'plural':
				plural(arg, toFloat(value), params);
			case 't' | 'tr':
				get(Std.string(value), params);
			default:
				stringify(value);
		}
	}

	static function param(params:Dynamic, name:String):Dynamic
	{
		if (params == null) return null;
		if (Std.isOfType(params, Array))
		{
			var index:Null<Int> = Std.parseInt(name);
			var list:Array<Dynamic> = params;
			return index != null && index >= 0 && index < list.length ? list[index] : null;
		}
		if (Std.isOfType(params, haxe.ds.StringMap))
		{
			var map:haxe.ds.StringMap<Dynamic> = params;
			return map.get(name);
		}
		if (Std.isOfType(params, String) || Std.isOfType(params, Float) || Std.isOfType(params, Int) || Std.isOfType(params, Bool))
			return name == '0' || name == 'value' || name == 'count' ? params : null;
		return Reflect.hasField(params, name) ? Reflect.field(params, name) : Reflect.getProperty(params, name);
	}

	static function stringify(value:Dynamic):String
	{
		if (Std.isOfType(value, Int)) return Std.string(value);
		if (Std.isOfType(value, Float))
		{
			var number:Float = value;
			if (number == Math.ffloor(number) && Math.abs(number) < 2147483647) return Std.string(Std.int(number));
			return formatNumber(number, -1, null, false);
		}
		return Std.string(value);
	}

	static function toFloat(value:Dynamic):Float
	{
		if (Std.isOfType(value, Float) || Std.isOfType(value, Int)) return value;
		var parsed:Float = Std.parseFloat(Std.string(value));
		return Math.isNaN(parsed) ? 0 : parsed;
	}

	static function countOf(params:Dynamic):Float
	{
		var value:Dynamic = param(params, 'count');
		if (value == null) value = param(params, 'n');
		if (value == null) value = param(params, '0');
		return value == null ? 1 : toFloat(value);
	}

	static function withCount(params:Dynamic, count:Float):Dynamic
	{
		if (params == null) return {count: count};
		if (Std.isOfType(params, Array) || Std.isOfType(params, String) || Std.isOfType(params, Float) || Std.isOfType(params, Int) || Std.isOfType(params, Bool))
		{
			var map:haxe.ds.StringMap<Dynamic> = new haxe.ds.StringMap<Dynamic>();
			map.set('count', count);
			if (Std.isOfType(params, Array))
			{
				var list:Array<Dynamic> = params;
				for (i in 0...list.length)
					map.set(Std.string(i), list[i]);
			}
			else
				map.set('0', params);
			return map;
		}
		if (Std.isOfType(params, haxe.ds.StringMap))
		{
			var source:haxe.ds.StringMap<Dynamic> = params;
			var map:haxe.ds.StringMap<Dynamic> = source.copy();
			if (!map.exists('count')) map.set('count', count);
			return map;
		}
		var copy:Dynamic = Reflect.copy(params);
		if (!Reflect.hasField(copy, 'count')) Reflect.setField(copy, 'count', count);
		return copy;
	}

	public static function formatNumber(value:Float, decimals:Int = -1, ?locale:Locale, grouping:Bool = true):String
	{
		if (Math.isNaN(value) || !Math.isFinite(value)) return Std.string(value);
		var target:Locale = locale != null ? locale : current;
		var negative:Bool = value < 0;
		var absolute:Float = Math.abs(value);
		var integerPart:String;
		var fractionPart:String = '';

		if (decimals >= 0)
		{
			var power:Float = Math.pow(10, decimals);
			var scaled:Float = Math.fround(absolute * power);
			var whole:Float = Math.ffloor(scaled / power);
			integerPart = floatDigits(whole);
			if (decimals > 0)
			{
				var fraction:String = floatDigits(scaled - whole * power);
				while (fraction.length < decimals)
					fraction = '0' + fraction;
				fractionPart = fraction;
			}
			if (scaled == 0) negative = false;
		}
		else
		{
			var text:String = Std.string(absolute);
			if (text.indexOf('e') >= 0 || text.indexOf('E') >= 0) return (negative ? '-' : '') + text;
			var dot:Int = text.indexOf('.');
			integerPart = dot < 0 ? text : text.substr(0, dot);
			fractionPart = dot < 0 ? '' : text.substr(dot + 1);
		}

		if (grouping && integerPart.length > 3)
		{
			var separator:String = Languages.groupSeparator(target);
			var grouped:StringBuf = new StringBuf();
			var lead:Int = integerPart.length % 3;
			if (lead > 0) grouped.add(integerPart.substr(0, lead));
			var pos:Int = lead;
			while (pos < integerPart.length)
			{
				if (pos > 0) grouped.add(separator);
				grouped.add(integerPart.substr(pos, 3));
				pos += 3;
			}
			integerPart = grouped.toString();
		}

		var out:String = (negative ? '-' : '') + integerPart;
		if (fractionPart.length > 0) out += Languages.decimalSeparator(target) + fractionPart;
		return out;
	}

	public static function formatPercent(value:Float, decimals:Int = 0, ?locale:Locale):String
	{
		var target:Locale = locale != null ? locale : current;
		var number:String = formatNumber(value * 100, decimals, target);
		return switch (target.language)
		{
			case 'fr' | 'de' | 'sv' | 'fi' | 'cs' | 'sk' | 'ru' | 'uk' | 'pl' | 'no' | 'da' | 'es': number + ' %';
			case 'tr': '%' + number;
			default: number + '%';
		}
	}

	static function floatDigits(value:Float):String
	{
		if (value < 2147483647) return Std.string(Std.int(value));
		var digits:String = '';
		var rest:Float = value;
		while (rest >= 1)
		{
			var digit:Int = Std.int(rest - Math.ffloor(rest / 10) * 10);
			digits = digit + digits;
			rest = Math.ffloor(rest / 10);
		}
		return digits.length == 0 ? '0' : digits;
	}

	public static function missing(key:String, ?defaultText:String, ?params:Dynamic):String
	{
		if (trackMissing && !missingKeys.exists(key))
		{
			missingKeys.set(key, true);
			onMissing.dispatch(key);
		}
		return defaultText != null ? format(defaultText, params) : missingText(key);
	}

	public static function missingList():Array<String>
	{
		var list:Array<String> = [for (key in missingKeys.keys()) key];
		list.sort(Reflect.compare);
		return list;
	}

	public static function clearMissing():Void
	{
		missingKeys.clear();
	}

	public static function untranslated(locale:Locale, ?reference:Locale):Array<String>
	{
		var target:Null<Dictionary> = dictionaries.get(locale);
		var source:Null<Dictionary> = dictionaries.get(reference != null ? reference : fallback);
		if (source == null) return [];
		if (target == null) return source.keys();
		return target.missingFrom(source);
	}

	public static function coverage(locale:Locale, ?reference:Locale):Float
	{
		var target:Null<Dictionary> = dictionaries.get(locale);
		var source:Null<Dictionary> = dictionaries.get(reference != null ? reference : fallback);
		if (source == null) return 1;
		if (target == null) return 0;
		return target.coverage(source);
	}

	public static function remove(locale:Locale):Bool
	{
		var removed:Bool = dictionaries.remove(locale);
		rebuildChain();
		return removed;
	}

	public static function clear():Void
	{
		dictionaries.clear();
		missingKeys.clear();
		chain = [];
	}

	public static inline function isRTL():Bool
	{
		return current.isRTL();
	}

	public static function display(text:String):String
	{
		return current.isRTL() ? Bidi.visual(text) : text;
	}

	public static function getDisplay(key:String, ?params:Dynamic, ?defaultText:String):String
	{
		return display(get(key, params, defaultText));
	}

	public static inline function name(?locale:Locale):String
	{
		return Languages.nameOf(locale != null ? locale : current);
	}

	public static inline function nativeName(?locale:Locale):String
	{
		return Languages.nativeNameOf(locale != null ? locale : current);
	}

	static inline function finish(text:String):String
	{
		return foldOutput ? Text.fold(text) : text;
	}

	static function chainFor(?locale:Locale):Array<Dictionary>
	{
		if (locale == null || locale.equals(current)) return chain;
		return buildChain(locale);
	}

	static function rebuildChain():Void
	{
		chain = buildChain(current);
	}

	static function buildChain(locale:Locale):Array<Dictionary>
	{
		var list:Array<Dictionary> = [];
		function push(code:Locale):Void
		{
			var dictionary:Null<Dictionary> = dictionaries.get(code);
			if (dictionary != null && list.indexOf(dictionary) < 0) list.push(dictionary);
		}
		for (code in locale.fallbacks())
			push(code);
		for (code in available())
			if (code.sameLanguage(locale)) push(code);
		for (code in fallback.fallbacks())
			push(code);
		for (code in available())
			if (code.sameLanguage(fallback)) push(code);
		return list;
	}

	static function normalizePath(path:String):String
	{
		var clean:String = StringTools.replace(path, '\\', '/');
		while (StringTools.endsWith(clean, '/'))
			clean = clean.substr(0, clean.length - 1);
		return clean;
	}

	static function describePath(path:String):{locale:Null<Locale>, prefix:Null<String>}
	{
		var parts:Array<String> = normalizePath(path).split('/');
		var file:String = parts.pop();
		var base:String = stripExtension(file);
		var parent:Null<String> = parts.length > 0 ? parts[parts.length - 1] : null;
		if (parent != null && looksLikeLocale(parent) && Languages.find(parent) != null) return {locale: parent, prefix: base};
		if (looksLikeLocale(base)) return {locale: base, prefix: null};
		if (parent != null && looksLikeLocale(parent)) return {locale: parent, prefix: base};
		return {locale: null, prefix: null};
	}

	static function describeRelative(relative:String):{locale:Null<Locale>, prefix:Null<String>}
	{
		var parts:Array<String> = relative.split('/');
		var file:String = stripExtension(parts.pop());
		if (parts.length == 0) return {locale: looksLikeLocale(file) ? (file : Locale) : null, prefix: null};
		if (looksLikeLocale(parts[0]))
		{
			var names:Array<String> = parts.slice(1);
			names.push(file);
			return {locale: parts[0], prefix: names.join('.')};
		}
		if (looksLikeLocale(file)) return {locale: file, prefix: parts.join('.')};
		return {locale: null, prefix: parts.concat([file]).join('.')};
	}

	static function stripExtension(file:String):String
	{
		var dot:Int = file.lastIndexOf('.');
		return dot > 0 ? file.substr(0, dot) : file;
	}

	public static function looksLikeLocale(value:String):Bool
	{
		if (value == null || value.length < 2) return false;
		var parts:Array<String> = StringTools.replace(value, '_', '-').split('-');
		var language:String = parts[0];
		if (language.length < 2 || language.length > 3) return false;
		for (i in 0...language.length)
		{
			var code:Int = language.toLowerCase().charCodeAt(i);
			if (code < 'a'.code || code > 'z'.code) return false;
		}
		for (i in 1...parts.length)
			if (parts[i].length < 2 || parts[i].length > 8) return false;
		return true;
	}

	static function defaultReader(path:String):Null<String>
	{
		#if (lime && !macro)
		try
		{
			if (lime.utils.Assets.exists(path, TEXT)) return lime.utils.Assets.getText(path);
		}
		catch (_:Dynamic) {}
		#end
		#if sys
		try
		{
			if (sys.FileSystem.exists(path) && !sys.FileSystem.isDirectory(path)) return sys.io.File.getContent(path);
		}
		catch (_:Dynamic) {}
		#end
		return null;
	}

	static function defaultLister(path:String):Array<String>
	{
		var found:Array<String> = [];
		var root:String = normalizePath(path);
		#if (lime && !macro)
		try
		{
			for (asset in lime.utils.Assets.list(TEXT))
				if (StringTools.startsWith(normalizePath(asset), root + '/')) found.push(asset);
		}
		catch (_:Dynamic) {}
		#end
		#if sys
		function walk(dir:String):Void
		{
			if (!sys.FileSystem.exists(dir) || !sys.FileSystem.isDirectory(dir)) return;
			for (entry in sys.FileSystem.readDirectory(dir))
			{
				var full:String = dir + '/' + entry;
				if (sys.FileSystem.isDirectory(full)) walk(full);
				else if (found.indexOf(full) < 0) found.push(full);
			}
		}
		walk(root);
		#end
		found.sort(Reflect.compare);
		return found;
	}
}
