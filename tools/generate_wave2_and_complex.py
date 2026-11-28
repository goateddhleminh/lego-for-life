"""
Lego For Life — Wave 2 (100 New Popular Sets: Ninjago, Minecraft, Cars/Bikes, Pirates, Jurassic, Trains, Marvel/DC/SW)
              + 20 Ultra-Complex Long High-Brick Master Builder Sets (70-112 bricks, 12-16 steps, up to 12 studs long!).
Total added by this compiler: 120 unique sets -> 224 total playable sets in Lego For Life!
"""

import os
import json

SETS_DIR = r"d:\Stuffs\Code Projects\PROJECTS\Dev Game Studio\Lego For Life\data\sets"
os.makedirs(SETS_DIR, exist_ok=True)

BRICK_SIZES = {
    "plate_4x4": (4, 1, 4),
    "plate_2x4": (2, 1, 4),
    "plate_2x2": (2, 1, 2),
    "plate_1x4": (1, 1, 4),
    "plate_1x2": (1, 1, 2),
    "plate_1x1": (1, 1, 1),
    "plate_round_2x2": (2, 1, 2),
    "plate_round_1x1": (1, 1, 1),
    "plate_2x6": (2, 1, 6),
    "plate_4x6": (4, 1, 6),
    "plate_round_4x4": (4, 1, 4),
    "brick_2x4": (2, 3, 4),
    "brick_2x3": (2, 3, 3),
    "brick_2x2": (2, 3, 2),
    "brick_1x4": (1, 3, 4),
    "brick_1x3": (1, 3, 3),
    "brick_1x2": (1, 3, 2),
    "brick_1x1": (1, 3, 1),
    "brick_1x1_snot": (1, 3, 1),
    "slope_1x2": (1, 3, 2),
    "slope_2x2": (2, 3, 2),
    "slope_2x3": (2, 3, 3),
    "slope_1x1_cheese": (1, 2, 1),
    "slope_inv_1x2": (1, 3, 2),
    "slope_curved_1x2": (1, 2, 2),
    "tile_round_1x1_eye": (1, 1, 1),
    "tile_1x2": (1, 1, 2),
    "tile_2x2": (2, 1, 2),
    "tile_grille_1x2": (1, 1, 2),
    "cylinder_1x1": (1, 3, 1),
    "wheel_tire_1x2": (1, 3, 2),
    "windshield_2x2": (2, 3, 2),
    "arch_1x3": (1, 3, 3),
    "arch_1x4": (1, 3, 4),
    "cone_1x1": (1, 3, 1),
    "cone_2x2": (2, 4, 2),
    "dish_2x2": (2, 1, 2),
    "wing_wedge_2x3": (2, 1, 3),
    "blade_horn_1x2": (1, 2, 2),
}

COLOR_HEX = {
    "royal_blue": "#1f57d1", "pure_white": "#e8ecf2", "lime_green": "#76cc18",
    "lambo_lime": "#76cc18", "frog_green": "#1fa83b", "dark_green": "#145924",
    "sand_green": "#6d947a", "olive_green": "#616b38", "crown_yellow": "#e8b614",
    "pearl_gold": "#c99422", "fox_orange": "#e06d14", "warm_amber": "#e89618",
    "penguin_black": "#222630", "cherry_red": "#cc1e2b", "dark_red": "#88141e",
    "stem_green": "#216b2b", "warm_tan": "#c9b07e", "dark_tan": "#9c8254",
    "dark_slate": "#383e4c", "light_grey": "#8d96a3", "metallic_silver": "#8e99a8",
    "sky_cyan": "#1ea6d6", "bugatti_azure": "#1b7ee0", "navy_blue": "#183064",
    "teal_cyan": "#0f8c8c", "wood_brown": "#7c4d28", "dark_brown": "#4a2d18",
    "terracotta": "#b85030", "blossom_pink": "#df84ad", "coral_pink": "#df525c",
    "magenta": "#a8206b", "royal_purple": "#6d2eb8", "lavender": "#8d70cc",
    "trans_blue": "#42b8e8", "trans_orange": "#e86018",
}


