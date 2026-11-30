package extension.language;

class Tr
{
	public static inline function tr(key:String, ?params:Dynamic):String
	{
		return Language.get(key, params);
	}

	public static inline function trOr(key:String, defaultText:String, ?params:Dynamic):String
	{
		return Language.get(key, params, defaultText);
	}

	public static inline function trPlural(key:String, count:Float, ?params:Dynamic):String
	{
		return Language.plural(key, count, params);
	}

	public static inline function fold(text:String):String
	{
		return Text.fold(text);
	}
}
