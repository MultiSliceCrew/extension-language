package extension.language;

import haxe.iterators.StringIteratorUnicode;

class Text
{
	static var foldTable:Null<Map<Int, String>> = null;

	public static function fold(text:String):String
	{
		if (text == null) return null;
		var table:Map<Int, String> = getFoldTable();
		var buf:StringBuf = new StringBuf();
		var changed:Bool = false;
		for (code in new StringIteratorUnicode(text))
		{
			if (code < 128)
			{
				buf.addChar(code);
				continue;
			}
			var replacement:Null<String> = table.get(code);
			if (replacement != null)
			{
				buf.add(replacement);
				changed = true;
			}
			else
				buf.addChar(code);
		}
		return changed ? buf.toString() : text;
	}

	public static function isAscii(text:String):Bool
	{
		if (text == null) return true;
		for (code in new StringIteratorUnicode(text))
			if (code > 127) return false;
		return true;
	}

	public static function length(text:String):Int
	{
		if (text == null) return 0;
		var count:Int = 0;
		for (_ in new StringIteratorUnicode(text))
			count++;
		return count;
	}

	public static function upper(text:String, ?locale:Locale):String
	{
		if (text == null) return null;
		if (locale != null && (locale.language == 'tr' || locale.language == 'az')) text = StringTools.replace(text, 'i', 'İ');
		return mapCase(text, true);
	}

	public static function lower(text:String, ?locale:Locale):String
	{
		if (text == null) return null;
		if (locale != null && (locale.language == 'tr' || locale.language == 'az'))
		{
			text = StringTools.replace(text, 'I', 'ı');
			text = StringTools.replace(text, 'İ', 'i');
		}
		return mapCase(text, false);
	}

	public static function capitalize(text:String, ?locale:Locale):String
	{
		if (text == null || text.length == 0) return text;
		var first:Bool = true;
		var buf:StringBuf = new StringBuf();
		for (code in new StringIteratorUnicode(text))
		{
			if (first)
			{
				buf.add(upper(String.fromCharCode(code), locale));
				first = false;
			}
			else
				buf.addChar(code);
		}
		return buf.toString();
	}

	public static function title(text:String, ?locale:Locale):String
	{
		if (text == null) return null;
		return [for (word in text.split(' ')) capitalize(word, locale)].join(' ');
	}

	static function mapCase(text:String, toUpper:Bool):String
	{
		var buf:StringBuf = new StringBuf();
		for (code in new StringIteratorUnicode(text))
			buf.addChar(toUpper ? upperCode(code) : lowerCode(code));
		return buf.toString();
	}

	static function upperCode(code:Int):Int
	{
		if (code >= 'a'.code && code <= 'z'.code) return code - 32;
		if ((code >= 0xE0 && code <= 0xFE && code != 0xF7)) return code - 32;
		if (code == 0xFF) return 0x178;
		if (code >= 0x100 && code <= 0x17F && code != 0x131 && code != 0x138 && code != 0x149 && code != 0x17F)
		{
			var even:Bool = (code >= 0x139 && code <= 0x148) || (code >= 0x179 && code <= 0x17E) ? code % 2 == 0 : code % 2 == 1;
			return even ? code - 1 : code;
		}
		if (code >= 0x3B1 && code <= 0x3C9 && code != 0x3C2) return code - 32;
		if (code >= 0x430 && code <= 0x44F) return code - 32;
		if (code >= 0x450 && code <= 0x45F) return code - 80;
		return code;
	}

	static function lowerCode(code:Int):Int
	{
		if (code >= 'A'.code && code <= 'Z'.code) return code + 32;
		if ((code >= 0xC0 && code <= 0xDE && code != 0xD7)) return code + 32;
		if (code == 0x178) return 0xFF;
		if (code >= 0x100 && code <= 0x17F && code != 0x130 && code != 0x138 && code != 0x149 && code != 0x17F)
		{
			var odd:Bool = (code >= 0x139 && code <= 0x148) || (code >= 0x179 && code <= 0x17E) ? code % 2 == 1 : code % 2 == 0;
			return odd ? code + 1 : code;
		}
		if (code >= 0x391 && code <= 0x3A9 && code != 0x3A2) return code + 32;
		if (code >= 0x410 && code <= 0x42F) return code + 32;
		if (code >= 0x400 && code <= 0x40F) return code + 80;
		return code;
	}

	static function getFoldTable():Map<Int, String>
	{
		if (foldTable != null) return foldTable;
		var table:Map<Int, String> = [];
		var groups:Array<Array<String>> = [
			['A', 'ÀÁÂÃÄÅĀĂĄǍȀȂẠẢẤẦẨẪẬẮẰẲẴẶ'],
			['a', 'àáâãäåāăąǎȁȃạảấầẩẫậắằẳẵặª'],
			['C', 'ÇĆĈĊČ'],
			['c', 'çćĉċč'],
			['D', 'ĎĐ'],
			['d', 'ďđ'],
			['E', 'ÈÉÊËĒĔĖĘĚȄȆẸẺẼẾỀỂỄỆ'],
			['e', 'èéêëēĕėęěȅȇẹẻẽếềểễệ'],
			['G', 'ĜĞĠĢ'],
			['g', 'ĝğġģ'],
			['H', 'ĤĦ'],
			['h', 'ĥħ'],
			['I', 'ÌÍÎÏĨĪĬĮİǏỈỊ'],
			['i', 'ìíîïĩīĭįıǐỉị'],
			['J', 'Ĵ'],
			['j', 'ĵ'],
			['K', 'Ķ'],
			['k', 'ķ'],
			['L', 'ĹĻĽĿŁ'],
			['l', 'ĺļľŀł'],
			['N', 'ÑŃŅŇ'],
			['n', 'ñńņňŉ'],
			['O', 'ÒÓÔÕÖØŌŎŐǑỌỎỐỒỔỖỘỚỜỞỠỢƠ'],
			['o', 'òóôõöøōŏőǒọỏốồổỗộớờởỡợơº'],
			['R', 'ŔŖŘ'],
			['r', 'ŕŗř'],
			['S', 'ŚŜŞŠȘ'],
			['s', 'śŝşšș'],
			['T', 'ŢŤŦȚ'],
			['t', 'ţťŧț'],
			['U', 'ÙÚÛÜŨŪŬŮŰŲǓỤỦỨỪỬỮỰƯ'],
			['u', 'ùúûüũūŭůűųǔụủứừửữựư'],
			['W', 'Ŵ'],
			['w', 'ŵ'],
			['Y', 'ÝŶŸỲỴỶỸ'],
			['y', 'ýÿŷỳỵỷỹ'],
			['Z', 'ŹŻŽ'],
			['z', 'źżž'],
			['AE', 'Æ'],
			['ae', 'æ'],
			['OE', 'Œ'],
			['oe', 'œ'],
			['ss', 'ß'],
			['TH', 'Þ'],
			['th', 'þ'],
			['DH', 'Ð'],
			['dh', 'ð'],
			['!', '¡'],
			['?', '¿'],
			['"', '“”«»„'],
			["'", '‘’‚‹›'],
			['-', '–—‐‑'],
			['...', '…'],
			[' ', '   '],
		];
		for (group in groups)
			for (code in new StringIteratorUnicode(group[1]))
				table.set(code, group[0]);
		return foldTable = table;
	}
}
