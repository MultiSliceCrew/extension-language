package extension.language;

class Dictionary
{
	public var locale(default, null):Locale;

	final strings:Map<String, String> = [];
	final plurals:Map<String, Map<String, String>> = [];

	public var size(get, never):Int;

	public function new(locale:Locale)
	{
		this.locale = locale;
	}

	function get_size():Int
	{
		var count:Int = 0;
		for (_ in strings.keys())
			count++;
		for (_ in plurals.keys())
			count++;
		return count;
	}

	public inline function get(key:String):Null<String>
	{
		return strings.get(key);
	}

	public inline function getPlural(key:String):Null<Map<String, String>>
	{
		return plurals.get(key);
	}

	public inline function has(key:String):Bool
	{
		return strings.exists(key) || plurals.exists(key);
	}

	public inline function hasText(key:String):Bool
	{
		return strings.exists(key);
	}

	public inline function hasPlural(key:String):Bool
	{
		return plurals.exists(key);
	}

	public function set(key:String, value:String):Dictionary
	{
		if (key != null && value != null) strings.set(key, value);
		return this;
	}

	public function setPlural(key:String, forms:Map<String, String>):Dictionary
	{
		if (key == null || forms == null) return this;
		var current:Null<Map<String, String>> = plurals.get(key);
		if (current == null) plurals.set(key, current = []);
		for (form => text in forms)
			current.set(form, text);
		return this;
	}

	public function setForm(key:String, form:String, value:String):Dictionary
	{
		return setPlural(key, [form => value]);
	}

	public function remove(key:String):Bool
	{
		var a:Bool = strings.remove(key);
		var b:Bool = plurals.remove(key);
		return a || b;
	}

	public function clear():Void
	{
		strings.clear();
		plurals.clear();
	}

	public function keys():Array<String>
	{
		var list:Array<String> = [for (key in strings.keys()) key];
		for (key in plurals.keys())
			if (!strings.exists(key)) list.push(key);
		list.sort(Reflect.compare);
		return list;
	}

	public function keysWithPrefix(prefix:String):Array<String>
	{
		return keys().filter(key -> StringTools.startsWith(key, prefix));
	}

	public function merge(other:Dictionary, overwrite:Bool = true):Dictionary
	{
		if (other == null) return this;
		for (key => value in other.strings)
			if (overwrite || !strings.exists(key)) strings.set(key, value);
		for (key => forms in other.plurals)
		{
			if (!overwrite && plurals.exists(key)) continue;
			setPlural(key, forms);
		}
		return this;
	}

	public function copy():Dictionary
	{
		return new Dictionary(locale).merge(this);
	}

	public function missingFrom(reference:Dictionary):Array<String>
	{
		if (reference == null) return [];
		return reference.keys().filter(key -> !has(key));
	}

	public function coverage(reference:Dictionary):Float
	{
		if (reference == null) return 1;
		var all:Array<String> = reference.keys();
		if (all.length == 0) return 1;
		return (all.length - missingFrom(reference).length) / all.length;
	}

	public function toObject(nested:Bool = false):Dynamic
	{
		var root:Dynamic = {};
		for (key in keys())
		{
			var value:Dynamic = strings.exists(key) ? strings.get(key) : formsObject(plurals.get(key));
			if (!nested)
			{
				Reflect.setField(root, key, value);
				continue;
			}
			var parts:Array<String> = key.split('.');
			var node:Dynamic = root;
			for (i in 0...parts.length - 1)
			{
				var child:Dynamic = Reflect.field(node, parts[i]);
				if (child == null || Std.isOfType(child, String))
				{
					child = {};
					Reflect.setField(node, parts[i], child);
				}
				node = child;
			}
			Reflect.setField(node, parts[parts.length - 1], value);
		}
		return root;
	}

	public function toJson(nested:Bool = false, space:String = '  '):String
	{
		return haxe.Json.stringify(toObject(nested), null, space);
	}

	public function toProperties():String
	{
		var buf:StringBuf = new StringBuf();
		for (key in keys())
		{
			if (strings.exists(key))
			{
				buf.add(key + ' = ' + Parser.escapeProperty(strings.get(key)) + '\n');
				continue;
			}
			for (form => text in plurals.get(key))
				buf.add(key + '[' + form + '] = ' + Parser.escapeProperty(text) + '\n');
		}
		return buf.toString();
	}

	static function formsObject(forms:Map<String, String>):Dynamic
	{
		var out:Dynamic = {};
		for (form => text in forms)
			Reflect.setField(out, form, text);
		return out;
	}
}
