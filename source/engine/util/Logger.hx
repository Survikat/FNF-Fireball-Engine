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
    private static var _queued:Deque<String>;
#end

    private static var _logFile:FileOutput;

    @:allow(Main)
    private static function init():Void {
        if (!FileSystem.exists("logs")) {
            FileSystem.createDirectory("logs");
        }

        final date:String = DateTools.format(Date.now(), "%Y-%m-%d.%H-%M-%S");
        var pref:String = 'logs/fireball.${date}';
        
        {
            var suffix:Int = 0;
            var fmt = (i:Int) -> '${pref}${i == 0 ? "" : '_${i}'}';
            while (FileSystem.exists('${fmt(suffix)}.log')) {
                ++suffix;
            }
            pref = fmt(suffix);
        }

        _logFile = File.write('${pref}.log', false);
        _logFile.writeString('[!] ${Main.engineName} v${Main.version} for ${System.platformName} ${System.platformVersion}\n\n');
        _logFile.flush();

#if (target.threaded)
        _queued = new Deque<String>();
        _worker = new Worker({
            callback: read,
            delaySeconds: (1 / 60)
        });
#end
    }

    @:allow(Main)
    private static function shutdown() {
        _worker.running = false;
        _logFile.close();
    }

    public static function log(msg:String):Void {
#if (target.threaded)
        _queued.add(msg);
#else
        _logFile.writeString(msg + "\n");
        _logFile.flush();
#end
#if (debug)
        trace(msg);
#end
    }

#if (target.threaded)
    private static function read(_:Mutex):Void {
        while (true) {
            final msg = _queued.pop(true);

            if (msg == null) {
                break;
            }

            _logFile.writeString(msg + "\n");
        }

        _logFile.flush();
    }
#end
}