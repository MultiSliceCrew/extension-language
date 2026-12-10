import extension.language.*;
import extension.language.Plural;
using extension.language.Tr;

class Test
{
	static var fails = 0;
	static var total = 0;

	static function check(name:String, got:Dynamic, want:Dynamic)
	{
		total++;
		if (Std.string(got) != Std.string(want))
		{
			fails++;
			Sys.println('FAIL ' + name + ': got [' + got + '] want [' + want + ']');
		}
	}

	static function main()
	{
		check('norm1', Locale.normalize('pt_br.UTF-8'), 'pt-BR');
		check('norm2', Locale.normalize('zh-hant-tw'), 'zh-Hant-TW');
		check('norm3', Locale.normalize('es-419'), 'es-419');
		check('norm4', Locale.normalize('C'), 'en');
		var l:Locale = 'pt-BR';
		check('lang', l.language, 'pt');
		check('region', l.region, 'BR');
		check('fallbacks', l.fallbacks(), '[pt-BR,pt]');
		check('best', Locale.best(['pt-BR'], ['en', 'pt-PT', 'pt']), 'pt');
		check('best2', Locale.best(['fr-CA', 'es-MX'], ['en', 'es']), 'es');
		check('best3', Locale.best(['de'], ['en']), null);
		check('name', l.displayName(), 'Portuguese (Brazil)');
		check('native', l.nativeName(), 'Português (Brasil)');

		check('pl-pt1', Plural.categoryOf('pt-BR', 0), 'one');
		check('pl-ptpt', Plural.categoryOf('pt-PT', 0), 'other');
		check('pl-en0', Plural.categoryOf('en', 0), 'other');
		check('pl-ru21', Plural.categoryOf('ru', 21), 'one');
		check('pl-ru22', Plural.categoryOf('ru', 22), 'few');
		check('pl-ru11', Plural.categoryOf('ru', 11), 'many');
		check('pl-ar', Plural.categoryOf('ar', 103), 'few');
		check('pl-ja', Plural.categoryOf('ja', 1), 'other');
		check('pl-es', Plural.categoryOf('es', 1000000), 'many');
		check('order-ru', extension.language.Parser.pluralOrder('ru'), '[one,few,many,other]');

		var loaded = Language.loadFolder('lang');
		var names = loaded.map(x -> (x : String)); names.sort(Reflect.compare); check('loaded', names.join(','), 'en,es,pt-BR,ru');
		check('avail', Language.available().length, 4);

		Language.set('en-US');
		check('cur', Language.current, 'en');
		check('play', 'menu.play'.tr(), 'Play');
		check('hello', Language.get('hello', {name: 'Bf'}), 'Hello Bf!');
		check('apples1', Language.plural('apples', 1), '1 apple');
		check('apples5', Language.plural('apples', 5), '5 apples');
		check('apples0', Language.plural('apples', 0), '0 apples');
		check('score', Language.get('score', [1234567]), 'Score: 1,234,567');
		check('linked', Language.get('linked'), 'Play now');
		check('quote', Language.get('quote'), 'Say "hi"');
		check('items', Language.get('items', {count: 3}), '3 items');

		var events = [];
		Language.onChange.add(x -> events.push((x : String)));
		check('setpt', Language.set('pt'), true);
		check('cur2', Language.current, 'pt-BR');
		check('events', events, '[pt-BR]');
		check('play-pt', 'menu.play'.tr(), 'Jogar');
		check('opts-pt', 'menu.options'.tr(), 'Opções');
		check('hello-pt', Language.get('hello', {name: 'Bf'}), 'Olá Bf!');
		check('apples0-pt', Language.plural('apples', 0), '0 maçã');
		check('apples2-pt', Language.plural('apples', 2), '2 maçãs');
		check('score-pt', Language.get('score', [1234567.5]), 'Pontos: 1.234.567,5');
		check('linked-pt', Language.get('linked'), 'Jogar agora');
		check('back-pt', Language.get('ui.back'), 'Voltar');
		check('fallback', Language.get('only.en'), 'English only');
		check('missing', Language.get('nope.key'), 'nope.key');
		check('missing2', Language.get('nope.key', null, 'Default {0}'), 'Default {0}');
		check('missinglist', Language.missingList(), '[nope.key]');
		check('fold', Text.fold('Opções Ñandú ¿Qué? Æon'), 'Opcoes Nandu ?Que? AEon');
		Language.foldOutput = true;
		check('foldout', 'menu.options'.tr(), 'Opcoes');
		Language.foldOutput = false;
		check('upper', Text.upper('opções'), 'OPÇÕES');
		check('lower', Text.lower('ÇÃO'), 'ção');
		check('trupper', Text.upper('istanbul', 'tr'), 'İSTANBUL');
		check('fmt', Language.format('{a:upper} {{x}} {b:percent}', {a: 'ok', b: 0.5}), 'OK {x} 50%');
		check('fmtfix', Language.formatNumber(3.14159, 2), '3,14');
		check('fmtneg', Language.formatNumber(-1234.5, 1, 'en'), '-1,234.5');
		check('fmtround', Language.formatNumber(0.999, 2, 'en'), '1.00');

		Language.set('ru');
		check('ru-play', Language.get('menu.play'), 'Играть');
		check('ru-files', Language.plural('files', 22), '22 файла');
		check('ru-files5', Language.plural('files', 5), '5 файлов');

		Language.set('es-MX');
		check('es', Language.current, 'es');
		check('es-items1', Language.plural('items', 1), '1 objeto');
		check('es-quote', Language.get('quote'), 'Di "hola"');

		check('next', Language.next(), 'pt-BR');
		check('coverage', Language.coverage('pt-BR') > 0.5, true);
		check('untrans', Language.untranslated('pt-BR').indexOf('only.en') >= 0, true);

		var d = new Dictionary('fr');
		d.set('a.b', 'x').setForm('c', 'one', 'y');
		var obj:Dynamic = haxe.Json.parse(d.toJson(true)); check('json', obj.a.b + obj.c.one, 'xy');
		check('props', StringTools.trim(d.toProperties()), 'a.b = x\nc[one] = y');

		var strings = Language.load('"title" = "Título";\n"esc" = "a\\nb";', 'it', extension.language.Parser.Format.PROPERTIES);
		check('strings', Language.raw('title', 'it'), 'Título');
		check('esc', Language.raw('esc', 'it'), 'a\nb');

		var emb = extension.language.macro.Embed.folder('lang');
		check('embed', [for (k in emb.keys()) k].length, 5);
		Language.clear();
		Language.loadFiles(emb);
		Language.set('pt-BR');
		check('embed-pt', Language.get('ui.back'), 'Voltar');
		check('keys', extension.language.macro.Embed.keys('lang').indexOf('menu.play') >= 0, true);

		Language.systemProvider = () -> [('pt-PT' : Locale)];
		check('follow', Language.useSystem('en'), 'pt-BR');
		check('following', Language.followingSystem, true);
		Language.systemProvider = () -> [('de-AT' : Locale), ('en-US' : Locale)];
		check('refresh', Language.refreshSystem(), true);
		check('refreshed', Language.current.language, 'en');
		Language.set('pt-BR');
		check('manual', Language.followingSystem, false);
		check('norefresh', Language.refreshSystem(), false);
		Language.systemProvider = () -> [];
		check('nomatch', Language.useSystem('pt-BR'), 'pt-BR');
		Language.systemProvider = Locale.systemList;
		check('list-en', Language.formatList(['A', 'B', 'C'], 'en'), 'A, B, and C');
		check('list-pt', Language.formatList(['A', 'B', 'C'], 'pt-BR'), 'A, B e C');
		check('list-pt-or', Language.formatList(['A', 'B'], 'pt-BR', true), 'A ou B');
		check('list-ja', Language.formatList(['A', 'B', 'C'], 'ja'), 'A、B、C');
		check('list-one', Language.formatList(['A'], 'en'), 'A');
		check('ord-en', [1, 2, 3, 4, 11, 12, 13, 21, 22, 101].map(n -> Language.ordinal(n, 'en')).join(' '), '1st 2nd 3rd 4th 11th 12th 13th 21st 22nd 101st');
		check('ord-pt', Language.ordinal(2, 'pt-BR'), '2º');
		check('ord-fr', Language.ordinal(1, 'fr') + Language.ordinal(2, 'fr'), '1er2e');
		check('ord-zh', Language.ordinal(3, 'zh-CN'), '第3');

		Sys.println(fails == 0 ? 'ALL ' + total + ' PASSED' : fails + ' / ' + total + ' FAILED');
	}
}
