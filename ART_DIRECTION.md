# Bellwrought art direction

The Bellkeeper fights in ruined belfries built around dangerous resonant machinery. Use original asymmetrical silhouettes, weathered copper, carved stone and the contrast of amber flame against slate violet. Keep lighting directional and read gestures, poses and enemy silhouettes before adding surface detail. Use a readable humanist sans for rules text and a restrained serif for names. Reserve copper red for offense, cool jade for skills and warm brass for powers, with text labels carrying the same distinctions.

Native combat takes place in a modeled vault with a perspective camera, layered stone arches, floor inlays and pools of warm and cool light. The Bellkeeper wears a deep teal cloak and an aged brass mask. The Drowned Carillon has a split bronze shell, a glowing seam and a heavy side guard. Gold resonance rings and cool defensive wards carry different combat meanings. The Reduce motion toggle suppresses motion and impact effects while keeping cards, intent and damage information readable.

The reviewed combat demonstration adds weathered bronze and pitted stone, a stained oculus behind the vault, and clearer cloth and armor silhouettes. The Bellkeeper has a pointed hood and a larger clapper. The Carillon's irregular shoulders and offset shield break up its silhouette. Head movement, weight shifts, bracing, and a stagger before the fall distinguish the animation poses. Centered card faces separate energy, type, name, effects, and keywords. Health bars and accent colors support explicit numbers and intent text.

Kilnward uses ember-colored light, furnace troughs and heavy, pipe-backed machinery. Furnace Cantor has an illuminated grate and an organ-pipe silhouette. The Mute Belfry uses hanging chains, cold light and floating slate forms. Hollow Crown is a suspended mantle below a crown of broken spires. Both use the same native event-driven animation and targeting system as the Carillon.

Siphon uses a two-arm cast pose and a violet pull from the player to the caster. The ring contracts as one or two glowing motes travel across the arena. The caption and combat log report the actual Energy drained.

## Asset provenance

`godot/assets/drowned_carillon.png` was generated for Bellwrought using the built-in OpenAI ImageGen tool with no reference assets. The source is an original illustration of the project's walking belfry automaton.

The playable encounter renders original 3D geometry modeled in `stage_models.gd` and `combat_stage.gd`. The concept illustration remains a design reference. The playable materials, rigs, vault, and effects are generated inside Godot and require no external asset packs.

The Kilnward and Mute Belfry characters are original procedural meshes in `campaign_models.gd`. Region fixtures and lighting are native Godot geometry in `combat_stage.gd`.

The Underworks uses emerald light, recessed rails and a brass gear at the far end of the chamber. The Still Engine's forged frame, rotating flywheel and suspended pendulum are original meshes and rig pivots in `endgame_model.gd`. Return Stroke uses the Bellkeeper's ward pose and a reflected resonance effect followed by a hit reaction on the Engine.

The Glasswright wears ivory ceramic armor over a wine-red apron, with a cyan visor and a tong in place of the Bellkeeper's clapper. The original procedural rig is in `glasswright_model.gd`. Its hip crucible glows with stored Heat. Temper produces expanding cyan rings and a caption. A pale cyan border and the tooltip mark affordable Temper effects. Reduced motion keeps the Heat counter and textual feedback visible.

The Mothbinder wears a split gold and plum silk mantle, a silver antennaed mask and a ritual spindle. The original shadow-casting rig in `mothbinder_model.gd` has a mantle pivot for idle motion. A low sweeping attack and folded defensive pose carry its narrow silhouette through the fight. Amber threads contract around the model on Follow, and green impact captions identify Poison damage. The Follow HUD and event log remain readable with reduced motion.

The Starreader wears indigo layered robes with constellation stitching and carries a brass armillary over one shoulder. The original mesh and pivot assembly is in `starreader_model.gd`. The armillary turns and brightens with pending Omens. Lavender rings draw inward when an Omen is set and open outward when it releases. The Omen list, intent and combat log carry the same timing information with reduced motion.

The Shrouded Duet adds a weaving loft to the Mute Belfry. Two staggered banks of hanging cords catch mint light against the cold vault and amber torches. The Knellbearer wears a faceted slate harness and carries a lit bronze clapper. The floating Veilwright wears split veils and an open silver thread frame. Both are original shadow-casting meshes and pivots in `duet_models.gd`. Thread Ward travels from caster to recipient along three mint strands, ending in a braced pose and a Block caption. The intent and combat log identify the recipient with reduced motion enabled.

The Sluiceheart is an original walking floodgate, with a blue reservoir behind a bronze grille, an offset gate leaf and a pressure ram. Its procedural meshes and pivots are in `sluiceheart_model.gd`. The sluice chamber layers side channels and a rear gate against the stone vault. Backpressure accelerates the model's valve, brightens the reservoir and sends a wave across the stage on impact. The forecast and combat log carry the timing and damage information with reduced motion enabled.

The Kiln Matron wears a flared porcelain mantle over an open kiln frame. Ivory and oxblood panels, a high fan, a glazing needle and a pale mask distinguish her from the Furnace Cantor. `kiln_matron_model.gd` contains the original shadow-casting model, shoulder pivots and three removable Glaze plates. Refire reveals the plates in warm rings. A plate vanishes on its hit and scatters a burst of ceramic-colored fragments. The glazing chamber uses a recessed brick kiln, fired vessels, ember light and the original layered vault.

> Create one isolated, full-body original boss sprite for Bellwrought, a hand-painted dark fantasy Windows deckbuilder set inside abandoned belfries. The Drowned Carillon is a squat, asymmetrical walking belfry automaton assembled from weathered copper, heavy slate stone feet and cracked cast bronze. A bell-mouth rib cage lit with amber kiln light is braced by a single broad crescent guard on one shoulder; the opposite arm is a thin hinged clapper. Three-quarter pose facing left, centered with room around silhouette, no cropping. Bold coherent silhouette readable at 180 pixels tall, restrained copper patina and deep slate violet shadows, warm amber edge light, painterly shapes and tactile textures. Transparent alpha background, isolated subject, no floor, no lettering, no symbols, no interface, no reference to any existing IP.
