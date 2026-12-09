package engine.util;

#if (target.threaded)
import sys.thread.Deque;
import sys.thread.Thread;

/**
 * Blocking worker thread.
 **/
final class Worker {
	/**
	 * Volatile state variable
	 */
	@:volatile
	public var running:Bool;

	private var _thread:Thread;
	private var _deque:Deque<() -> Void>;

	public function new() {
		running = true;
		_deque = new Deque();
		_thread = Thread.create(loop);
	}

	/**
	 * Add a task to be dispatched one time.
	 * 
	 * @param task Task to be dispatched.
	 */
	public function add(task:() -> Void) {
		_deque.add(task);
	}

	private function loop():Void {
		while (running) {
			var task:Null<() -> Void> = _deque.pop(true);
			task();
		}
	}
}
#end