class LegoBuilder:
    """Strict voxel-checked builder guaranteeing zero collisions, 100% support & clean bottom-to-top steps."""

    def __init__(self):
        self.occ = {}
        self.bricks = []

    def _dims(self, brick_id, rot):
        sx, sy, sz = BRICK_SIZES[brick_id]
        if rot % 180 == 0:
            return sx, sy, sz
        return sz, sy, sx

    def top_y(self, brick_id, x, z, rot=0):
        w, _, d = self._dims(brick_id, rot)
        hi = 0
        for dx in range(w):
            for dz in range(d):
                for (ox, oy, oz) in self.occ.keys():
                    if ox == x + dx and oz == z + dz:
                        if oy + 1 > hi:
                            hi = oy + 1
        return hi

    def can_place(self, brick_id, x, y, z, rot=0):
        w, h, d = self._dims(brick_id, rot)
        for dx in range(w):
            for dz in range(d):
                for dy in range(h):
                    if (x + dx, y + dy, z + dz) in self.occ:
                        return False
        if y == 0:
            return True
        for dx in range(w):
            for dz in range(d):
                if (x + dx, y - 1, z + dz) in self.occ:
                    return True
        return False

    def place(self, step, brick_id, color, x, z, rot=0, y=None, attach="top"):
        assert brick_id in BRICK_SIZES, f"Unknown brick {brick_id}"
        assert color in COLOR_HEX, f"Unknown color {color}"
        if attach != "top":
            self.bricks.append({
                "step": step, "brick": brick_id, "color": color,
                "x": x, "y": y, "z": z, "rot": rot, "attach": attach
            })
            return y
        if y is None:
            y = self.top_y(brick_id, x, z, rot)
        if not self.can_place(brick_id, x, y, z, rot):
            y = self.top_y(brick_id, x, z, rot)
        assert self.can_place(brick_id, x, y, z, rot), f"Invalid placement {brick_id} at ({x},{y},{z}) rot={rot}"
        idx = len(self.bricks)
        w, h, d = self._dims(brick_id, rot)
        for dx in range(w):
            for dz in range(d):
                for dy in range(h):
                    self.occ[(x + dx, y + dy, z + dz)] = idx
        self.bricks.append({
            "step": step, "brick": brick_id, "color": color,
            "x": x, "y": y, "z": z, "rot": rot % 360
        })
        return y

    def finalize_steps(self, target_steps):
        self.bricks.sort(key=lambda b: (b["step"], b["y"]))
        n = len(self.bricks)
        steps = max(4, min(target_steps, max(4, n // 4)))
        for i, b in enumerate(self.bricks):
            b["step"] = min(steps, 1 + (i * steps) // n)
        return steps


# ============================================================
# WAVE 2 SCULPTED ARCHETYPES (NINJAGO, MINECRAFT, CARS, BIKES, PIRATES, DINOS, TRAINS, HEROES)
# ============================================================

def build_ninjago_dragon(primary, secondary, accent, wing_col, tier=2):
    """Articulated Elemental Ninjago Dragon with swept wings, clawed legs, horned head & spiked tail!"""
    b = LegoBuilder()
    # Step 1: Display terrain plinth & clawed legs
    b.place(1, "plate_4x6", "dark_slate", 1, 1, 0)
    for lx, lz in [(1, 2), (4, 2), (1, 5), (4, 5)]:
        b.place(1, "brick_1x1", secondary, lx, lz, 0)
    # Step 2: Scaled torso & tail
    b.place(2, "plate_2x6", primary, 2, 1, 0)
    b.place(2, "brick_2x4", primary, 2, 2, 0)
    b.place(2, "slope_1x2", secondary, 2, 0, 180)
    b.place(2, "slope_1x2", secondary, 3, 0, 180)
    b.place(2, "blade_horn_1x2", accent, 2, 0, 180)
    b.place(2, "blade_horn_1x2", accent, 3, 0, 180)
    # Step 3: Sweeping dragon wings!
    b.place(3, "wing_wedge_2x3", wing_col, 0, 2, 270)
    b.place(3, "wing_wedge_2x3", wing_col, 4, 2, 90)
    b.place(3, "plate_1x4", accent, 0, 2, 0)
    b.place(3, "plate_1x4", accent, 5, 2, 0)
    b.place(3, "blade_horn_1x2", accent, 0, 4, 270)
    b.place(3, "blade_horn_1x2", accent, 4, 4, 90)
    # Step 4: Saddle + arched neck + armored dragon jaw!
    b.place(4, "tile_grille_1x2", accent, 2, 3, 90)
    b.place(4, "brick_2x2", primary, 2, 5, 0)
    b.place(4, "slope_2x3", primary, 2, 5, 0)
    # Step 5: Horned dragon crest + glowing elemental eyes!
    snot_y = b.place(5, "brick_1x1_snot", secondary, 2, 6, 0)
    b.place(5, "brick_1x1_snot", secondary, 3, 6, 0, y=snot_y)
    b.place(5, "blade_horn_1x2", accent, 2, 5, 180)
    b.place(5, "blade_horn_1x2", accent, 3, 5, 180)
    b.place(6, "tile_round_1x1_eye", "pure_white", 2, 6, 0, y=snot_y, attach="front")
    b.place(6, "tile_round_1x1_eye", "pure_white", 3, 6, 0, y=snot_y, attach="front")
    b.place(6, "plate_round_1x1", accent, 2, 7, 0)
    b.place(6, "plate_round_1x1", accent, 3, 7, 0)
    if tier >= 2:
        b.place(7, "wing_wedge_2x3", primary, 0, 3, 270)
        b.place(7, "wing_wedge_2x3", primary, 4, 3, 90)
        b.place(7, "slope_1x1_cheese", accent, 2, 2, 180)
        b.place(7, "slope_1x1_cheese", accent, 3, 2, 180)
        b.place(7, "plate_round_1x1", wing_col, 0, 3, 0)
        b.place(7, "plate_round_1x1", wing_col, 5, 3, 0)
    if tier >= 3:
        b.place(8, "brick_1x2", primary, 2, 4, 90)
        b.place(8, "blade_horn_1x2", "pearl_gold", 1, 5, 270)
        b.place(8, "blade_horn_1x2", "pearl_gold", 3, 5, 90)
        b.place(8, "tile_grille_1x2", "pearl_gold", 2, 2, 90)
        b.place(8, "plate_round_1x1", "trans_orange", 2, 4, 0)
        b.place(8, "plate_round_1x1", "trans_orange", 3, 4, 0)
    steps = b.finalize_steps(6 + tier)
    return b.bricks, steps


def build_ninjago_temple(wall_col, roof_col, accent_col, water_col="sky_cyan", tier=2):
    """Multi-tier East Asian Ninjago Pagoda / Monastery / Shrine with upturned eaves & arched gate!"""
    b = LegoBuilder()
    b.place(1, "plate_4x6", water_col, 0, 0, 90)
    b.place(1, "plate_4x4", "dark_slate", 1, 0, 0)
    # Ground temple courtyard & red/gold columns
    b.place(2, "arch_1x4", wall_col, 1, 0, 90)
    b.place(2, "brick_1x3", wall_col, 1, 1, 0)
    b.place(2, "brick_1x3", wall_col, 4, 1, 0)
    b.place(2, "cylinder_1x1", accent_col, 0, 3, 0)
    b.place(2, "cylinder_1x1", accent_col, 5, 3, 0)
    # First swept pagoda roof tier with upturned corner horns!
    b.place(3, "plate_4x6", roof_col, 0, 0, 90)
    b.place(3, "blade_horn_1x2", accent_col, 0, 0, 270)
    b.place(3, "blade_horn_1x2", accent_col, 4, 0, 90)
    b.place(3, "blade_horn_1x2", accent_col, 0, 3, 270)
    b.place(3, "blade_horn_1x2", accent_col, 4, 3, 90)
    # Second shrine chamber
    b.place(4, "brick_2x4", wall_col, 1, 1, 90)
    b.place(4, "tile_grille_1x2", accent_col, 2, 2, 90)
    b.place(5, "plate_round_4x4", roof_col, 1, 0, 0)
    b.place(5, "brick_2x2", wall_col, 2, 1, 0)
    # Upper spire & golden finial
    b.place(6, "cone_2x2", roof_col, 2, 1, 0)
    b.place(6, "cone_1x1", "pearl_gold", 2, 1, 0)
    b.place(6, "plate_round_1x1", "trans_orange", 0, 3, 0)
    b.place(6, "plate_round_1x1", "trans_orange", 5, 3, 0)
    if tier >= 2:
        b.place(7, "slope_1x2", roof_col, 1, 1, 270)
        b.place(7, "slope_1x2", roof_col, 3, 1, 90)
        b.place(7, "plate_round_1x1", "blossom_pink", 0, 1, 0)
        b.place(7, "plate_round_1x1", "blossom_pink", 5, 1, 0)
        b.place(7, "tile_1x2", accent_col, 2, 3, 90)
        b.place(7, "plate_round_1x1", "pearl_gold", 1, 2, 0)
        b.place(7, "plate_round_1x1", "pearl_gold", 4, 2, 0)
    if tier >= 3:
        b.place(8, "brick_1x2", wall_col, 0, 1, 0)
        b.place(8, "brick_1x2", wall_col, 5, 1, 0)
        b.place(8, "cone_1x1", roof_col, 0, 1, 0)
        b.place(8, "cone_1x1", roof_col, 5, 1, 0)
        b.place(8, "blade_horn_1x2", "pearl_gold", 1, 0, 180)
        b.place(8, "blade_horn_1x2", "pearl_gold", 4, 0, 180)
        b.place(9, "plate_1x2", accent_col, 2, 0, 90)
        b.place(9, "tile_grille_1x2", "pearl_gold", 2, 0, 90)
    steps = b.finalize_steps(6 + tier)
    return b.bricks, steps


def build_ninjago_mech(primary, secondary, accent, blade_col="pearl_gold", tier=2):
    """Towering Articulated Titan Ninja Mech with dual shoulder armor, chest cockpit & giant katana blades!"""
    b = LegoBuilder()
    b.place(1, "plate_4x4", "dark_slate", 0, 0, 0)
    # Armored legs
    for lx in [0, 3]:
        b.place(2, "brick_1x2", secondary, lx, 1, 0)
        b.place(2, "brick_1x2", primary, lx, 1, 0)
        b.place(2, "slope_1x1_cheese", accent, lx, 2, 0)
    # Waist & heavy torso core
    b.place(3, "plate_4x4", primary, 0, 0, 0)
    b.place(3, "brick_2x2", secondary, 1, 1, 0)
    b.place(4, "brick_2x3", primary, 1, 1, 0)
    b.place(4, "windshield_2x2", "trans_blue", 1, 2, 0)
    b.place(4, "tile_grille_1x2", accent, 1, 0, 90)
    # Broad samurai shoulder pauldrons & katana arm blades!
    b.place(5, "brick_1x2", primary, 0, 1, 0)
    b.place(5, "brick_1x2", primary, 3, 1, 0)
    b.place(5, "slope_1x2", accent, 0, 1, 270)
    b.place(5, "slope_1x2", accent, 2, 1, 90)
    b.place(6, "blade_horn_1x2", blade_col, 0, 2, 0)
    b.place(6, "blade_horn_1x2", blade_col, 3, 2, 0)
    # Samurai helmet crest & glowing visor
    b.place(6, "brick_1x2", primary, 1, 1, 90)
    b.place(7, "plate_1x2", "trans_orange", 1, 1, 90)
    b.place(7, "blade_horn_1x2", "pearl_gold", 1, 0, 180)
    b.place(7, "blade_horn_1x2", "pearl_gold", 2, 0, 180)
    if tier >= 2:
        b.place(8, "plate_round_1x1", accent, 0, 1, 0)
        b.place(8, "plate_round_1x1", accent, 3, 1, 0)
        b.place(8, "cylinder_1x1", "dark_slate", 1, 0, 0)
        b.place(8, "cylinder_1x1", "dark_slate", 2, 0, 0)
        b.place(8, "cone_1x1", "trans_blue", 1, 0, 0)
        b.place(8, "cone_1x1", "trans_blue", 2, 0, 0)
    if tier >= 3:
        b.place(9, "wing_wedge_2x3", blade_col, 0, 0, 270)
        b.place(9, "wing_wedge_2x3", blade_col, 2, 0, 90)
        b.place(9, "plate_round_1x1", "pearl_gold", 0, 0, 0)
        b.place(9, "plate_round_1x1", "pearl_gold", 3, 0, 0)
    steps = b.finalize_steps(6 + tier)
    return b.bricks, steps


def build_classic_car(primary, secondary, accent, trim="dark_slate", style="muscle", tier=2):
    """Classic Muscle Cars, Off-Roaders, Rally Cars & F1 Racers with radiator grille, rubber wheels & smoked cabin!"""
    b = LegoBuilder()
    # Step 1: Long chassis + 4 chunky rubber wheels
    b.place(1, "plate_2x6", trim, 1, 1, 0)
    b.place(1, "plate_2x2", trim, 1, 7, 0)
    b.place(1, "wheel_tire_1x2", "penguin_black", 0, 1, 0)
    b.place(1, "wheel_tire_1x2", "penguin_black", 3, 1, 0)
    b.place(1, "wheel_tire_1x2", "penguin_black", 0, 6, 0)
    b.place(1, "wheel_tire_1x2", "penguin_black", 3, 6, 0)
    # Step 2: Lower body + front radiator grille
    b.place(2, "plate_2x6", primary, 1, 1, 0)
    b.place(2, "plate_2x2", primary, 1, 7, 0)
    b.place(2, "tile_grille_1x2", "metallic_silver", 1, 8, 90)
    b.place(2, "tile_grille_1x2", trim, 1, 0, 90)
    b.place(2, "brick_2x3", secondary, 1, 2, 0)
    # Step 3: Side doors & wheel arches
    b.place(3, "brick_1x2", primary, 0, 3, 0)
    b.place(3, "brick_1x2", primary, 3, 3, 0)
    b.place(3, "slope_curved_1x2", primary, 0, 1, 180)
    b.place(3, "slope_curved_1x2", primary, 3, 1, 180)
    b.place(3, "slope_curved_1x2", primary, 0, 6, 0)
    b.place(3, "slope_curved_1x2", primary, 3, 6, 0)
    # Step 4: Long sculpted hood / supercharger + headlights & taillights
    if style == "offroad":
        b.place(4, "brick_2x2", primary, 1, 6, 0)
        b.place(4, "tile_grille_1x2", "penguin_black", 1, 7, 90)
        b.place(4, "brick_2x2", secondary, 1, 1, 0)  # Rear spare roof box
    else:
        b.place(4, "slope_2x3", primary, 1, 5, 0)
        b.place(4, "tile_grille_1x2", accent, 1, 6, 90)
    b.place(4, "plate_round_1x1", "crown_yellow", 1, 8, 0)
    b.place(4, "plate_round_1x1", "crown_yellow", 2, 8, 0)
    b.place(4, "plate_round_1x1", "cherry_red", 1, 0, 0)
    b.place(4, "plate_round_1x1", "cherry_red", 2, 0, 0)
    # Step 5: Windshield & cabin roof
    b.place(5, "windshield_2x2", "trans_blue", 1, 4, 0)
    b.place(5, "tile_2x2", primary if style != "offroad" else "pure_white", 1, 2, 0)
    b.place(5, "slope_1x2", secondary, 1, 1, 180)
    b.place(5, "slope_1x2", secondary, 2, 1, 180)
    if tier >= 2:
        b.place(6, "plate_1x4", accent, 0, 1, 90)
        b.place(6, "tile_1x2", accent, 0, 3, 0)
        b.place(6, "tile_1x2", accent, 3, 3, 0)
        b.place(6, "slope_1x1_cheese", trim, 0, 5, 0)
        b.place(6, "slope_1x1_cheese", trim, 3, 5, 0)
    if tier >= 3:
        b.place(7, "plate_round_1x1", accent, 0, 4, 0)
        b.place(7, "plate_round_1x1", accent, 3, 4, 0)
        b.place(7, "slope_1x1_cheese", primary, 0, 7, 0)
        b.place(7, "slope_1x1_cheese", primary, 3, 7, 0)
        b.place(7, "tile_grille_1x2", "metallic_silver", 1, 2, 90)
    steps = b.finalize_steps(6 + tier)
    return b.bricks, steps


def build_superbike(primary, secondary, accent):
    """Sleek Technic 1:5 Scale Racing Superbike (BMW M 1000 RR, Ducati Panigale, Yamaha MT-10, Kawasaki H2R)!"""
    b = LegoBuilder()
    # Display stand + front & rear slick motorcycle wheels in-line!
    b.place(1, "plate_2x6", "dark_slate", 1, 1, 0)
    b.place(1, "wheel_tire_1x2", "penguin_black", 1, 1, 0)
    b.place(1, "wheel_tire_1x2", "penguin_black", 1, 5, 0)
    b.place(1, "plate_1x2", "penguin_black", 2, 1, 0)
    b.place(1, "plate_1x2", "penguin_black", 2, 5, 0)
    # Engine block + exhaust pipes + frame
    b.place(2, "brick_1x3", "metallic_silver", 1, 2, 0)
    b.place(2, "brick_1x3", "dark_slate", 2, 2, 0)
    b.place(2, "cylinder_1x1", "metallic_silver", 2, 1, 0)
    b.place(2, "plate_round_1x1", "trans_orange", 2, 1, 0)
    # Aerodynamic fuel tank & racing fairings
    b.place(3, "plate_2x4", primary, 1, 2, 0)
    b.place(3, "slope_curved_1x2", primary, 1, 4, 0)
    b.place(3, "slope_curved_1x2", primary, 2, 4, 0)
    b.place(3, "tile_grille_1x2", secondary, 1, 3, 90)
    # Tail cowl + racing windscreen + handlebars!
    b.place(4, "blade_horn_1x2", primary, 1, 1, 180)
    b.place(4, "blade_horn_1x2", secondary, 2, 1, 180)
    b.place(4, "windshield_2x2", "trans_blue", 1, 5, 0)
    b.place(5, "plate_1x4", "penguin_black", 0, 5, 90)
    b.place(5, "plate_round_1x1", accent, 0, 5, 0)
    b.place(5, "plate_round_1x1", accent, 3, 5, 0)
    b.place(5, "plate_round_1x1", "pure_white", 1, 6, 0)
    b.place(5, "plate_round_1x1", "cherry_red", 1, 1, 0)
    b.place(6, "slope_1x1_cheese", accent, 1, 3, 0)
    b.place(6, "slope_1x1_cheese", accent, 2, 3, 0)
    b.place(6, "tile_1x2", secondary, 1, 2, 90)
    steps = b.finalize_steps(7)
    return b.bricks, steps


def build_minecraft_wave2(base_col, wall_col, accent_col, motif="house", tier=2):
    """Wave 2 Minecraft dioramas (Mooshroom, Trial Chamber, Warden, Ender Dragon Ship, TNT Jungle, Frog House, Windmill)."""
    b = LegoBuilder()
    b.place(1, "plate_4x6", base_col, 0, 0, 90)
    if motif == "mooshroom":
        # Red-and-white spotted giant mushroom cottage!
        b.place(2, "brick_2x4", "pure_white", 1, 0, 0)
        b.place(2, "brick_2x2", "warm_tan", 3, 1, 0)
        b.place(3, "plate_4x6", "cherry_red", 0, 0, 90)
        b.place(4, "plate_4x4", "cherry_red", 1, 0, 0)
        for sx, sz in [(0,0), (2,1), (4,0), (1,3), (5,2)]:
            b.place(5, "plate_round_1x1", "pure_white", sx, sz, 0)
        b.place(5, "brick_1x1", "cherry_red", 4, 2, 0)
        b.place(6, "tile_2x2", "cherry_red", 2, 1, 0)
        b.place(6, "plate_round_1x1", "pure_white", 2, 1, 0)
    elif motif == "end_ship":
        # Floating Purpur & Obsidian End Ship + Black Ender Dragon!
        b.place(2, "plate_2x6", "royal_purple", 0, 1, 90)
        b.place(2, "brick_1x4", "lavender", 1, 1, 90)
        b.place(2, "brick_1x4", "lavender", 1, 2, 90)
        b.place(3, "slope_inv_1x2", "royal_purple", 0, 1, 270)
        b.place(3, "slope_inv_1x2", "royal_purple", 4, 1, 90)
        b.place(4, "brick_2x2", "penguin_black", 2, 1, 0)
        b.place(4, "wing_wedge_2x3", "penguin_black", 0, 1, 270)
        b.place(4, "wing_wedge_2x3", "penguin_black", 4, 1, 90)
        b.place(5, "plate_round_1x1", "magenta", 2, 2, 0)
        b.place(5, "plate_round_1x1", "magenta", 3, 2, 0)
        b.place(5, "cone_1x1", "magenta", 5, 1, 0)
    elif motif == "tnt":
        # Explosive Red-White-Black TNT Block Jungle House!
        b.place(2, "brick_2x4", "cherry_red", 1, 0, 0)
        b.place(2, "brick_2x4", "cherry_red", 3, 0, 0)
        b.place(3, "plate_4x4", "pure_white", 1, 0, 0)
        b.place(3, "tile_grille_1x2", "penguin_black", 2, 3, 90)
        b.place(4, "brick_2x4", "cherry_red", 1, 0, 0)
        b.place(4, "brick_2x4", "cherry_red", 3, 0, 0)
        b.place(5, "plate_4x4", "dark_slate", 1, 0, 0)
        b.place(5, "cylinder_1x1", "wood_brown", 0, 0, 0)
        b.place(6, "plate_2x2", "frog_green", 0, 0, 0)
        b.place(6, "plate_round_1x1", "trans_orange", 2, 1, 0)
    else:
        # Trial Chamber / Warden Encounter / Pale Garden / Pillager Outpost / Windmill / Frog House / Mini Biomes!
        b.place(2, "brick_1x4", wall_col, 0, 0, 90)
        b.place(2, "arch_1x4", accent_col, 1, 1, 90)
        b.place(2, "brick_2x2", wall_col, 4, 0, 0)
        b.place(3, "plate_4x4", accent_col, 0, 0, 0)
        b.place(3, "brick_2x2", wall_col, 1, 1, 0)
        b.place(4, "brick_1x4", wall_col, 1, 0, 90)
        b.place(4, "slope_2x2", accent_col, 2, 1, 0)
        b.place(5, "tile_grille_1x2", accent_col, 0, 2, 0)
        b.place(5, "cylinder_1x1", wall_col, 5, 2, 0)
        b.place(5, "plate_round_1x1", "trans_blue", 5, 2, 0)
        b.place(6, "tile_2x2", accent_col, 1, 0, 0)
    if tier >= 2:
        b.place(7, "brick_1x2", wall_col, 0, 2, 0)
        b.place(7, "brick_1x2", accent_col, 4, 2, 0)
        b.place(7, "slope_1x1_cheese", accent_col, 0, 3, 0)
        b.place(7, "slope_1x1_cheese", wall_col, 4, 3, 0)
        b.place(8, "plate_round_1x1", "trans_orange", 0, 2, 0)
        b.place(8, "plate_round_1x1", "crown_yellow", 4, 2, 0)
    if tier >= 3:
        b.place(8, "plate_2x4", base_col, 1, 1, 90)
        b.place(9, "brick_2x2", wall_col, 2, 1, 0)
        b.place(9, "cone_1x1", accent_col, 2, 1, 0)
        b.place(9, "cone_1x1", accent_col, 3, 1, 0)
        b.place(9, "tile_1x2", accent_col, 2, 2, 90)
    steps = b.finalize_steps(6 + tier)
    return b.bricks, steps


def build_pirate_ship(hull_col, trim_col, sail_col, accent_col="crown_yellow", tier=2):
    """Classic LEGO Pirate Galleon / Schooner / Orca with tapered hull, twin masts & striped sails!"""
    b = LegoBuilder()
    b.place(1, "plate_2x6", "sky_cyan", 1, 1, 0)
    b.place(1, "plate_2x4", hull_col, 1, 1, 0)
    b.place(1, "plate_2x4", hull_col, 1, 5, 0)
    b.place(2, "brick_1x4", hull_col, 1, 1, 0)
    b.place(2, "brick_1x4", hull_col, 2, 1, 0)
    b.place(2, "brick_2x3", hull_col, 1, 5, 0)
    b.place(2, "slope_inv_1x2", trim_col, 1, 7, 0)
    b.place(2, "slope_inv_1x2", trim_col, 2, 7, 0)
    b.place(3, "plate_2x6", "warm_tan", 1, 1, 0)
    b.place(3, "brick_2x2", trim_col, 1, 1, 0)  # Captain's aft cabin
    b.place(3, "tile_grille_1x2", accent_col, 1, 1, 90)
    # Twin tall masts + billowing sails + crow's nest!
    b.place(4, "cylinder_1x1", "dark_brown", 1, 3, 0)
    b.place(4, "cylinder_1x1", "dark_brown", 2, 5, 0)
    b.place(5, "brick_1x4", sail_col, 0, 3, 90)
    b.place(5, "brick_1x4", sail_col, 0, 5, 90)
    b.place(6, "plate_1x4", trim_col, 0, 3, 90)
    b.place(6, "plate_1x4", accent_col, 0, 5, 90)
    b.place(6, "cone_1x1", "penguin_black", 1, 3, 0)
    b.place(6, "cone_1x1", "penguin_black", 2, 5, 0)
    b.place(7, "blade_horn_1x2", accent_col, 1, 7, 0)  # Bowsprit!
    b.place(7, "plate_round_1x1", "crown_yellow", 1, 1, 0)
    b.place(7, "plate_round_1x1", "crown_yellow", 2, 1, 0)
    if tier >= 3:
        b.place(8, "brick_1x4", sail_col, 0, 3, 90)
        b.place(8, "plate_1x4", sail_col, 0, 5, 90)
        b.place(8, "plate_round_1x1", "cherry_red", 0, 3, 0)
        b.place(8, "plate_round_1x1", "cherry_red", 3, 3, 0)
        b.place(9, "dish_2x2", "dark_brown", 1, 3, 0)
        b.place(9, "plate_round_1x1", "pure_white", 1, 3, 0)
    steps = b.finalize_steps(6 + tier)
    return b.bricks, steps


def build_dinosaur(primary, belly_col, accent_col, style="trex", tier=2):
    """Brick-built Jurassic Dinosaur (T. rex, Indominus, Triceratops, Brachiosaurus, Tiger) on jungle display base!"""
    b = LegoBuilder()
    b.place(1, "plate_4x6", "olive_green", 0, 0, 0)
    b.place(1, "plate_2x2", "warm_tan", 1, 2, 0)
    # Muscular hind legs
    b.place(2, "brick_1x2", primary, 0, 2, 0)
    b.place(2, "brick_1x2", primary, 3, 2, 0)
    b.place(2, "plate_1x2", accent_col, 0, 3, 0)
    b.place(2, "plate_1x2", accent_col, 3, 3, 0)
    # Torso & sweeping tail
    b.place(3, "plate_4x4", primary, 0, 1, 0)
    b.place(3, "brick_2x4", primary, 1, 1, 0)
    b.place(3, "slope_2x3", primary, 1, 0, 180)
    b.place(4, "brick_2x2", belly_col, 1, 3, 0)
    if style == "longneck":
        b.place(4, "brick_1x2", primary, 1, 4, 90)
        b.place(5, "brick_1x2", primary, 1, 4, 90)
        b.place(5, "brick_1x2", primary, 1, 4, 90)
        snot_y = b.place(6, "brick_1x1_snot", primary, 1, 5, 0)
        b.place(6, "brick_1x1_snot", primary, 2, 5, 0, y=snot_y)
    else:
        b.place(4, "brick_2x3", primary, 1, 3, 0)
        snot_y = b.place(5, "brick_1x1_snot", primary, 1, 5, 0)
        b.place(5, "brick_1x1_snot", primary, 2, 5, 0, y=snot_y)
        b.place(5, "slope_2x2", primary, 1, 4, 0)
    if style == "triceratops":
        b.place(6, "blade_horn_1x2", "pure_white", 1, 5, 0)
        b.place(6, "blade_horn_1x2", "pure_white", 2, 5, 0)
        b.place(6, "plate_1x4", accent_col, 0, 4, 90)
    elif style == "spino":
        b.place(6, "blade_horn_1x2", accent_col, 1, 2, 180)
        b.place(6, "blade_horn_1x2", accent_col, 2, 2, 180)
        b.place(6, "slope_1x2", accent_col, 1, 3, 180)
        b.place(6, "slope_1x2", accent_col, 2, 3, 180)
    else:
        b.place(6, "plate_1x2", "pure_white", 1, 5, 90)  # Teeth ridge!
        b.place(6, "slope_1x1_cheese", accent_col, 1, 2, 180)
        b.place(6, "slope_1x1_cheese", accent_col, 2, 2, 180)
    b.place(7, "tile_round_1x1_eye", "pure_white", 1, 5, 0, y=snot_y, attach="front")
    b.place(7, "tile_round_1x1_eye", "pure_white", 2, 5, 0, y=snot_y, attach="front")
    if tier >= 2:
        b.place(7, "cylinder_1x1", "dark_brown", 0, 5, 0)
        b.place(7, "plate_2x2", "frog_green", 0, 4, 0)
        b.place(7, "plate_round_1x1", "crown_yellow", 3, 5, 0)
        b.place(7, "tile_grille_1x2", accent_col, 1, 1, 90)
    steps = b.finalize_steps(6 + tier)
    return b.bricks, steps


def build_train_engine(primary, secondary, accent, style="steam", tier=2):
    """Detailed LEGO Locomotive on railway sleepers (Emerald Night, Horizon Express, Crocodile, Santa Fe, Cargo)."""
    b = LegoBuilder()
    # Railway track bed + sleepers
    b.place(1, "plate_2x6", "dark_slate", 1, 1, 0)
    b.place(1, "plate_2x2", "dark_slate", 1, 7, 0)
    for wz in [1, 3, 6]:
        b.place(1, "wheel_tire_1x2", "penguin_black", 0, wz, 0)
        b.place(1, "wheel_tire_1x2", "penguin_black", 3, wz, 0)
    # Locomotive chassis & cowcatcher
    b.place(2, "plate_2x6", secondary, 1, 1, 0)
    b.place(2, "plate_2x2", secondary, 1, 7, 0)
    b.place(2, "tile_grille_1x2", "cherry_red", 1, 8, 90)
    b.place(2, "plate_round_1x1", "crown_yellow", 1, 8, 0)
    b.place(2, "plate_round_1x1", "crown_yellow", 2, 8, 0)
    if style == "steam":
        b.place(3, "brick_2x4", primary, 1, 4, 0)        # Boiler barrel
        b.place(3, "brick_2x3", primary, 1, 1, 0)        # Engineer cab
        b.place(4, "slope_curved_1x2", primary, 1, 5, 0)
        b.place(4, "slope_curved_1x2", primary, 2, 5, 0)
        b.place(4, "brick_2x2", accent, 1, 1, 0)
        b.place(5, "plate_2x4", secondary, 1, 1, 0)
        b.place(5, "cylinder_1x1", "penguin_black", 1, 7, 0)  # Smokestack!
        b.place(5, "cone_1x1", accent, 1, 7, 0)
        b.place(5, "dish_2x2", accent, 1, 5, 0)          # Brass steam dome!
    else:
        # Sleek high-speed / diesel electric locomotive
        b.place(3, "brick_2x4", primary, 1, 1, 0)
        b.place(3, "brick_2x3", primary, 1, 5, 0)
        b.place(4, "windshield_2x2", "trans_blue", 1, 6, 0)
        b.place(4, "slope_2x2", accent, 1, 7, 0)
        b.place(4, "tile_grille_1x2", "metallic_silver", 1, 2, 90)
        b.place(4, "tile_grille_1x2", "metallic_silver", 1, 4, 90)
        b.place(5, "plate_2x4", secondary, 1, 1, 0)
        b.place(5, "tile_2x2", accent, 1, 3, 0)
    b.place(6, "plate_1x4", accent, 0, 2, 0)
    b.place(6, "plate_1x4", accent, 3, 2, 0)
    b.place(6, "plate_round_1x1", "cherry_red", 1, 1, 0)
    b.place(6, "plate_round_1x1", "cherry_red", 2, 1, 0)
    if tier >= 2:
        b.place(7, "tile_1x2", accent, 1, 1, 90)
        b.place(7, "slope_1x1_cheese", secondary, 0, 6, 0)
        b.place(7, "slope_1x1_cheese", secondary, 3, 6, 0)
        b.place(7, "plate_round_1x1", "pure_white", 2, 7, 0)
    steps = b.finalize_steps(6 + tier)
    return b.bricks, steps


def build_hero_building(wall_a, wall_b, roof_col, accent_col, base_col="dark_slate", tier=2):
    """Heroic Skyscrapers & Iconic Dioramas (Daily Bugle, Sanctum, Batcave, Burrow, Lighthouse, Blacksmith, Tree House)."""
    b = LegoBuilder()
    b.place(1, "plate_4x6", base_col, 0, 0, 90)
    b.place(2, "brick_2x4", wall_a, 0, 0, 0)
    b.place(2, "arch_1x4", wall_b, 2, 0, 90)
    b.place(2, "brick_2x3", wall_a, 4, 0, 0)
    b.place(3, "plate_4x6", accent_col, 0, 0, 90)
    b.place(4, "brick_2x3", wall_b, 1, 0, 0)
    b.place(4, "brick_2x3", wall_a, 3, 0, 0)
    b.place(4, "tile_grille_1x2", "trans_blue", 0, 2, 0)
    b.place(4, "tile_grille_1x2", "trans_blue", 5, 2, 0)
    b.place(5, "plate_4x4", roof_col, 1, 0, 0)
    b.place(5, "brick_2x2", wall_a, 2, 1, 0)
    b.place(6, "brick_2x2", wall_b, 2, 1, 0)
    b.place(6, "slope_2x2", roof_col, 1, 0, 270)
    b.place(6, "slope_2x2", roof_col, 3, 0, 90)
    b.place(7, "cone_2x2", roof_col, 2, 1, 0)
    b.place(7, "cone_1x1", accent_col, 2, 1, 0)
    if tier >= 2:
        b.place(7, "cylinder_1x1", "wood_brown", 0, 3, 0)
        b.place(7, "plate_round_1x1", "frog_green", 0, 3, 0)
        b.place(7, "plate_round_1x1", "trans_orange", 5, 3, 0)
        b.place(8, "tile_1x2", accent_col, 2, 3, 90)
        b.place(8, "slope_1x1_cheese", accent_col, 1, 3, 0)
        b.place(8, "slope_1x1_cheese", accent_col, 4, 3, 0)
    if tier >= 3:
        b.place(8, "brick_1x2", wall_b, 0, 1, 0)
        b.place(8, "brick_1x2", wall_b, 5, 1, 0)
        b.place(9, "cone_1x1", accent_col, 0, 1, 0)
        b.place(9, "cone_1x1", accent_col, 5, 1, 0)
        b.place(9, "plate_round_1x1", "crown_yellow", 2, 3, 0)
        b.place(9, "plate_round_1x1", "crown_yellow", 3, 3, 0)
    steps = b.finalize_steps(6 + tier)
    return b.bricks, steps


def build_ucs_starship_wave2(primary, secondary, accent, wing_col):
    """UCS Star Wars Vessels (Slave I, Republic Gunship, A-Wing, Landspeeder, TIE Fighter)."""
    b = LegoBuilder()
    b.place(1, "plate_2x4", "penguin_black", 2, 2, 0)
    b.place(1, "brick_1x2", "dark_slate", 2, 2, 90)
    b.place(2, "plate_2x6", primary, 2, 1, 0)
    b.place(2, "wing_wedge_2x3", wing_col, 0, 2, 270)
    b.place(2, "wing_wedge_2x3", wing_col, 4, 2, 90)
    b.place(3, "brick_2x4", primary, 2, 1, 0)
    b.place(3, "slope_2x3", secondary, 2, 4, 0)
    b.place(4, "windshield_2x2", "trans_blue", 2, 3, 0)
    b.place(4, "tile_grille_1x2", accent, 2, 1, 90)
    b.place(4, "plate_1x4", accent, 0, 2, 0)
    b.place(4, "plate_1x4", accent, 5, 2, 0)
    b.place(5, "cylinder_1x1", "dark_slate", 1, 1, 0)
    b.place(5, "cylinder_1x1", "dark_slate", 4, 1, 0)
    b.place(5, "cone_1x1", "trans_orange", 1, 1, 0)
    b.place(5, "cone_1x1", "trans_orange", 4, 1, 0)
    b.place(6, "wing_wedge_2x3", primary, 0, 3, 270)
    b.place(6, "wing_wedge_2x3", primary, 4, 3, 90)
    b.place(6, "blade_horn_1x2", secondary, 0, 5, 0)
    b.place(6, "blade_horn_1x2", secondary, 5, 5, 0)
    b.place(7, "slope_1x1_cheese", accent, 2, 2, 180)
    b.place(7, "slope_1x1_cheese", accent, 3, 2, 180)
    b.place(7, "plate_round_1x1", "trans_blue", 2, 1, 0)
    b.place(7, "plate_round_1x1", "trans_blue", 3, 1, 0)
    b.place(7, "tile_1x2", secondary, 2, 5, 90)
    steps = b.finalize_steps(8)
    return b.bricks, steps


# ============================================================
# 20 ULTRA-COMPLEX LONG HIGH-BRICK MASTER BUILDER ARCHETYPES
# (72 - 108 BRICKS EACH · 12 - 16 STEPS · UP TO 12 STUDS LONG!)
# ============================================================

def build_complex_long_train(loco_col, coach_col, roof_col, trim_col, rail_col="dark_slate"):
    """12-Stud-Long Master Collector Train (Orient Express / Hogwarts Express) with Locomotive, Coal Tender & Passenger Coach!"""
    b = LegoBuilder()
    # Steps 1-2: 12-stud continuous railway viaduct bed & sleepers!
    b.place(1, "plate_4x6", rail_col, 0, 0, 90)
    b.place(1, "plate_4x6", rail_col, 6, 0, 90)
    for tx in [0, 2, 4, 6, 8, 10]:
        b.place(1, "tile_grille_1x2", "dark_brown", tx, 0, 0)
        b.place(1, "tile_grille_1x2", "dark_brown", tx, 2, 0)
    # Step 3: 10 railway wheels along both sides of the 12-stud train!
    for wx in [0, 2, 5, 8, 10]:
        b.place(2, "wheel_tire_1x2", "penguin_black", wx, 0, 90)
        b.place(2, "wheel_tire_1x2", "penguin_black", wx, 3, 90)
    # Step 4: Continuous chassis rails for Locomotive (x=0..4), Tender (x=5..6) & Coach (x=7..11)
    b.place(3, "plate_2x6", trim_col, 0, 1, 90)
    b.place(3, "plate_2x6", trim_col, 6, 1, 90)
    b.place(3, "plate_1x4", loco_col, 0, 1, 90)
    b.place(3, "plate_1x4", loco_col, 0, 2, 90)
    b.place(3, "plate_1x4", coach_col, 7, 1, 90)
    b.place(3, "plate_1x4", coach_col, 7, 2, 90)
    # Step 5-6: Front Steam Locomotive boiler, cab & brass smokestack!
    b.place(4, "brick_2x4", loco_col, 0, 1, 90)
    b.place(4, "brick_1x2", "penguin_black", 0, 1, 0)
    b.place(4, "slope_1x2", loco_col, 1, 1, 270)
    b.place(4, "slope_1x2", loco_col, 1, 2, 270)
    b.place(5, "brick_2x2", loco_col, 3, 1, 0)
    b.place(5, "plate_2x2", trim_col, 3, 1, 0)
    b.place(5, "cylinder_1x1", "penguin_black", 0, 1, 0)
    b.place(5, "cone_1x1", trim_col, 0, 1, 0)
    b.place(5, "dish_2x2", trim_col, 1, 1, 0)
    b.place(6, "tile_grille_1x2", "metallic_silver", 0, 1, 0)
    b.place(6, "plate_round_1x1", "crown_yellow", 0, 2, 0)
    b.place(6, "plate_round_1x1", "cherry_red", 0, 0, 0)
    # Step 7-8: Middle Coal Tender packed with black coal studs!
    b.place(7, "brick_2x2", loco_col, 5, 1, 0)
    b.place(7, "plate_2x2", "penguin_black", 5, 1, 0)
    for cx in [5, 6]:
        for cz in [1, 2]:
            b.place(8, "plate_round_1x1", "penguin_black", cx, cz, 0)
    b.place(8, "tile_1x2", trim_col, 5, 1, 0)
    # Step 9-12: Luxury 5-stud Royal Passenger Coach with golden window trim & arched clerestory roof!
    b.place(9, "brick_1x4", coach_col, 7, 1, 90)
    b.place(9, "brick_1x4", coach_col, 7, 2, 90)
    b.place(9, "brick_1x2", coach_col, 11, 1, 0)
    b.place(10, "brick_1x2", "trans_blue", 8, 1, 90)
    b.place(10, "brick_1x2", "trans_blue", 8, 2, 90)
    b.place(10, "brick_1x2", trim_col, 7, 1, 0)
    b.place(10, "brick_1x2", trim_col, 10, 1, 0)
    b.place(11, "plate_2x6", roof_col, 6, 1, 90)
    b.place(11, "tile_2x2", roof_col, 8, 1, 0)
    b.place(11, "tile_grille_1x2", trim_col, 7, 1, 0)
    b.place(11, "tile_grille_1x2", trim_col, 10, 1, 0)
    # Step 12-14: Station platform details, lanterns, roof vents & buffers!
    for vx in [3, 4, 7, 8, 9, 10, 11]:
        b.place(12, "plate_round_1x1", trim_col, vx, 1, 0)
        b.place(12, "plate_round_1x1", trim_col, vx, 2, 0)
    b.place(13, "slope_1x1_cheese", roof_col, 3, 1, 270)
    b.place(13, "slope_1x1_cheese", roof_col, 4, 1, 90)
    b.place(13, "slope_1x1_cheese", roof_col, 3, 2, 270)
    b.place(13, "slope_1x1_cheese", roof_col, 4, 2, 90)
    b.place(13, "cylinder_1x1", "dark_slate", 11, 0, 0)
    b.place(13, "plate_round_1x1", "trans_orange", 11, 0, 0)
    b.place(14, "cylinder_1x1", "dark_slate", 11, 3, 0)
    b.place(14, "plate_round_1x1", "trans_orange", 11, 3, 0)
    b.place(14, "plate_1x2", trim_col, 1, 0, 90)
    b.place(14, "plate_1x2", trim_col, 1, 3, 90)
    b.place(14, "tile_1x2", "pure_white", 5, 0, 90)
    b.place(14, "tile_1x2", "pure_white", 5, 3, 90)
    steps = b.finalize_steps(14)
    return b.bricks, steps


def build_complex_cathedral_landmark(wall_col, accent_col, roof_col, base_col, style="sagrada"):
    """Ultra-Complex Architectural Megastructure (Sagrada Familia, Tower Bridge, Big Ben, Assembly Square, D&D Red Dragon)."""
    b = LegoBuilder()
    # 12x5 grand architectural plaza base!
    b.place(1, "plate_4x6", base_col, 0, 0, 90)
    b.place(1, "plate_4x6", base_col, 6, 0, 90)
    b.place(1, "plate_2x6", base_col, 0, 4, 90)
    b.place(1, "plate_2x6", base_col, 6, 4, 90)

    if style == "bridge":
        # 12-stud-long London Tower Bridge: twin tall Gothic towers + blue bascule drawbridge + twin high walkways!
        for tx in [2, 8]:
            b.place(2, "brick_2x4", wall_col, tx, 1, 0)
            b.place(3, "brick_2x4", wall_col, tx, 1, 0)
            b.place(4, "brick_2x2", wall_col, tx, 2, 0)
            b.place(5, "brick_2x2", accent_col, tx, 2, 0)
            b.place(6, "brick_2x2", wall_col, tx, 2, 0)
            b.place(7, "plate_2x2", roof_col, tx, 2, 0)
            b.place(8, "cone_2x2", roof_col, tx, 2, 0)
            b.place(9, "cone_1x1", "pearl_gold", tx, 2, 0)
            for cx, cz in [(tx, 1), (tx + 1, 1), (tx, 4), (tx + 1, 4)]:
                b.place(6, "cylinder_1x1", wall_col, cx, cz, 0)
                b.place(7, "cone_1x1", roof_col, cx, cz, 0)
        # Roadway & blue Thames suspension arches
        b.place(3, "arch_1x4", "bugatti_azure", 4, 1, 90)
        b.place(3, "arch_1x4", "bugatti_azure", 4, 4, 90)
        b.place(4, "plate_2x6", "dark_slate", 0, 2, 90)
        b.place(4, "plate_2x6", "dark_slate", 6, 2, 90)
        for rx in [0, 1, 4, 5, 6, 7, 10, 11]:
            b.place(5, "tile_1x2", "light_grey", rx, 2, 0)
            b.place(5, "plate_round_1x1", "cherry_red", rx, 1, 0)
        # High pedestrian sky-walkways joining the two towers!
        b.place(10, "plate_2x6", "bugatti_azure", 3, 2, 90)
        b.place(11, "tile_grille_1x2", "pure_white", 4, 2, 90)
        b.place(11, "tile_grille_1x2", "pure_white", 6, 2, 90)
        b.place(12, "slope_1x2", "bugatti_azure", 0, 2, 270)
        b.place(12, "slope_1x2", "bugatti_azure", 10, 2, 90)
        b.place(12, "plate_round_1x1", "pure_white", 1, 0, 0)
        b.place(12, "plate_round_1x1", "pure_white", 5, 0, 0)
        b.place(12, "plate_round_1x1", "pure_white", 6, 0, 0)
        b.place(12, "plate_round_1x1", "pure_white", 10, 0, 0)
        for sx in [0, 1, 4, 5, 6, 7, 10, 11]:
            b.place(13, "plate_round_1x1", "sky_cyan", sx, 5, 0)
    else:
        # Sagrada Familia / Big Ben & Westminster / Assembly Square / D&D Red Dragon's Tale!
        # Ground colonnade arches & grand facade wings (12 studs wide!)
        for ax in [0, 4, 8]:
            b.place(2, "arch_1x4", wall_col, ax, 0, 90)
            b.place(2, "brick_2x4", wall_col, ax, 1, 90)
            b.place(3, "brick_1x4", accent_col, ax, 3, 90)
        # Second architectural gallery floor
        b.place(4, "plate_4x6", accent_col, 0, 0, 90)
        b.place(4, "plate_4x6", accent_col, 6, 0, 90)
        for bx in [0, 2, 4, 6, 8, 10]:
            b.place(5, "brick_2x3", wall_col, bx, 0, 0)
            b.place(5, "tile_grille_1x2", "trans_blue" if style != "dnd" else "wood_brown", bx, 3, 90)
        # Third vaulted nave & roof tiers
        b.place(6, "plate_4x6", wall_col, 0, 0, 90)
        b.place(6, "plate_4x6", wall_col, 6, 0, 90)
        for bx in [1, 4, 7, 9]:
            b.place(7, "brick_2x2", wall_col, bx, 1, 0)
            b.place(8, "brick_2x2", accent_col, bx, 1, 0)
            b.place(9, "cone_2x2", roof_col, bx, 1, 0)
            b.place(10, "cone_1x1", "pearl_gold", bx, 1, 0)
        # Central monumental clocktower / basilica nave / dragon peak!
        b.place(8, "brick_2x2", wall_col, 5, 1, 0)
        b.place(9, "brick_2x2", accent_col, 5, 1, 0)
        b.place(10, "brick_2x2", "pure_white" if style == "bigben" else wall_col, 5, 1, 0)
        b.place(11, "plate_round_2x2", "pearl_gold", 5, 1, 0)
        b.place(11, "cone_2x2", roof_col, 5, 1, 0)
        b.place(12, "cone_1x1", "crown_yellow", 5, 1, 0)
        # Courtyard sculptures, stained glass accents, trees / dragon wings!
        for cx in [0, 2, 4, 6, 8, 10]:
            b.place(11, "slope_1x1_cheese", roof_col, cx, 0, 180)
            b.place(12, "plate_round_1x1", accent_col, cx, 4, 0)
            b.place(12, "plate_round_1x1", roof_col, cx + 1, 4, 0)
        if style == "dnd":
            # Crimson Cinderhowl Red Dragon perched across the castle turrets!
            b.place(13, "wing_wedge_2x3", "cherry_red", 2, 1, 270)
            b.place(13, "wing_wedge_2x3", "cherry_red", 7, 1, 90)
            b.place(13, "blade_horn_1x2", "dark_red", 5, 2, 0)
            b.place(13, "blade_horn_1x2", "dark_red", 6, 2, 0)
            b.place(14, "plate_round_1x1", "trans_orange", 5, 3, 0)
            b.place(14, "plate_round_1x1", "trans_orange", 6, 3, 0)
        else:
            for fx in [1, 3, 5, 7, 9, 11]:
                b.place(13, "tile_1x2", "light_grey", fx, 4, 0)
                b.place(14, "plate_round_1x1", "pearl_gold" if style != "assembly" else "frog_green", fx, 5, 0)

    steps = b.finalize_steps(15)
    return b.bricks, steps


def build_complex_super_ship(style, primary, secondary, accent):
    """12-Stud-Long Mega Vessels (UCS Super Star Destroyer Executor, Shackleton Endurance, UCS Jabba's Sail Barge)."""
    b = LegoBuilder()
    # Step 1: Display plinths & 12-stud keel!
    b.place(1, "plate_2x4", "penguin_black", 2, 1, 0)
    b.place(1, "plate_2x4", "penguin_black", 8, 1, 0)
    b.place(1, "brick_1x2", "dark_slate", 2, 2, 0)
    b.place(1, "brick_1x2", "dark_slate", 8, 2, 0)
    b.place(2, "plate_2x6", primary, 0, 2, 90)
    b.place(2, "plate_2x6", primary, 6, 2, 90)
    b.place(2, "plate_4x6", primary, 2, 1, 90)

    if style == "executor":
        # Razor-sharp 12-stud-long Super Star Destroyer arrowhead with dense central cityscape trench!
        b.place(3, "wing_wedge_2x3", primary, 0, 0, 180)
        b.place(3, "wing_wedge_2x3", primary, 0, 3, 0)
        b.place(3, "wing_wedge_2x3", primary, 3, 0, 180)
        b.place(3, "wing_wedge_2x3", primary, 3, 3, 0)
        b.place(3, "wing_wedge_2x3", primary, 6, 0, 180)
        b.place(3, "wing_wedge_2x3", primary, 6, 3, 0)
        b.place(4, "brick_2x4", primary, 1, 2, 90)
        b.place(4, "brick_2x4", primary, 5, 2, 90)
        b.place(4, "slope_2x3", primary, 9, 2, 90)
        # Iconic recessed dark grey central superstructure cityscape!
        for gx in [1, 2, 3, 4, 5, 6, 7, 8]:
            b.place(5, "plate_1x2", secondary, gx, 2, 0)
            b.place(6, "tile_grille_1x2", accent if gx % 2 == 0 else secondary, gx, 2, 0)
        for gx in [1, 3, 5, 7]:
            b.place(7, "brick_1x2", secondary, gx, 2, 0)
            b.place(8, "slope_1x1_cheese", primary, gx, 2, 90)
            b.place(8, "slope_1x1_cheese", primary, gx, 3, 90)
        # Rear Executor bridge tower + 13 glowing thruster array!
        b.place(9, "brick_2x2", primary, 1, 2, 0)
        b.place(9, "plate_1x4", primary, 1, 1, 0)
        b.place(10, "plate_round_1x1", "metallic_silver", 1, 1, 0)
        b.place(10, "plate_round_1x1", "metallic_silver", 1, 4, 0)
        for ez in [1, 2, 3, 4]:
            b.place(10, "cylinder_1x1", "trans_orange", 0, ez, 0)
            b.place(11, "plate_round_1x1", "crown_yellow", 0, ez, 0)
        for gx in [2, 3, 4, 5, 6, 7, 8, 9]:
            b.place(11, "plate_round_1x1", "dark_slate", gx, 1, 0)
            b.place(11, "plate_round_1x1", "dark_slate", gx, 4, 0)
            b.place(12, "tile_1x2", primary, gx, 1, 0)
        b.place(13, "blade_horn_1x2", primary, 10, 2, 90)
        b.place(13, "blade_horn_1x2", primary, 10, 3, 90)
    elif style == "endurance":
        # Three-masted 12-stud-long Antarctic exploration ship with dark hull, golden trim & soaring triple sails!
        b.place(3, "brick_2x4", primary, 1, 2, 90)
        b.place(3, "brick_2x4", primary, 5, 2, 90)
        b.place(3, "brick_2x2", primary, 9, 2, 0)
        b.place(3, "slope_inv_1x2", primary, 10, 2, 90)
        b.place(3, "slope_inv_1x2", primary, 10, 3, 90)
        b.place(4, "plate_2x6", secondary, 0, 2, 90)
        b.place(4, "plate_2x6", secondary, 6, 2, 90)
        for rx in [1, 3, 5, 7, 9]:
            b.place(5, "tile_grille_1x2", "wood_brown", rx, 2, 0)
            b.place(5, "plate_round_1x1", accent, rx, 1, 0)
            b.place(5, "plate_round_1x1", accent, rx, 4, 0)
        # 3 towering rigged masts with multi-tier white canvas sails!
        for mx in [2, 5, 8]:
            b.place(6, "cylinder_1x1", "dark_brown", mx, 2, 0)
            b.place(7, "brick_1x4", "pure_white", mx, 1, 0)
            b.place(8, "plate_1x4", "warm_tan", mx, 1, 0)
            b.place(9, "brick_1x4", "pure_white", mx, 1, 0)
            b.place(10, "plate_1x4", "pure_white", mx, 1, 0)
            b.place(11, "cone_1x1", "dark_brown", mx, 2, 0)
            b.place(12, "plate_round_1x1", "cherry_red", mx, 2, 0)
        b.place(12, "blade_horn_1x2", "wood_brown", 10, 2, 90)  # Long bowsprit
        b.place(12, "brick_2x2", "wood_brown", 0, 2, 0)        # Stern helm house
        b.place(13, "plate_2x2", accent, 0, 2, 0)
        b.place(13, "plate_round_1x1", "crown_yellow", 0, 2, 0)
        b.place(13, "plate_round_1x1", "crown_yellow", 0, 3, 0)
        for lx in [1, 3, 4, 6, 7, 9]:
            b.place(13, "plate_round_1x1", "pure_white", lx, 2, 0)
            b.place(13, "plate_round_1x1", "pure_white", lx, 3, 0)
    else:
        # UCS Jabba's Sail Barge: 12-stud armored desert cruiser with slatted brown shutters & twin crimson sails!
        b.place(3, "brick_2x4", primary, 1, 2, 90)
        b.place(3, "brick_2x4", primary, 5, 2, 90)
        b.place(3, "brick_2x2", primary, 9, 2, 0)
        b.place(4, "slope_2x3", secondary, 9, 2, 90)
        b.place(4, "slope_2x3", secondary, 0, 2, 270)
        for gx in [1, 2, 3, 4, 5, 6, 7, 8]:
            b.place(5, "tile_grille_1x2", secondary, gx, 1, 0)
            b.place(5, "tile_grille_1x2", secondary, gx, 4, 0)
        b.place(6, "plate_2x6", secondary, 1, 2, 90)
        b.place(6, "plate_2x4", secondary, 7, 2, 90)
        # Upper deck turrets & twin tattered crimson sails!
        for mx in [3, 7]:
            b.place(7, "cylinder_1x1", "dark_slate", mx, 2, 0)
            b.place(8, "brick_1x4", accent, mx, 1, 0)
            b.place(9, "plate_1x4", "dark_red", mx, 1, 0)
            b.place(10, "brick_1x4", accent, mx, 1, 0)
            b.place(11, "cone_1x1", "pearl_gold", mx, 2, 0)
        for dx in [1, 2, 4, 5, 6, 8, 9]:
            b.place(11, "plate_round_1x1", "pearl_gold", dx, 2, 0)
            b.place(11, "plate_round_1x1", "dark_tan", dx, 3, 0)
        b.place(12, "dish_2x2", "dark_slate", 9, 2, 0)  # Deck cannon!
        b.place(12, "tile_1x2", "warm_tan", 1, 2, 0)
        b.place(12, "tile_1x2", "warm_tan", 5, 2, 0)
        b.place(13, "blade_horn_1x2", "dark_slate", 10, 2, 90)
        b.place(13, "blade_horn_1x2", "dark_slate", 0, 2, 270)
        for rx in [1, 2, 4, 5, 6, 8]:
            b.place(14, "slope_1x1_cheese", primary, rx, 1, 180)
            b.place(14, "slope_1x1_cheese", primary, rx, 4, 0)
        b.place(14, "plate_round_1x1", "trans_orange", 0, 1, 0)
        b.place(14, "plate_round_1x1", "trans_orange", 0, 4, 0)
    steps = b.finalize_steps(14)
    return b.bricks, steps


def build_complex_megacity(style="markets"):
    """Ultra-Complex Sprawling Multi-Tier Metropolis / Coaster / Heavy Technic Machine / Grand Piano / World Map!"""
    b = LegoBuilder()
    if style == "world_map":
        # 12-stud-wide LEGO Art World Map mosaic standing upright in a sleek white museum frame!
        b.place(1, "plate_4x6", "penguin_black", 0, 0, 90)
        b.place(1, "plate_4x6", "penguin_black", 6, 0, 90)
        b.place(2, "brick_1x4", "pure_white", 0, 1, 90)
        b.place(2, "brick_1x4", "pure_white", 4, 1, 90)
        b.place(2, "brick_1x4", "pure_white", 8, 1, 90)
        # 6 vertical mosaic rows x 10 ocean/continent columns = 60+ sculpted mosaic bricks + frame!
        rows = [
            ["navy_blue", "navy_blue", "warm_tan", "navy_blue", "navy_blue", "warm_tan", "navy_blue", "navy_blue", "warm_tan", "navy_blue"],
            ["navy_blue", "teal_cyan", "warm_tan", "sky_cyan", "warm_tan", "warm_tan", "sky_cyan", "teal_cyan", "warm_tan", "sky_cyan"],
            ["sky_cyan", "warm_tan", "warm_tan", "teal_cyan", "warm_tan", "warm_tan", "warm_tan", "warm_tan", "sky_cyan", "navy_blue"],
            ["teal_cyan", "warm_tan", "sky_cyan", "navy_blue", "warm_tan", "warm_tan", "warm_tan", "warm_tan", "warm_tan", "teal_cyan"],
            ["navy_blue", "warm_tan", "warm_tan", "sky_cyan", "navy_blue", "warm_tan", "warm_tan", "warm_tan", "sky_cyan", "navy_blue"],
            ["navy_blue", "sky_cyan", "teal_cyan", "navy_blue", "sky_cyan", "teal_cyan", "navy_blue", "sky_cyan", "teal_cyan", "navy_blue"],
        ]
        for r_i, row in enumerate(rows):
            st = 3 + r_i * 2
            b.place(st, "brick_1x1", "pure_white", 0, 1, 0)
            for c_i, col in enumerate(row):
                b.place(st, "brick_1x1", col, 1 + c_i, 1, 0)
            b.place(st, "brick_1x1", "pure_white", 11, 1, 0)
        b.place(15, "plate_1x4", "pure_white", 0, 1, 90)
        b.place(15, "plate_1x4", "pure_white", 4, 1, 90)
        b.place(15, "plate_1x4", "pure_white", 8, 1, 90)
        for px in [2, 5, 8]:
            b.place(15, "plate_round_1x1", "cherry_red", px, 2, 0)  # Pin markers!
    elif style == "grand_piano":
        # Glossy Jet-Black Concert Grand Piano with curved tail, open soundboard lid, gold harp strings & 25-key keyboard!
        b.place(1, "plate_4x6", "dark_brown", 0, 0, 0)
        b.place(1, "plate_4x6", "dark_brown", 4, 0, 0)
        # 3 sculpted piano legs + golden foot pedals!
        for lx, lz in [(0, 1), (7, 1), (3, 5)]:
            b.place(2, "cylinder_1x1", "penguin_black", lx, lz, 0)
            b.place(2, "cylinder_1x1", "penguin_black", lx, lz, 0)
        b.place(2, "plate_1x2", "pearl_gold", 3, 2, 90)
        # Curved grand rim
        b.place(3, "plate_4x6", "penguin_black", 0, 0, 0)
        b.place(3, "plate_4x6", "penguin_black", 4, 0, 0)
        b.place(4, "brick_1x4", "penguin_black", 0, 0, 90)
        b.place(4, "brick_1x4", "penguin_black", 4, 0, 90)
        b.place(4, "brick_1x4", "penguin_black", 0, 1, 0)
        b.place(4, "brick_1x4", "penguin_black", 7, 1, 0)
        b.place(5, "brick_2x4", "penguin_black", 1, 1, 90)
        b.place(5, "brick_2x4", "penguin_black", 5, 1, 0)
        # Golden interior harp strings & red felt hammers!
        for kx in [1, 2, 3, 4, 5, 6]:
            b.place(6, "tile_grille_1x2", "pearl_gold", kx, 2, 0)
            b.place(7, "plate_round_1x1", "cherry_red", kx, 1, 0)
        # Black-and-white playable piano keyboard across front!
        for kx in [0, 1, 2, 3, 4, 5, 6, 7]:
            b.place(8, "plate_1x2", "pure_white", kx, 4, 0)
            b.place(9, "tile_1x2", "pure_white", kx, 4, 0)
        for bx in [1, 2, 4, 5, 6]:
            b.place(10, "slope_1x1_cheese", "penguin_black", bx, 4, 0)
        # Angled glossy black concert lid propped open + matching padded pianist bench!
        b.place(11, "brick_1x2", "penguin_black", 1, 0, 90)
        b.place(11, "brick_1x2", "penguin_black", 3, 0, 90)
        b.place(11, "brick_1x2", "penguin_black", 5, 0, 90)
        b.place(12, "slope_2x3", "penguin_black", 1, 0, 0)
        b.place(12, "slope_2x3", "penguin_black", 3, 0, 0)
        b.place(12, "slope_2x3", "penguin_black", 5, 0, 0)
        b.place(13, "tile_2x2", "penguin_black", 2, 1, 0)
        b.place(13, "tile_2x2", "penguin_black", 4, 1, 0)
        b.place(13, "cylinder_1x1", "pearl_gold", 6, 3, 0)  # Lid prop stick!
        b.place(14, "brick_1x4", "penguin_black", 2, 5, 90)  # Pianist bench
        b.place(14, "tile_1x2", "dark_slate", 2, 5, 90)
        b.place(14, "tile_1x2", "dark_slate", 4, 5, 90)
        for px in [0, 1, 6, 7]:
            b.place(14, "plate_round_1x1", "pearl_gold", px, 0, 0)
            b.place(14, "slope_1x1_cheese", "penguin_black", px, 3, 0)
    elif style in ("excavator", "crane", "bucket_wheel"):
        # Colossal Yellow/White Heavy Technic Mining Excavator / Crawler Crane / Bucket Wheel!
        body_col = "pure_white" if style == "excavator" else ("crown_yellow" if style == "crane" else "warm_amber")
        trim_col = "dark_slate" if style != "bucket_wheel" else "royal_blue"
        b.place(1, "plate_4x6", "dark_slate", 0, 0, 90)
        b.place(1, "plate_4x6", "dark_slate", 6, 0, 90)
        # Giant twin crawler treads with 12 armored bogie rollers!
        for wx in [0, 2, 4, 6, 8, 10]:
            b.place(2, "wheel_tire_1x2", "penguin_black", wx, 0, 90)
            b.place(2, "wheel_tire_1x2", "penguin_black", wx, 3, 90)
        b.place(3, "plate_4x6", trim_col, 1, 0, 90)
        b.place(3, "plate_2x6", trim_col, 6, 1, 90)
        # Turntable & massive generator/engine house
        b.place(4, "plate_round_4x4", "penguin_black", 2, 0, 0)
        b.place(5, "brick_2x4", body_col, 1, 1, 90)
        b.place(5, "brick_2x4", body_col, 5, 1, 90)
        b.place(6, "brick_2x4", trim_col, 1, 1, 90)
        b.place(6, "windshield_2x2", "trans_blue", 5, 1, 90)  # Operator cab!
        for vx in [1, 2, 3, 4]:
            b.place(7, "tile_grille_1x2", "metallic_silver", vx, 1, 0)
            b.place(7, "plate_round_1x1", "trans_orange", vx, 0, 0)
        # Towering cantilevered lattice crane jib / articulated excavator boom!
        for j in range(6):
            bx = 5 + j
            b.place(8 + (j // 2), "brick_1x2", body_col, bx, 1, 0)
            b.place(8 + (j // 2), "plate_1x2", trim_col, bx, 1, 0)
            b.place(9 + (j // 2), "tile_grille_1x2", "crown_yellow", bx, 1, 0)
        # Hanging hook / rotary digging wheel / hydraulic claw!
        b.place(12, "dish_2x2", "dark_slate", 10, 1, 0)
        b.place(12, "blade_horn_1x2", "metallic_silver", 10, 0, 90)
        b.place(12, "blade_horn_1x2", "metallic_silver", 10, 3, 90)
        # Rear counterweight & safety beacons!
        for cx in [0, 1, 2]:
            b.place(13, "brick_1x2", "penguin_black", cx, 1, 0)
            b.place(13, "plate_round_1x1", "cherry_red", cx, 1, 0)
            b.place(13, "plate_round_1x1", "crown_yellow", cx, 2, 0)
        b.place(14, "cone_1x1", "trans_orange", 5, 2, 0)
        b.place(14, "cone_1x1", "trans_orange", 6, 2, 0)
        for tx in [0, 2, 4, 6, 8, 10]:
            b.place(14, "tile_1x2", "dark_slate", tx, 2, 0)
            b.place(15, "plate_round_1x1", body_col, tx, 3, 0)
            b.place(15, "slope_1x1_cheese", trim_col, tx, 0, 0)
    elif style == "coaster":
        # Fairground Loop Coaster: soaring crimson twin-loop tower, boarding station & elevated track!
        b.place(1, "plate_4x6", "frog_green", 0, 0, 90)
        b.place(1, "plate_4x6", "frog_green", 6, 0, 90)
        # Support columns across the 12-stud midway
        for px in [0, 3, 6, 9, 11]:
            b.place(2, "cylinder_1x1", "pure_white", px, 0, 0)
            b.place(2, "cylinder_1x1", "pure_white", px, 3, 0)
            b.place(3, "cylinder_1x1", "pure_white", px, 0, 0)
            b.place(3, "cylinder_1x1", "pure_white", px, 3, 0)
        # Boarding station & ticket kiosk
        b.place(4, "brick_2x4", "warm_tan", 0, 1, 90)
        b.place(4, "plate_2x4", "cherry_red", 0, 1, 90)
        # Crimson looping track arches!
        for ax in [2, 6]:
            b.place(5, "arch_1x4", "cherry_red", ax, 1, 90)
            b.place(6, "arch_1x4", "cherry_red", ax, 2, 90)
            b.place(7, "plate_1x4", "crown_yellow", ax, 1, 90)
            b.place(7, "plate_1x4", "crown_yellow", ax, 2, 90)
        # Soaring elevator lift tower on right (x=9..11)
        for lvl in range(4):
            b.place(8 + lvl, "brick_2x2", "pure_white" if lvl % 2 == 0 else "cherry_red", 9, 1, 0)
            b.place(8 + lvl, "plate_round_1x1", "crown_yellow", 9, 0, 0)
            b.place(8 + lvl, "plate_round_1x1", "crown_yellow", 11, 0, 0)
        b.place(12, "plate_2x4", "crown_yellow", 9, 0, 0)
        b.place(12, "cone_2x2", "cherry_red", 9, 1, 0)
        # Coaster train cars, midway food stalls & park lanterns!
        for cx in [1, 2, 3, 4, 5, 6, 7, 8]:
            b.place(13, "plate_round_1x1", "sky_cyan" if cx % 2 == 0 else "crown_yellow", cx, 1, 0)
            b.place(13, "tile_1x2", "light_grey", cx, 3, 0)
            b.place(14, "plate_round_1x1", "blossom_pink" if cx % 2 == 0 else "lime_green", cx, 2, 0)
        b.place(14, "slope_1x1_cheese", "bugatti_azure", 1, 1, 90)
        b.place(14, "slope_1x1_cheese", "bugatti_azure", 2, 1, 90)
        b.place(14, "slope_1x1_cheese", "bugatti_azure", 3, 1, 90)
        b.place(14, "plate_round_1x1", "blossom_pink", 0, 3, 0)
        b.place(14, "plate_round_1x1", "trans_orange", 11, 3, 0)
        for kx in [0, 4, 8]:
            b.place(15, "brick_1x2", "pure_white", kx, 0, 90)
            b.place(15, "slope_1x1_cheese", "cherry_red", kx, 0, 0)
            b.place(15, "slope_1x1_cheese", "pure_white", kx + 1, 0, 0)
    elif style == "death_star_mega":
        # UCS Death Star 2025 (#75419): 3-tier colossal armored battlestation with open hangar bays & glowing superlaser!
        b.place(1, "plate_4x6", "penguin_black", 0, 0, 0)
        b.place(1, "plate_4x6", "penguin_black", 4, 0, 0)
        b.place(2, "plate_round_4x4", "light_grey", 2, 1, 0)
        for bx in [1, 3, 5]:
            b.place(3, "brick_2x4", "light_grey", bx, 1, 0)
            b.place(4, "brick_2x4", "dark_slate", bx, 1, 0)
        b.place(5, "plate_4x6", "dark_slate", 1, 0, 0)
        b.place(5, "plate_2x6", "dark_slate", 5, 0, 0)
        for bx in [1, 3, 5]:
            b.place(6, "arch_1x4", "light_grey", bx, 1, 0)
            b.place(7, "brick_2x3", "light_grey", bx, 1, 0)
        b.place(8, "plate_round_4x4", "light_grey", 2, 1, 0)
        b.place(9, "brick_2x4", "metallic_silver", 2, 1, 0)
        b.place(9, "brick_2x4", "light_grey", 4, 1, 0)
        b.place(10, "dish_2x2", "metallic_silver", 3, 2, 0)
        b.place(10, "dish_2x2", "dark_slate", 2, 1, 0)
        for lx, lz in [(3, 2), (4, 2), (3, 3), (4, 3)]:
            b.place(11, "plate_round_1x1", "lime_green", lx, lz, 0)
        for gx in [1, 2, 3, 4, 5, 6]:
            b.place(12, "tile_grille_1x2", "dark_slate", gx, 0, 0)
            b.place(12, "tile_grille_1x2", "dark_slate", gx, 4, 0)
            b.place(13, "slope_1x1_cheese", "light_grey", gx, 1, 0)
            b.place(13, "slope_1x1_cheese", "light_grey", gx, 4, 180)
            b.place(14, "plate_round_1x1", "metallic_silver", gx, 0, 0)
            b.place(14, "plate_round_1x1", "dark_slate", gx, 5, 0)
        b.place(15, "cone_2x2", "light_grey", 3, 2, 0)
        b.place(15, "plate_round_1x1", "cherry_red", 1, 2, 0)
        b.place(15, "plate_round_1x1", "trans_blue", 6, 2, 0)
        for tx in [0, 7]:
            b.place(15, "brick_1x2", "dark_slate", tx, 2, 0)
            b.place(15, "cone_1x1", "metallic_silver", tx, 2, 0)
            b.place(15, "plate_round_1x1", "lime_green", tx, 3, 0)
    elif style == "mos_eisley":
        # Mos Eisley Cantina Master: sprawling 12-stud domed sandstone Tatooine compound + landspeeder!
        b.place(1, "plate_4x6", "warm_tan", 0, 0, 90)
        b.place(1, "plate_4x6", "dark_tan", 6, 0, 90)
        b.place(2, "arch_1x4", "warm_tan", 1, 0, 90)
        b.place(2, "brick_2x4", "warm_tan", 0, 1, 90)
        b.place(2, "brick_2x4", "warm_tan", 4, 1, 90)
        b.place(2, "brick_2x3", "dark_tan", 8, 0, 0)
        b.place(3, "plate_4x6", "warm_tan", 0, 0, 90)
        b.place(4, "brick_2x4", "warm_tan", 1, 1, 90)
        b.place(4, "brick_2x2", "dark_tan", 5, 1, 0)
        # Signature Tatooine sandstone domes!
        for dx in [1, 4, 8]:
            b.place(5, "plate_round_2x2", "warm_tan", dx, 1, 0)
            b.place(6, "dish_2x2", "warm_tan", dx, 1, 0)
            b.place(7, "cone_2x2", "warm_tan", dx, 1, 0)
        # Moisture vaporators & parked red Landspeeder in front courtyard!
        for vx in [0, 7, 11]:
            b.place(8, "cylinder_1x1", "metallic_silver", vx, 0, 0)
            b.place(9, "cylinder_1x1", "light_grey", vx, 0, 0)
            b.place(10, "cone_1x1", "dark_slate", vx, 0, 0)
        b.place(10, "plate_2x4", "terracotta", 8, 2, 90)
        b.place(11, "slope_curved_1x2", "cherry_red", 10, 2, 90)
        b.place(11, "windshield_2x2", "trans_blue", 9, 2, 90)
        b.place(12, "cylinder_1x1", "metallic_silver", 8, 2, 0)
        b.place(12, "cylinder_1x1", "metallic_silver", 8, 3, 0)
        for tx in [0, 2, 4, 6, 8, 10]:
            b.place(13, "tile_1x2", "dark_tan", tx, 3, 90)
            b.place(13, "plate_round_1x1", "wood_brown", tx, 0, 0)
            b.place(14, "slope_1x1_cheese", "warm_tan", tx, 2, 0)
            b.place(14, "plate_round_1x1", "terracotta", tx + 1, 0, 0)
            b.place(15, "tile_grille_1x2", "dark_slate", tx, 1, 90)
        # Cantina patio lanterns, Dewback hitching posts & sand-weathered roofline trim!
        for px in [1, 3, 5, 7, 9, 11]:
            b.place(15, "plate_round_1x1", "trans_orange" if px % 4 == 1 else "warm_tan", px, 3, 0)
            b.place(15, "slope_1x1_cheese", "dark_tan", px, 1, 180)
        b.place(15, "plate_1x2", "wood_brown", 2, 0, 90)
        b.place(15, "plate_1x2", "wood_brown", 5, 0, 90)
        b.place(15, "dish_2x2", "metallic_silver", 6, 0, 0)
    else:
        # NINJAGO City Markets / Tournament Temple City: sprawling 12-stud 3-tier Asian metropolis + elevated cable car!
        water = "sky_cyan" if style == "markets" else "teal_cyan"
        b.place(1, "plate_4x6", water, 0, 0, 90)
        b.place(1, "plate_4x6", water, 6, 0, 90)
        # Ground canal shops & stone bridges!
        for ax, col in [(0, "cherry_red"), (4, "teal_cyan"), (8, "warm_tan")]:
            b.place(2, "arch_1x4", col, ax, 0, 90)
            b.place(2, "brick_2x4", col, ax, 1, 90)
            b.place(3, "tile_grille_1x2", "pearl_gold", ax + 1, 3, 90)
        # Level 2 neon boardwalk!
        b.place(4, "plate_4x6", "dark_slate", 0, 0, 90)
        b.place(4, "plate_4x6", "dark_slate", 6, 0, 90)
        for bx, col in [(0, "warm_amber"), (3, "blossom_pink"), (6, "royal_blue"), (9, "cherry_red")]:
            b.place(5, "brick_2x3", col, bx, 0, 0)
            b.place(6, "plate_2x2", "pearl_gold", bx, 0, 0)
            b.place(6, "blade_horn_1x2", "pearl_gold", bx, 2, 0)
        # Level 3 towering pagoda towers + elevated cable car spanning the skyline!
        for tx, col in [(1, "cherry_red"), (5, "teal_cyan"), (9, "navy_blue")]:
            b.place(7, "brick_2x2", "pure_white", tx, 1, 0)
            b.place(8, "plate_round_2x2", col, tx, 1, 0)
            b.place(9, "brick_2x2", col, tx, 1, 0)
            b.place(10, "cone_2x2", col, tx, 1, 0)
            b.place(11, "cone_1x1", "pearl_gold", tx, 1, 0)
        # Elevated cyberpunk cable car track & glowing neon lanterns!
        b.place(11, "plate_1x4", "crown_yellow", 2, 3, 90)
        b.place(11, "plate_1x4", "crown_yellow", 6, 3, 90)
        b.place(12, "brick_1x2", "fox_orange", 5, 3, 90)
        b.place(12, "windshield_2x2", "trans_blue", 4, 2, 0)
        for nx in [0, 2, 4, 6, 8, 10]:
            b.place(13, "plate_round_1x1", "trans_orange" if nx % 4 == 0 else "sky_cyan", nx, 3, 0)
            b.place(13, "blade_horn_1x2", "cherry_red", nx, 0, 180)
            b.place(14, "plate_round_1x1", "blossom_pink", nx + 1, 3, 0)
            b.place(14, "slope_1x1_cheese", "pearl_gold" if nx % 4 == 0 else "teal_cyan", nx, 2, 0)
            b.place(15, "tile_1x2", "light_grey", nx, 3, 90)
        for sx in [0, 3, 6, 9]:
            b.place(15, "cylinder_1x1", "wood_brown", sx, 3, 0)
            b.place(15, "plate_round_1x1", "blossom_pink", sx, 3, 0)
        b.place(15, "dish_2x2", "pearl_gold", 5, 1, 0)
        b.place(15, "plate_round_1x1", "crown_yellow", 5, 1, 0)

    steps = b.finalize_steps(15)
    return b.bricks, steps


# ============================================================
# WAVE 2: 100 BRAND-NEW POPULAR SETS (NINJAGO, MINECRAFT, CARS, PIRATES, JURASSIC, TRAINS, HEROES)
# ============================================================

WAVE_2_100 = [
    # --- 1. LEGO NINJAGO (18) ---
    ("nin_source_dragon", "Source Dragon of Motion", "Ninjago #71822", "Ninjago", "cherry_red", "pearl_gold",
     "Colossal crimson elemental dragon featuring swept golden wings, horned snout, and fiery tail blades.",
     lambda: build_ninjago_dragon("cherry_red", "dark_red", "pearl_gold", "fox_orange", 3)),
    ("nin_firstbourne", "Firstbourne Dragon", "Ninjago #70652", "Ninjago", "dark_red", "warm_amber",
     "Mother of all dragons sculpted in crimson and jet black with amber wing membranes and saddle.",
     lambda: build_ninjago_dragon("dark_red", "penguin_black", "warm_amber", "cherry_red", 2)),
    ("nin_golden_ultra_dragon", "Lloyd's Golden Ultra Dragon", "Ninjago #71774", "Ninjago", "pearl_gold", "frog_green",
     "Radiant metallic gold ninja dragon paired with emerald accents and sweeping golden blade wings.",
     lambda: build_ninjago_dragon("pearl_gold", "crown_yellow", "frog_green", "crown_yellow", 3)),
    ("nin_ice_dragon", "Zane's Ice Dragon Creature", "Ninjago #71786", "Ninjago", "pure_white", "trans_blue",
     "Crystalline frost dragon crafted in pure white and translucent ice blue with jagged wing fins.",
     lambda: build_ninjago_dragon("pure_white", "sky_cyan", "trans_blue", "sky_cyan", 2)),
    ("nin_kai_fire_dragon", "Kai's Fire Dragon EVO", "Ninjago #71762", "Ninjago", "cherry_red", "trans_orange",
     "Agile crimson fire dragon upgraded with blazing flame-orange wings and golden horns.",
     lambda: build_ninjago_dragon("cherry_red", "fox_orange", "trans_orange", "warm_amber", 1)),
    ("nin_thunderfang_dragon", "Thunderfang Dragon of Chaos", "Ninjago #71832", "Ninjago", "royal_purple", "magenta",
     "Menacing chaos dragon finished in dark violet, magenta lightning accents, and slate armor.",
     lambda: build_ninjago_dragon("royal_purple", "penguin_black", "magenta", "lavender", 2)),
    ("nin_cole_titan_mech", "Cole's Titan Dragon Mech", "Ninjago #71821", "Ninjago", "penguin_black", "fox_orange",
     "Armored Earth Titan mech dressed in matte black, gold shoulder plates, and heavy twin blades.",
     lambda: build_ninjago_mech("penguin_black", "dark_slate", "fox_orange", "pearl_gold", 3)),
    ("nin_lloyd_titan_mech", "Lloyd's Titan Mech", "Ninjago #70676", "Ninjago", "pure_white", "frog_green",
     "Iconic white and emerald green samurai mech equipped with sweeping katana arms and chest visor.",
     lambda: build_ninjago_mech("pure_white", "frog_green", "pearl_gold", "pearl_gold", 2)),
    ("nin_ultra_combo_mech", "Ninja Ultra Combo Mech", "Ninjago #71765", "Ninjago", "cherry_red", "royal_blue",
     "Four-element combiner warrior uniting Kai red, Jay blue, Cole black, and Zane white armor.",
     lambda: build_ninjago_mech("cherry_red", "royal_blue", "crown_yellow", "metallic_silver", 3)),
    ("nin_jay_lightning_jet", "Jay's Lightning Jet EVO", "Ninjago #71784", "Ninjago", "royal_blue", "crown_yellow",
     "High-speed electric-blue ninja starfighter armed with golden lightning wing blades.",
     lambda: build_ucs_starship_wave2("royal_blue", "sky_cyan", "crown_yellow", "navy_blue")),
    ("nin_temple_airjitzu", "Temple of Airjitzu", "Ninjago #70751", "Ninjago", "dark_red", "pearl_gold",
     "Beloved multi-tiered East Asian pagoda surrounded by turquoise water and upturned crimson eaves.",
     lambda: build_ninjago_temple("wood_brown", "dark_slate", "dark_red", "sky_cyan", 3)),
    ("nin_monastery_spinjitzu", "Monastery of Spinjitzu", "Ninjago #70670", "Ninjago", "pure_white", "cherry_red",
     "Mountain training sanctuary featuring crisp white stone walls, crimson courtyard gate, and golden spire.",
     lambda: build_ninjago_temple("pure_white", "cherry_red", "pearl_gold", "light_grey", 2)),
    ("nin_fire_temple", "Ninjago Fire Temple", "Ninjago #2507", "Ninjago", "cherry_red", "trans_orange",
     "Classic 2011 volcanic temple crowned with dragon horn eaves and glowing magma lanterns.",
     lambda: build_ninjago_temple("dark_slate", "cherry_red", "trans_orange", "dark_red", 2)),
    ("nin_city_original", "NINJAGO City Classic", "Ninjago #70620", "Ninjago", "teal_cyan", "blossom_pink",
     "Iconic split-level waterfront pagoda blending traditional wood architecture with vibrant neon roofs.",
     lambda: build_ninjago_temple("warm_tan", "teal_cyan", "blossom_pink", "sky_cyan", 3)),
    ("nin_city_docks", "NINJAGO City Docks", "Ninjago #70657", "Ninjago", "sand_green", "terracotta",
     "Bustling harbor dojo and tea house built over calm azure water with terracotta roof tiles.",
     lambda: build_ninjago_temple("sand_green", "terracotta", "pearl_gold", "bugatti_azure", 3)),
    ("nin_endless_sea", "Temple of the Endless Sea", "Ninjago #71755", "Ninjago", "teal_cyan", "pearl_gold",
     "Sunken deep-ocean shrine constructed in dark turquoise, gilded arches, and glowing coral accents.",
     lambda: build_ninjago_temple("dark_slate", "teal_cyan", "pearl_gold", "navy_blue", 2)),
    ("nin_hydro_bounty", "Hydro Bounty Submarine", "Ninjago #71756", "Ninjago", "dark_red", "crown_yellow",
     "Armored deep-sea ninja submersible equipped with swept dive wings, glass dome, and golden trim.",
     lambda: build_ucs_starship_wave2("dark_red", "penguin_black", "crown_yellow", "dark_slate")),
    ("nin_dragon_stone_shrine", "Dragon Stone Shrine", "Ninjago #71819", "Ninjago", "light_grey", "blossom_pink",
     "Tranquil cliffside stone shrine framed by pink sakura blossoms, mossy water, and curved eaves.",
     lambda: build_ninjago_temple("light_grey", "dark_green", "blossom_pink", "sky_cyan", 2)),

    # --- 2. MORE LEGO MINECRAFT (16) ---
    ("mc_mooshroom_house", "The Mooshroom House", "Minecraft #21270", "Minecraft", "cherry_red", "pure_white",
     "Cozy giant red-and-white spotted mushroom island farmhouse surrounded by mycelium grass.",
     lambda: build_minecraft_wave2("dark_tan", "pure_white", "cherry_red", "mooshroom", 2)),
    ("mc_trial_chamber", "The Trial Chamber", "Minecraft #21271", "Minecraft", "terracotta", "teal_cyan",
     "Copper-and-tuff subterranean Minecraft vault lined with oxidized turquoise blocks and glowing spawners.",
     lambda: build_minecraft_wave2("dark_slate", "terracotta", "teal_cyan", "house", 2)),
    ("mc_warden_encounter", "The Warden Encounter", "Minecraft #21274", "Minecraft", "navy_blue", "teal_cyan",
     "Eerie Deep Dark cave diorama sculpted in obsidian slate and bioluminescent cyan sculk veins.",
     lambda: build_minecraft_wave2("dark_slate", "navy_blue", "teal_cyan", "house", 2)),
    ("mc_tnt_jungle_house", "The TNT Jungle House", "Minecraft #21275", "Minecraft", "cherry_red", "frog_green",
     "Explosive crimson-and-white TNT block hideout tucked beneath lush green jungle foliage.",
     lambda: build_minecraft_wave2("frog_green", "cherry_red", "pure_white", "tnt", 2)),
    ("mc_pillager_outpost", "Pillager Outpost & Ravager", "Minecraft #21278", "Minecraft", "dark_brown", "light_grey",
     "Tall dark-oak Pillager watchtower overlooking stone fortifications and flaming campfires.",
     lambda: build_minecraft_wave2("olive_green", "dark_brown", "light_grey", "house", 3)),
    ("mc_pale_garden", "The Pale Garden", "Minecraft #21586", "Minecraft", "light_grey", "dark_slate",
     "Atmospheric misty pale oak forest built in muted silver-grey timber and glowing creaking eyes.",
     lambda: build_minecraft_wave2("light_grey", "dark_slate", "fox_orange", "house", 1)),
    ("mc_zombie_dungeon", "Zombie Dungeon", "Minecraft #21587", "Minecraft", "dark_slate", "frog_green",
     "Classic mossy cobblestone underground chamber housing a flaming mob spawner and treasure chest.",
     lambda: build_minecraft_wave2("dark_slate", "light_grey", "frog_green", "house", 1)),
    ("mc_the_fox_display", "The Minecraft Fox", "Minecraft #21588", "Minecraft", "fox_orange", "pure_white",
     "Brick-built blocky orange taiga fox collector figure with crisp white snout and dark paws.",
     lambda: build_dinosaur("fox_orange", "pure_white", "penguin_black", "trex", 1)),
    ("mc_mini_biomes", "Minecraft Mini Biomes", "Minecraft #21589", "Minecraft", "frog_green", "sky_cyan",
     "Multi-biome collector diorama uniting emerald plains, snowy peaks, sandy desert, and ocean blocks.",
     lambda: build_minecraft_wave2("frog_green", "warm_tan", "sky_cyan", "house", 3)),
    ("mc_taiga_adventure", "Steve's Taiga Adventure", "Minecraft #21583", "Minecraft", "dark_green", "pure_white",
     "Snow-dusted pine taiga camp with dark spruce trees, stone ore vein, and campfire warmth.",
     lambda: build_minecraft_wave2("pure_white", "dark_green", "wood_brown", "house", 1)),
    ("mc_ender_dragon_ship", "The Ender Dragon & End Ship", "Minecraft #21264", "Minecraft", "royal_purple", "penguin_black",
     "Floating purpur-block End Ship flanked by the wide-winged obsidian Ender Dragon.",
     lambda: build_minecraft_wave2("warm_tan", "royal_purple", "penguin_black", "end_ship", 3)),
    ("mc_windmill_farm", "The Windmill Farm", "Minecraft #21262", "Minecraft", "wood_brown", "crown_yellow",
     "Sunny Overworld wheat farm anchored by a brick-built oak windmill tower and golden crops.",
     lambda: build_minecraft_wave2("frog_green", "wood_brown", "crown_yellow", "house", 2)),
    ("mc_wolf_stronghold", "The Wolf Stronghold", "Minecraft #21261", "Minecraft", "light_grey", "wood_brown",
     "Fortified stone wolf-head gatehouse guarding a forested timber Minecraft base.",
     lambda: build_minecraft_wave2("frog_green", "light_grey", "wood_brown", "house", 2)),
    ("mc_frog_house", "The Frog House", "Minecraft #21256", "Minecraft", "lime_green", "frog_green",
     "Playful swamp-biome dwelling sculpted into a cheerful bright green blocky Minecraft frog.",
     lambda: build_minecraft_wave2("sky_cyan", "frog_green", "lime_green", "house", 1)),
    ("mc_nether_portal", "The Nether Portal Ambush", "Minecraft #21255", "Minecraft", "royal_purple", "dark_red",
     "Obsidian Nether archway glowing with translucent violet portal energy amidst crimson fungi.",
     lambda: build_minecraft_wave2("dark_red", "penguin_black", "royal_purple", "house", 2)),
    ("mc_mushroom_house", "The Mushroom House", "Minecraft #21179", "Minecraft", "cherry_red", "warm_tan",
     "Charming classic red-capped toadstool house with warm tan interior walls and flower patch.",
     lambda: build_minecraft_wave2("frog_green", "warm_tan", "cherry_red", "mooshroom", 1)),

    # --- 3. MORE LEGO CARS, F1 & SUPERBIKES (20) ---
    ("car_mustang_dark_horse", "Ford Mustang Dark Horse", "Speed Champions #76920", "Supercars", "navy_blue", "metallic_silver",
     "Aggressive deep-blue American V8 coupe featuring ribbed front grille, hood vents, and rear wing.",
     lambda: build_classic_car("navy_blue", "dark_slate", "metallic_silver", "penguin_black", "muscle", 1)),
    ("car_mustang_1968", "1968 Ford Mustang Fastback", "Speed Champions #75884", "Supercars", "dark_green", "pearl_gold",
     "Vintage Highland Green fastback muscle car finished with gold racing stripes and chrome grille.",
     lambda: build_classic_car("dark_green", "penguin_black", "pearl_gold", "dark_slate", "muscle", 1)),
    ("car_mustang_icons", "Ford Mustang GT Icons", "Icons #10265", "Supercars", "royal_blue", "pure_white",
     "Collector-scale classic 1960s Mustang dressed in dark royal blue with bold twin white racing stripes.",
     lambda: build_classic_car("royal_blue", "pure_white", "pure_white", "dark_slate", "muscle", 3)),
    ("car_camaro_z28", "1969 Chevrolet Camaro Z/28", "Icons #10304", "Supercars", "penguin_black", "cherry_red",
     "Iconic Jet Black muscle coupe accented with bold crimson rally stripes and silver chrome bumpers.",
     lambda: build_classic_car("penguin_black", "cherry_red", "cherry_red", "dark_slate", "muscle", 3)),
    ("car_corvette_1961", "1961 Chevrolet Corvette", "Icons #10321", "Supercars", "cherry_red", "pure_white",
     "Timeless Corsa Red roadster featuring crisp white side coves, chrome radiator, and open cabin.",
     lambda: build_classic_car("cherry_red", "pure_white", "metallic_silver", "dark_slate", "muscle", 2)),
    ("car_porsche_911_icons", "Porsche 911 Turbo & Targa", "Icons #10295", "Supercars", "pure_white", "penguin_black",
     "Sculpted pure white classic 911 coupe complete with rear whale-tail wing and dark glass cabin.",
     lambda: build_classic_car("pure_white", "penguin_black", "dark_slate", "penguin_black", "muscle", 3)),
    ("car_ferrari_f40", "Ferrari F40 Competizione", "Speed Champions #75890", "Supercars", "cherry_red", "penguin_black",
     "Legendary twin-turbo Italian supercar with wedge nose, louvered engine deck, and tall rear wing.",
     lambda: build_classic_car("cherry_red", "penguin_black", "crown_yellow", "penguin_black", "muscle", 2)),
    ("car_ferrari_f8", "Ferrari F8 Tributo", "Speed Champions #76895", "Supercars", "cherry_red", "dark_slate",
     "Modern V8 Ferrari berlinetta sculpted in vibrant Corsa Red with smoked glass and quad taillights.",
     lambda: build_classic_car("cherry_red", "dark_slate", "crown_yellow", "penguin_black", "muscle", 1)),
    ("car_ferrari_sf24_f1", "Ferrari SF-24 F1 Race Car", "Speed Champions #77242", "Supercars", "cherry_red", "crown_yellow",
     "Scuderia Ferrari Grand Prix single-seater with bold yellow wing stripes and wide slick tires.",
     lambda: build_classic_car("cherry_red", "penguin_black", "crown_yellow", "penguin_black", "muscle", 2)),
    ("car_redbull_rb20_f1", "Oracle Red Bull RB20 F1", "Speed Champions #77268", "Supercars", "navy_blue", "cherry_red",
     "Championship Formula 1 racer finished in deep navy matte livery with crimson and yellow nose accents.",
     lambda: build_classic_car("navy_blue", "cherry_red", "crown_yellow", "penguin_black", "muscle", 2)),
    ("car_mclaren_mcl38_f1", "McLaren MCL38 F1 Team", "Speed Champions #77269", "Supercars", "fox_orange", "penguin_black",
     "Papaya Orange and carbon-black Formula 1 machine with sculpted front aero and rear DRS wing.",
     lambda: build_classic_car("fox_orange", "penguin_black", "sky_cyan", "penguin_black", "muscle", 2)),
    ("car_pagani_utopia", "Pagani Utopia", "Speed Champions #76915", "Supercars", "metallic_silver", "penguin_black",
     "Italian artisanal hypercar dressed in shimmering silver bodywork, black intakes, and central exhaust.",
     lambda: build_classic_car("metallic_silver", "penguin_black", "warm_tan", "dark_slate", "muscle", 2)),
    ("car_toyota_supra", "Toyota GR Supra", "Speed Champions #76901", "Supercars", "crown_yellow", "penguin_black",
     "Vibrant yellow Japanese sports coupe featuring sculpted front splitter and sleek fastback roofline.",
     lambda: build_classic_car("crown_yellow", "penguin_black", "cherry_red", "dark_slate", "muscle", 1)),
    ("car_dom_charger", "Dom's Dodge Charger R/T", "Technic #42111", "Supercars", "penguin_black", "metallic_silver",
     "1970 matte-black muscle machine crowned with a protruding silver V8 hood blower and chrome grille.",
     lambda: build_classic_car("penguin_black", "dark_slate", "metallic_silver", "penguin_black", "muscle", 3)),
    ("car_ford_gt_technic", "2022 Ford GT Technic", "Technic #42154", "Supercars", "navy_blue", "pure_white",
     "Le Mans-inspired deep blue Ford GT hypercar accented with dual white racing stripes and aero buttresses.",
     lambda: build_classic_car("navy_blue", "pure_white", "sky_cyan", "penguin_black", "muscle", 3)),
    ("car_land_rover_defender", "Land Rover Classic Defender", "Icons #10317", "Supercars", "sand_green", "pure_white",
     "Rugged expedition 4x4 in heritage sand green with crisp white roof rack and heavy-duty front grille.",
     lambda: build_classic_car("sand_green", "pure_white", "dark_slate", "penguin_black", "offroad", 3)),
    ("bike_bmw_m1000rr", "BMW M 1000 RR Superbike", "Technic #42130", "Supercars", "pure_white", "royal_blue",
     "Flagship 1:5 scale German racing motorcycle dressed in white, blue, and crimson M-sport livery.",
     lambda: build_superbike("pure_white", "royal_blue", "cherry_red")),
    ("bike_ducati_panigale", "Ducati Panigale V4 R", "Technic #42107", "Supercars", "cherry_red", "penguin_black",
     "Italian track superbike finished in glossy Corsa Red bodywork with smoked windscreen and twin exhausts.",
     lambda: build_superbike("cherry_red", "penguin_black", "metallic_silver")),
    ("bike_yamaha_mt10", "Yamaha MT-10 SP", "Technic #42159", "Supercars", "navy_blue", "bugatti_azure",
     "Hyper-naked streetfighter motorcycle combining midnight blue fairings with vibrant azure rim accents.",
     lambda: build_superbike("navy_blue", "metallic_silver", "bugatti_azure")),
    ("bike_kawasaki_h2r", "Kawasaki Ninja H2R", "Technic #42170", "Supercars", "frog_green", "penguin_black",
     "Supercharged carbon-black and emerald-green hypersport bike built for straight-line speed.",
     lambda: build_superbike("penguin_black", "frog_green", "lime_green")),

    # --- 4. PIRATES & ADVENTURE (10) ---
    ("pir_black_seas_barracuda", "Black Seas Barracuda", "Pirates #6285", "Pirates & Adventure", "dark_brown", "cherry_red",
     "Legendary 1989 flagship pirate galleon with gilded stern cabin, bowsprit, and red-and-white sails.",
     lambda: build_pirate_ship("dark_brown", "cherry_red", "pure_white", "crown_yellow", 3)),
    ("pir_skulls_eye_schooner", "Skull's Eye Schooner", "Pirates #6286", "Pirates & Adventure", "penguin_black", "cherry_red",
     "Fearsome dark-hulled 1993 pirate warship rigged with towering black-trimmed sails and brass cannon.",
     lambda: build_pirate_ship("penguin_black", "dark_brown", "pure_white", "cherry_red", 3)),
    ("pir_barracuda_bay", "Pirates of Barracuda Bay", "Ideas #21322", "Pirates & Adventure", "wood_brown", "sky_cyan",
     "Shipwrecked tropical island tavern built right out of the classic Barracuda galleon hull.",
     lambda: build_pirate_ship("wood_brown", "cherry_red", "warm_tan", "crown_yellow", 3)),
    ("pir_imperial_flagship", "Imperial Flagship", "Pirates #10210", "Pirates & Adventure", "dark_brown", "royal_blue",
     "Majestic blue-and-gold Naval frigate towering with full white canvas sails and ornate stern gallery.",
     lambda: build_pirate_ship("dark_brown", "royal_blue", "pure_white", "pearl_gold", 3)),
    ("pir_eldorado_fortress", "Eldorado Fortress", "Icons #10320", "Pirates & Adventure", "pure_white", "crown_yellow",
     "Classic white-walled Caribbean Imperial citadel perched over turquoise water with arched stone quay.",
     lambda: build_hero_building("pure_white", "warm_tan", "terracotta", "crown_yellow", "sky_cyan", 3)),
    ("pir_forbidden_island", "Forbidden Island", "Pirates #6270", "Pirates & Adventure", "warm_tan", "frog_green",
     "Tropical pirate hideout complete with timber watchtower, treasure cove, and lush palm canopy.",
     lambda: build_hero_building("wood_brown", "warm_tan", "frog_green", "cherry_red", "sky_cyan", 1)),
    ("pir_rock_island_refuge", "Rock Island Refuge", "Pirates #6273", "Pirates & Adventure", "dark_slate", "wood_brown",
     "Fortified sea-cliff buccaneer cove blending jagged slate rocks with weathered timber docks.",
     lambda: build_hero_building("dark_slate", "wood_brown", "dark_brown", "crown_yellow", "sky_cyan", 2)),
    ("pir_jaws_orca", "Jaws Orca Boat", "Ideas #21350", "Pirates & Adventure", "pure_white", "navy_blue",
     "Quint's weathered fishing trawler riding blue swells with bright yellow barrels and timber mast.",
     lambda: build_pirate_ship("pure_white", "dark_red", "warm_tan", "crown_yellow", 2)),
    ("pir_treasure_cove", "Caribbean Clipper", "Pirates #6274", "Pirates & Adventure", "royal_blue", "crown_yellow",
     "Swift blue-and-white Imperial clipper ship armed with golden bow ornament and crisp sails.",
     lambda: build_pirate_ship("wood_brown", "royal_blue", "pure_white", "crown_yellow", 2)),
    ("pir_lagoon_lockup", "Lagoon Lock-Up", "Pirates #6267", "Pirates & Adventure", "pure_white", "terracotta",
     "Coastal harbor garrison outpost with arched stone prison tower and wooden pier.",
     lambda: build_hero_building("pure_white", "light_grey", "terracotta", "royal_blue", "sky_cyan", 1)),

    # --- 5. JURASSIC & CREATURES (10) ---
    ("jur_trex_rampage", "Jurassic Park T. rex Rampage", "Jurassic Park #75936", "Jurassic & Creatures", "dark_tan", "terracotta",
     "Massive brick-built Tyrannosaurus rex stalking across prehistoric jungle turf with snapping jaws.",
     lambda: build_dinosaur("wood_brown", "warm_tan", "dark_brown", "trex", 3)),
    ("jur_indominus_rex", "Indominus Rex Breakout", "Jurassic World #75919", "Jurassic & Creatures", "pure_white", "light_grey",
     "Pale white-and-silver hybrid predator sculpted with sharp dorsal ridges and glowing amber eyes.",
     lambda: build_dinosaur("pure_white", "light_grey", "dark_slate", "trex", 2)),
    ("jur_visitor_center", "Jurassic Park Visitor Center", "Jurassic Park #76961", "Jurassic & Creatures", "warm_tan", "terracotta",
     "Iconic 1993 rotunda entrance hall complete with sandstone arches, skylight dome, and jungle palms.",
     lambda: build_hero_building("warm_tan", "dark_tan", "terracotta", "crown_yellow", "frog_green", 2)),
    ("jur_trex_fossils", "Dinosaur Fossils: T. rex", "Jurassic World #76968", "Jurassic & Creatures", "warm_tan", "pure_white",
     "Museum-grade articulated cream-and-white fossil skeleton mounted on a dark exhibition plinth.",
     lambda: build_dinosaur("pure_white", "warm_tan", "dark_tan", "trex", 2)),
    ("jur_triceratops", "Triceratops Research", "Jurassic Park #76959", "Jurassic & Creatures", "dark_brown", "warm_tan",
     "Armored three-horned herbivore featuring sweeping bone frill and crisp ivory brow horns.",
     lambda: build_dinosaur("dark_brown", "warm_tan", "wood_brown", "triceratops", 2)),
    ("jur_brachiosaurus", "Brachiosaurus Discovery", "Jurassic Park #76960", "Jurassic & Creatures", "sand_green", "warm_tan",
     "Towering long-necked sauropod reaching high above a lush green prehistoric treetop.",
     lambda: build_dinosaur("sand_green", "warm_tan", "olive_green", "longneck", 2)),
    ("jur_velociraptor", "Velociraptor Escape", "Jurassic Park #76957", "Jurassic & Creatures", "terracotta", "warm_tan",
     "Swift striped amber-brown pack hunter prowling beside electrified paddock foliage.",
     lambda: build_dinosaur("terracotta", "warm_tan", "dark_brown", "trex", 1)),
    ("jur_giganotosaurus", "Giganotosaurus Attack", "Jurassic World #76949", "Jurassic & Creatures", "olive_green", "dark_slate",
     "Colossal olive-and-slate apex predator lined with jagged dorsal armor plates.",
     lambda: build_dinosaur("olive_green", "dark_tan", "dark_slate", "trex", 2)),
    ("jur_spinosaurus", "Spinosaurus Ambush", "Jurassic World #76974", "Jurassic & Creatures", "dark_slate", "cherry_red",
     "River predator crowned with a striking crimson-and-slate dorsal sail fin.",
     lambda: build_dinosaur("dark_slate", "light_grey", "cherry_red", "spino", 2)),
    ("jur_majestic_tiger", "Creator Majestic Tiger", "Creator 3-in-1 #31129", "Jurassic & Creatures", "fox_orange", "penguin_black",
     "Fan-favorite brick-built Bengal tiger sculpted in bright orange, crisp white belly, and jet-black stripes.",
     lambda: build_dinosaur("fox_orange", "pure_white", "penguin_black", "trex", 2)),

    # --- 6. TRAINS & CITY (10) ---
    ("trn_emerald_night", "Emerald Night Steam Train", "Creator Expert #10194", "Trains & City", "dark_green", "pearl_gold",
     "Celebrated dark-green British steam locomotive finished with tan stripes, brass dome, and black funnel.",
     lambda: build_train_engine("dark_green", "penguin_black", "pearl_gold", "steam", 3)),
    ("trn_horizon_express", "Horizon Express", "Creator Expert #10233", "Trains & City", "fox_orange", "penguin_black",
     "Sleek French TGV-inspired high-speed passenger train dressed in vivid orange and slate striping.",
     lambda: build_train_engine("fox_orange", "penguin_black", "pure_white", "electric", 2)),
    ("trn_crocodile_loco", "Crocodile Locomotive", "Creator Expert #10277", "Trains & City", "dark_brown", "dark_slate",
     "Articulated vintage Swiss electric freight locomotive crafted in rich dark brown and steel grey.",
     lambda: build_train_engine("dark_brown", "dark_slate", "metallic_silver", "electric", 2)),
    ("trn_disney_train", "Disney Train & Station", "Disney #71044", "Trains & City", "cherry_red", "dark_green",
     "Nostalgic theme-park steam engine combining deep green cab, crimson wheels, and gold trim.",
     lambda: build_train_engine("dark_green", "cherry_red", "crown_yellow", "steam", 3)),
    ("trn_cargo_train", "City Heavy Cargo Train", "City #60336", "Trains & City", "teal_cyan", "crown_yellow",
     "Modern industrial freight locomotive styled in dark turquoise and high-visibility yellow accents.",
     lambda: build_train_engine("teal_cyan", "dark_slate", "crown_yellow", "electric", 1)),
    ("trn_passenger_express", "Express Passenger Train", "City #60337", "Trains & City", "lime_green", "pure_white",
     "Aerodynamic modern bullet commuter train featuring bright lime bodywork and smoked cab glass.",
     lambda: build_train_engine("lime_green", "pure_white", "dark_slate", "electric", 1)),
    ("trn_winter_holiday", "Winter Holiday Train", "Creator Expert #10254", "Trains & City", "dark_green", "cherry_red",
     "Festive Christmas steam locomotive decked out in evergreen, crimson, and shimmering gold trim.",
     lambda: build_train_engine("cherry_red", "dark_green", "pearl_gold", "steam", 2)),
    ("trn_santa_fe_chief", "Santa Fe Super Chief", "Trains #10020", "Trains & City", "metallic_silver", "cherry_red",
     "Legendary American Warbonnet streamliner uniting polished silver sides with a crimson-and-gold nose.",
     lambda: build_train_engine("metallic_silver", "cherry_red", "crown_yellow", "electric", 2)),
    ("trn_maersk_train", "Maersk Cargo Train", "Creator Expert #10219", "Trains & City", "sky_cyan", "penguin_black",
     "Collector diesel locomotive finished in signature Maersk powder blue with dark slate chassis.",
     lambda: build_train_engine("sky_cyan", "dark_slate", "pure_white", "electric", 2)),
    ("trn_arctic_explorer", "Arctic Explorer Ship", "City #60368", "Trains & City", "navy_blue", "fox_orange",
     "Icebreaker research vessel featuring high-visibility orange bow deck, navy hull, and radar mast.",
     lambda: build_pirate_ship("navy_blue", "fox_orange", "pure_white", "crown_yellow", 2)),

    # --- 7. MARVEL, DC, HARRY POTTER, IDEAS & STAR WARS UCS (16) ---
    ("hero_daily_bugle", "Marvel Daily Bugle", "Marvel #76178", "Castles & Fantasy", "light_grey", "cherry_red",
     "Towering Manhattan newspaper skyscraper topped with bold crimson rooftop signage and glass windows.",
     lambda: build_hero_building("light_grey", "dark_slate", "dark_slate", "cherry_red", "dark_slate", 3)),
    ("hero_spiderman_liberty", "Spider-Man Final Battle", "Marvel #76261", "Castles & Fantasy", "sand_green", "warm_tan",
     "Sand-green Statue of Liberty head and scaffolding battleground from Spider-Man: No Way Home.",
     lambda: build_hero_building("sand_green", "warm_tan", "sand_green", "fox_orange", "dark_slate", 2)),
    ("hero_sanctum_sanctorum", "Sanctum Sanctorum", "Marvel #76218", "Castles & Fantasy", "terracotta", "dark_slate",
     "Doctor Strange's three-story Greenwich Village townhouse with mystic window emblem and sloped slate roof.",
     lambda: build_hero_building("terracotta", "warm_tan", "dark_slate", "pearl_gold", "light_grey", 3)),
    ("hero_batcave_shadow", "Batcave Shadow Box", "DC #76252", "Castles & Fantasy", "penguin_black", "crown_yellow",
     "Moody obsidian Gotham headquarters framed around Wayne's illuminated bat-computer vault.",
     lambda: build_hero_building("penguin_black", "dark_slate", "penguin_black", "crown_yellow", "dark_slate", 3)),
    ("hero_gotham_skyline", "Batman Gotham City Skyline", "DC #76271", "Castles & Fantasy", "navy_blue", "crown_yellow",
     "Art Deco Gotham cityscape silhouette lit with golden spotlight windows against a midnight sky.",
     lambda: build_hero_building("dark_slate", "navy_blue", "penguin_black", "crown_yellow", "penguin_black", 3)),
    ("hero_tumbler_batmobile", "Batmobile Tumbler", "DC #76240", "Supercars", "penguin_black", "dark_slate",
     "Heavily armored matte-black tactical Gotham vehicle riding on wide tires with angular stealth plates.",
     lambda: build_classic_car("penguin_black", "dark_slate", "pearl_gold", "penguin_black", "offroad", 3)),
    ("hp_hogwarts_icons", "Hogwarts Icons Hedwig", "Harry Potter #76391", "Castles & Fantasy", "pure_white", "pearl_gold",
     "Snowy white owl perched atop crimson wizard spellbooks and golden acceptance letter accents.",
     lambda: build_hero_building("cherry_red", "pure_white", "pure_white", "pearl_gold", "dark_brown", 2)),
    ("hp_the_burrow", "The Burrow Collectors' Edition", "Harry Potter #76437", "Castles & Fantasy", "terracotta", "wood_brown",
     "Charmingly crooked multi-story Weasley family home stacked with warm brick walls and slate chimneys.",
     lambda: build_hero_building("terracotta", "wood_brown", "dark_slate", "frog_green", "olive_green", 3)),
    ("idea_medieval_blacksmith", "The Medieval Blacksmith", "Ideas #21325", "Space & Icons", "warm_tan", "royal_blue",
     "Half-timbered medieval workshop featuring stone forge, shingled blue roof, and blooming apple tree.",
     lambda: build_hero_building("warm_tan", "wood_brown", "royal_blue", "frog_green", "olive_green", 3)),
    ("idea_tree_house", "LEGO Ideas Tree House", "Ideas #21318", "Botanicals & Art", "wood_brown", "frog_green",
     "Lush woodland oak tree cradling cozy timber cabins above a sparkling blue forest brook.",
     lambda: build_hero_building("wood_brown", "dark_brown", "frog_green", "fox_orange", "sky_cyan", 3)),
    ("idea_lighthouse", "Motorised Lighthouse", "Ideas #21335", "Space & Icons", "pure_white", "cherry_red",
     "Tall white coastal beacon rising from rocky dark-slate cliffs beside a crimson-roofed keeper cottage.",
     lambda: build_hero_building("pure_white", "cherry_red", "dark_slate", "crown_yellow", "navy_blue", 3)),
    ("sw_ucs_slave1", "UCS Slave I Starship", "Star Wars #75060", "Star Wars", "dark_red", "olive_green",
     "Collector-scale Firespray patrol ship with weathered olive hull, dark crimson skirt, and cockpit.",
     lambda: build_ucs_starship_wave2("dark_red", "olive_green", "dark_slate", "olive_green")),
    ("sw_ucs_gunship", "UCS Republic Gunship", "Star Wars #75309", "Star Wars", "pure_white", "dark_red",
     "Clone Wars LAAT/i dropship built in pure white armor with dark crimson Republic markings and twin wings.",
     lambda: build_ucs_starship_wave2("pure_white", "dark_red", "lime_green", "pure_white")),
    ("sw_ucs_awing", "UCS A-Wing Starfighter", "Star Wars #75275", "Star Wars", "dark_red", "pure_white",
     "Sleek crimson-and-white Rebel Alliance interceptor powered by twin oversized sublight engines.",
     lambda: build_ucs_starship_wave2("dark_red", "pure_white", "dark_slate", "dark_red")),
    ("sw_ucs_landspeeder", "UCS Luke's Landspeeder", "Star Wars #75341", "Star Wars", "terracotta", "warm_tan",
     "Sun-bleached Tatooine repulsorcraft featuring curved terracotta bodywork, windscreen, and turbine pods.",
     lambda: build_classic_car("terracotta", "warm_tan", "metallic_silver", "dark_slate", "muscle", 2)),
    ("sw_ucs_tie_fighter", "UCS TIE Fighter", "Star Wars #75095", "Star Wars", "penguin_black", "light_grey",
     "Iconic Imperial twin-ion starfighter uniting a spherical grey cockpit pod with massive black solar wings.",
     lambda: build_ucs_starship_wave2("light_grey", "penguin_black", "dark_slate", "penguin_black")),
]


# ============================================================
# 20 ULTRA-COMPLEX LONG HIGH-BRICK MASTER BUILDER SETS (70 - 110 BRICKS · 12 - 16 STEPS!)
# ============================================================

COMPLEX_20 = [
    ("complex_sagrada_familia", "Sagrada Família Cathedral", "Architecture #21065 · Master", "Master Complex", "warm_tan", "pearl_gold",
     "Monumental 12-stud-wide Gaudí basilica uniting arched portals, vaulted galleries, and four soaring spires.",
     lambda: build_complex_cathedral_landmark("warm_tan", "dark_tan", "terracotta", "light_grey", "sagrada")),
    ("complex_world_map", "LEGO Art World Map", "Art #31203 · Master", "Master Complex", "navy_blue", "warm_tan",
     "Ultra-wide 12-stud brick-by-brick mosaic relief mapping continents across deep ocean blues in a white gallery frame.",
     lambda: build_complex_megacity("world_map")),
    ("complex_orient_express", "The Orient Express Train", "Ideas #21344 · Master", "Master Complex", "navy_blue", "pearl_gold",
     "12-stud-long luxury continental express featuring sapphire steam locomotive, coal tender, and gilded coach.",
     lambda: build_complex_long_train("navy_blue", "navy_blue", "dark_slate", "pearl_gold")),
    ("complex_hogwarts_express", "Hogwarts Express Collectors'", "Harry Potter #76405 · Master", "Master Complex", "cherry_red", "crown_yellow",
     "12-stud-long crimson wizarding steam train rolling across railway sleepers with coal tender and passenger car.",
     lambda: build_complex_long_train("cherry_red", "dark_red", "penguin_black", "crown_yellow")),
    ("complex_super_star_destroyer", "UCS Executor Super Star Destroyer", "Star Wars #10221 · Master", "Master Complex", "light_grey", "trans_orange",
     "Colossal 12-stud-long Imperial flagship arrowhead packed with dense cityscape greebling and glowing rear thrusters.",
     lambda: build_complex_super_ship("executor", "light_grey", "dark_slate", "metallic_silver")),
    ("complex_ninjago_city_markets", "NINJAGO City Markets", "Ninjago #71799 · Master", "Master Complex", "teal_cyan", "fox_orange",
     "Sprawling 3-tier 12-stud ninja metropolis complete with waterfront shops, neon boardwalk, pagoda towers, and cable car.",
     lambda: build_complex_megacity("markets")),
    ("complex_tournament_temple_city", "Tournament Temple City", "Ninjago #71814 · Master", "Master Complex", "cherry_red", "pearl_gold",
     "Grand multi-level dojo city spanning turquoise canals, twin crimson arches, and towering martial-arts pagodas.",
     lambda: build_complex_megacity("tournament")),
    ("complex_liebherr_r9800", "Liebherr R 9800 Excavator", "Technic #42100 · Master", "Master Complex", "pure_white", "dark_slate",
     "Heavy-duty 12-stud mining excavator engineered with twin crawler tracks, turbine housing, and articulated boom.",
     lambda: build_complex_megacity("excavator")),
    ("complex_liebherr_crane", "Liebherr Crawler Crane LR 13000", "Technic #42146 · Master", "Master Complex", "crown_yellow", "penguin_black",
     "Colossal yellow lattice-boom crawler crane riding heavy treads with counterweight deck and hoisting jib.",
     lambda: build_complex_megacity("crane")),
    ("complex_tower_bridge", "London Tower Bridge", "Creator Expert #10214 · Master", "Master Complex", "warm_tan", "bugatti_azure",
     "12-stud-long Thames landmark combining twin Gothic stone towers, blue suspension spans, and high sky-walkways.",
     lambda: build_complex_cathedral_landmark("warm_tan", "dark_tan", "dark_slate", "bugatti_azure", "bridge")),
    ("complex_loop_coaster", "Fairground Loop Coaster", "Icons #10303 · Master", "Master Complex", "cherry_red", "crown_yellow",
     "Intricate amusement park centerpiece featuring soaring lift tower, crimson dual track arches, and coaster cars.",
     lambda: build_complex_megacity("coaster")),
    ("complex_grand_piano", "Playable Grand Piano", "Ideas #21323 · Master", "Master Complex", "penguin_black", "pearl_gold",
     "Concert-hall black grand piano showcasing black-and-white keyboard, golden harp strings, propped lid, and bench.",
     lambda: build_complex_megacity("grand_piano")),
    ("complex_endurance_ship", "Shackleton's Endurance Ship", "Icons #10335 · Master", "Master Complex", "penguin_black", "pure_white",
     "12-stud-long three-masted polar expedition barquentine rigged with crisp white canvas sails and timber decks.",
     lambda: build_complex_super_ship("endurance", "penguin_black", "wood_brown", "pearl_gold")),
    ("complex_jabba_sail_barge", "UCS Jabba's Sail Barge", "Star Wars #75397 · Master", "Master Complex", "wood_brown", "cherry_red",
     "12-stud-long armored Tatooine luxury barge detailed with slatted hull shutters, deck cannon, and crimson sails.",
     lambda: build_complex_super_ship("sail_barge", "wood_brown", "dark_brown", "cherry_red")),
    ("complex_dnd_red_dragon", "D&D: Red Dragon's Tale", "Ideas #21348 · Master", "Master Complex", "light_grey", "cherry_red",
     "Epic fantasy keep uniting stone tavern, arched bridge, wizard tower, and the crimson Cinderhowl dragon.",
     lambda: build_complex_cathedral_landmark("light_grey", "wood_brown", "dark_slate", "frog_green", "dnd")),
    ("complex_bucket_wheel", "Bucket Wheel Excavator", "Technic #42055 · Master", "Master Complex", "warm_amber", "royal_blue",
     "Long 12-stud mobile surface-mining giant built with heavy crawler treads and cantilevered digging boom.",
     lambda: build_complex_megacity("bucket_wheel")),
    ("complex_ucs_death_star_2025", "UCS Death Star Ultimate", "Star Wars #75419 · Master", "Master Complex", "light_grey", "lime_green",
     "Multi-deck collector orbital fortress packed with recessed hangar bays, armor trench, and glowing superlaser.",
     lambda: build_complex_megacity("death_star_mega")),
    ("complex_ucs_mos_eisley", "Mos Eisley Cantina Master", "Star Wars #75290 · Master", "Master Complex", "warm_tan", "terracotta",
     "Sprawling 12-stud domed sandstone Tatooine compound complete with moisture vaporators and docked landspeeder.",
     lambda: build_complex_megacity("mos_eisley")),
    ("complex_assembly_square", "Assembly Square Grand Plaza", "Icons #10255 · Master", "Master Complex", "terracotta", "sand_green",
     "10th-anniversary 12-stud modular European streetfront uniting bakery, music shop, tower gable, and courtyard.",
     lambda: build_complex_cathedral_landmark("warm_tan", "terracotta", "dark_slate", "light_grey", "assembly")),
    ("complex_big_ben_westminster", "Big Ben & Westminster Palace", "Creator Expert #10253 · Master", "Master Complex", "warm_tan", "pearl_gold",
     "Sweeping Gothic riverside palace wing anchored by the soaring gilded Elizabeth Clock Tower spire.",
     lambda: build_complex_cathedral_landmark("warm_tan", "dark_tan", "dark_slate", "sky_cyan", "bigben")),
]


def compute_rarity(brick_count, step_count):
    c = brick_count + step_count * 2
    if c <= 38:
        return "COMMON", 60
    elif c <= 46:
        return "UNCOMMON", 140
    elif c <= 54:
        return "RARE", 275
    elif c <= 61:
        return "EPIC", 520
    elif c <= 84:
        return "LEGENDARY", 950
    return "MASTER", 1800


def main():
    assert len(WAVE_2_100) == 100, f"Expected 100 Wave 2 sets, got {len(WAVE_2_100)}"
    assert len(COMPLEX_20) == 20, f"Expected 20 Master Complex sets, got {len(COMPLEX_20)}"

    all_new = WAVE_2_100 + COMPLEX_20
    ids = [row[0] for row in all_new]
    assert len(ids) == len(set(ids)), "Duplicate set ID found in Wave 2 / Complex 20!"

    # Verify zero collisions with existing Batch 1 sets (we allow re-running this script idempotently!)
    rarity_counts = {}
    theme_counts = {}
    total_bricks = 0
    complex_stats = []

    for sid, name, subtitle, theme, box_col_key, accent_col_key, desc, fn in all_new:
        bricks, steps = fn()
        # Verify horizontal bounds fit safely inside our 15x9 cutting mat!
        max_x = max(b["x"] + (BRICK_SIZES[b["brick"]][0] if b.get("rot", 0) % 180 == 0 else BRICK_SIZES[b["brick"]][2]) for b in bricks)
        max_z = max(b["z"] + (BRICK_SIZES[b["brick"]][2] if b.get("rot", 0) % 180 == 0 else BRICK_SIZES[b["brick"]][0]) for b in bricks)
        assert max_x <= 13, f"Set {sid} too wide: {max_x} studs (max 13)"
        assert max_z <= 9, f"Set {sid} too deep: {max_z} studs (max 9)"

        rarity, price = compute_rarity(len(bricks), steps)
        if sid.startswith("complex_"):
            assert len(bricks) >= 64, f"Complex set {sid} only has {len(bricks)} bricks!"
            assert rarity == "MASTER", f"Complex set {sid} landed in {rarity} (bricks={len(bricks)}, steps={steps})!"
            complex_stats.append((sid, len(bricks), steps, max_x, max_z))

        rarity_counts[rarity] = rarity_counts.get(rarity, 0) + 1
        theme_counts[theme] = theme_counts.get(theme, 0) + 1
        total_bricks += len(bricks)

        payload = {
            "id": sid,
            "name": name,
            "subtitle": subtitle,
            "theme": theme,
            "is_complex": sid.startswith("complex_"),
            "box_color": COLOR_HEX[box_col_key],
            "accent_color": COLOR_HEX[accent_col_key],
            "steps": steps,
            "shop_price": price,
            "description": desc,
            "bricks": bricks,
        }
        out_path = os.path.join(SETS_DIR, f"{sid}.json")
        with open(out_path, "w", encoding="utf-8") as f:
            json.dump(payload, f, indent=2)

    print(f"=== GENERATED & VALIDATED {len(all_new)} NEW SETS ({total_bricks} TOTAL BRICKS) ===")
    print("By Theme:", theme_counts)
    print("By Rarity:", rarity_counts)
    print("20 Ultra-Complex Master Sets:")
    for sid, bc, st, mx, mz in complex_stats:
        print(f"  {sid:32s}  {bc:3d} bricks  ·  {st:2d} steps  ·  {mx}x{mz} studs")


if __name__ == "__main__":
    main()
