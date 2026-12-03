package extension.language;

import haxe.iterators.StringIteratorUnicode;

class Bidi
{
	static var forms:Null<Map<Int, Array<Int>>> = null;

	static final LAM:Int = 0x0644;

	static final LAM_ALEF:Map<Int, Array<Int>> = [
		0x0622 => [0xFEF5, 0xFEF6],
		0x0623 => [0xFEF7, 0xFEF8],
		0x0625 => [0xFEF9, 0xFEFA],
		0x0627 => [0xFEFB, 0xFEFC]
	];

	static final MIRRORED:Map<Int, Int> = [
		'('.code => ')'.code,
		')'.code => '('.code,
		'['.code => ']'.code,
		']'.code => '['.code,
		'{'.code => '}'.code,
		'}'.code => '{'.code,
		'<'.code => '>'.code,
		'>'.code => '<'.code,
		0x00AB => 0x00BB,
		0x00BB => 0x00AB
	];

	public static function isArabic(code:Int):Bool
	{
		return (code >= 0x0600 && code <= 0x06FF) || (code >= 0x0750 && code <= 0x077F) || (code >= 0xFB50 && code <= 0xFDFF)
			|| (code >= 0xFE70 && code <= 0xFEFF);
	}

	public static function isRTL(code:Int):Bool
	{
		return isArabic(code) || (code >= 0x0590 && code <= 0x05FF);
	}

	public static function hasRTL(text:String):Bool
	{
		if (text == null) return false;
		for (code in new StringIteratorUnicode(text))
			if (isRTL(code)) return true;
		return false;
	}

	static function isTransparent(code:Int):Bool
	{
		return (code >= 0x064B && code <= 0x065F) || code == 0x0670 || (code >= 0x06D6 && code <= 0x06ED);
	}

	static function table():Map<Int, Array<Int>>
	{
		if (forms != null) return forms;
		final result:Map<Int, Array<Int>> = [];
		final rightJoining:Array<Int> = [0x0622, 0x0623, 0x0624, 0x0625, 0x0627, 0x0629, 0x062F, 0x0630, 0x0631, 0x0632, 0x0648, 0x0649];
		final firstForm:Map<Int, Int> = [
			0x0622 => 0xFE81, 0x0623 => 0xFE83, 0x0624 => 0xFE85, 0x0625 => 0xFE87, 0x0626 => 0xFE89, 0x0627 => 0xFE8D, 0x0628 => 0xFE8F,
			0x0629 => 0xFE93, 0x062A => 0xFE95, 0x062B => 0xFE99, 0x062C => 0xFE9D, 0x062D => 0xFEA1, 0x062E => 0xFEA5, 0x062F => 0xFEA9,
			0x0630 => 0xFEAB, 0x0631 => 0xFEAD, 0x0632 => 0xFEAF, 0x0633 => 0xFEB1, 0x0634 => 0xFEB5, 0x0635 => 0xFEB9, 0x0636 => 0xFEBD,
			0x0637 => 0xFEC1, 0x0638 => 0xFEC5, 0x0639 => 0xFEC9, 0x063A => 0xFECD, 0x0641 => 0xFED1, 0x0642 => 0xFED5, 0x0643 => 0xFED9,
			0x0644 => 0xFEDD, 0x0645 => 0xFEE1, 0x0646 => 0xFEE5, 0x0647 => 0xFEE9, 0x0648 => 0xFEED, 0x0649 => 0xFEEF, 0x064A => 0xFEF1
		];
		for (code => base in firstForm)
		{
			if (rightJoining.contains(code)) result.set(code, [base, base + 1, 0, 0]);
			else
				result.set(code, [base, base + 1, base + 2, base + 3]);
		}
		result.set(0x0621, [0xFE80, 0, 0, 0]);
		result.set(0x0640, [0x0640, 0x0640, 0x0640, 0x0640]);
		forms = result;
		return result;
	}

	static function joinsNext(code:Int):Bool
	{
		final entry:Null<Array<Int>> = table().get(code);
		return entry != null && entry[2] != 0;
	}

	static function joinsPrevious(code:Int):Bool
	{
		final entry:Null<Array<Int>> = table().get(code);
		return entry != null && entry[1] != 0;
	}

