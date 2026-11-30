package extension.language;

enum abstract Format(String) to String
{
	var JSON = 'json';
	var PROPERTIES = 'properties';
	var CSV = 'csv';
	var TSV = 'tsv';
	var PO = 'po';

	public static function fromPath(path:String):Null<Format>
	{
		var dot:Int = path.lastIndexOf('.');
		if (dot < 0) return null;
		return switch (path.substr(dot + 1).toLowerCase())
		{
			case 'json' | 'jsonc' | 'json5': JSON;
			case 'properties' | 'lang' | 'ini' | 'txt' | 'cfg' | 'strings': PROPERTIES;
			case 'csv': CSV;
			case 'tsv': TSV;
			case 'po' | 'pot': PO;
			default: null;
		}
	}

	public static function detect(content:String):Format
	{
		var text:String = StringTools.trim(content);
		if (StringTools.startsWith(text, '{')) return JSON;
		if (text.indexOf('msgid ') >= 0 && text.indexOf('msgstr') >= 0) return PO;
		var firstLine:String = text.split('\n')[0];
		if (firstLine.indexOf('\t') >= 0 && firstLine.indexOf('=') < 0) return TSV;
		if (firstLine.indexOf(',') >= 0 && firstLine.indexOf('=') < 0) return CSV;
		return PROPERTIES;
	}
}

class Parser
{
	public static function parse(content:String, locale:Locale, ?format:Format, ?prefix:String):Array<Dictionary>
	{
		if (content == null) return [];
		if (content.charCodeAt(0) == 0xFEFF) content = content.substr(1);
		if (format == null) format = Format.detect(content);
		return switch (format)
		{
			case JSON: [parseJson(content, locale, prefix)];
			case PROPERTIES: [parseProperties(content, locale, prefix)];
			case CSV: parseTable(content, ',', prefix);
			case TSV: parseTable(content, '\t', prefix);
			case PO: [parsePo(content, locale, prefix)];
		}
	}

	public static function parseJson(content:String, locale:Locale, ?prefix:String):Dictionary
	{
		var dictionary:Dictionary = new Dictionary(locale);
		var data:Dynamic = haxe.Json.parse(stripJsonComments(content));
		readNode(dictionary, data, prefix == null || prefix.length == 0 ? '' : prefix + '.');
		return dictionary;
	}

	static function readNode(dictionary:Dictionary, node:Dynamic, path:String):Void
	{
		if (node == null) return;
		if (Std.isOfType(node, String))
		{
			dictionary.set(path.substr(0, path.length - 1), node);
			return;
		}
		if (Std.isOfType(node, Array))
		{
			var list:Array<Dynamic> = node;
			var allText:Bool = Lambda.foreach(list, item -> Std.isOfType(item, String));
			if (allText) dictionary.set(path.substr(0, path.length - 1), list.join('\n'));
			for (i in 0...list.length)
				readNode(dictionary, list[i], path + i + '.');
			return;
		}
		if (Std.isOfType(node, Bool) || Std.isOfType(node, Float) || Std.isOfType(node, Int))
		{
			dictionary.set(path.substr(0, path.length - 1), Std.string(node));
			return;
		}

		var fields:Array<String> = Reflect.fields(node);
		if (fields.length > 0 && Lambda.foreach(fields, field -> Plural.isPluralKey(field) && Std.isOfType(Reflect.field(node, field), String)))
		{
			var forms:Map<String, String> = [];
			for (field in fields)
				forms.set(field, Reflect.field(node, field));
			dictionary.setPlural(path.substr(0, path.length - 1), forms);
			return;
		}

		for (field in fields)
		{
			if (StringTools.startsWith(field, '$') || StringTools.startsWith(field, '//')) continue;
			readNode(dictionary, Reflect.field(node, field), path + field + '.');
		}
	}

