package engine.util;

import engine.util.Worker;
import lime.system.System;
import sys.FileSystem;
import sys.io.File;
import sys.io.FileOutput;

using StringTools;

#if (target.threaded)
import sys.thread.Deque;
import sys.thread.Mutex;
#end

final class Logger {
#if (target.threaded)
    private static var _worker:Worker;
    private static var _queue:Deque<String>;
#end

    private static var _logFile:FileOutput;
    private static var _originalHaxeLogTrace:(Dynamic, ?Null<haxe.PosInfos>) -> Void;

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

        _logFile = File.write('${pref}.log', false);
        _logFile.writeString('[!] ${Main.engineName} v${Main.version} for ${System.platformName} ${System.platformVersion}\n');
        _logFile.flush();

#if (target.threaded)
        _queue = new Deque<String>();
        _worker = new Worker({
            callback: read,
            delaySeconds: (1 / 60)
        });
#end
#if (debug)
        _originalHaxeLogTrace = haxe.Log.trace;
        haxe.Log.trace = modifiedTrace;
#end
    }

    @:allow(Main)
    private static function shutdown() {
        _logFile.close();
        _worker.running = false;
#if (debug)
        haxe.Log.trace = _originalHaxeLogTrace;
#end
    }

    private static function log(msg:String):Void {
#if (target.threaded)
        _queue.add(msg);
#else
        _logFile.writeString(msg);
        _logFile.flush();
    #if (debug)
        Sys.print(msg);
    #end
#end
    }

#if (debug)
    private static function modifiedTrace(v:Dynamic, ?infos:Null<haxe.PosInfos>):Void {
        log(Std.string(v));
    }
#end

#if (target.threaded)
    private static function read(_:Mutex):Void {
        while (true) {
            final msg:Null<String> = _queue.pop(true);

            if (msg == null) {
                break;
            }

            _logFile.writeString(msg);
    #if (debug)
            Sys.print(msg);
    #end
        }

        _logFile.flush();
    }
#end
}