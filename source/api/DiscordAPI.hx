package api;

#if desktop
import engine.util.Log;
import flixel.FlxG;
import haxe.Timer;
import hxdiscord_rpc.Discord;
import hxdiscord_rpc.Types;

final class DiscordAPI {
	public static function Init(appID:String):Void {
		final handlers:DiscordEventHandlers = new DiscordEventHandlers();

		handlers.ready = cpp.Function.fromStaticFunction(onReady);
		handlers.disconnected = cpp.Function.fromStaticFunction(onDisconnected);
		handlers.errored = cpp.Function.fromStaticFunction(onError);

		Discord.Initialize(appID, cpp.RawPointer.addressOf(handlers), false, null);

		var updateTimer:Timer = new Timer(500);
		updateTimer.run = () -> {
			Discord.RunCallbacks();
		}
	}

	private static function onReady(request:cpp.RawConstPointer<DiscordUser>):Void
	{
		final username:String = request[0].username;
		Log.info('Connected to user @${username}.');

		setPresence("", "", "icon");
	}

	private static function onDisconnected(errorCode:Int, message:cpp.ConstCharStar):Void
	{
		Log.info('Discord RPC Disconnected ($errorCode:$message).');
	}

	private static function onError(errorCode:Int, message:cpp.ConstCharStar):Void
	{
		Log.error('Discord RPC Error ($errorCode:$message).');
	}

	public static function setPresence(state:String, details:String, largeImageKey:String, ?smallImageKey:String = ""):Void {
		final presence = new DiscordRichPresence();
		presence.type = DiscordActivityType_Playing;

		presence.state = state;
		presence.details = details;
		presence.largeImageKey = largeImageKey;
		presence.smallImageKey = smallImageKey;

		Discord.UpdatePresence(cpp.RawConstPointer.addressOf(presence));
	}
}
#end