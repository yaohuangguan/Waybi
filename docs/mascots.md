# Waybi companions

Waybi's bird artwork remains unchanged. Clover is a soft brown-grey tabby cat
in cartoon style, and Sett is the orange-and-white corgi from the supplied
character artwork. The former Caity display name is now Clover. Serialized
marker preferences remain `kiwi`, `cat`, and `dog`, so existing selections
survive the update.

The built-in image generation tool extracted each character separately with
actual transparency. App settings and the website use these cutouts. The
shared Google/Waybi map renderer adds a soft pink or blue circular base with a
white rim when rasterizing the cached 96 px location puck. No background circle
or text is baked into the source character.

The home search prompt follows the marker selection, greeting the user as
Waybi, Clover, or Sett. Its small motion finishes after 2.4 seconds. System
Reduce Motion disables the animation; other marker styles greet as Waybi.

Final prompt set (built-in tool; no fallback CLI):

- Clover (December 2026 redesign): the standard art is
  `art/characters/clover.png` in the clover-hanzi repository, made by its
  `tool/make_clover_art.py` (sha256 `47b1643f…20a17f2`). It keeps the original
  sitting pose and framing, with a brown-grey coat (#A89680), mid-brown stripes
  (#685A4C, softer #847462 on the forehead), a white forehead blaze, white
  muzzle, chest and paws (#FCF7ED), pink ears and nose, soft pink blush and
  green-hazel eyes (#B2BA62 to #7E9246). No collar, no M marking. Every app
  copies this PNG unchanged; the animated room rig in
  `packages/waybi_friends/lib/src/character_rig.dart` uses the same colours.
- Sett: extract only the right orange-and-white corgi; preserve the standing
  pose, short legs, upright pink-lined ears, curled white-tipped tail, white
  forehead stripe/muzzle/chest/paws, dark green eyes, happy mouth and pink
  tongue, original illustration style and colors. Remove the blue circle,
  background, text, slogan and cat. Center the complete dog on a square
  transparent canvas, with clean alpha edges and no added decorations.

App assets: `apps/mobile/assets/markers/clover.png` and
`apps/mobile/assets/markers/sett.png`. Matching website assets live under
`apps/web/public/brand/` with the same filenames.
