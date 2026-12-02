# ⛏️ Gem Burrow

A cheerful single-player mining game for Roblox, made as a first project to learn from.

**The loop:** dig down → find ores and gems → go back up and sell → buy a better pickaxe and bigger backpack → dig deeper for rarer treasure.

| Depth | What you'll find |
|---|---|
| 1–10 | Dirt, Coal |
| 8–35 | Stone, Copper, Iron |
| 22+ | Gold ✨ |
| 30+ | Ruby, Emerald, Sapphire ✨ |
| 45+ | Diamond ✨ |
| 52+ | Rainbow Crystal 🌈 (very rare!) |

---

## What's in this folder

```
src/
  shared/Config.luau               ← ALL the numbers (prices, ores, pickaxes). Start tweaking here!
  server/GameServer.server.luau    ← the game's "brain": mining, selling, shop, saving
  server/MineGenerator.luau        ← builds the mine: blocks, ore chunks, gem crystals, torches
  server/WorldBuilder.luau         ← the world around it: hills, trees, pond, fence, arch, shop stall, lighting
  server/PlayerData.luau           ← saves each player's progress
  client/GameClient.client.luau    ← the screen: coins, backpack, shop, mining controls
  client/Cutscene.luau             ← the celebration when you find gold and gems
default.project.json               ← only needed if you use Rojo (Option B)
```

The whole world is built **by code** when the game starts, so you don't need to build anything by hand.

---

## Step 1: Get Roblox Studio

1. Go to https://create.roblox.com and sign in with your Roblox account.
2. Download and install **Roblox Studio** (it's free).
3. Open Studio → **New** → **Baseplate**. (The game deletes the baseplate on its own; that's expected.)

## Step 2: Put the scripts in (pick ONE option)

### Option A: Copy and paste (easiest, no extra tools)

Open the **Explorer** window (View tab → Explorer). Then create these, **using exactly these names**:

| Where (in Explorer) | Right-click → Insert Object → | Name it | Paste in the contents of |
|---|---|---|---|
| **ReplicatedStorage** | **Folder** | `Shared` | (nothing, it's just a folder) |
| ReplicatedStorage → **Shared** | **ModuleScript** | `Config` | `src/shared/Config.luau` |
| **ServerScriptService** | **ModuleScript** | `MineGenerator` | `src/server/MineGenerator.luau` |
| **ServerScriptService** | **ModuleScript** | `WorldBuilder` | `src/server/WorldBuilder.luau` |
| **ServerScriptService** | **ModuleScript** | `PlayerData` | `src/server/PlayerData.luau` |
| **ServerScriptService** | **Script** | `GameServer` | `src/server/GameServer.server.luau` |
| **StarterPlayer → StarterPlayerScripts** | **ModuleScript** | `Cutscene` | `src/client/Cutscene.luau` |
| **StarterPlayer → StarterPlayerScripts** | **LocalScript** | `GameClient` | `src/client/GameClient.client.luau` |

**Pasting tip:** before you paste, press **⌘A** (Ctrl+A on Windows) to select everything already in the script, so the paste *replaces* it. New ModuleScripts start with `local module = {} return module`; that must not be left behind. Each script's last line should be its `return ...` line (GameServer and GameClient have none).

To rename something, click it and press **F2**. When you create a script it comes with a line like `print("Hello world!")`. Delete that first, then paste.

### Option B: Rojo (syncs the files automatically; better once you're comfortable)

1. Install Rojo: https://rojo.space/docs/v7/getting-started/installation/
2. In this folder run `rojo serve`.
3. In Studio, open the Rojo plugin and click **Connect**.

## Step 3: Turn on saving

In Studio: **Home → Game Settings → Security → Enable Studio Access to API Services → ON**.
(You'll need to publish once, in Step 5, before this setting appears. Until then the game works fine, it just won't save progress, and the Output window will say so.)

## Step 4: Play-test

Press **Play** (F5). You should:

- spawn on grass next to a big square of dirt, with a glowing green **SELL** pad nearby
- see your coins and backpack in the top-left
- press **1** (or tap the tool icon) to hold your pickaxe, then **click and hold** on a block to mine it

If something goes wrong, open **View → Output**. Red text tells you which script and which line has the problem.

## Step 5: Publish so others can play

1. **File → Publish to Roblox** → give it a name and description → **Create**.
2. Go to https://create.roblox.com/dashboard/creations → click your game.
3. **Single-player:** under **Places → (your place) → Configure → Server Size**, set the max players to **1**.
4. Fill in the **Maturity & Compliance** questionnaire. Roblox requires it before a game can go public. (This game has no violence, chat features or purchases, so it should get a gentle rating.)
5. Set the game to **Public**. 🎉

---

## Things to try changing (great for learning)

All of these are in `Config.luau`:

- Make gems worth more: change a `value`.
- Make a new ore: copy one line in `Config.Ores`, then change its `id`, `name`, `color` and depths.
- A deeper or wider mine: `MINE_DEPTH`, `MINE_WIDTH`.
- Cheaper upgrades: the `price` on pickaxes and backpacks.

## Ideas for version 2

- Sound effects when a block breaks (Roblox's Creator Store has free sounds)
- A pet that follows you and finds bonus gems
- A "rebirth" button: start over in exchange for a permanent coin bonus
- A collection book showing every ore you've ever found
- A proper mining animation (made in Studio's Animation Editor)

## How the game protects itself (good habits to learn)

- **The server decides, the device only asks.** The player's device says "I hit this block"; the server checks the player is close enough, is holding a pickaxe, and isn't swinging faster than allowed.
- **Never overwrite a save that failed to load.** If loading someone's data fails, the game won't save over it, so a hiccup can't wipe out a child's progress.
- **Only build what can be seen.** Blocks are created only when a neighbour is dug out, so the mine stays fast even though it's 60 layers deep.
