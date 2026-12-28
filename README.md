# Sawn-off Sidearm

For S.T.A.L.K.E.R.: Shadow of Chornobyl **Enhanced Edition**. The sawed-off shotgun (BM-16) goes in the pistol slot, so you can carry
it next to a rifle. You then can't carry a pistol in that slot at the same time.

![Inventory with the sawed-off shotgun in the pistol slot and a rifle next to it](docs/shotgun-in-pistol-slot.jpg)

The mod changes one number: `slot = 2` to `1` in `config/weapons/w_bm16.ltx`. Damage, weight, price, animations and ammo stay the same.

Found a problem? [Report it here](https://github.com/ziqul/stalker-soc-ee-sawnoff-sidearm/issues).

This is an unofficial mod. It is not made or endorsed by GSC Game World. `w_bm16.ltx` is GSC's file with that one value changed.

> **Only partly tested.** In a first try in the game on 2026-12-28, the mod looked like it works correctly. There is no record of which
> cases were tried. The details below about how the game behaves come from the game's scripts and configs and from the source
> code of the original 2007 game, which the Enhanced Edition may not follow exactly.

## Before you install or remove it: empty the slots

In **every save you want to keep playing**, before installing:

1. Move the sawed-off (and the hunter's shotgun, if you have it) from the weapon slot to the backpack.
2. Save, and quit the game.
3. Install the mod, load that save, and put the shotgun in the pistol slot.

Do the same before removing the mod.

Why: a save only remembers that the shotgun was "in a slot", not which one. If the new slot is already taken (by a pistol after installing,
or by a rifle after removing), the original game's code puts the second weapon nowhere: it doesn't show in the inventory, and
moving it later can crash the game. If the new slot is free, the shotgun should simply appear there. If a weapon goes missing, don't save;
go back to a save from before the change. Keep a backup of your saves either way.

## Install

**Steam Workshop:** subscribe, once it is published. Don't also install it by hand.

**By hand:**

1. In Steam: right-click the game > Manage > Browse local files. This is the game folder.
2. If `gamedata/config/weapons/w_bm16.ltx` already exists there, another mod changes the same file. Stop, or back that file up first.
3. Extract the zip into the game folder and let it merge with the existing `gamedata` folder.
4. If the shotgun still only fits the rifle slot, the game is ignoring loose files. Back up `fsgame_soc.ltx`, then in its
   `$game_data$` line change the first `false` to `true`. It is not known yet whether this is needed.

**Undo:** empty the slots as above, then delete `gamedata/config/weapons/w_bm16.ltx` and `sawnoff_sidearm-readme.md`. Restore your
`fsgame_soc.ltx` backup if you edited it. **Don't delete the `gamedata` folder:** the game keeps its own videos there.

## What else changes

- **The hunter's shotgun** (quest item `hunters_toz`) and the arena shotguns are based on the BM-16, so they move to the pistol slot too.
  The normal TOZ-34 does not.
- **Less loot.** When a character dies, the game keeps only the weapons in the pistol and rifle slots. Many characters carry both a pistol and a
  sawed-off. These now share a slot, so you find one of the two, usually the shotgun.
- **Third arena fight** (the one with the sawed-off): the game tries to draw the rifle slot, which is now empty. If your hands are empty, press the
  pistol key (2 by default).
- **Ladders:** the original game blocks only the rifle slot on ladders, so the sawed-off may now stay usable there, like a pistol.
- **Characters hit by psi:** the game treats anyone with something in the pistol slot as holding a pistol. Someone with a sawed-off may
  play the wrong animation, or none, in that rare state.
- **Other mods** that replace `w_bm16.ltx` conflict with this one. Only one of them will work.

<!-- end of the player part: build.sh puts only the text above into the zip -->

# For developers

## What you need

The scripts run on Linux. The package names are for Arch Linux.

| Tool | What it is for | Where to get it | Where to put it |
|---|---|---|---|
| Wine | Runs the packer, a Windows program | package `wine` | system |
| zip | Makes the zip | package `zip` | system |
| ImageMagick 7 | Makes the Steam preview image | package `imagemagick` | system |
| `xrCompress.exe` | GSC's packer, makes the `.pack` | [stk-utils.7z](https://modio.stalker-game.com/assets/ee/stk-utils.7z), folder `workshop/` | `tools/xrCompress.exe` |
| 7-Zip | Opens `stk-utils.7z` | package `7zip` | system |
| SteamCMD | Uploads to Steam. Not needed for building | AUR package [`steamcmd`](https://aur.archlinux.org/packages/steamcmd) | system |

```bash
sudo pacman -S --needed wine zip imagemagick 7zip
yay -S steamcmd    # only for uploading
```

`steamcmd` needs the `multilib` repository: remove the `#` before `[multilib]` and the line below it in `/etc/pacman.conf`, then run `sudo pacman -Syu`.

**The packer** belongs to GSC and is not in this repository. A new clone has no `tools/` folder, so create it. Run this in the repository folder:

```bash
mkdir -p tools
curl -fL -o tools/stk-utils.7z https://modio.stalker-game.com/assets/ee/stk-utils.7z
7z e -y -otools tools/stk-utils.7z stk-utils/workshop/xrCompress.exe
sha256sum tools/xrCompress.exe
```

The checksum must be `5c2f6d981d03cda02db3793b664b29fd1f2d8d24d2a711a6cab7e8aaad421179`. `build.sh` checks it too.

Take the packer from `workshop/`, **not** from `modio/`. Both have the same name and size, but the one in `modio/` leaves out `config/` and
`scripts/` without an error.

## Folders

```
src/gamedata/               the mod, with the same paths as in the game
src/steam/                  Workshop page: preview image, description, upload settings (.vdf)
docs/                       picture for this README
build.sh  upload.sh

Not in git:
tools/                      the packer, you download it
.wine/                      Wine's files for the packer, about 380 MB, made by the first build
build/workshop/             the .pack, the only thing Steam players get
build/steam/                preview.jpg and the .vdf with real paths, for the upload
dist/                       the zip for installing by hand
```

`build.sh` deletes `build/` and `dist/` each time. Don't keep your own files there.

## Build

```bash
./build.sh 1.0.0
```

The version is used in the name of the zip and in the default change note. Without it, the script uses 1.0.0.

## Upload to the Steam Workshop

1. Best quit Steam first. A SteamCMD login with the same account can log it out. If Steam is running, the script warns you and lets you choose.
2. Run this with your Steam login name, not your display name. The account must own the game.

   ```bash
   ./upload.sh YOUR_STEAM_LOGIN_NAME "What changed"
   ```

3. The script builds the mod and tells you if it will **create** a new private item or **update** an existing one. Type `yes` to go on.
4. SteamCMD asks for your password and Steam Guard code. The login is then saved in `~/.local/share/steamcmd-home`. Don't share that folder.
5. After the first upload, commit `src/steam/sawnoff_sidearm.vdf`. It now has the item ID.
6. On the item's page, subscribe and test the mod. Then make the item public.

**Don't lose the item ID.** It is `publishedfileid` in `src/steam/sawnoff_sidearm.vdf`. 0 means "create a new item", so uploading again with 0
makes a duplicate. The scripts copy the ID there from `build/`. If the script warns that there is no ID, follow its message before you try again.

**Description:** edit `src/steam/description.txt`, not the text on the website, because each upload replaces it. Don't use `"` or `\` in it.
Update its "Tested with" part after a game patch.

**Title and visibility** are sent only with the first upload. After that, change them on the website.

**If you fork this mod,** delete `build/` and set `publishedfileid` to 0. You can't update someone else's item.

## After a game patch

The mod replaces the whole file, so it also keeps the old values of everything else in it.

1. Get the new `config/weapons/w_bm16.ltx` out of the game's `resources/configs.db`. You need an unpacker for X-Ray `.db` archives.
2. Compare it with the file in `src/gamedata/`. Only the `slot` line should be different.
3. If there are more differences, copy the new file here and change `slot = 2` to `1` again. Keep its Windows line endings.
4. Build, test and upload.

## Test checklist

Use a copy of your saves.

- [ ] The sawed-off goes in the pistol slot and a rifle fits next to it. Both keys draw the right weapon.
- [ ] Swapping it with a pistol puts the other weapon in the backpack.
- [ ] It looks right when idle, sprinting, aiming, firing and reloading (with 0 and with 1 shell loaded).
- [ ] It stays in the slot with the same ammo after saving and loading, and after changing level.
- [ ] Old save, shotgun in the rifle slot, pistol slot empty: it moves to the pistol slot.
- [ ] Old save, shotgun **and** pistol equipped (throwaway copy): is one missing? Does dropping or selling things crash?
- [ ] Characters with a sawed-off fight normally. When killed, each leaves one gun, and looting doesn't crash.
- [ ] Third arena fight: you can draw the shotgun, and you get your own gear back afterwards.
- [ ] Remove the mod after emptying the slots: the save loads, and the shotgun fits the rifle slot again.

## License

[MIT + No Capture (MITNC-1.1)](https://github.com/the-shop/mitnc/blob/v1.1/LICENSE), full text in [LICENSE](LICENSE).
It gives MIT-style terms to everyone except AI labs that meet its exclusion rules: labs that restrict public AI research, or give frontier
models only to selected partners, while keeping unrestricted versions for themselves or those partners. The project is source-available, not
OSI open source.

It covers the scripts, the docs and the mod's own change. It does not cover:

- `w_bm16.ltx` itself, which is GSC Game World's file with one value changed
- the game artwork you can see in the images
- the packer, which is GSC's and not included