	public static function stripJsonComments(content:String):String
	{
		var buf:StringBuf = new StringBuf();
		var i:Int = 0;
		var inString:Bool = false;
		var length:Int = content.length;
		while (i < length)
		{
			var c:String = content.charAt(i);
			if (inString)
			{
				buf.add(c);
				if (c == '\\' && i + 1 < length)
				{
					buf.add(content.charAt(i + 1));
					i += 2;
					continue;
				}
				if (c == '"') inString = false;
				i++;
				continue;
			}
			if (c == '"')
			{
				inString = true;
				buf.add(c);
				i++;
				continue;
			}
			if (c == '/' && i + 1 < length && content.charAt(i + 1) == '/')
			{
				while (i < length && content.charAt(i) != '\n')
					i++;
				continue;
			}
			if (c == '/' && i + 1 < length && content.charAt(i + 1) == '*')
			{
				var end:Int = content.indexOf('*/', i + 2);
				i = end < 0 ? length : end + 2;
				continue;
			}
			if (c == ',')
			{
				var j:Int = i + 1;
				while (j < length && StringTools.isSpace(content, j))
					j++;
				if (j < length && (content.charAt(j) == '}' || content.charAt(j) == ']'))
				{
					i++;
					continue;
				}
			}
			buf.add(c);
			i++;
		}
		return buf.toString();
	}

	public static function parseProperties(content:String, locale:Locale, ?prefix:String):Dictionary
	{
		var dictionary:Dictionary = new Dictionary(locale);
		var section:String = prefix == null || prefix.length == 0 ? '' : prefix + '.';
		var base:String = section;
		var lines:Array<String> = StringTools.replace(content, '\r\n', '\n').split('\n');
		var i:Int = 0;

		while (i < lines.length)
		{
			var line:String = StringTools.ltrim(lines[i]);
			i++;

			while (endsWithContinuation(line) && i < lines.length)
			{
				line = line.substr(0, line.length - 1) + StringTools.ltrim(lines[i]);
				i++;
			}

			if (line.length == 0 || line.charAt(0) == '#' || line.charAt(0) == ';' || line.charAt(0) == '!' || StringTools.startsWith(line, '//')) continue;

			if (line.charAt(0) == '[' && StringTools.endsWith(StringTools.rtrim(line), ']'))
			{
				var name:String = StringTools.trim(StringTools.rtrim(line).substr(1, StringTools.rtrim(line).length - 2));
				section = name.length == 0 ? base : base + name + '.';
				continue;
			}

			var split:Int = findSeparator(line);
			if (split < 0) continue;

			var key:String = unquote(StringTools.trim(line.substr(0, split)));
			var raw:String = StringTools.trim(line.substr(split + 1));
			if (StringTools.startsWith(raw, '"') && StringTools.endsWith(raw, '";')) raw = raw.substr(0, raw.length - 1);
			var value:String = unescape(unquote(raw));

			var open:Int = key.lastIndexOf('[');
			if (open > 0 && StringTools.endsWith(key, ']'))
			{
				var form:String = key.substring(open + 1, key.length - 1);
				if (Plural.isPluralKey(form))
				{
					dictionary.setForm(section + key.substr(0, open), form, value);
					continue;
				}
			}

			dictionary.set(section + key, value);
		}

		return dictionary;
	}

	static function endsWithContinuation(line:String):Bool
	{
		var count:Int = 0;
		var i:Int = line.length - 1;
		while (i >= 0 && line.charAt(i) == '\\')
		{
			count++;
			i--;
		}
		return count % 2 == 1;
	}

	static function findSeparator(line:String):Int
	{
		var inQuote:Bool = false;
		for (i in 0...line.length)
		{
			var c:String = line.charAt(i);
			if (c == '"') inQuote = !inQuote;
			if (inQuote) continue;
			if ((c == '=' || c == ':') && (i == 0 || line.charAt(i - 1) != '\\')) return i;
		}
		return -1;
	}

