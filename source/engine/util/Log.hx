package engine.util;

import engine.util.Worker;
import haxe.Exception;
import sys.FileSystem;
import sys.io.File;
import sys.io.FileOutput;

using StringTools;

#if (target.threaded)
import sys.thread.Deque;
import sys.thread.Mutex;
#end

final class Log {
	#if (target.threaded)
	private static var _worker:Worker;
	private static var _queue:Deque<String>;
	private static var _isShuttingDown:Bool;
	private static var _mutex:Mutex;
	#end

	private static var _logFile:FileOutput;

	@:allow(Main)
	private static function init():Void {
		if (!FileSystem.exists("logs")) {
			FileSystem.createDirectory("logs");
		}

		final date:String = DateTools.format(Date.now(), "%Y-%m-%d.%H-%M-%S");
		var pref:String = 'logs/fireball.${date}';
		var suffix:Int = 0;
		var fmt = (i:Int) -> '${pref}${i == 0 ? "" : '_${i}'}';
        
		while (FileSystem.exists('${fmt(suffix)}.log')) {
			++suffix;
		}
        
		pref = fmt(suffix);
		final logPath:String = '${pref}.log';
		_logFile = File.write(logPath, false);

		prune(logPath);

		#if (target.threaded)
		_mutex = new Mutex();
		_isShuttingDown = false;

		_queue = new Deque<String>();
		_worker = new Worker({
			callback: read,
			delaySeconds: (1 / 60)
		});
		#end

		haxe.Log.trace = function(_:Dynamic, ?_:Null<haxe.PosInfos>):Void {
			throw new Exception("Use of `haxe.Log.trace` is forbidden. Use `engine.util.Log` instead.");
		}

		var flxLog:flixel.system.frontEnds.LogFrontEnd = flixel.FlxG.log;

		@:privateAccess
		flxLog._standardTraceFunction = function(_:Dynamic, ?_:haxe.PosInfos):Void {}

		flxLog.styles.normal.onLog.add(function(data:Any, ?inf:haxe.PosInfos):Void {
			if (data is String) {
				info(Std.string(data), inf);
			}
		});

		flxLog.styles.warning.onLog.add(function(data:Any, ?inf:haxe.PosInfos):Void {
			if (data is String) {
				warning(Std.string(data), inf);
			}
		});

		flxLog.styles.error.onLog.add(function(data:Any, ?inf:haxe.PosInfos):Void {
			if (data is String) {
				error(Std.string(data), inf);
			}
		});
    }

	@:allow(Main)
	private static function shutdown() {
		#if (target.threaded)
		_mutex.acquire();
		_isShuttingDown = true;
		_mutex.release();
		#else
		_logFile.close();
		#end
	}

	public static function info(str:String, ?inf:Null<haxe.PosInfos>):Void {
		raw("INFO", str, inf);
	}

	public static function warning(str:String, ?inf:Null<haxe.PosInfos>):Void {
		raw("WARNING", str, inf);
	}

	public static function error(str:String, ?inf:Null<haxe.PosInfos>):Void {
		raw("ERROR", str, inf);
	}

	private static function raw(lvl:String, str:String, inf:Null<haxe.PosInfos>):Void {
		final msg:String = fmt(lvl, str, inf);
		#if (target.threaded)
		_queue.add(msg);
		#else
		write(msg);
		#end
	}

	#if (target.threaded)
	private static function read():Void {
		_mutex.acquire();
		final shutdown:Bool = _isShuttingDown;
		_mutex.release();

		if (shutdown) {
			try {
				_logFile.close();
			} catch (e:haxe.Exception) {
				#if (debug)
				Sys.print('Failed to close log file. What: ${e.message}\n');
				#end
			}
			_worker.running = false;
		}

		final msg:String = _queue.pop(true);

		if (msg == null) {
			return;
		}

		write(msg);
	}
	#end

	private static function write(str:String):Void {
		#if (debug)
		Sys.print(str);
		#end
		try {
			_logFile.writeString(str);
			_logFile.flush();
		} catch (e:haxe.Exception) {
			#if (debug)
			Sys.print('Failed to write to log file. What: ${e.message}\n');
			#end
		}
	}

	private static function fmt(lvl:String, str:String, inf:Null<haxe.PosInfos>):String {
		var out:String = '${DateTools.format(Date.now(), "%H:%M:%S")} | ${lvl} | ';

		if (inf != null) {
			out = out + '${inf.fileName}:${inf.lineNumber} | ';
		}

		out = out + '${str}\n';
		return out;
	}

	private static function prune(curLog:String):Void {
		final logs:Array<{path:String, modified:Float}> = [];

		for (file in FileSystem.readDirectory("logs")) {
			if (!file.startsWith("fireball.") || !file.endsWith(".log")) {
				continue;
			}

			final path:String = 'logs/${file}';
			final stat = FileSystem.stat(path);

			logs.push({
				path: path,
				modified: stat.mtime.getTime()
			});
		}

		logs.sort(function(a, b):Int {
			if (a.path == curLog) {
				return -1;
			}

			if (b.path == curLog) {
				return 1;
			}

			return a.modified > b.modified ? -1 : 1;
		});

		for (i in 10...logs.length) {
			FileSystem.deleteFile(logs[i].path);
		}
	}	
}