	public static function shape(text:String):String
	{
		if (text == null || !hasRTL(text)) return text;
		final codes:Array<Int> = [for (code in new StringIteratorUnicode(text)) code];
		final output:Array<Int> = [];
		var i:Int = 0;
		while (i < codes.length)
		{
			final code:Int = codes[i];
			final entry:Null<Array<Int>> = table().get(code);
			if (entry == null)
			{
				output.push(code);
				i++;
				continue;
			}
			final previous:Int = neighbor(codes, i, -1);
			final next:Int = neighbor(codes, i, 1);
			final linkBefore:Bool = previous != -1 && joinsNext(codes[previous]) && joinsPrevious(code);
			if (code == LAM && next != -1 && LAM_ALEF.exists(codes[next]))
			{
				final ligature:Array<Int> = LAM_ALEF.get(codes[next]);
				output.push(linkBefore ? ligature[1] : ligature[0]);
				for (j in (i + 1)...next)
					output.push(codes[j]);
				i = next + 1;
				continue;
			}
			final linkAfter:Bool = next != -1 && joinsNext(code) && joinsPrevious(codes[next]);
			final form:Int = if (linkBefore && linkAfter) entry[3] else if (linkBefore) entry[1] else if (linkAfter) entry[2] else entry[0];
			output.push(form != 0 ? form : entry[0]);
			i++;
		}
		final buf:StringBuf = new StringBuf();
		for (code in output)
			buf.addChar(code);
		return buf.toString();
	}

	static function neighbor(codes:Array<Int>, index:Int, step:Int):Int
	{
		var j:Int = index + step;
		while (j >= 0 && j < codes.length && isTransparent(codes[j]))
			j += step;
		return j >= 0 && j < codes.length ? j : -1;
	}

	static function isStrongLTR(code:Int):Bool
	{
		if ((code >= 'A'.code && code <= 'Z'.code) || (code >= 'a'.code && code <= 'z'.code) || (code >= '0'.code && code <= '9'.code)) return true;
		if (code >= 0x0660 && code <= 0x0669) return true;
		if (code >= 0x06F0 && code <= 0x06F9) return true;
		if (code >= 0x00C0 && code <= 0x024F) return true;
		if (code >= 0x0400 && code <= 0x04FF) return true;
		return false;
	}

	static function joinsLTR(code:Int):Bool
	{
		return code == '.'.code || code == ','.code || code == ':'.code || code == '%'.code || code == '/'.code || code == '-'.code || code == '+'.code
			|| code == '_'.code || code == '\''.code || code == 0x066B || code == 0x066C;
	}

	public static function visualLine(line:String):String
	{
		final codes:Array<Int> = [for (code in new StringIteratorUnicode(line)) code];
		final runs:Array<{ltr:Bool, codes:Array<Int>}> = [];
		var i:Int = 0;
		while (i < codes.length)
		{
			final code:Int = codes[i];
			if (isStrongLTR(code))
			{
				final run:Array<Int> = [code];
				var j:Int = i + 1;
				while (j < codes.length)
				{
					final c:Int = codes[j];
					if (isStrongLTR(c))
					{
						run.push(c);
						j++;
						continue;
					}
					if ((c == ' '.code || joinsLTR(c)) && j + 1 < codes.length && isStrongLTR(codes[j + 1]))
					{
						var k:Int = j;
						while (k < codes.length && !isStrongLTR(codes[k]) && (codes[k] == ' '.code || joinsLTR(codes[k])))
							k++;
						if (k < codes.length && isStrongLTR(codes[k]) && !hasRTLBetween(codes, j, k))
						{
							for (m in j...k)
								run.push(codes[m]);
							j = k;
							continue;
						}
					}
					if (joinsLTR(c) && c != '-'.code && c != '+'.code && j + 1 >= codes.length)
					{
						run.push(c);
						j++;
					}
					break;
				}
				runs.push({ltr: true, codes: run});
				i = j;
			}
			else
			{
				if (runs.length == 0 || runs[runs.length - 1].ltr) runs.push({ltr: false, codes: []});
				runs[runs.length - 1].codes.push(MIRRORED.exists(code) ? MIRRORED.get(code) : code);
				i++;
			}
		}
		final buf:StringBuf = new StringBuf();
		var r:Int = runs.length - 1;
		while (r >= 0)
		{
			final run = runs[r];
			if (run.ltr)
			{
				for (code in run.codes)
					buf.addChar(code);
			}
			else
			{
				var c:Int = run.codes.length - 1;
				while (c >= 0)
				{
					buf.addChar(run.codes[c]);
					c--;
				}
			}
			r--;
		}
		return buf.toString();
	}

	static function hasRTLBetween(codes:Array<Int>, from:Int, to:Int):Bool
	{
		for (i in from...to)
			if (isRTL(codes[i])) return true;
		return false;
	}

	public static function visual(text:String):String
	{
		if (text == null || !hasRTL(text)) return text;
		final shaped:String = shape(text);
		return [for (line in shaped.split('\n')) visualLine(line)].join('\n');
	}
}