	static function unquote(value:String):String
	{
		if (value.length >= 2 && value.charAt(0) == '"' && value.charAt(value.length - 1) == '"') return value.substr(1, value.length - 2);
		return value;
	}

	public static function unescape(value:String):String
	{
		if (value.indexOf('\\') < 0) return value;
		var buf:StringBuf = new StringBuf();
		var i:Int = 0;
		while (i < value.length)
		{
			var c:String = value.charAt(i);
			if (c != '\\' || i + 1 >= value.length)
			{
				buf.add(c);
				i++;
				continue;
			}
			var next:String = value.charAt(i + 1);
			i += 2;
			switch (next)
			{
				case 'n':
					buf.add('\n');
				case 't':
					buf.add('\t');
				case 'r':
					buf.add('\r');
				case 'u' if (i + 4 <= value.length):
					var code:Null<Int> = Std.parseInt('0x' + value.substr(i, 4));
					if (code != null)
					{
						buf.addChar(code);
						i += 4;
					}
					else
						buf.add('\\u');
				default:
					buf.add(next);
			}
		}
		return buf.toString();
	}

	public static function escapeProperty(value:String):String
	{
		var out:String = StringTools.replace(value, '\\', '\\\\');
		out = StringTools.replace(out, '\n', '\\n');
		out = StringTools.replace(out, '\t', '\\t');
		return out;
	}

	public static function parseTable(content:String, separator:String, ?prefix:String):Array<Dictionary>
	{
		var rows:Array<Array<String>> = readTable(content, separator);
		if (rows.length < 2) return [];

		var header:Array<String> = rows[0];
		var columns:Array<{index:Int, locale:Locale}> = [];
		for (i in 1...header.length)
		{
			var name:String = StringTools.trim(header[i]);
			if (name.length == 0 || name.charAt(0) == '#' || name.toLowerCase() == 'comment' || name.toLowerCase() == 'notes') continue;
			columns.push({index: i, locale: (name : Locale)});
		}

		var dictionaries:Array<Dictionary> = [for (column in columns) new Dictionary(column.locale)];
		var base:String = prefix == null || prefix.length == 0 ? '' : prefix + '.';

		for (r in 1...rows.length)
		{
			var row:Array<String> = rows[r];
			if (row.length == 0) continue;
			var key:String = StringTools.trim(row[0]);
			if (key.length == 0 || key.charAt(0) == '#') continue;

			var form:Null<String> = null;
			var open:Int = key.lastIndexOf('[');
			if (open > 0 && StringTools.endsWith(key, ']') && Plural.isPluralKey(key.substring(open + 1, key.length - 1)))
			{
				form = key.substring(open + 1, key.length - 1);
				key = key.substr(0, open);
			}

			for (c in 0...columns.length)
			{
				var index:Int = columns[c].index;
				if (index >= row.length) continue;
				var value:String = row[index];
				if (value.length == 0) continue;
				if (form != null) dictionaries[c].setForm(base + key, form, value);
				else dictionaries[c].set(base + key, value);
			}
		}

		return dictionaries;
	}

	public static function readTable(content:String, separator:String):Array<Array<String>>
	{
		var rows:Array<Array<String>> = [];
		var row:Array<String> = [];
		var field:StringBuf = new StringBuf();
		var inQuotes:Bool = false;
		var hasField:Bool = false;
		var i:Int = 0;
		var length:Int = content.length;

		inline function endField():Void
		{
			row.push(field.toString());
			field = new StringBuf();
			hasField = false;
		}

		while (i < length)
		{
			var c:String = content.charAt(i);
			if (inQuotes)
			{
				if (c == '"')
				{
					if (i + 1 < length && content.charAt(i + 1) == '"')
					{
						field.add('"');
						i += 2;
						continue;
					}
					inQuotes = false;
				}
				else
					field.add(c);
				i++;
				continue;
			}

			if (c == '"' && !hasField)
			{
				inQuotes = true;
				hasField = true;
			}
			else if (c == separator)
				endField();
			else if (c == '\n' || c == '\r')
			{
				if (c == '\r' && i + 1 < length && content.charAt(i + 1) == '\n') i++;
				endField();
				if (!(row.length == 1 && row[0].length == 0)) rows.push(row);
				row = [];
			}
			else
			{
				field.add(c);
				hasField = true;
			}
			i++;
		}

		if (hasField || row.length > 0)
		{
			endField();
			if (!(row.length == 1 && row[0].length == 0)) rows.push(row);
		}

		return rows;
	}

