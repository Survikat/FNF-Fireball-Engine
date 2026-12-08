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

final class LogManager {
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
        _logFile = File.write('${pref}.log', false);

#if (target.threaded)
        _mutex = new Mutex();
        _isShuttingDown = false;

        _queue = new Deque<String>();
        _worker = new Worker({
            callback: read,
            delaySeconds: (1 / 60)
        });
#end
        haxe.Log.trace = customTrace;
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

    private static function customTrace(val:Dynamic, ?inf:Null<haxe.PosInfos>):Void {
        final valStr:String = Std.string(val);

        if (valStr == null) {
            return;
        }

        final msg:String = fmt(valStr, inf);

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

#if (target.threaded)
    private static function read():Void {
        _mutex.acquire();
        final shutdown:Bool = _isShuttingDown;
        _mutex.release();

        if (shutdown) {
            _logFile.close();
            _worker.running = false;
        }

        final msg:String = _queue.pop(true);

        if (msg == null) {
            return;
        }

        _logFile.writeString(msg);
        _logFile.flush();
    #if (debug)
        Sys.print(msg);
    #end
    }
#end

    private static function fmt(str:String, inf:Null<haxe.PosInfos>):String {
        var out:String = '${DateTools.format(Date.now(), "%H:%M:%S")} | ';

        if (inf != null) {
            out = out + '${inf.fileName}:${inf.lineNumber} | ';
        } else {
            out = out + '? | ';
        }

        out = out + '${str}\n';
        return out;
    }
}