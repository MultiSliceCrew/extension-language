package extension.language.macro;

#if macro
import haxe.macro.Context;
import haxe.macro.Expr;
#end

class Embed
{
	public static macro function folder(path:String):Expr
	{
		var root:String = locate(path);
		var entries:Array<Expr> = [];
		var files:Array<String> = [];
		collect(root, '', files);
		files.sort(Reflect.compare);
		for (relative in files)
		{
			if (extension.language.Parser.Format.fromPath(relative) == null) continue;
			var full:String = root + '/' + relative;
			Context.registerModuleDependency(Context.getLocalModule(), full);
			var content:String = sys.io.File.getContent(full);
			entries.push(macro $v{relative} => $v{content});
		}
		if (entries.length == 0) return macro new haxe.ds.StringMap<String>();
		return macro ([$a{entries}] : Map<String, String>);
	}

	public static macro function file(path:String):Expr
	{
		var full:String = locate(path);
		Context.registerModuleDependency(Context.getLocalModule(), full);
		return macro $v{sys.io.File.getContent(full)};
	}

	public static macro function keys(path:String):Expr
	{
		var root:String = locate(path);
		var files:Array<String> = [];
		collect(root, '', files);
		var found:Map<String, Bool> = [];
		for (relative in files)
		{
			var format = extension.language.Parser.Format.fromPath(relative);
			if (format == null) continue;
			var content:String = sys.io.File.getContent(root + '/' + relative);
			for (dictionary in extension.language.Parser.parse(content, 'en', format))
				for (key in dictionary.keys())
					found.set(key, true);
		}
		var list:Array<String> = [for (key in found.keys()) key];
		list.sort(Reflect.compare);
		return macro $v{list};
	}

	#if macro
	static function locate(path:String):String
	{
		if (sys.FileSystem.exists(path)) return StringTools.replace(sys.FileSystem.fullPath(path), '\\', '/');
		try
		{
			var resolved:String = Context.resolvePath(path);
			return StringTools.replace(sys.FileSystem.fullPath(resolved), '\\', '/');
		}
		catch (_:Dynamic) {}
		var local:String = haxe.io.Path.directory(Context.getPosInfos(Context.currentPos()).file) + '/' + path;
		if (sys.FileSystem.exists(local)) return StringTools.replace(sys.FileSystem.fullPath(local), '\\', '/');
		Context.error('extension-language: could not find "' + path + '"', Context.currentPos());
		return path;
	}

	static function collect(root:String, relative:String, out:Array<String>):Void
	{
		var dir:String = relative.length == 0 ? root : root + '/' + relative;
		if (!sys.FileSystem.exists(dir)) return;
		if (!sys.FileSystem.isDirectory(dir))
		{
			out.push(relative);
			return;
		}
		for (entry in sys.FileSystem.readDirectory(dir))
		{
			if (StringTools.startsWith(entry, '.')) continue;
			collect(root, relative.length == 0 ? entry : relative + '/' + entry, out);
		}
	}
	#end
}