	public static function parsePo(content:String, locale:Locale, ?prefix:String):Dictionary
	{
		var dictionary:Dictionary = new Dictionary(locale);
		var base:String = prefix == null || prefix.length == 0 ? '' : prefix + '.';
		var order:Array<String> = pluralOrder(locale);

		var context:Null<String> = null;
		var id:Null<String> = null;
		var pluralId:Null<String> = null;
		var text:Null<String> = null;
		var forms:Map<Int, String> = [];
		var last:String = '';

		function flush():Void
		{
			if (id != null && id.length > 0)
			{
				var key:String = base + (context != null ? context + '.' : '') + id;
				if (pluralId != null)
				{
					var map:Map<String, String> = [];
					for (index => value in forms)
						if (value.length > 0) map.set(index < order.length ? order[index] : 'other', value);
					if (Lambda.count(map) > 0) dictionary.setPlural(key, map);
				}
				else if (text != null && text.length > 0) dictionary.set(key, text);
			}
			context = null;
			id = null;
			pluralId = null;
			text = null;
			forms = [];
			last = '';
		}

		for (rawLine in StringTools.replace(content, '\r\n', '\n').split('\n'))
		{
			var line:String = StringTools.trim(rawLine);
			if (line.length == 0)
			{
				flush();
				continue;
			}
			if (line.charAt(0) == '#') continue;

			if (line.charAt(0) == '"')
			{
				var more:String = poString(line);
				switch (last)
				{
					case 'msgctxt': context += more;
					case 'msgid': id += more;
					case 'msgid_plural': pluralId += more;
					case 'msgstr': text += more;
					default:
						if (StringTools.startsWith(last, 'msgstr['))
						{
							var index:Int = Std.parseInt(last.substring(7, last.length - 1));
							forms.set(index, forms.get(index) + more);
						}
				}
				continue;
			}

			var space:Int = line.indexOf(' ');
			if (space < 0) continue;
			var keyword:String = line.substr(0, space);
			var value:String = poString(StringTools.trim(line.substr(space + 1)));

			if (keyword == 'msgctxt' && (id != null || text != null)) flush();
			if (keyword == 'msgid' && id != null) flush();

			switch (keyword)
			{
				case 'msgctxt': context = value;
				case 'msgid': id = value;
				case 'msgid_plural': pluralId = value;
				case 'msgstr': text = value;
				default:
					if (StringTools.startsWith(keyword, 'msgstr['))
					{
						var index:Null<Int> = Std.parseInt(keyword.substring(7, keyword.length - 1));
						if (index != null) forms.set(index, value);
					}
			}
			last = keyword;
		}
		flush();

		return dictionary;
	}

	static function poString(value:String):String
	{
		if (value.length >= 2 && value.charAt(0) == '"' && value.charAt(value.length - 1) == '"') value = value.substr(1, value.length - 2);
		return unescape(value);
	}

	public static function pluralOrder(locale:Locale):Array<String>
	{
		if (locale.language == 'ar') return ['zero', 'one', 'two', 'few', 'many', 'other'];
		var order:Array<String> = [];
		for (sample in [1.0, 2, 3, 5, 11, 21, 22, 25, 100, 1000000, 0, 1.5])
		{
			var category:String = Plural.categoryOf(locale, sample);
			if (order.indexOf(category) < 0) order.push(category);
		}
		return order;
	}
}
