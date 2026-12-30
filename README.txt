Terraria-Style Hookshot v0.6

Install:
  Delete any older TerrariaStyleHookshot folder from your Starbound/mods folder.
  Extract this zip so the folder path is Starbound/mods/TerrariaStyleHookshot/.

Controls:
  This mod exposes PlayerTechAction2 in Options > Controls as:
    Secondary Tech Action

  Default intent is G. You may rebind it, including to E if you move Interact elsewhere.

Unlock / Test:
  /admin
  /spawnitem terrariahookshottech
  /admin

  Use the Hookshot Tech installer item, then equip Hookshot Tech in the Body tech slot.

Hand recipe:
  4 Iron Bar
  2 Copper Wire
  8 Plant Fibre

Behavior:
  Press Secondary Tech Action to fire a Terraria-style hookshot.
  The hook raycasts to the aimed block, shows a fake hook visual, then pulls directly to the anchor.
  While latched, press Secondary Tech Action again to hook-spider to a new point.
  Jump fully releases the hook.
  Weapons/items are not intentionally suppressed while hooked.
  If the block/surface holding the hook is removed, the hook cancels.

v0.6 changes:
  - Added anchor validity probing so removing the hooked block releases the hook.
  - Jump release now tries to clear queued movement controls and briefly clamps upward velocity so leg tech/double jump is not wasted by the release input.
  - Kept v0.5 behavior: spidering, latch hold, direct pull, and normal item use.

Notes:
  Starbound's tech update order can vary by context/mod interaction. The jump-release fix uses both mcontroller.clearControls() and a brief upward-velocity clamp; if a leg tech still consumes the jump in your setup, send starbound.log and describe the equipped leg tech.
