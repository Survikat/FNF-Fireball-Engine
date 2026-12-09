package states;

import engine.Resources;
import engine.save.Save;
import engine.states.FBState;
import engine.util.Worker;
import flixel.FlxG;
import flixel.FlxState;
import flixel.text.FlxText;
import flixel.ui.FlxButton;
import flixel.ui.FlxSpriteButton;
import flixel.util.FlxColor;
import haxe.io.Path;
import lime.system.Clipboard;
import lime.system.System;
import lime.ui.FileDialog;
import sys.FileSystem;
import sys.io.File;

using StringTools;

final class SetupState extends FBState {
	private var _fileExplorerButt:FlxSpriteButton;
	private var _textNotice:FlxText;

	private var _dialog:FileDialog;

	#if (target.threaded)
	private var _worker:Worker;

	private var _resourceTransferBusy:Bool = false;
	private var _finishedResourceTransfer:Bool = false;
	#end

	override public function create() {
		#if (target.threaded)
		_worker = new Worker();
		#end

		super.create();

		this.camera.bgColor = FlxColor.GRAY;

		_dialog = new FileDialog();

		_dialog.onSelect.add((path) -> {
			var fixedPath:String = Path.removeTrailingSlashes(Path.normalize(path));
			if (fixedPath.endsWith('assets'))
				fixedPath = Path.normalize(fixedPath.replace('assets', ''));

			#if (target.threaded)
			if (!_resourceTransferBusy) {
				_resourceTransferBusy = true;

				_worker.add(() -> {
					_finishedResourceTransfer = SetupHelper.copyAssets(fixedPath);
				});
			}
			#else
			final success:Bool = SetupHelper.copyAssets(fixedPath);

			if (success) {
				Save.set("resourceVersion", Main.resourceVersion);
				FlxG.resetGame();
			}
			#end
		});

		_fileExplorerButt = new FlxSpriteButton(0, 0, null, () -> {
			_dialog.browse(
				OPEN_DIRECTORY,
				null,
				null,
				"Select directory"
			);
		});

		_fileExplorerButt.loadGraphic(Resources.getGraphic("images/ui/setup/folderButton"), true, 32, 32);

		_fileExplorerButt.scale.set(4, 4);
		_fileExplorerButt.updateHitbox();
		_fileExplorerButt.screenCenter(XY);

		_fileExplorerButt.animation.add("idle", [0], 1 , true);
		_fileExplorerButt.animation.add("hover", [1], 1, false);

		_textNotice = new FlxText();
		_textNotice.y = _fileExplorerButt.y + _fileExplorerButt.height + 12;

		_textNotice.text = "Click to enable Fireball Engine.\n(select the Friday Night Funkin' directory)";

		_textNotice.setFormat(null, 12, FlxColor.BLACK, CENTER);
		_textNotice.screenCenter(X);

		add(_textNotice);
		add(_fileExplorerButt);
	}

	override public function update(elapsed:Float) {
		super.update(elapsed);

		if (FlxG.mouse.overlaps(_fileExplorerButt, _fileExplorerButt.camera)) {
			_fileExplorerButt.animation.play("hover");
		} else {
			_fileExplorerButt.animation.play("idle");
		}

		#if (target.threaded)
		if (_finishedResourceTransfer) {
			_worker.running = false;

			Save.set("resourceVersion", Main.resourceVersion);
			FlxG.resetGame();
		}
		#end
	}
}

final class SetupHelper {
	public static function copyAssets(rootDir:String):Bool {
		final assetMapTxt:String = FlxG.assets.getText("assets/data/assetMap.txt");
		var assetsToPull:Array<String> = [];

		if (assetMapTxt == null)
			return false;

		try {
			assetsToPull = assetMapTxt.split("\n");
			for (str in assetsToPull.copy()) {
				if (str.startsWith("#") || str.startsWith('\n') || str.length <= 3) {
					assetsToPull.remove(str);
				}
			}

			for (assetCode in assetsToPull) {
				final asset:Array<String> = assetCode.split("->");

				final source:String = Path.normalize('$rootDir/${asset[0].replace('"', '').trim()}');
				final dest:String = Path.normalize('${System.applicationDirectory}/${asset[1].replace('"', '').trim()}');

				FileSystem.createDirectory(Path.directory(dest));

				if (FileSystem.exists(source) && !FileSystem.isDirectory(source)) {
					engine.util.Log.info('[FILE] "$source"->"$dest"');
					File.saveBytes(dest, File.getBytes(source)); // File.copy() doesn't work for some reason.
				} else if (FileSystem.isDirectory(source)) {
					engine.util.Log.info('Copying assets from "${source}".');

					for (file in FileSystem.readDirectory(source)) {
						final subFileSource:String = Path.normalize('$source/${Path.withoutDirectory(file)}'.trim());
						final subFileDest:String = Path.normalize('$dest/${Path.withoutDirectory(file)}'.trim());

						FileSystem.createDirectory(Path.directory(subFileDest));

						if (FileSystem.exists(subFileSource) && !FileSystem.isDirectory(subFileSource)) {
							engine.util.Log.info('[DIR] "$subFileSource"->"$subFileDest"');
							File.saveBytes(subFileDest, File.getBytes(subFileSource));
						} else if (FileSystem.isDirectory(subFileSource)) {
							engine.util.Log.info("Sub-directories cannot be copied!");
						} else {
							engine.util.Log.info("Failed to copy asset within a directory.");
							return false;
						}
					}
				} else {
					engine.util.Log.info('Source asset "$source" does not exist!');
					return false;
				}
			}

		} catch(e:Dynamic) {
			engine.util.Log.error('Failed to copy over assets! ($e)');
			return false;
		}

		return true;
	}
}