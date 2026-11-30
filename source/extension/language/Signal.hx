package extension.language;

class Signal<T>
{
	var listeners:Array<{callback:T->Void, once:Bool}> = [];

	public function new() {}

	public function add(callback:T->Void):Void
	{
		if (!has(callback)) listeners.push({callback: callback, once: false});
	}

	public function addOnce(callback:T->Void):Void
	{
		if (!has(callback)) listeners.push({callback: callback, once: true});
	}

	public function remove(callback:T->Void):Void
	{
		for (listener in listeners.copy())
			if (Reflect.compareMethods(listener.callback, callback)) listeners.remove(listener);
	}

	public function has(callback:T->Void):Bool
	{
		for (listener in listeners)
			if (Reflect.compareMethods(listener.callback, callback)) return true;
		return false;
	}

	public function removeAll():Void
	{
		listeners = [];
	}

	public function dispatch(value:T):Void
	{
		for (listener in listeners.copy())
		{
			if (listener.once) listeners.remove(listener);
			listener.callback(value);
		}
	}
}
