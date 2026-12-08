package engine.util;

#if (target.threaded)
import sys.thread.Mutex;
import sys.thread.Thread;

typedef WorkerArgs = {
    var callback:() -> Void;
    var delaySeconds:Float;
}

final class Worker {
    public var running(get, set):Bool;

    private var _running:Bool;
    
    private var _mutex:Mutex;
    private var _thread:Thread;

    private final _callback:() -> Void;
    private final _delaySeconds:Float;

    public function new(args:WorkerArgs) {
        _callback = args.callback;
        _delaySeconds = args.delaySeconds;
        
        _mutex = new Mutex();
        running = true;
    }

    private function loop():Void {
        while (running) {
            _callback();
            Sys.sleep(_delaySeconds);
        }
    }

    private function get_running():Bool {
        _mutex.acquire();
        final out:Bool = _running;
        _mutex.release();
        return out;
    }

    private function set_running(val:Bool):Bool {
        _mutex.acquire();

        if (_running == val) {
            final out:Bool = _running;
            _mutex.release();
            return out;
        }

        final out:Bool = (_running = val);
        _mutex.release();

        if (val) {
            _thread = Thread.create(loop);
        }

        return out;
    }
}
#end