# Magicweave for Godot

The Magicweave game backend for Godot 4.5.2 and later: sign-in, wallet, stats, items, shops, leaderboards, saves, rooms and realtime. GDScript only. Tested on Linux, macOS and the web (Chromium). Windows and Android exports have not been tested yet. For Android, tick **Permissions > Internet** (the `INTERNET` permission) in the export preset.

## Install

1. Download `magicweave-godot-<version>.zip` from [Releases](https://github.com/FortuneCasablancas/magicweave-godot/releases/latest).
2. Unzip it in your project folder. The files land in `addons/magicweave/`.
3. Turn it on at **Project > Project Settings > Plugins > Magicweave**.

## Use

```gdscript
var res = await Magicweave.connect_player({
	"base_url": "https://edge.oasis.magicweave.xyz",
	"client_id": "<your client id>",
	"client_secret": "<your client secret>",
	"sign_in": { "provider": "guest", "identifier": "a-stable-id-for-this-install" },
})
if res.ok:
	var mw = res.value
```

The full guide is [`addons/magicweave/README.md`](addons/magicweave/README.md). Rules for a coding agent are in [`addons/magicweave/AGENTS.md`](addons/magicweave/AGENTS.md). Docs: [docs.magicweave.xyz/sdks](https://docs.magicweave.xyz/sdks/).

Questions or bugs: [magicweave.xyz/contact](https://magicweave.xyz/contact).

## Licence

Apache-2.0. See [LICENSE](LICENSE).
