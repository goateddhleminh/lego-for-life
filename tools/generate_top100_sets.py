"""
Lego For Life — Top 100 Most Popular LEGO Sets Parametric Blueprint Compiler.
Builds 100 recognizable, structurally valid (zero-overlap, zero-floating) brick-by-brick JSON sets
across 8 themes: Supercars, Minecraft, Star Wars, Gaming, Architecture, Botanicals & Art,
Fantasy & Castles, and NASA Space & Icons.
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
    "brick_2x4": (2, 3, 4),
    "brick_2x3": (2, 3, 3),
    "brick_2x2": (2, 3, 2),
    "brick_1x3": (1, 3, 3),
    "brick_1x2": (1, 3, 2),
    "brick_1x1": (1, 3, 1),
    "brick_1x1_snot": (1, 3, 1),
    "slope_1x2": (1, 3, 2),
    "slope_2x2": (2, 3, 2),
    "slope_1x1_cheese": (1, 2, 1),
    "slope_inv_1x2": (1, 3, 2),
    "slope_curved_1x2": (1, 2, 2),
    "tile_round_1x1_eye": (1, 1, 1),
    "tile_1x2": (1, 1, 2),
    "tile_2x2": (2, 1, 2),
    "cylinder_1x1": (1, 3, 1),
    "wheel_tire_1x2": (1, 3, 2),
    "windshield_2x2": (2, 3, 2),
    "arch_1x3": (1, 3, 3),
    "cone_1x1": (1, 3, 1),
    "cone_2x2": (2, 4, 2),
    "dish_2x2": (2, 1, 2),
    "wing_wedge_2x3": (2, 1, 3),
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
    """Strict voxel-checked builder guaranteeing zero collisions and 100% structural stacking support."""

    def __init__(self):
        self.occ = {}      # (x, y, z) -> brick index
        self.bricks = []   # list of dicts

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
        # Must rest on at least one stud column at y - 1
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
            # Auto-lift cleanly onto the highest occupied plate under footprint so bricks NEVER overlap or float!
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
        """Remap step numbers cleanly to contiguous 1..N while keeping bottom-to-top build order."""
        # Sort by (step, y) so every step builds cleanly upward
        self.bricks.sort(key=lambda b: (b["step"], b["y"]))
        # Compress steps cleanly into 1..target_steps
        n = len(self.bricks)
        steps = max(4, min(target_steps, max(4, n // 4)))
        for i, b in enumerate(self.bricks):
            b["step"] = min(steps, 1 + (i * steps) // n)
        return steps


# ============================================================
# 12 DISTINCT SCULPTED ARCHETYPE BUILDERS (ZERO GENERIC CUBES!)
# ============================================================

def build_supercar(primary, secondary, accent, trim="dark_slate", spoiler=True, luxury_tier=1, roof_beacon=None):
    """Sculpted Speed Champions / Technic Supercar with 4 rubber wheels, smoked windshield, nose slopes, lights & wing!"""
    b = LegoBuilder()
    # Step 1: Underbody chassis + 4 chunky sport wheels!
    b.place(1, "plate_2x4", trim, 1, 1, 0)
    b.place(1, "plate_2x4", trim, 1, 5, 0)
    b.place(1, "wheel_tire_1x2", "penguin_black", 0, 1, 0)
    b.place(1, "wheel_tire_1x2", "penguin_black", 3, 1, 0)
    b.place(1, "wheel_tire_1x2", "penguin_black", 0, 6, 0)
    b.place(1, "wheel_tire_1x2", "penguin_black", 3, 6, 0)

    # Step 2: Lower body core, front splitter & rear diffuser
    b.place(2, "plate_2x4", primary, 1, 1, 0)
    b.place(2, "plate_2x4", primary, 1, 5, 0)
    b.place(2, "plate_1x2", trim, 1, 8, 90)   # Front splitter lip
    b.place(2, "plate_1x2", trim, 1, 0, 90)   # Rear exhaust diffuser
    b.place(2, "brick_2x2", secondary, 1, 3, 0)
    b.place(2, "brick_1x2", primary, 1, 5, 90)

    # Step 3: Side body pods & wheel arches
    b.place(3, "plate_1x2", primary, 0, 3, 0)
    b.place(3, "plate_1x2", primary, 3, 3, 0)
    b.place(3, "slope_curved_1x2", primary, 0, 1, 180)
    b.place(3, "slope_curved_1x2", primary, 3, 1, 180)
    b.place(3, "slope_curved_1x2", primary, 0, 6, 0)
    b.place(3, "slope_curved_1x2", primary, 3, 6, 0)
    b.place(3, "brick_1x2", secondary, 0, 3, 0)
    b.place(3, "brick_1x2", secondary, 3, 3, 0)

    # Step 4: Sculpted aerodynamic nose hood + glowing headlights & red taillights!
    b.place(4, "slope_curved_1x2", primary, 1, 6, 0)
    b.place(4, "slope_curved_1x2", primary, 2, 6, 0)
    b.place(4, "plate_round_1x1", accent, 1, 8, 0)
    b.place(4, "plate_round_1x1", accent, 2, 8, 0)
    b.place(4, "plate_round_1x1", "cherry_red", 1, 0, 0)
    b.place(4, "plate_round_1x1", "cherry_red", 2, 0, 0)

    # Step 5: Smoked glass windshield cabin & rear V12 engine louvers!
    b.place(5, "windshield_2x2", "trans_blue", 1, 4, 0)
    b.place(5, "slope_1x2", secondary, 1, 1, 180)
    b.place(5, "slope_1x2", secondary, 2, 1, 180)
    b.place(5, "tile_2x2", primary, 1, 3, 0)

    # Step 6: Optional rear GT spoiler, racing stripes & Technic aero details!
    if spoiler:
        b.place(6, "plate_1x1", trim, 0, 1, 0)
        b.place(6, "plate_1x1", trim, 3, 1, 0)
        b.place(6, "plate_1x4", accent, 0, 1, 90)
    if roof_beacon:
        b.place(6, "plate_1x2", roof_beacon, 1, 3, 90)
        b.place(6, "plate_round_1x1", "cherry_red", 1, 3, 0)
        b.place(6, "plate_round_1x1", "trans_blue", 2, 3, 0)
    if luxury_tier >= 2:
        # Wide hypercar side intakes, extra aero winglets & rear louver details (pushes Technic 1:8 sets to Rare/Epic/Legendary!)
        b.place(6, "tile_1x2", accent, 0, 3, 0)
        b.place(6, "tile_1x2", accent, 3, 3, 0)
        b.place(7, "slope_1x1_cheese", trim, 0, 5, 0)
        b.place(7, "slope_1x1_cheese", trim, 3, 5, 0)
        b.place(7, "plate_round_1x1", accent, 0, 4, 0)
        b.place(7, "plate_round_1x1", accent, 3, 4, 0)
    if luxury_tier >= 3:
        # Ultimate Technic collector rear V12 aero deck, splitter canards & louvers (keeps canopy sleek!)
        b.place(8, "slope_1x1_cheese", secondary, 1, 2, 180)
        b.place(8, "slope_1x1_cheese", secondary, 2, 2, 180)
        b.place(8, "plate_1x2", trim, 1, 2, 90)
        b.place(8, "tile_1x2", accent, 1, 2, 90)
        b.place(9, "plate_1x1", primary, 0, 2, 0)
        b.place(9, "plate_1x1", primary, 3, 2, 0)
        b.place(9, "slope_1x1_cheese", accent, 0, 2, 180)
        b.place(9, "slope_1x1_cheese", accent, 3, 2, 180)
        b.place(9, "slope_1x1_cheese", primary, 0, 7, 0)
        b.place(9, "slope_1x1_cheese", primary, 3, 7, 0)

    steps = b.finalize_steps(6 + luxury_tier)
    return b.bricks, steps


def build_f1_racer(primary, secondary, accent):
    """Low-slung open-wheel Formula 1 single-seater with wide front aero wing, slick tires & rear DRS wing."""
    b = LegoBuilder()
    # Step 1: Narrow monocoque spine & 4 exposed slick tires
    b.place(1, "plate_2x4", primary, 1, 1, 0)
    b.place(1, "plate_2x4", primary, 1, 5, 0)
    b.place(1, "wheel_tire_1x2", "penguin_black", 0, 1, 0)
    b.place(1, "wheel_tire_1x2", "penguin_black", 3, 1, 0)
    b.place(1, "wheel_tire_1x2", "penguin_black", 0, 6, 0)
    b.place(1, "wheel_tire_1x2", "penguin_black", 3, 6, 0)
    # Step 2: Wide front aero nose wing
    b.place(2, "plate_1x4", secondary, 0, 8, 90)
    b.place(2, "tile_1x2", accent, 0, 8, 90)
    b.place(2, "tile_1x2", accent, 2, 8, 90)
    b.place(2, "slope_curved_1x2", primary, 1, 6, 0)
    b.place(2, "slope_curved_1x2", primary, 2, 6, 0)
    # Step 3: Sidepods & cockpit
    b.place(3, "brick_1x2", primary, 0, 3, 0)
    b.place(3, "brick_1x2", primary, 3, 3, 0)
    b.place(3, "slope_1x2", secondary, 0, 4, 0)
    b.place(3, "slope_1x2", secondary, 3, 4, 0)
    b.place(3, "brick_2x2", "penguin_black", 1, 3, 0)
    b.place(3, "windshield_2x2", "trans_blue", 1, 4, 0)
    # Step 4: Engine cover sharkfin & airbox
    b.place(4, "brick_1x2", primary, 1, 1, 0)
    b.place(4, "brick_1x2", primary, 2, 1, 0)
    b.place(4, "slope_1x2", accent, 1, 2, 180)
    b.place(4, "slope_1x2", accent, 2, 2, 180)
    b.place(4, "slope_1x1_cheese", secondary, 1, 1, 180)
    b.place(4, "slope_1x1_cheese", secondary, 2, 1, 180)
    # Step 5: Tall rear DRS wing + rain light
    b.place(5, "brick_1x1", "penguin_black", 0, 0, 0)
    b.place(5, "brick_1x1", "penguin_black", 3, 0, 0)
    b.place(5, "plate_1x4", primary, 0, 0, 90)
    b.place(5, "tile_1x2", accent, 1, 0, 90)
    b.place(5, "plate_round_1x1", "cherry_red", 1, 0, 0)
    b.place(5, "plate_round_1x1", accent, 0, 3, 0)
    b.place(5, "plate_round_1x1", accent, 3, 3, 0)
    steps = b.finalize_steps(7)
    return b.bricks, steps


def build_minecraft_biome(base_col, wall_col, accent_col, motif="creeper", tier=1):
    """Chunky voxel-true LEGO Minecraft diorama (Crafting Table, Creeper, Mountain Cave, Nether, Cherry Blossom, etc.)!"""
    b = LegoBuilder()
    # Step 1: 4x4 + 2x4 Biome Terrain Plate
    b.place(1, "plate_4x4", base_col, 0, 0, 0)
    b.place(1, "plate_2x4", base_col, 4, 0, 0)
    b.place(1, "plate_2x2", accent_col, 0, 2, 0)
    b.place(1, "plate_1x2", accent_col, 4, 2, 0)

    if motif == "crafting":
        # Iconic 4x4 Oak Crafting Table with dark oak checkered tool grid on top!
        b.place(2, "brick_2x4", "wood_brown", 1, 0, 0)
        b.place(2, "brick_2x4", "wood_brown", 3, 0, 0)
        b.place(3, "brick_2x4", "wood_brown", 1, 0, 0)
        b.place(3, "brick_2x4", "wood_brown", 3, 0, 0)
        b.place(4, "plate_4x4", "dark_brown", 1, 0, 0)
        for gx in range(1, 5):
            for gz in range(0, 4):
                c = "warm_tan" if (gx + gz) % 2 == 0 else "dark_brown"
                b.place(5, "plate_1x1", c, gx, gz, 0)
        b.place(6, "tile_1x2", "light_grey", 1, 1, 0)
        b.place(6, "plate_round_1x1", "sky_cyan", 4, 2, 0)
    elif motif == "creeper":
        # Iconic Creeper Green Block Head + Black Pixel Face on grassy mine hill!
        b.place(2, "brick_2x4", "light_grey", 1, 0, 0)
        b.place(2, "plate_1x2", "pearl_gold", 4, 0, 0)
        b.place(3, "brick_1x3", "frog_green", 1, 0, 90)
        b.place(3, "brick_1x1", "penguin_black", 2, 2, 0)
        b.place(3, "brick_1x1", "frog_green", 1, 2, 0)
        b.place(3, "brick_1x1", "frog_green", 3, 2, 0)
        b.place(4, "brick_1x3", "frog_green", 1, 1, 90)
        b.place(4, "brick_1x1", "penguin_black", 1, 2, 0)
        b.place(4, "brick_1x1", "frog_green", 2, 2, 0)
        b.place(4, "brick_1x1", "penguin_black", 3, 2, 0)
        b.place(5, "plate_2x4", "frog_green", 1, 0, 90)
        b.place(5, "plate_2x2", "lime_green", 1, 1, 0)
        b.place(5, "tile_1x2", "lime_green", 2, 1, 0)
        b.place(6, "brick_1x2", "wood_brown", 4, 1, 0)
        b.place(6, "plate_round_1x1", "trans_orange", 4, 1, 0)
    elif motif == "sword":
        # Giant stepped Diamond Sword rising diagonally out of a stone Minecraft hill!
        b.place(2, "brick_2x4", "light_grey", 1, 0, 0)
        b.place(2, "brick_2x2", "dark_slate", 3, 1, 0)
        b.place(3, "brick_1x2", "wood_brown", 2, 1, 90)
        b.place(3, "plate_1x4", "teal_cyan", 1, 1, 90)
        b.place(4, "brick_1x2", "sky_cyan", 2, 1, 90)
        b.place(4, "brick_1x2", "trans_blue", 2, 1, 90)
        b.place(5, "brick_1x2", "sky_cyan", 2, 1, 90)
        b.place(5, "slope_1x1_cheese", "trans_blue", 2, 1, 270)
        b.place(5, "slope_1x1_cheese", "trans_blue", 3, 1, 90)
        b.place(6, "brick_1x1", "wood_brown", 0, 0, 0)
        b.place(6, "plate_2x2", "frog_green", 0, 0, 0)
        b.place(6, "plate_round_1x1", "cherry_red", 5, 3, 0)
    elif motif == "blossom":
        # Pink Cherry Blossom Tree + Mossy Bridge + Stream!
        b.place(2, "plate_1x4", "sky_cyan", 3, 0, 0)
        b.place(2, "plate_1x4", "trans_blue", 2, 0, 0)
        b.place(2, "arch_1x3", "wood_brown", 2, 1, 90)
        b.place(3, "brick_1x1", "dark_brown", 0, 1, 0)
        b.place(3, "brick_1x1", "dark_brown", 0, 1, 0)
        b.place(4, "plate_2x4", "blossom_pink", 0, 0, 0)
        b.place(4, "plate_2x2", "coral_pink", 0, 1, 0)
        b.place(5, "plate_2x2", "blossom_pink", 0, 0, 0)
        b.place(5, "plate_round_1x1", "blossom_pink", 4, 1, 0)
        b.place(5, "plate_round_1x1", "blossom_pink", 5, 2, 0)
        b.place(6, "brick_1x1", "pure_white", 4, 2, 0)
        b.place(6, "plate_1x1", "blossom_pink", 4, 2, 0)
    else:
        # Mountain Cave / Village / Nether Bastion / End Arena / Cottage multi-level blocky structure!
        b.place(2, "brick_2x4", wall_col, 0, 0, 0)
        b.place(2, "brick_2x2", wall_col, 4, 0, 0)
        b.place(2, "arch_1x3", wall_col, 2, 0, 90)
        b.place(3, "brick_2x2", wall_col, 0, 0, 0)
        b.place(3, "brick_2x2", accent_col, 2, 0, 0)
        b.place(3, "brick_1x2", wall_col, 4, 0, 0)
        b.place(4, "plate_4x4", accent_col, 0, 0, 0)
        b.place(4, "plate_2x2", accent_col, 4, 0, 0)
        b.place(5, "brick_2x2", wall_col, 1, 1, 0)
        b.place(5, "brick_1x2", accent_col, 3, 1, 0)
        b.place(5, "slope_2x2", accent_col, 1, 1, 0)
        b.place(6, "plate_round_1x1", "trans_orange", 0, 3, 0)
        b.place(6, "plate_round_1x1", "trans_orange", 5, 3, 0)
        b.place(6, "tile_2x2", accent_col, 1, 1, 0)

    if tier >= 2:
        # Secondary watchtower / waterfall / tree details for larger Minecraft sets
        b.place(7, "brick_1x2", wall_col, 5, 0, 0)
        b.place(7, "brick_1x1", accent_col, 5, 0, 0)
        b.place(7, "plate_1x2", base_col, 4, 2, 90)
        b.place(8, "brick_1x1", wall_col, 5, 1, 0)
        b.place(8, "plate_round_1x1", "crown_yellow", 5, 0, 0)
        b.place(8, "slope_1x1_cheese", accent_col, 5, 1, 0)
        b.place(8, "plate_1x2", wall_col, 0, 3, 90)
        b.place(8, "brick_1x1", accent_col, 0, 3, 0)
    if tier >= 3:
        # Mountain Cave / Iron Golem Fortress upper summit tiers!
        b.place(9, "brick_2x2", wall_col, 0, 1, 0)
        b.place(9, "plate_2x2", base_col, 0, 1, 0)
        b.place(9, "slope_1x2", accent_col, 0, 1, 0)
        b.place(9, "slope_1x2", accent_col, 1, 1, 0)
        b.place(10, "brick_1x2", "sky_cyan", 3, 2, 0)
        b.place(10, "plate_1x2", "trans_blue", 3, 2, 0)
        b.place(10, "tile_1x2", "pure_white", 0, 1, 90)
        b.place(10, "brick_1x2", wall_col, 2, 2, 90)
        b.place(10, "plate_1x2", base_col, 2, 2, 90)
        b.place(11, "slope_1x1_cheese", wall_col, 2, 2, 0)
        b.place(11, "slope_1x1_cheese", wall_col, 3, 2, 0)
        b.place(11, "plate_round_1x1", "trans_orange", 2, 3, 0)
        b.place(11, "plate_round_1x1", "sky_cyan", 4, 3, 0)

    steps = b.finalize_steps(6 + tier)
    return b.bricks, steps


def build_starfighter(hull_col, stripe_col, wing_col, engine_col="trans_orange", tier=2):
    """Delta-wing Starfighter / Concorde / Space Shuttle with swept wings, canopy & glowing thrusters!"""
    b = LegoBuilder()
    # Step 1: Display plinth + lower fuselage keel
    b.place(1, "plate_2x2", "penguin_black", 2, 2, 0)
    b.place(1, "brick_1x2", "dark_slate", 2, 2, 90)
    b.place(1, "plate_2x4", hull_col, 2, 1, 0)
    b.place(1, "plate_2x4", hull_col, 2, 5, 0)
    # Step 2: Swept delta wings (left & right!)
    b.place(2, "wing_wedge_2x3", wing_col, 0, 2, 270)
    b.place(2, "wing_wedge_2x3", wing_col, 4, 2, 90)
    b.place(2, "plate_1x4", stripe_col, 0, 2, 0)
    b.place(2, "plate_1x4", stripe_col, 5, 2, 0)
    # Step 3: Sculpted nose cone & fuselage hull
    b.place(3, "brick_2x3", hull_col, 2, 2, 0)
    b.place(3, "slope_2x2", hull_col, 2, 5, 0)
    b.place(3, "slope_curved_1x2", stripe_col, 2, 7, 0)
    b.place(3, "slope_curved_1x2", stripe_col, 3, 7, 0)
    # Step 4: Smoked cockpit canopy & dorsal spine
    b.place(4, "windshield_2x2", "trans_blue", 2, 4, 0)
    b.place(4, "slope_1x2", stripe_col, 2, 1, 180)
    b.place(4, "slope_1x2", stripe_col, 3, 1, 180)
    # Step 5: Twin thruster nacelles + glowing exhaust cones + laser cannons!
    b.place(5, "cylinder_1x1", "dark_slate", 1, 1, 0)
    b.place(5, "cylinder_1x1", "dark_slate", 4, 1, 0)
    b.place(5, "cone_1x1", engine_col, 1, 1, 0)
    b.place(5, "cone_1x1", engine_col, 4, 1, 0)
    b.place(5, "plate_round_1x1", "cherry_red", 0, 5, 0)
    b.place(5, "plate_round_1x1", "cherry_red", 5, 5, 0)
    b.place(5, "tile_1x2", stripe_col, 2, 3, 90)

    if tier >= 2:
        b.place(6, "wing_wedge_2x3", hull_col, 0, 3, 270)
        b.place(6, "wing_wedge_2x3", hull_col, 4, 3, 90)
        b.place(6, "slope_1x1_cheese", stripe_col, 2, 3, 180)
        b.place(6, "slope_1x1_cheese", stripe_col, 3, 3, 180)
        b.place(6, "plate_round_1x1", "trans_blue", 2, 2, 0)
        b.place(6, "plate_round_1x1", "trans_blue", 3, 2, 0)
    if tier >= 3:
        b.place(7, "brick_1x2", hull_col, 2, 2, 90)
        b.place(7, "slope_1x2", stripe_col, 2, 2, 180)
        b.place(7, "slope_1x2", stripe_col, 3, 2, 180)
        b.place(8, "tile_2x2", hull_col, 2, 5, 0)
        b.place(8, "plate_1x2", wing_col, 0, 3, 0)
        b.place(8, "plate_1x2", wing_col, 5, 3, 0)
        b.place(8, "cone_1x1", "light_grey", 0, 4, 0)
        b.place(8, "cone_1x1", "light_grey", 5, 4, 0)
        b.place(9, "plate_1x2", stripe_col, 1, 2, 0)
        b.place(9, "plate_1x2", stripe_col, 4, 2, 0)
        b.place(9, "slope_1x1_cheese", hull_col, 1, 4, 0)
        b.place(9, "slope_1x1_cheese", hull_col, 4, 4, 0)
        b.place(9, "tile_1x2", stripe_col, 2, 7, 90)
        b.place(9, "plate_round_1x1", engine_col, 2, 1, 0)
        b.place(9, "plate_round_1x1", engine_col, 3, 1, 0)

    steps = b.finalize_steps(6 + tier)
    return b.bricks, steps


def build_capital_ship(style, primary, secondary, accent):
    """Iconic UCS Collector Ships: Millennium Falcon, Death Star, Star Destroyer, Titanic, Destiny's Bounty!"""
    b = LegoBuilder()
    if style == "falcon":
        # Circular Corellian Freighter + Twin Front Mandibles + Cockpit Tube + Radar Dish + UCS Detail Greebles!
        b.place(1, "plate_4x4", "dark_slate", 1, 1, 0)
        b.place(1, "plate_2x4", primary, 0, 1, 0)
        b.place(1, "plate_2x4", primary, 4, 1, 0)
        b.place(1, "plate_2x4", primary, 1, 5, 0)
        b.place(1, "plate_2x4", primary, 3, 5, 0)
        b.place(2, "brick_2x4", primary, 1, 1, 0)
        b.place(2, "brick_2x4", primary, 3, 1, 0)
        b.place(2, "plate_1x4", primary, 1, 5, 0)  # Left mandible
        b.place(2, "plate_1x4", primary, 4, 5, 0)  # Right mandible
        b.place(2, "plate_1x2", secondary, 0, 2, 0)
        b.place(2, "plate_1x2", secondary, 5, 2, 0)
        b.place(3, "slope_1x2", primary, 1, 7, 0)
        b.place(3, "slope_1x2", primary, 4, 7, 0)
        b.place(3, "plate_4x4", primary, 1, 1, 0)
        b.place(3, "slope_curved_1x2", primary, 0, 2, 270)
        b.place(3, "slope_curved_1x2", primary, 4, 2, 90)
        b.place(3, "plate_1x2", primary, 2, 5, 90)
        b.place(4, "cylinder_1x1", secondary, 5, 5, 0)  # Offset cockpit pod
        b.place(4, "cone_1x1", "trans_blue", 5, 5, 0)
        b.place(4, "dish_2x2", "metallic_silver", 2, 2, 0)  # Top hull turret
        b.place(4, "plate_1x2", secondary, 1, 4, 90)
        b.place(4, "plate_1x2", secondary, 3, 4, 90)
        b.place(5, "dish_2x2", accent, 0, 3, 0)             # Iconic radar dish!
        # Glowing blue hyperdrive engine strip across the rear!
        for gx in range(1, 5):
            b.place(5, "plate_round_1x1", "trans_blue", gx, 1, 0)
        b.place(6, "tile_1x2", accent, 2, 4, 90)
        b.place(6, "tile_1x2", "dark_slate", 1, 3, 0)
        b.place(6, "tile_1x2", "dark_slate", 4, 3, 0)
        b.place(6, "plate_round_1x1", "dark_slate", 0, 4, 0)
        b.place(6, "plate_round_1x1", "dark_slate", 5, 4, 0)
        b.place(7, "plate_round_1x1", "dark_red", 1, 6, 0)
        b.place(7, "plate_round_1x1", "dark_red", 4, 6, 0)
        b.place(7, "slope_1x1_cheese", primary, 2, 5, 0)
        b.place(7, "slope_1x1_cheese", primary, 3, 5, 0)
        b.place(7, "plate_round_1x1", "warm_tan", 1, 2, 0)
        b.place(7, "plate_round_1x1", "warm_tan", 4, 2, 0)
        b.place(8, "tile_2x2", primary, 2, 1, 0)
        b.place(8, "plate_1x2", secondary, 0, 1, 0)
        b.place(8, "plate_1x2", secondary, 5, 1, 0)
        b.place(9, "slope_1x1_cheese", secondary, 1, 5, 0)
        b.place(9, "slope_1x1_cheese", secondary, 4, 5, 0)
        b.place(9, "plate_round_1x1", "metallic_silver", 2, 2, 0)
        b.place(9, "plate_round_1x1", "metallic_silver", 3, 2, 0)
        b.place(9, "tile_1x2", primary, 2, 0, 90)
    elif style == "death_star":
        # Faceted Orbital Battle Station + Equatorial Trench + Superlaser Dish!
        b.place(1, "plate_2x2", "penguin_black", 1, 1, 0)
        b.place(1, "plate_4x4", primary, 0, 0, 0)
        b.place(2, "brick_2x4", primary, 0, 0, 0)
        b.place(2, "brick_2x4", primary, 2, 0, 0)
        b.place(3, "plate_4x4", "dark_slate", 0, 0, 0)  # Iconic equatorial trench!
        b.place(3, "plate_1x2", secondary, 0, 0, 90)
        b.place(3, "plate_1x2", secondary, 2, 0, 90)
        b.place(3, "plate_1x2", secondary, 0, 3, 90)
        b.place(3, "plate_1x2", secondary, 2, 3, 90)
        b.place(4, "brick_2x4", primary, 0, 0, 0)
        b.place(4, "brick_2x4", primary, 2, 0, 0)
        b.place(5, "brick_2x2", secondary, 1, 1, 0)
        b.place(5, "slope_1x2", primary, 0, 1, 270)
        b.place(5, "slope_1x2", primary, 2, 1, 90)
        b.place(5, "slope_1x2", primary, 1, 0, 180)
        b.place(5, "slope_1x2", primary, 1, 2, 0)
        b.place(6, "dish_2x2", accent, 1, 2, 0)         # Superlaser emitter dish!
        b.place(6, "plate_round_1x1", "lime_green", 1, 2, 0)
        b.place(6, "plate_round_1x1", "lime_green", 2, 2, 0)
        b.place(7, "plate_2x2", primary, 1, 1, 0)
        b.place(7, "dish_2x2", primary, 1, 1, 0)
        for p in [(0,0), (3,0), (0,3), (3,3)]:
            b.place(8, "slope_1x1_cheese", secondary, p[0], p[1], 0)
            b.place(8, "plate_round_1x1", "dark_slate", p[0], p[1], 0)
        b.place(9, "tile_1x2", secondary, 1, 0, 90)
        b.place(9, "tile_1x2", secondary, 1, 3, 90)
        b.place(9, "plate_round_1x1", "metallic_silver", 1, 1, 0)
        b.place(9, "plate_round_1x1", "metallic_silver", 2, 1, 0)
    elif style == "titanic":
        # Iconic Black Hull + White Superstructure + 4 Yellow-and-Black Funnels + Lifeboat Decks!
        b.place(1, "plate_2x4", "dark_red", 1, 0, 0)
        b.place(1, "plate_2x4", "dark_red", 1, 4, 0)
        b.place(1, "plate_1x2", "dark_red", 1, 8, 90)
        b.place(2, "brick_2x4", "penguin_black", 1, 0, 0)
        b.place(2, "brick_2x4", "penguin_black", 1, 4, 0)
        b.place(2, "slope_inv_1x2", "penguin_black", 1, 7, 0)
        b.place(2, "slope_inv_1x2", "penguin_black", 2, 7, 0)
        b.place(3, "plate_2x4", "pure_white", 1, 0, 0)
        b.place(3, "plate_2x4", "pure_white", 1, 4, 0)
        b.place(3, "plate_1x2", "warm_tan", 1, 8, 90)
        b.place(4, "brick_2x3", "pure_white", 1, 1, 0)
        b.place(4, "brick_2x3", "pure_white", 1, 4, 0)
        b.place(4, "plate_1x2", "pure_white", 1, 7, 90)
        b.place(5, "plate_2x4", "warm_tan", 1, 1, 0)
        b.place(5, "plate_2x2", "warm_tan", 1, 5, 0)
        b.place(5, "plate_1x2", "pure_white", 1, 0, 90)
        b.place(5, "slope_1x1_cheese", "pure_white", 1, 7, 0)
        b.place(5, "slope_1x1_cheese", "pure_white", 2, 7, 0)
        # 4 iconic yellow-and-black smokestacks!
        for gz in [1, 3, 5, 6]:
            b.place(6, "cylinder_1x1", "warm_amber", 1, gz, 0)
            b.place(7, "cylinder_1x1", "warm_amber", 1, gz, 0)
            b.place(7, "plate_round_1x1", "penguin_black", 1, gz, 0)
        # Lifeboats along starboard promenade deck!
        for gz in [1, 2, 3, 4, 5, 6]:
            b.place(8, "plate_round_1x1", "pure_white", 2, gz, 0)
        b.place(8, "cone_1x1", "wood_brown", 2, 7, 0)  # Foremast
        b.place(8, "cone_1x1", "wood_brown", 2, 0, 0)  # Aft mast
        b.place(9, "plate_round_1x1", "pearl_gold", 2, 7, 0)
        b.place(9, "plate_round_1x1", "pearl_gold", 2, 0, 0)
        b.place(9, "tile_1x2", "warm_tan", 1, 0, 90)
        b.place(9, "tile_1x2", "warm_tan", 1, 8, 90)
        b.place(9, "plate_round_1x1", "cherry_red", 1, 0, 0)
        b.place(9, "plate_round_1x1", "crown_yellow", 2, 8, 0)
    elif style == "junk_ship":
        # Destiny's Bounty Flying Ninja Junk Ship with golden dragon prow & billowing red sails!
        b.place(1, "plate_2x4", primary, 1, 0, 0)
        b.place(1, "plate_2x4", primary, 1, 4, 0)
        b.place(2, "brick_2x4", primary, 1, 0, 0)
        b.place(2, "brick_2x3", primary, 1, 4, 0)
        b.place(2, "slope_inv_1x2", accent, 1, 7, 0)
        b.place(2, "slope_inv_1x2", accent, 2, 7, 0)
        b.place(3, "plate_2x4", "wood_brown", 1, 1, 0)
        b.place(3, "brick_2x2", secondary, 1, 0, 0)
        b.place(3, "plate_1x2", accent, 1, 0, 90)
        b.place(4, "cylinder_1x1", "dark_brown", 1, 3, 0)
        b.place(4, "cylinder_1x1", "dark_brown", 2, 5, 0)
        b.place(5, "brick_1x3", "pure_white", 0, 3, 90)
        b.place(5, "brick_1x3", "pure_white", 1, 5, 90)
        b.place(6, "plate_1x4", primary, 0, 3, 90)
        b.place(6, "plate_1x4", accent, 0, 5, 90)
        b.place(7, "cone_1x1", accent, 1, 3, 0)
        b.place(7, "cone_1x1", accent, 2, 5, 0)
        b.place(7, "plate_round_1x1", "crown_yellow", 1, 7, 0)
        b.place(7, "plate_round_1x1", "crown_yellow", 2, 7, 0)
        b.place(8, "slope_1x1_cheese", primary, 1, 0, 180)
        b.place(8, "slope_1x1_cheese", primary, 2, 0, 180)
        b.place(8, "plate_round_1x1", "trans_orange", 1, 1, 0)
        b.place(8, "plate_round_1x1", "trans_orange", 2, 1, 0)
    else:
        # Sharp Wedge Imperial Star Destroyer / Venator Republic Cruiser!
        b.place(1, "plate_2x2", "penguin_black", 2, 2, 0)
        b.place(1, "plate_4x4", primary, 1, 0, 0)
        b.place(1, "plate_2x4", primary, 2, 4, 0)
        b.place(2, "wing_wedge_2x3", primary, 0, 1, 0)
        b.place(2, "wing_wedge_2x3", primary, 4, 1, 0)
        b.place(2, "brick_2x4", primary, 2, 0, 0)
        b.place(2, "brick_2x2", accent, 2, 4, 0)
        b.place(2, "plate_1x4", primary, 1, 3, 0)
        b.place(2, "plate_1x4", primary, 4, 3, 0)
        b.place(3, "slope_2x2", primary, 2, 6, 0)
        b.place(3, "slope_1x2", primary, 1, 1, 270)
        b.place(3, "slope_1x2", primary, 3, 1, 90)
        b.place(3, "slope_1x2", primary, 1, 4, 270)
        b.place(3, "slope_1x2", primary, 3, 4, 90)
        b.place(4, "plate_2x4", accent, 2, 1, 0)
        b.place(4, "brick_2x2", primary, 2, 1, 0)
        b.place(4, "plate_1x2", secondary, 2, 5, 90)
        b.place(5, "brick_1x2", primary, 2, 1, 90)
        b.place(5, "plate_1x4", primary, 1, 1, 90)  # Iconic T-shaped Command Bridge Tower!
        b.place(5, "tile_1x2", secondary, 1, 1, 90)
        b.place(5, "tile_1x2", secondary, 3, 1, 90)
        b.place(6, "plate_round_1x1", secondary, 1, 1, 0)
        b.place(6, "plate_round_1x1", secondary, 4, 1, 0)
        b.place(6, "tile_1x2", accent, 2, 4, 0)
        b.place(6, "tile_1x2", accent, 2, 6, 0)
        b.place(6, "plate_round_1x1", "dark_slate", 0, 2, 0)
        b.place(6, "plate_round_1x1", "dark_slate", 5, 2, 0)
        for gx in [1, 2, 3, 4]:
            b.place(7, "cylinder_1x1", "trans_blue", gx, 0, 0)
            b.place(7, "plate_round_1x1", "sky_cyan", gx, 0, 0)
        b.place(8, "slope_1x1_cheese", secondary, 2, 2, 0)
        b.place(8, "slope_1x1_cheese", secondary, 3, 2, 0)
        b.place(8, "tile_2x2", primary, 2, 0, 0)
        b.place(9, "plate_round_1x1", accent, 2, 3, 0)
        b.place(9, "plate_round_1x1", accent, 3, 3, 0)
        b.place(9, "slope_1x1_cheese", primary, 2, 7, 0)
        b.place(9, "slope_1x1_cheese", primary, 3, 7, 0)

    steps = b.finalize_steps(9)
    return b.bricks, steps


def build_walker_mech(style, primary, secondary, accent):
    """Articulated Walkers, Mechs & Character Droids (AT-AT, Tallneck, R2-D2, Grogu, Bowser, Death Egg Robot)!"""
    b = LegoBuilder()
    if style == "atat":
        # Four-legged Imperial AT-AT Walker on snowy Hoth base!
        b.place(1, "plate_4x4", "pure_white", 0, 0, 0)
        b.place(1, "plate_2x4", "pure_white", 0, 4, 90)
        for lx, lz in [(0, 0), (3, 0), (0, 4), (3, 4)]:
            b.place(2, "brick_1x1", primary, lx, lz, 0)
            b.place(3, "brick_1x1", secondary, lx, lz, 0)
        b.place(4, "plate_4x4", primary, 0, 0, 0)
        b.place(4, "plate_2x4", primary, 0, 4, 90)
        b.place(5, "brick_2x4", primary, 1, 1, 0)
        b.place(5, "slope_1x2", primary, 0, 1, 270)
        b.place(5, "slope_1x2", primary, 2, 1, 90)
        b.place(6, "brick_2x2", secondary, 1, 5, 0)  # Armored walker head!
        b.place(6, "slope_1x2", primary, 1, 5, 0)
        b.place(6, "slope_1x2", primary, 2, 5, 0)
        b.place(7, "plate_round_1x1", "cherry_red", 1, 6, 0)
        b.place(7, "plate_round_1x1", "cherry_red", 2, 6, 0)
        b.place(7, "tile_2x2", primary, 1, 2, 0)
    elif style == "tallneck":
        # Horizon Tallneck: slender white machine legs + sweeping neck + giant radar disc head!
        b.place(1, "plate_4x4", "dark_slate", 0, 0, 0)
        b.place(1, "plate_1x2", "frog_green", 0, 3, 90)
        b.place(2, "brick_1x1", "dark_slate", 0, 1, 0)
        b.place(2, "brick_1x1", "dark_slate", 3, 1, 0)
        b.place(2, "brick_1x1", "dark_slate", 1, 2, 0)
        b.place(2, "brick_1x1", "dark_slate", 2, 2, 0)
        b.place(3, "plate_4x4", "pure_white", 0, 0, 0)
        b.place(3, "brick_2x2", "pure_white", 1, 1, 0)
        b.place(4, "brick_1x2", "dark_slate", 1, 1, 90)
        b.place(4, "brick_1x2", "pure_white", 1, 1, 90)
        b.place(5, "brick_1x2", "pure_white", 1, 2, 90)
        b.place(5, "plate_1x2", "trans_blue", 1, 2, 90)
        b.place(6, "plate_4x4", "pure_white", 0, 1, 0)
        b.place(6, "dish_2x2", "pure_white", 1, 2, 0)
        b.place(6, "plate_round_1x1", "trans_blue", 1, 2, 0)
        b.place(6, "plate_round_1x1", "fox_orange", 0, 2, 0)
        b.place(6, "plate_round_1x1", "fox_orange", 3, 2, 0)
    elif style == "r2d2":
        # Classic White, Royal Blue & Metallic Silver Astromech Droid!
        b.place(1, "plate_2x4", "light_grey", 0, 1, 90)
        b.place(2, "brick_1x2", "pure_white", 0, 1, 0)
        b.place(2, "brick_1x2", "pure_white", 3, 1, 0)
        b.place(2, "brick_2x2", "pure_white", 1, 1, 0)
        b.place(3, "brick_2x2", "pure_white", 1, 1, 0)
        b.place(3, "plate_1x2", "royal_blue", 1, 2, 90)
        b.place(4, "brick_2x2", "metallic_silver", 1, 1, 0)
        b.place(4, "plate_1x2", "royal_blue", 1, 1, 90)
        b.place(5, "dish_2x2", "metallic_silver", 1, 1, 0)
        b.place(5, "plate_round_1x1", "penguin_black", 1, 2, 0)
        b.place(5, "plate_round_1x1", "cherry_red", 2, 2, 0)
        b.place(6, "slope_1x1_cheese", "pure_white", 0, 1, 270)
        b.place(6, "slope_1x1_cheese", "pure_white", 3, 1, 90)
    elif style == "grogu":
        # Cute Grogu with sand-tan coat, wide green ears & round googly eyes!
        b.place(1, "plate_4x4", "dark_slate", 0, 0, 0)
        b.place(2, "brick_2x2", "warm_tan", 1, 1, 0)
        b.place(2, "brick_2x2", "warm_tan", 1, 1, 0)
        b.place(3, "plate_2x2", "dark_tan", 1, 1, 0)
        snot_y = b.place(4, "brick_1x1_snot", "sand_green", 1, 1, 0)
        b.place(4, "brick_1x1_snot", "sand_green", 2, 1, 0, y=snot_y)
        b.place(4, "plate_1x4", "sand_green", 0, 1, 90)  # Wide adorable Grogu ears!
        b.place(5, "slope_1x1_cheese", "blossom_pink", 0, 1, 270)
        b.place(5, "slope_1x1_cheese", "blossom_pink", 3, 1, 90)
        b.place(5, "tile_2x2", "sand_green", 1, 1, 0)
        b.place(6, "tile_round_1x1_eye", "pure_white", 1, 1, 0, y=snot_y, attach="front")
        b.place(6, "tile_round_1x1_eye", "pure_white", 2, 1, 0, y=snot_y, attach="front")
    else:
        # Mighty Bowser / Death Egg Robot / Clone Walker armored character mech!
        b.place(1, "plate_4x4", "dark_slate", 0, 0, 0)
        b.place(2, "brick_1x2", secondary, 0, 1, 0)
        b.place(2, "brick_1x2", secondary, 3, 1, 0)
        b.place(3, "plate_4x4", primary, 0, 1, 0)
        b.place(3, "brick_2x2", primary, 1, 1, 0)
        b.place(4, "brick_2x2", accent, 1, 1, 0)
        b.place(4, "brick_1x2", secondary, 0, 2, 0)
        b.place(4, "brick_1x2", secondary, 3, 2, 0)
        snot_y = b.place(5, "brick_1x1_snot", primary, 1, 2, 0)
        b.place(5, "brick_1x1_snot", primary, 2, 2, 0, y=snot_y)
        b.place(5, "slope_1x2", accent, 1, 1, 180)
        b.place(5, "slope_1x2", accent, 2, 1, 180)
        b.place(6, "cone_1x1", "pure_white", 0, 2, 0)
        b.place(6, "cone_1x1", "pure_white", 3, 2, 0)
        b.place(6, "tile_round_1x1_eye", "pure_white", 1, 2, 0, y=snot_y, attach="front")
        b.place(6, "tile_round_1x1_eye", "pure_white", 2, 2, 0, y=snot_y, attach="front")

    steps = b.finalize_steps(7)
    return b.bricks, steps


def build_helmet_or_gauntlet(style):
    """Display Collector Busts (Darth Vader Helmet, Infinity Gauntlet with 6 Stones)."""
    b = LegoBuilder()
    b.place(1, "plate_4x4", "penguin_black", 0, 0, 0)
    b.place(1, "brick_2x2", "penguin_black", 1, 1, 0)
    if style == "gauntlet":
        b.place(2, "brick_2x2", "pearl_gold", 1, 1, 0)
        b.place(3, "brick_2x3", "pearl_gold", 1, 1, 0)
        b.place(4, "plate_2x2", "crown_yellow", 1, 1, 0)
        b.place(4, "brick_1x1", "pearl_gold", 0, 2, 0)
        b.place(4, "brick_1x1", "pearl_gold", 3, 2, 0)
        # Sculpted golden fingers + 6 glowing Infinity Stones!
        stones = ["royal_purple", "bugatti_azure", "cherry_red", "fox_orange", "frog_green", "crown_yellow"]
        for i, gx in enumerate([0, 1, 2, 3]):
            b.place(5, "brick_1x1", "pearl_gold", gx, 1, 0)
            b.place(6, "plate_round_1x1", stones[i], gx, 1, 0)
        b.place(6, "plate_round_1x1", stones[4], 1, 2, 0)
        b.place(6, "plate_round_1x1", stones[5], 2, 2, 0)
        b.place(7, "tile_1x2", "crown_yellow", 1, 0, 90)
    else:
        # Darth Vader Helmet: flared matte-black dome, angular mask cheeks & silver breathing grille!
        b.place(2, "plate_4x4", "penguin_black", 0, 0, 0)
        b.place(3, "brick_2x2", "penguin_black", 1, 1, 0)
        b.place(3, "slope_1x2", "penguin_black", 0, 1, 270)
        b.place(3, "slope_1x2", "penguin_black", 2, 1, 90)
        b.place(4, "brick_2x2", "penguin_black", 1, 1, 0)
        b.place(4, "slope_1x1_cheese", "metallic_silver", 1, 3, 0)
        b.place(4, "slope_1x1_cheese", "metallic_silver", 2, 3, 0)
        b.place(5, "plate_4x4", "penguin_black", 0, 0, 0)
        b.place(5, "brick_2x2", "penguin_black", 1, 1, 0)
        b.place(6, "slope_2x2", "penguin_black", 1, 2, 0)
        b.place(6, "slope_2x2", "penguin_black", 1, 0, 180)
        b.place(7, "dish_2x2", "penguin_black", 1, 1, 0)
    steps = b.finalize_steps(7)
    return b.bricks, steps


def build_retro_gaming(style):
    """Iconic Gaming Collectibles: NES, Mario ? Block, Piranha Plant, PAC-MAN Arcade, Atari 2600, Sonic Green Hill, Mario & Yoshi!"""
    b = LegoBuilder()
    if style == "qblock":
        b.place(1, "plate_4x4", "crown_yellow", 0, 0, 0)
        for layer in [2, 3, 4]:
            b.place(layer, "brick_2x4", "crown_yellow", 0, 0, 0)
            b.place(layer, "brick_2x4", "crown_yellow", 2, 0, 0)
        b.place(5, "plate_4x4", "warm_amber", 0, 0, 0)
        b.place(6, "plate_round_1x1", "pure_white", 0, 0, 0)
        b.place(6, "plate_round_1x1", "pure_white", 3, 0, 0)
        b.place(6, "plate_round_1x1", "pure_white", 0, 3, 0)
        b.place(6, "plate_round_1x1", "pure_white", 3, 3, 0)
        b.place(6, "tile_2x2", "pure_white", 1, 1, 0)
    elif style == "piranha":
        # Emerald Green Warp Pipe + Curved Stem + Red White-Spotted Chomper Head!
        b.place(1, "plate_4x4", "dark_slate", 0, 0, 0)
        b.place(2, "brick_2x2", "frog_green", 1, 1, 0)
        b.place(2, "brick_2x2", "frog_green", 1, 1, 0)
        b.place(3, "plate_4x4", "frog_green", 0, 0, 0)
        b.place(3, "cylinder_1x1", "lime_green", 1, 1, 0)
        b.place(4, "cylinder_1x1", "lime_green", 1, 1, 0)
        b.place(4, "slope_1x2", "lime_green", 0, 1, 270)
        b.place(4, "slope_1x2", "lime_green", 2, 1, 90)
        b.place(5, "brick_2x2", "cherry_red", 1, 1, 0)
        b.place(5, "plate_2x2", "pure_white", 1, 1, 0)
        b.place(6, "brick_2x2", "cherry_red", 1, 1, 0)
        b.place(6, "plate_round_1x1", "pure_white", 1, 1, 0)
        b.place(6, "plate_round_1x1", "pure_white", 2, 2, 0)
    elif style == "arcade":
        # Retro Yellow & Black PAC-MAN Arcade Cabinet with Glowing Maze Screen & Joystick!
        b.place(1, "plate_4x4", "penguin_black", 0, 0, 0)
        b.place(2, "brick_2x3", "crown_yellow", 0, 0, 0)
        b.place(2, "brick_2x3", "crown_yellow", 2, 0, 0)
        b.place(3, "plate_4x4", "penguin_black", 0, 0, 0)
        b.place(3, "plate_round_1x1", "cherry_red", 1, 3, 0)  # Arcade joystick!
        b.place(3, "plate_round_1x1", "sky_cyan", 2, 3, 0)
        b.place(4, "brick_2x2", "navy_blue", 1, 1, 0)        # Glowing maze screen!
        b.place(4, "brick_1x2", "crown_yellow", 0, 1, 0)
        b.place(4, "brick_1x2", "crown_yellow", 3, 1, 0)
        b.place(5, "plate_1x2", "trans_blue", 1, 2, 90)
        b.place(5, "plate_round_1x1", "crown_yellow", 1, 1, 0)
        b.place(5, "plate_round_1x1", "coral_pink", 2, 1, 0)
        b.place(6, "plate_4x4", "crown_yellow", 0, 0, 0)
        b.place(6, "slope_2x2", "penguin_black", 1, 0, 180)
        b.place(7, "tile_1x2", "cherry_red", 1, 2, 90)
    elif style == "green_hill":
        # Checkered Brown Cliff + Emerald Grass + Golden Ring Loop + Palm Tree!
        b.place(1, "plate_4x4", "wood_brown", 0, 0, 0)
        b.place(1, "plate_2x4", "dark_brown", 4, 0, 0)
        b.place(2, "brick_2x2", "wood_brown", 0, 1, 0)
        b.place(2, "brick_2x2", "warm_tan", 2, 1, 0)
        b.place(2, "brick_2x2", "wood_brown", 4, 1, 0)
        b.place(3, "plate_4x4", "frog_green", 0, 0, 0)
        b.place(3, "plate_2x4", "frog_green", 4, 0, 0)
        b.place(4, "arch_1x3", "crown_yellow", 2, 1, 90)    # Golden Sonic loop!
        b.place(4, "cylinder_1x1", "wood_brown", 0, 1, 0)
        b.place(5, "cylinder_1x1", "wood_brown", 0, 1, 0)
        b.place(5, "plate_2x2", "lime_green", 0, 0, 0)
        b.place(6, "plate_round_1x1", "bugatti_azure", 3, 2, 0) # Sonic!
        b.place(6, "plate_round_1x1", "crown_yellow", 5, 2, 0)  # Gold ring!
    else:
        # NES Console + Retro CRT TV / Atari 2600 / Mario & Yoshi Diorama!
        base_c = "light_grey" if style == "nes" else ("dark_brown" if style == "atari" else "frog_green")
        accent_c = "cherry_red" if style != "atari" else "fox_orange"
        b.place(1, "plate_4x4", "dark_slate", 0, 0, 0)
        b.place(1, "plate_2x4", "dark_slate", 4, 0, 0)
        b.place(2, "brick_2x4", base_c, 0, 0, 0)
        b.place(2, "brick_2x3", "penguin_black", 2, 0, 0)
        b.place(3, "plate_4x4", base_c, 0, 0, 0)
        b.place(3, "tile_1x2", accent_c, 0, 3, 90)
        b.place(4, "brick_2x2", "dark_slate", 3, 1, 0)      # CRT TV body
        b.place(4, "brick_2x2", "sky_cyan", 3, 1, 0)        # Retro level screen
        b.place(5, "plate_2x2", "dark_slate", 3, 1, 0)
        b.place(5, "plate_round_1x1", "cherry_red", 0, 2, 0)
        b.place(5, "plate_round_1x1", "penguin_black", 1, 2, 0)
        b.place(6, "cone_1x1", "metallic_silver", 4, 1, 0)  # TV Antenna
        b.place(6, "tile_2x2", base_c, 0, 0, 0)

    steps = b.finalize_steps(7)
    return b.bricks, steps


def build_tower_spire(primary, secondary, accent, style="eiffel", tier=2):
    """Towering Monuments & Rockets (Eiffel Tower, Saturn V, Artemis SLS, Barad-dur, Statue of Liberty, Avengers Tower)!"""
    b = LegoBuilder()
    b.place(1, "plate_4x4", secondary, 0, 0, 0)
    if style == "rocket":
        # Towering Black-and-White Saturn V / Orange Artemis Launch Rocket + Launchpad Tower!
        b.place(1, "plate_2x4", "dark_slate", 0, 0, 0)
        b.place(1, "plate_2x4", "dark_slate", 2, 0, 0)
        b.place(2, "cone_1x1", "trans_orange", 0, 0, 0)
        b.place(2, "cone_1x1", "trans_orange", 3, 0, 0)
        b.place(2, "cone_1x1", "trans_orange", 0, 3, 0)
        b.place(2, "cone_1x1", "trans_orange", 3, 3, 0)
        b.place(2, "plate_round_1x1", "crown_yellow", 1, 0, 0)
        b.place(2, "plate_round_1x1", "crown_yellow", 2, 0, 0)
        b.place(2, "plate_round_1x1", "crown_yellow", 1, 3, 0)
        b.place(2, "plate_round_1x1", "crown_yellow", 2, 3, 0)
        b.place(2, "brick_2x2", primary, 1, 1, 0)
        b.place(3, "brick_2x2", accent, 1, 1, 0)
        b.place(3, "plate_2x2", primary, 1, 1, 0)
        b.place(4, "brick_2x2", primary, 1, 1, 0)
        b.place(4, "plate_2x2", accent, 1, 1, 0)
        b.place(5, "brick_2x2", accent, 1, 1, 0)
        b.place(5, "plate_2x2", primary, 1, 1, 0)
        b.place(6, "brick_2x2", primary, 1, 1, 0)
        b.place(6, "plate_2x2", "metallic_silver", 1, 1, 0)
        b.place(7, "cone_2x2", primary, 1, 1, 0)
        b.place(8, "cone_1x1", "cherry_red", 1, 1, 0)
        # Side booster fins & gantry pipes
        b.place(3, "cylinder_1x1", "pure_white", 0, 1, 0)
        b.place(3, "cylinder_1x1", "pure_white", 3, 1, 0)
        b.place(4, "cylinder_1x1", "pure_white", 0, 1, 0)
        b.place(4, "cylinder_1x1", "pure_white", 3, 1, 0)
        b.place(5, "cone_1x1", "pure_white", 0, 1, 0)
        b.place(5, "cone_1x1", "pure_white", 3, 1, 0)
        b.place(5, "slope_1x1_cheese", accent, 0, 2, 270)
        b.place(5, "slope_1x1_cheese", accent, 3, 2, 90)
        if tier >= 3:
            b.place(6, "cylinder_1x1", "cherry_red", 0, 2, 0)
            b.place(6, "cylinder_1x1", "cherry_red", 3, 2, 0)
            b.place(7, "plate_1x2", "dark_slate", 0, 1, 0)
            b.place(7, "plate_1x2", "dark_slate", 3, 1, 0)
            b.place(7, "plate_round_1x1", "trans_orange", 0, 2, 0)
            b.place(7, "plate_round_1x1", "trans_orange", 3, 2, 0)
            b.place(8, "tile_1x2", "light_grey", 1, 0, 90)
            b.place(8, "tile_1x2", "light_grey", 1, 3, 90)
    elif style == "barad_dur":
        # Dark Obsidian Mordor Fortress crowned with the blazing Eye of Sauron!
        b.place(2, "brick_2x4", "penguin_black", 0, 0, 0)
        b.place(2, "brick_2x4", "penguin_black", 2, 0, 0)
        b.place(3, "plate_round_1x1", "trans_orange", 0, 3, 0)
        b.place(3, "plate_round_1x1", "trans_orange", 3, 3, 0)
        b.place(3, "plate_round_1x1", "cherry_red", 1, 3, 0)
        b.place(3, "plate_round_1x1", "cherry_red", 2, 3, 0)
        b.place(3, "brick_2x2", "penguin_black", 1, 1, 0)
        b.place(4, "slope_1x2", "dark_slate", 0, 1, 270)
        b.place(4, "slope_1x2", "dark_slate", 2, 1, 90)
        b.place(4, "slope_1x1_cheese", "penguin_black", 0, 0, 0)
        b.place(4, "slope_1x1_cheese", "penguin_black", 3, 0, 0)
        b.place(5, "plate_2x2", "dark_slate", 1, 1, 0)
        b.place(5, "brick_2x2", "penguin_black", 1, 1, 0)
        b.place(6, "brick_1x1", "penguin_black", 0, 1, 0)
        b.place(6, "brick_1x1", "penguin_black", 3, 1, 0)
        b.place(6, "brick_1x2", "penguin_black", 1, 1, 90)
        b.place(6, "plate_1x2", "dark_slate", 1, 2, 90)
        b.place(7, "cone_1x1", "penguin_black", 0, 1, 0)
        b.place(7, "cone_1x1", "penguin_black", 3, 1, 0)
        b.place(7, "plate_1x2", "trans_orange", 1, 1, 90)
        b.place(8, "plate_round_1x1", "crown_yellow", 1, 1, 0)
        b.place(8, "plate_round_1x1", "cherry_red", 2, 1, 0)
        b.place(8, "slope_1x1_cheese", "trans_orange", 1, 2, 0)
        b.place(8, "slope_1x1_cheese", "trans_orange", 2, 2, 0)
    else:
        # Eiffel Tower / Statue of Liberty / Avengers Tower tapered architectural landmark!
        for lx, lz in [(0, 0), (3, 0), (0, 3), (3, 3)]:
            b.place(2, "brick_1x1", primary, lx, lz, 0)
            b.place(2, "plate_1x1", accent, lx, lz, 0)
        if tier >= 3:
            b.place(2, "arch_1x3", primary, 0, 1, 90)
            b.place(2, "arch_1x3", primary, 0, 2, 90)
            b.place(2, "plate_round_1x1", "frog_green", 1, 0, 0)
            b.place(2, "plate_round_1x1", "frog_green", 2, 0, 0)
            b.place(2, "plate_round_1x1", "frog_green", 1, 3, 0)
            b.place(2, "plate_round_1x1", "frog_green", 2, 3, 0)
        b.place(3, "plate_4x4", primary, 0, 0, 0)
        if tier >= 3:
            b.place(3, "tile_1x2", accent, 1, 0, 90)
            b.place(3, "tile_1x2", accent, 1, 3, 90)
            b.place(3, "plate_1x2", primary, 0, 1, 0)
            b.place(3, "plate_1x2", primary, 3, 1, 0)
        b.place(4, "brick_2x2", primary, 1, 1, 0)
        b.place(4, "slope_1x1_cheese", accent, 0, 1, 270)
        b.place(4, "slope_1x1_cheese", accent, 3, 1, 90)
        b.place(4, "slope_1x1_cheese", accent, 0, 2, 270)
        b.place(4, "slope_1x1_cheese", accent, 3, 2, 90)
        b.place(5, "plate_2x2", accent, 1, 1, 0)
        b.place(5, "brick_2x2", primary, 1, 1, 0)
        b.place(6, "plate_2x2", primary, 1, 1, 0)
        b.place(6, "brick_2x2", primary, 1, 1, 0)
        b.place(7, "cone_2x2", accent, 1, 1, 0)
        b.place(8, "cone_1x1", accent, 1, 1, 0)
        if tier >= 3:
            b.place(6, "plate_round_1x1", "crown_yellow", 0, 0, 0)
            b.place(6, "plate_round_1x1", "crown_yellow", 3, 0, 0)
            b.place(6, "plate_round_1x1", "crown_yellow", 0, 3, 0)
            b.place(6, "plate_round_1x1", "crown_yellow", 3, 3, 0)
            b.place(7, "plate_round_1x1", "metallic_silver", 2, 1, 0)
            b.place(7, "plate_round_1x1", "metallic_silver", 1, 2, 0)
            b.place(8, "plate_round_1x1", "crown_yellow", 1, 1, 0)

    steps = b.finalize_steps(7 + (2 if tier >= 3 else 0))
    return b.bricks, steps


def build_castle_landmark(wall_col, roof_col, base_col, accent_col, style="castle", tier=2):
    """Multi-Tower Castles, Pyramids, Colosseum, Taj Mahal, Himeji, Notre-Dame, Rivendell & Pagodas!"""
    b = LegoBuilder()
    b.place(1, "plate_4x4", base_col, 0, 0, 0)
    b.place(1, "plate_2x4", base_col, 4, 0, 0)

    if style == "pyramid":
        # Stepped Great Pyramid of Giza beside the blue Nile!
        b.place(2, "plate_1x4", "bugatti_azure", 5, 0, 0)
        b.place(2, "brick_2x4", wall_col, 0, 0, 0)
        b.place(2, "brick_2x4", wall_col, 2, 0, 0)
        b.place(3, "plate_4x4", wall_col, 0, 0, 0)
        b.place(4, "brick_2x2", wall_col, 1, 1, 0)
        b.place(4, "slope_1x2", wall_col, 0, 1, 270)
        b.place(4, "slope_1x2", wall_col, 2, 1, 90)
        b.place(5, "plate_2x2", wall_col, 1, 1, 0)
        b.place(6, "cone_2x2", "pearl_gold", 1, 1, 0)  # Golden capstone!
        b.place(6, "plate_1x2", "frog_green", 4, 1, 0)
        b.place(6, "cone_1x1", "warm_tan", 4, 2, 0)
    elif style == "colosseum":
        # Multi-tiered arched Roman Colosseum oval!
        for ax, az, ar in [(1, 0, 90), (1, 3, 90), (0, 0, 0), (4, 0, 0)]:
            b.place(2, "arch_1x3", wall_col, ax, az, ar)
        b.place(3, "plate_4x4", accent_col, 0, 0, 0)
        b.place(3, "plate_1x4", accent_col, 4, 0, 0)
        for ax, az, ar in [(1, 0, 90), (1, 3, 90), (0, 0, 0), (4, 0, 0)]:
            b.place(4, "arch_1x3", wall_col, ax, az, ar)
        b.place(5, "plate_2x4", wall_col, 0, 0, 90)
        b.place(5, "plate_2x4", wall_col, 0, 2, 90)
        b.place(5, "plate_1x4", accent_col, 4, 0, 0)
        for ax, az, ar in [(1, 0, 90), (0, 0, 0)]:
            b.place(6, "arch_1x3", wall_col, ax, az, ar)
        b.place(6, "brick_1x3", wall_col, 0, 0, 90)
        b.place(6, "brick_1x2", wall_col, 3, 0, 90)
        b.place(7, "tile_1x2", accent_col, 1, 0, 90)
        b.place(7, "tile_1x2", accent_col, 3, 0, 90)
        b.place(7, "plate_round_1x1", "olive_green", 5, 0, 0)
        b.place(7, "plate_round_1x1", "olive_green", 5, 3, 0)
        b.place(8, "slope_1x1_cheese", wall_col, 0, 3, 0)
        b.place(8, "slope_1x1_cheese", wall_col, 4, 3, 0)
        b.place(8, "plate_1x2", wall_col, 2, 1, 90)
        b.place(8, "tile_1x2", accent_col, 2, 1, 90)
    else:
        # Grand Citadel / Hogwarts / Disney Castle / Taj Mahal / Rivendell / Himeji / Ninjago Pagoda!
        b.place(2, "brick_2x2", wall_col, 0, 0, 0)
        b.place(2, "brick_2x2", wall_col, 4, 0, 0)
        b.place(2, "arch_1x3", wall_col, 2, 0, 90)
        b.place(2, "brick_2x2", wall_col, 2, 1, 0)
        b.place(3, "plate_2x4", accent_col, 1, 0, 90)
        b.place(3, "brick_2x2", wall_col, 2, 1, 0)
        b.place(4, "brick_2x2", wall_col, 0, 0, 0)
        b.place(4, "brick_2x2", wall_col, 4, 0, 0)
        b.place(5, "cone_2x2", roof_col, 0, 0, 0)
        b.place(5, "cone_2x2", roof_col, 4, 0, 0)
        b.place(6, "plate_2x2", accent_col, 2, 1, 0)
        b.place(6, "brick_2x2", wall_col, 2, 1, 0)
        b.place(7, "cone_2x2", roof_col, 2, 1, 0)
        b.place(7, "plate_round_1x1", "pearl_gold", 2, 1, 0)
        if tier >= 3:
            b.place(8, "brick_1x1", wall_col, 0, 3, 0)
            b.place(8, "brick_1x1", wall_col, 5, 3, 0)
            b.place(8, "brick_1x2", wall_col, 0, 2, 0)
            b.place(8, "brick_1x2", wall_col, 5, 2, 0)
            b.place(8, "cone_1x1", roof_col, 0, 3, 0)
            b.place(8, "cone_1x1", roof_col, 5, 3, 0)
            b.place(8, "tile_1x2", accent_col, 2, 3, 90)
            b.place(9, "plate_round_1x1", accent_col, 1, 3, 0)
            b.place(9, "plate_round_1x1", accent_col, 4, 3, 0)
            b.place(9, "slope_1x1_cheese", wall_col, 1, 2, 0)
            b.place(9, "slope_1x1_cheese", wall_col, 4, 2, 0)
            b.place(9, "plate_1x2", accent_col, 0, 2, 0)
            b.place(9, "plate_1x2", accent_col, 5, 2, 0)
            b.place(9, "plate_round_1x1", "pearl_gold", 0, 2, 0)
            b.place(9, "plate_round_1x1", "pearl_gold", 5, 2, 0)
            b.place(10, "brick_1x2", accent_col, 2, 3, 90)
            b.place(10, "slope_1x1_cheese", roof_col, 2, 3, 0)
            b.place(10, "slope_1x1_cheese", roof_col, 3, 3, 0)
            b.place(10, "plate_round_1x1", "crown_yellow", 1, 0, 0)
            b.place(10, "plate_round_1x1", "crown_yellow", 4, 0, 0)

    steps = b.finalize_steps(7 + (2 if tier >= 3 else 0))
    return b.bricks, steps


def build_modular_skyline(wall_a, wall_b, roof_col, accent_col, base_col="dark_slate", tier=2):
    """Modular Buildings, Skylines & Cozy Architectural Cottages (NYC, Tokyo, Natural History Museum, Tudor Corner, Home Alone, Fishing Store)!"""
    b = LegoBuilder()
    b.place(1, "plate_4x4", base_col, 0, 0, 0)
    b.place(1, "plate_2x4", base_col, 4, 0, 0)
    # Left & Right building wings
    b.place(2, "brick_2x3", wall_a, 0, 0, 0)
    b.place(2, "brick_2x3", wall_b, 2, 0, 0)
    b.place(2, "brick_2x3", wall_a, 4, 0, 0)
    b.place(3, "plate_2x4", accent_col, 0, 0, 90)
    b.place(3, "plate_2x2", accent_col, 4, 0, 0)
    # Second floor
    b.place(4, "brick_2x2", wall_a, 0, 0, 0)
    b.place(4, "brick_2x2", wall_b, 2, 0, 0)
    b.place(4, "brick_1x2", wall_a, 4, 0, 0)
    # Rooflines & skyline spires
    b.place(5, "slope_2x2", roof_col, 0, 0, 0)
    b.place(5, "brick_2x2", wall_b, 2, 0, 0)
    b.place(5, "slope_1x2", roof_col, 4, 0, 0)
    b.place(6, "cone_2x2", roof_col, 2, 0, 0)
    b.place(6, "cone_1x1", accent_col, 2, 0, 0)
    # Street sidewalk trees, lamps & architectural tiles
    b.place(6, "tile_1x2", "light_grey", 1, 3, 90)
    b.place(6, "tile_1x2", "light_grey", 3, 3, 90)
    b.place(7, "cylinder_1x1", "wood_brown", 0, 3, 0)
    b.place(7, "plate_round_1x1", "frog_green", 0, 3, 0)
    b.place(7, "cylinder_1x1", "penguin_black", 5, 3, 0)
    b.place(7, "plate_round_1x1", "crown_yellow", 5, 3, 0)
    if tier >= 3:
        b.place(8, "brick_1x2", accent_col, 5, 1, 0)
        b.place(8, "cone_1x1", roof_col, 5, 1, 0)
        b.place(8, "plate_round_1x1", "trans_blue", 1, 2, 0)
        b.place(8, "plate_round_1x1", "trans_blue", 3, 2, 0)
        b.place(8, "plate_1x2", accent_col, 1, 3, 90)
        b.place(8, "plate_1x2", accent_col, 3, 3, 90)
        b.place(9, "slope_1x1_cheese", roof_col, 0, 2, 0)
        b.place(9, "slope_1x1_cheese", roof_col, 4, 2, 0)
        b.place(9, "plate_round_1x1", "pearl_gold", 2, 2, 0)
        b.place(9, "plate_round_1x1", "pearl_gold", 3, 2, 0)
    steps = b.finalize_steps(7 + (1 if tier >= 3 else 0))
    return b.bricks, steps


def build_botanical(pot_col, stem_col, bloom_a, bloom_b, bloom_c=None, tier=1):
    """Botanical Display Sets (Bonsai Tree, Orchid, Flower Bouquet, Wildflowers, Succulents, Sunflowers, Deku Tree, Macaws)!"""
    b = LegoBuilder()
    if bloom_c is None:
        bloom_c = bloom_a
    # Step 1-2: Sculpted Ceramic / Wooden Display Pot
    b.place(1, "plate_4x4", pot_col, 0, 0, 0)
    b.place(2, "brick_2x2", pot_col, 1, 1, 0)
    b.place(2, "slope_1x2", pot_col, 0, 1, 270)
    b.place(2, "slope_1x2", pot_col, 2, 1, 90)
    b.place(3, "plate_4x4", "dark_brown", 0, 0, 0)  # Soil bed!
    # Step 3-4: Organic Stems / Trunk
    b.place(4, "cylinder_1x1", stem_col, 1, 1, 0)
    b.place(4, "cylinder_1x1", stem_col, 2, 2, 0)
    b.place(4, "cylinder_1x1", stem_col, 1, 1, 0)
    b.place(4, "cylinder_1x1", stem_col, 2, 2, 0)
    # Step 5-6: Layered Botanical Canopy / Blossoms!
    b.place(5, "plate_4x4", bloom_a, 0, 0, 0)
    b.place(5, "plate_2x2", bloom_b, 1, 1, 0)
    b.place(6, "dish_2x2", bloom_a, 0, 0, 0)
    b.place(6, "dish_2x2", bloom_b, 2, 2, 0)
    b.place(6, "plate_round_1x1", bloom_c, 0, 3, 0)
    b.place(6, "plate_round_1x1", bloom_c, 3, 0, 0)
    b.place(6, "plate_round_1x1", "crown_yellow", 1, 1, 0)
    b.place(6, "plate_round_1x1", "crown_yellow", 2, 2, 0)
    b.place(6, "slope_1x1_cheese", "lime_green", 0, 2, 270)
    b.place(6, "slope_1x1_cheese", "lime_green", 3, 1, 90)
    if tier >= 2:
        b.place(7, "cylinder_1x1", stem_col, 2, 1, 0)
        b.place(7, "dish_2x2", bloom_c, 1, 0, 0)
        b.place(7, "plate_round_1x1", bloom_b, 2, 0, 0)
        b.place(7, "plate_round_1x1", bloom_a, 1, 3, 0)
    steps = b.finalize_steps(6 + (1 if tier >= 2 else 0))
    return b.bricks, steps


def build_framed_art(frame_col, palette_rows):
    """3D Relief LEGO Art Masterpiece standing upright in an ornate collector frame (Starry Night, Great Wave, Milky Way, Mona Lisa)!"""
    b = LegoBuilder()
    # Easel display base + bottom frame rail
    b.place(1, "plate_4x4", "penguin_black", 0, 0, 0)
    b.place(1, "plate_2x4", "penguin_black", 4, 0, 0)
    b.place(2, "brick_1x3", frame_col, 0, 1, 90)
    b.place(2, "brick_1x3", frame_col, 3, 1, 90)
    # 4 vertical relief layers of 3D textured mosaic brushstrokes!
    for layer_i, row_cols in enumerate(palette_rows):
        st = 3 + layer_i
        b.place(st, "brick_1x1", frame_col, 0, 1, 0)
        for c_i, col in enumerate(row_cols):
            b.place(st, "brick_1x1", col, 1 + c_i, 1, 0)
        b.place(st, "brick_1x1", frame_col, 5, 1, 0)
    # Top ornate frame rail + protruding 3D relief accent dots!
    b.place(7, "plate_1x4", frame_col, 0, 1, 90)
    b.place(7, "plate_1x2", frame_col, 4, 1, 90)
    b.place(7, "tile_1x2", frame_col, 1, 1, 90)
    b.place(7, "tile_1x2", frame_col, 3, 1, 90)
    b.place(7, "plate_round_1x1", palette_rows[-1][0], 1, 2, 0)
    b.place(7, "plate_round_1x1", palette_rows[-1][-1], 4, 2, 0)
    steps = b.finalize_steps(7)
    return b.bricks, steps


# ============================================================
# THE TOP 100 MOST POPULAR LEGO SETS ROSTER
# ============================================================

TOP_100 = [
    # --- 1. SUPERCARS & VEHICLES (16) ---
    ("lamborghini_sian", "Lamborghini Sián FKP 37", "Technic #42115", "Supercars", "lambo_lime", "crown_yellow",
     "Iconic 1:8 scale Mantice Lime Italian V12 hypercar with sculpted aero nose, smoked canopy, and golden accents.",
     lambda: build_supercar("lambo_lime", "penguin_black", "pearl_gold", "penguin_black", True, 3)),
    ("lamborghini_countach", "Lamborghini Countach", "Speed Champions #76908", "Supercars", "pure_white", "cherry_red",
     "Classic white wedge supercar featuring angled bodywork, quad taillights, and signature rear wing.",
     lambda: build_supercar("pure_white", "dark_slate", "cherry_red", "penguin_black", True, 1)),
    ("bugatti_chiron", "Bugatti Chiron", "Technic #42083", "Supercars", "bugatti_azure", "navy_blue",
     "Two-tone French Azure and Midnight Blue hypercar with horseshoe front profile and active rear wing.",
     lambda: build_supercar("bugatti_azure", "navy_blue", "sky_cyan", "navy_blue", True, 3)),
    ("ferrari_daytona_sp3", "Ferrari Daytona SP3", "Technic #42143", "Supercars", "cherry_red", "pearl_gold",
     "Glossy Corsa Red Italian endurance supercar with slatted rear deck and low aerodynamic cockpit.",
     lambda: build_supercar("cherry_red", "penguin_black", "crown_yellow", "penguin_black", False, 3)),
    ("porsche_911_gt3_rs", "Porsche 911 GT3 RS", "Technic #42056", "Supercars", "fox_orange", "penguin_black",
     "Track-bred Lava Orange coupe with black racing trim, smoked glass cabin, and towering rear GT wing.",
     lambda: build_supercar("fox_orange", "penguin_black", "pure_white", "penguin_black", True, 2)),
    ("mclaren_p1", "McLaren P1 Hypercar", "Technic #42172", "Supercars", "warm_amber", "penguin_black",
     "Signature Papaya Amber British hybrid hypercar with dark carbon side intakes and sculpted aero deck.",
     lambda: build_supercar("warm_amber", "penguin_black", "fox_orange", "dark_slate", True, 3)),
    ("nissan_skyline_gtr", "Nissan Skyline GT-R R34", "Speed Champions #76917", "Supercars", "metallic_silver", "royal_blue",
     "Street-racing Metallic Silver icon with Royal Blue side stripes and rear drift wing.",
     lambda: build_supercar("metallic_silver", "royal_blue", "sky_cyan", "dark_slate", True, 1)),
    ("aston_martin_db5", "007 Aston Martin DB5", "Speed Champions #76911", "Supercars", "metallic_silver", "dark_slate",
     "Timeless silver British grand tourer with crisp chrome trim and classic sloped cabin.",
     lambda: build_supercar("metallic_silver", "light_grey", "pure_white", "dark_slate", False, 1)),
    ("ferrari_512_m", "1970 Ferrari 512 M", "Speed Champions #76906", "Supercars", "cherry_red", "pure_white",
     "Retro endurance prototype racer dressed in bright Corsa Red with crisp white number striping.",
     lambda: build_supercar("cherry_red", "pure_white", "crown_yellow", "dark_slate", True, 1)),
    ("koenigsegg_jesko", "Koenigsegg Jesko Absolut", "Technic #42173", "Supercars", "dark_slate", "fox_orange",
     "Swedish megacar in stealth Slate Grey accented with vivid orange aero trim and low splitter.",
     lambda: build_supercar("dark_slate", "penguin_black", "fox_orange", "penguin_black", True, 2)),
    ("mercedes_amg_f1", "Mercedes-AMG F1 W14", "Technic #42171", "Supercars", "penguin_black", "teal_cyan",
     "Open-wheel Formula 1 single-seater in carbon black with Petronas Turquoise wing stripes and slick tires.",
     lambda: build_f1_racer("penguin_black", "dark_slate", "teal_cyan")),
    ("aston_martin_f1", "Aston Martin AMR25 F1", "Speed Champions #77245", "Supercars", "dark_green", "lime_green",
     "British Racing Emerald Formula 1 racer highlighted with bright lime nose and DRS wing trim.",
     lambda: build_f1_racer("dark_green", "teal_cyan", "lime_green")),
    ("porsche_gt3_rexy", "Porsche 911 GT3 R Rexy", "Technic #42209", "Supercars", "frog_green", "lime_green",
     "Fan-favorite endurance GT racer finished in vibrant dinosaur lime and bright green livery.",
     lambda: build_supercar("frog_green", "lime_green", "pure_white", "penguin_black", True, 2)),
    ("batmobile_1989", "1989 Batmobile", "DC Collector #76139", "Supercars", "penguin_black", "crown_yellow",
     "Sleek Jet Black Gotham machine with long sculpted hood, bat-fin rear profile, and golden accent emblem.",
     lambda: build_supercar("penguin_black", "dark_slate", "crown_yellow", "penguin_black", True, 2)),
    ("delorean_time_machine", "Back to the Future Time Machine", "Icons #10300", "Supercars", "metallic_silver", "trans_blue",
     "Brushed silver DeLorean coupe equipped with glowing ice-blue flux conduits and rear reactor vents.",
     lambda: build_supercar("metallic_silver", "dark_slate", "trans_blue", "penguin_black", False, 2)),
    ("ghostbusters_ecto1", "Ghostbusters ECTO-1", "Icons #10274", "Supercars", "pure_white", "cherry_red",
     "Classic white paranormal cruiser topped with red-and-blue roof beacons and equipment rack.",
     lambda: build_supercar("pure_white", "cherry_red", "trans_blue", "light_grey", False, 2, "light_grey")),

    # --- 2. MINECRAFT (14) ---
    ("mc_crafting_table", "Minecraft Crafting Table", "Minecraft #21265", "Minecraft", "wood_brown", "dark_brown",
     "Display cube crafted in oak and dark brown planks topped with the iconic checkered crafting grid.",
     lambda: build_minecraft_biome("frog_green", "wood_brown", "dark_brown", "crafting", 2)),
    ("mc_mountain_cave", "The Mountain Cave", "Minecraft #21137", "Minecraft", "light_grey", "frog_green",
     "Multi-level Minecraft stone peak featuring an arched cavern entrance, emerald turf, and blue waterfall.",
     lambda: build_minecraft_biome("frog_green", "light_grey", "dark_slate", "biome", 3)),
    ("mc_the_village", "The Village", "Minecraft #21128", "Minecraft", "wood_brown", "warm_tan",
     "Bustling Overworld settlement built with oak cottages, arched doorway, and sunny meadow terrain.",
     lambda: build_minecraft_biome("frog_green", "warm_tan", "wood_brown", "biome", 2)),
    ("mc_creeper_mine", "The Creeper Mine", "Minecraft #21155", "Minecraft", "frog_green", "pearl_gold",
     "Brick-built giant Creeper monument overlooking an Overworld gold ore mine and glowing torches.",
     lambda: build_minecraft_biome("dark_tan", "light_grey", "frog_green", "creeper", 2)),
    ("mc_bee_cottage", "The Bee Cottage", "Minecraft #21165", "Minecraft", "crown_yellow", "penguin_black",
     "Cozy yellow-and-black striped bee-shaped house resting on flower-dotted green grass.",
     lambda: build_minecraft_biome("frog_green", "crown_yellow", "penguin_black", "biome", 1)),
    ("mc_fox_lodge", "The Fox Lodge", "Minecraft #21178", "Minecraft", "fox_orange", "pure_white",
     "Snug orange woodland fox cottage nestled in a snowy taiga biome with white trim.",
     lambda: build_minecraft_biome("pure_white", "fox_orange", "wood_brown", "biome", 1)),
    ("mc_axolotl_house", "The Axolotl House", "Minecraft #21247", "Minecraft", "blossom_pink", "sky_cyan",
     "Underwater coral base shaped like a pastel pink axolotl framed by bright turquoise sea blocks.",
     lambda: build_minecraft_biome("sky_cyan", "blossom_pink", "coral_pink", "biome", 1)),
    ("mc_iron_golem_fortress", "The Iron Golem Fortress", "Minecraft #21250", "Minecraft", "pure_white", "frog_green",
     "Fortified white-stone stronghold styled after a towering vine-draped Iron Golem.",
     lambda: build_minecraft_biome("frog_green", "pure_white", "light_grey", "biome", 3)),
    ("mc_cherry_blossom", "The Cherry Blossom Garden", "Minecraft #21260", "Minecraft", "blossom_pink", "dark_brown",
     "Peaceful pink cherry blossom tree overhanging a wooden footbridge and turquoise stream.",
     lambda: build_minecraft_biome("frog_green", "dark_brown", "blossom_pink", "blossom", 1)),
    ("mc_nether_bastion", "The Nether Bastion", "Minecraft #21185", "Minecraft", "dark_red", "trans_orange",
     "Dark basalt and crimson Netherrack stronghold lit by glowing molten lava pools.",
     lambda: build_minecraft_biome("dark_red", "dark_slate", "trans_orange", "biome", 2)),
    ("mc_end_arena", "The End Arena", "Minecraft #21242", "Minecraft", "royal_purple", "warm_tan",
     "Endstone battle platform flanked by dark obsidian pillars and violet portal crystals.",
     lambda: build_minecraft_biome("warm_tan", "penguin_black", "royal_purple", "biome", 2)),
    ("mc_llama_village", "The Llama Village", "Minecraft #21188", "Minecraft", "warm_tan", "terracotta",
     "Playful savanna village built around a towering sand-tan brick Llama house with colorful accents.",
     lambda: build_minecraft_biome("olive_green", "warm_tan", "terracotta", "biome", 2)),
    ("mc_deep_dark", "The Deep Dark Battle", "Minecraft #21246", "Minecraft", "teal_cyan", "navy_blue",
     "Ancient underground sculk ruins in deep slate and glowing dark turquoise mineral tiles.",
     lambda: build_minecraft_biome("dark_slate", "navy_blue", "teal_cyan", "biome", 2)),
    ("mc_sword_outpost", "The Sword Outpost", "Minecraft #21244", "Minecraft", "sky_cyan", "light_grey",
     "Hillside Minecraft outpost anchored by a towering brick-built Diamond Sword monument.",
     lambda: build_minecraft_biome("frog_green", "light_grey", "sky_cyan", "sword", 1)),

    # --- 3. STAR WARS (14) ---
    ("sw_millennium_falcon", "UCS Millennium Falcon", "Star Wars #75192", "Star Wars", "light_grey", "trans_blue",
     "Legendary Corellian YT-1300 freighter with twin front mandibles, sensor dish, offset cockpit, and blue hyperdrive.",
     lambda: build_capital_ship("falcon", "light_grey", "dark_slate", "metallic_silver")),
    ("sw_death_star", "UCS Death Star", "Star Wars #75159", "Star Wars", "light_grey", "lime_green",
     "Faceted Imperial battle station featuring an equatorial trench and green-focused superlaser dish.",
     lambda: build_capital_ship("death_star", "light_grey", "dark_slate", "metallic_silver")),
    ("sw_atat_walker", "UCS AT-AT Walker", "Star Wars #75313", "Star Wars", "light_grey", "pure_white",
     "Four-legged Imperial armored transport marching across a snowy Hoth baseplate with articulated head.",
     lambda: build_walker_mech("atat", "light_grey", "dark_slate", "cherry_red")),
    ("sw_star_destroyer", "Imperial Star Destroyer", "Star Wars #75252", "Star Wars", "light_grey", "trans_blue",
     "Razor-sharp triangular Imperial warship crowned with its iconic T-bridge tower and blue ion engines.",
     lambda: build_capital_ship("destroyer", "light_grey", "dark_slate", "metallic_silver")),
    ("sw_xwing", "X-Wing Starfighter", "Star Wars #75355", "Star Wars", "pure_white", "cherry_red",
     "Classic Rebel Alliance space superiority fighter with white hull, Red Five stripes, and split wing cannons.",
     lambda: build_starfighter("pure_white", "cherry_red", "light_grey", "trans_orange", 2)),
    ("sw_tie_interceptor", "TIE Interceptor", "Star Wars #75382", "Star Wars", "dark_slate", "penguin_black",
     "Dagger-winged Imperial interceptor finished in slate grey and jet black solar panels.",
     lambda: build_starfighter("dark_slate", "penguin_black", "penguin_black", "lime_green", 2)),
    ("sw_r2d2", "R2-D2 Astromech", "Star Wars #75308", "Star Wars", "pure_white", "royal_blue",
     "Beloved white, royal blue, and metallic silver astromech droid complete with domed sensor head.",
     lambda: build_walker_mech("r2d2", "pure_white", "royal_blue", "metallic_silver")),
    ("sw_grogu", "Grogu Hover Pram", "Star Wars #75318", "Star Wars", "sand_green", "warm_tan",
     "Wide-eared sand-green Foundling tucked inside a tan coat with glossy round eyes.",
     lambda: build_walker_mech("grogu", "sand_green", "warm_tan", "blossom_pink")),
    ("sw_razor_crest", "The Razor Crest", "Star Wars #75331", "Star Wars", "metallic_silver", "dark_slate",
     "Armored Mandalorian gunship with twin overhead engines, metallic grey hull, and tinted cockpit.",
     lambda: build_starfighter("metallic_silver", "dark_slate", "light_grey", "trans_orange", 3)),
    ("sw_darth_vader_helmet", "Darth Vader Helmet", "Star Wars #75304", "Star Wars", "penguin_black", "metallic_silver",
     "Glossy Jet Black Sith Lord display bust with angled mask plates and metallic grille details.",
     lambda: build_helmet_or_gauntlet("vader")),
    ("sw_venator_cruiser", "Venator Republic Cruiser", "Star Wars #75367", "Star Wars", "light_grey", "dark_red",
     "Republic flagship featuring crisp crimson hull striping and dual elevated bridge towers.",
     lambda: build_capital_ship("destroyer", "light_grey", "dark_red", "cherry_red")),
    ("sw_501st_walker", "501st Clone Walker", "Star Wars #75345", "Star Wars", "pure_white", "royal_blue",
     "Agile Republic scout walker styled in white armor with signature 501st Royal Blue markings.",
     lambda: build_walker_mech("mech", "pure_white", "royal_blue", "dark_slate")),
    ("sw_boba_fett_starship", "Boba Fett's Starship", "Star Wars #75312", "Star Wars", "olive_green", "dark_red",
     "Distinctive bounty hunter starship combining weathered olive green armor with dark crimson hull trim.",
     lambda: build_starfighter("olive_green", "dark_red", "dark_slate", "trans_blue", 2)),
    ("sw_jedi_interceptor", "Jedi Interceptor", "Star Wars #75281", "Star Wars", "crown_yellow", "dark_slate",
     "Compact golden-yellow Jedi starfighter with angled wing foils and central smoked cockpit.",
     lambda: build_starfighter("crown_yellow", "dark_slate", "crown_yellow", "trans_blue", 1)),

    # --- 4. GAMING ICONS (12) ---
    ("game_nes_console", "Nintendo Entertainment System", "Super Mario #71374", "Gaming", "light_grey", "cherry_red",
     "Nostalgic 8-bit console paired with a brick-built retro CRT television and red control accents.",
     lambda: build_retro_gaming("nes")),
    ("game_mario_qblock", "Super Mario 64 ? Block", "Super Mario #71391", "Gaming", "crown_yellow", "pure_white",
     "Golden mystery cube punctuated with clean white corner rivets and iconic top emblem.",
     lambda: build_retro_gaming("qblock")),
    ("game_mighty_bowser", "The Mighty Bowser", "Super Mario #71411", "Gaming", "frog_green", "fox_orange",
     "Towering horned Koopa king featuring a spiked green shell, fiery orange mane, and expressive eyes.",
     lambda: build_walker_mech("mech", "frog_green", "crown_yellow", "fox_orange")),
    ("game_piranha_plant", "Super Mario Piranha Plant", "Super Mario #71426", "Gaming", "cherry_red", "frog_green",
     "White-spotted crimson Piranha Plant rising gracefully from a bright green Warp Pipe.",
     lambda: build_retro_gaming("piranha")),
    ("game_zelda_deku_tree", "Great Deku Tree 2-in-1", "Legend of Zelda #77092", "Gaming", "wood_brown", "frog_green",
     "Ancient Hyrule guardian tree with thick dark oak trunk, lush emerald leaves, and glowing blossoms.",
     lambda: build_botanical("dark_slate", "wood_brown", "frog_green", "lime_green", "blossom_pink", 2)),
    ("game_sonic_green_hill", "Sonic Green Hill Zone", "Ideas #21331", "Gaming", "frog_green", "crown_yellow",
     "Classic checkered brown cliffside topped with emerald turf, palm tree, and golden speed loop.",
     lambda: build_retro_gaming("green_hill")),
    ("game_pacman_arcade", "PAC-MAN Arcade", "Icons #10323", "Gaming", "crown_yellow", "penguin_black",
     "Bright yellow retro arcade cabinet complete with joystick deck, glowing blue maze screen, and marquee.",
     lambda: build_retro_gaming("arcade")),
    ("game_atari_2600", "Atari 2600 Console", "Icons #10306", "Gaming", "dark_brown", "fox_orange",
     "Classic 1970s woodgrain and matte-black game deck with vintage switches and mini CRT screen.",
     lambda: build_retro_gaming("atari")),
    ("game_horizon_tallneck", "Horizon Tallneck", "Gaming #76989", "Gaming", "pure_white", "trans_blue",
     "Graceful white disc-headed machine striding across an overgrown moss-and-slate wasteland base.",
     lambda: build_walker_mech("tallneck", "pure_white", "dark_slate", "trans_blue")),
    ("game_nooks_cranny", "Animal Crossing Nook's Cranny", "Animal Crossing #77050", "Gaming", "teal_cyan", "wood_brown",
     "Cozy island general store with weathered timber walls, bright turquoise roof, and street lamp.",
     lambda: build_modular_skyline("warm_tan", "wood_brown", "teal_cyan", "cherry_red", "frog_green", 1)),
    ("game_death_egg_robot", "Sonic Death Egg Robot", "Sonic #76993", "Gaming", "cherry_red", "penguin_black",
     "Bulky red, black, and gold battle mech piloted by Dr. Eggman with shoulder armor.",
     lambda: build_walker_mech("mech", "cherry_red", "penguin_black", "crown_yellow")),
    ("game_mario_yoshi", "Mario & Yoshi Pixel Art", "Super Mario #71438", "Gaming", "frog_green", "cherry_red",
     "Vibrant 16-bit desktop diorama pairing emerald green Yoshi with red and blue hero blocks.",
     lambda: build_retro_gaming("mario_yoshi")),

    # --- 5. ARCHITECTURE & LANDMARKS (12) ---
    ("arch_eiffel_tower", "Eiffel Tower", "Icons #10307", "Architecture", "dark_slate", "metallic_silver",
     "Soaring Parisian iron lattice tower rising from arched corner piers to a tapered summit spire.",
     lambda: build_tower_spire("dark_slate", "olive_green", "metallic_silver", "eiffel", 3)),
    ("arch_titanic", "RMS Titanic", "Icons #10294", "Architecture", "penguin_black", "warm_amber",
     "Grand transatlantic ocean liner with crimson keel, jet-black hull, white decks, and four amber funnels.",
     lambda: build_capital_ship("titanic", "penguin_black", "pure_white", "warm_amber")),
    ("arch_colosseum", "Roman Colosseum", "Icons #10276", "Architecture", "warm_tan", "dark_tan",
     "Multi-tiered ancient Roman amphitheater sculpted with stacked travertine sandstone arches.",
     lambda: build_castle_landmark("warm_tan", "dark_tan", "olive_green", "dark_tan", "colosseum", 3)),
    ("arch_taj_mahal", "Taj Mahal", "Architecture #21056", "Architecture", "pure_white", "pearl_gold",
     "Symmetrical pure white marble mausoleum featuring a central onion dome and four corner minarets.",
     lambda: build_castle_landmark("pure_white", "pure_white", "light_grey", "pearl_gold", "castle", 3)),
    ("arch_statue_of_liberty", "Statue of Liberty", "Architecture #21042", "Architecture", "sand_green", "warm_tan",
     "Sand-green monument standing proudly atop a stepped sandstone pedestal with golden torch crown.",
     lambda: build_tower_spire("sand_green", "warm_tan", "pearl_gold", "liberty", 2)),
    ("arch_great_pyramid", "Great Pyramid of Giza", "Architecture #21058", "Architecture", "warm_tan", "pearl_gold",
     "Stepped limestone pyramid topped with a gleaming golden capstone overlooking the blue Nile.",
     lambda: build_castle_landmark("warm_tan", "pearl_gold", "dark_tan", "pearl_gold", "pyramid", 2)),
    ("arch_himeji_castle", "Himeji Castle", "Architecture #21060", "Architecture", "pure_white", "dark_slate",
     "Tiered white Japanese hilltop citadel framed by dark tiled eaves and lush cherry blossom terrain.",
     lambda: build_castle_landmark("pure_white", "dark_slate", "frog_green", "blossom_pink", "castle", 3)),
    ("arch_notre_dame", "Notre-Dame de Paris", "Architecture #21061", "Architecture", "warm_tan", "dark_slate",
     "Gothic cathedral showcase with twin stone bell towers, arched portals, and slender central spire.",
     lambda: build_castle_landmark("warm_tan", "dark_slate", "light_grey", "pearl_gold", "castle", 3)),
    ("arch_nyc_skyline", "New York City Skyline", "Architecture #21028", "Architecture", "light_grey", "sand_green",
     "Compact architectural skyline uniting the Empire State, Chrysler spire, Flatiron, and Liberty.",
     lambda: build_modular_skyline("light_grey", "metallic_silver", "dark_slate", "sand_green", "penguin_black", 2)),
    ("arch_tokyo_skyline", "Tokyo Skyline", "Architecture #21051", "Architecture", "cherry_red", "blossom_pink",
     "Vibrant Tokyo display featuring Tokyo Tower crimson accents, modern towers, and sakura blooms.",
     lambda: build_modular_skyline("pure_white", "cherry_red", "dark_slate", "blossom_pink", "penguin_black", 2)),
    ("arch_concorde", "Concorde Supersonic Jet", "Icons #10318", "Architecture", "pure_white", "navy_blue",
     "Sleek pure white delta-wing supersonic airliner featuring a droop nose and crisp navy trim.",
     lambda: build_starfighter("pure_white", "navy_blue", "pure_white", "dark_slate", 3)),
    ("arch_trevi_fountain", "Trevi Fountain", "Architecture #21062", "Architecture", "pure_white", "sky_cyan",
     "Baroque white travertine palazzo arches cascading into a translucent turquoise Roman basin.",
     lambda: build_castle_landmark("pure_white", "light_grey", "sky_cyan", "trans_blue", "castle", 2)),

    # --- 6. BOTANICALS & FINE ART (12) ---
    ("bot_bonsai_tree", "Bonsai Tree", "Botanicals #10281", "Botanicals & Art", "blossom_pink", "dark_brown",
     "Serene sculpted wooden bonsai trunk crowned with pink cherry blossoms inside a dark slate planter.",
     lambda: build_botanical("penguin_black", "dark_brown", "blossom_pink", "coral_pink", "pure_white", 2)),
    ("bot_orchid", "Orchid", "Botanicals #10311", "Botanicals & Art", "pure_white", "magenta",
     "Fluted blue-slate ceramic planter supporting tall emerald stems and white-and-magenta orchid blooms.",
     lambda: build_botanical("navy_blue", "stem_green", "pure_white", "magenta", "blossom_pink", 2)),
    ("bot_flower_bouquet", "Flower Bouquet", "Botanicals #10280", "Botanicals & Art", "cherry_red", "crown_yellow",
     "Colorful bouquet of sculpted crimson roses, golden daisies, and lavender blossoms in a clay vase.",
     lambda: build_botanical("terracotta", "stem_green", "cherry_red", "crown_yellow", "lavender", 2)),
    ("bot_wildflower_bouquet", "Wildflower Bouquet", "Botanicals #10313", "Botanicals & Art", "bugatti_azure", "fox_orange",
     "Meadow-inspired display bursting with cornflower blue, warm amber poppies, and magenta lupins.",
     lambda: build_botanical("warm_tan", "frog_green", "bugatti_azure", "fox_orange", "magenta", 2)),
    ("bot_succulents", "Succulents", "Botanicals #10309", "Botanicals & Art", "sand_green", "coral_pink",
     "Geometric desert rosettes crafted in sand green, lime, and vibrant coral inside a sleek black planter.",
     lambda: build_botanical("penguin_black", "olive_green", "sand_green", "lime_green", "coral_pink", 1)),
    ("bot_tranquil_garden", "Tranquil Garden", "Icons #10315", "Botanicals & Art", "cherry_red", "blossom_pink",
     "Japanese tea pavilion paired with an arched crimson bridge, pink sakura foliage, and calm water.",
     lambda: build_castle_landmark("wood_brown", "dark_slate", "sky_cyan", "cherry_red", "castle", 2)),
    ("art_starry_night", "Van Gogh Starry Night", "Ideas #21333", "Botanicals & Art", "navy_blue", "crown_yellow",
     "3D textured brick homage to Van Gogh with swirling cobalt sky, glowing yellow moon, and dark cypress.",
     lambda: build_framed_art("penguin_black", [
         ["dark_green", "navy_blue", "bugatti_azure", "warm_tan"],
         ["dark_green", "bugatti_azure", "sky_cyan", "navy_blue"],
         ["navy_blue", "sky_cyan", "pure_white", "crown_yellow"],
         ["navy_blue", "bugatti_azure", "sky_cyan", "crown_yellow"],
     ])),
    ("art_great_wave", "Hokusai The Great Wave", "Art #31208", "Botanicals & Art", "navy_blue", "pure_white",
     "Layered Japanese woodblock wave cresting in deep indigo and frothy white foam before Mount Fuji.",
     lambda: build_framed_art("warm_tan", [
         ["navy_blue", "bugatti_azure", "pure_white", "navy_blue"],
         ["bugatti_azure", "pure_white", "sky_cyan", "pure_white"],
         ["pure_white", "sky_cyan", "warm_tan", "pure_white"],
         ["warm_tan", "warm_tan", "light_grey", "warm_tan"],
     ])),
    ("art_milky_way", "The Milky Way Galaxy", "Art #31212", "Botanicals & Art", "royal_purple", "sky_cyan",
     "Rich 3D relief cosmos blending deep space violet, magenta nebulae, bright cyan stars, and gold dust.",
     lambda: build_framed_art("penguin_black", [
         ["navy_blue", "royal_purple", "magenta", "navy_blue"],
         ["royal_purple", "lavender", "blossom_pink", "sky_cyan"],
         ["sky_cyan", "pure_white", "crown_yellow", "royal_purple"],
         ["navy_blue", "sky_cyan", "magenta", "navy_blue"],
     ])),
    ("art_mona_lisa", "Da Vinci Mona Lisa", "Art #31213", "Botanicals & Art", "pearl_gold", "olive_green",
     "Renaissance portrait mosaic mounted inside a sculpted brushed-gold museum gallery frame.",
     lambda: build_framed_art("pearl_gold", [
         ["dark_brown", "penguin_black", "penguin_black", "dark_brown"],
         ["olive_green", "dark_brown", "warm_tan", "olive_green"],
         ["olive_green", "dark_brown", "warm_tan", "dark_tan"],
         ["sand_green", "olive_green", "dark_tan", "sand_green"],
     ])),
    ("art_sunflowers", "Van Gogh Sunflowers", "Art #31215", "Botanicals & Art", "crown_yellow", "warm_amber",
     "Radiant yellow and warm amber sculpted sunflower blooms bursting from an ochre studio vase.",
     lambda: build_botanical("warm_tan", "olive_green", "crown_yellow", "warm_amber", "fox_orange", 2)),
    ("art_macaw_parrots", "Macaw Parrots", "Art #31211", "Botanicals & Art", "crown_yellow", "blossom_pink",
     "Vivid yellow and blossom-pink tropical macaws perched amidst lush rainforest leaves.",
     lambda: build_botanical("dark_brown", "wood_brown", "crown_yellow", "blossom_pink", "sky_cyan", 1)),

    # --- 7. FANTASY, CASTLES & POP CULTURE (12) ---
    ("fan_rivendell", "LOTR Rivendell", "Icons #10316", "Castles & Fantasy", "warm_tan", "fox_orange",
     "Elven sanctuary uniting delicate sandstone pavilions, sage roofs, and glowing autumn foliage.",
     lambda: build_castle_landmark("warm_tan", "sand_green", "frog_green", "fox_orange", "castle", 3)),
    ("fan_barad_dur", "LOTR Barad-dûr", "Icons #10333", "Castles & Fantasy", "penguin_black", "trans_orange",
     "Menacing obsidian fortress rising over glowing lava fissures to the fiery Eye of Sauron.",
     lambda: build_tower_spire("penguin_black", "dark_slate", "trans_orange", "barad_dur", 3)),
    ("fan_hogwarts_castle", "Hogwarts Castle", "Harry Potter #71043", "Castles & Fantasy", "warm_tan", "dark_slate",
     "Microscale wizarding citadel complete with sandstone great hall, arched viaduct, and dark slate turrets.",
     lambda: build_castle_landmark("warm_tan", "dark_slate", "dark_slate", "pearl_gold", "castle", 3)),
    ("fan_gringotts_bank", "Gringotts Wizarding Bank", "Harry Potter #76417", "Castles & Fantasy", "pure_white", "pearl_gold",
     "Grand white marble wizarding bank topped with gilded trim and vaulted stone foundations.",
     lambda: build_castle_landmark("pure_white", "light_grey", "dark_slate", "pearl_gold", "castle", 3)),
    ("fan_diagon_alley", "Diagon Alley", "Harry Potter #75978", "Castles & Fantasy", "terracotta", "royal_purple",
     "Bustling cobblestone magical street lined with vibrant colorful wizard shopfronts.",
     lambda: build_modular_skyline("terracotta", "royal_purple", "dark_slate", "crown_yellow", "dark_slate", 3)),
    ("fan_lion_knights_castle", "Lion Knights' Castle", "Icons #10305", "Castles & Fantasy", "light_grey", "cherry_red",
     "90th anniversary medieval stone stronghold featuring battlement towers, drawbridge arch, and crimson banners.",
     lambda: build_castle_landmark("light_grey", "dark_slate", "frog_green", "cherry_red", "castle", 3)),
    ("fan_medieval_town", "Medieval Town Square", "Icons #10332", "Castles & Fantasy", "warm_tan", "terracotta",
     "Charming medieval timbered tavern, guard tower, and cobbled village square.",
     lambda: build_modular_skyline("warm_tan", "wood_brown", "terracotta", "frog_green", "light_grey", 2)),
    ("fan_disney_castle", "The Disney Castle", "Disney #43222", "Castles & Fantasy", "pure_white", "royal_blue",
     "Fairytale white stone palace soaring into royal blue spires tipped with shimmering gold.",
     lambda: build_castle_landmark("pure_white", "royal_blue", "light_grey", "pearl_gold", "castle", 3)),
    ("fan_ninjago_gardens", "Ninjago City Gardens", "Ninjago #71741", "Castles & Fantasy", "teal_cyan", "cherry_red",
     "Vibrant multi-tier cyberpunk Asian pagoda tower glowing with turquoise, crimson, and gold details.",
     lambda: build_castle_landmark("teal_cyan", "cherry_red", "sky_cyan", "crown_yellow", "castle", 3)),
    ("fan_destinys_bounty", "Destiny's Bounty", "Ninjago #70738", "Castles & Fantasy", "dark_red", "pearl_gold",
     "Flying crimson-and-gold ninja junk ship rigged with twin white sails and golden dragon figurehead.",
     lambda: build_capital_ship("junk_ship", "dark_red", "wood_brown", "pearl_gold")),
    ("fan_avengers_tower", "Avengers Tower", "Marvel #76269", "Castles & Fantasy", "bugatti_azure", "metallic_silver",
     "Soaring blue-glass superhero skyscraper topped with a cantilevered Stark landing deck.",
     lambda: build_tower_spire("bugatti_azure", "dark_slate", "metallic_silver", "tower", 3)),
    ("fan_infinity_gauntlet", "Infinity Gauntlet", "Marvel #76191", "Castles & Fantasy", "pearl_gold", "royal_purple",
     "Sculpted brushed-gold collector gauntlet set with all six vibrant Infinity Stones on a dark plinth.",
     lambda: build_helmet_or_gauntlet("gauntlet")),

    # --- 8. NASA SPACE, MODULARS & COZY ICONS (8) ---
    ("space_saturn_v", "NASA Apollo Saturn V", "Ideas #92176", "Space & Icons", "pure_white", "penguin_black",
     "Legendary multi-stage lunar rocket in crisp white and black livery standing over orange flame thrusters.",
     lambda: build_tower_spire("pure_white", "dark_slate", "penguin_black", "rocket", 3)),
    ("space_shuttle_discovery", "NASA Space Shuttle Discovery", "Icons #10283", "Space & Icons", "pure_white", "penguin_black",
     "Delta-wing white orbiter accented with heat-shield black trim and triple main engine nozzles.",
     lambda: build_starfighter("pure_white", "penguin_black", "pure_white", "dark_slate", 3)),
    ("space_lunar_lander", "NASA Apollo 11 Lunar Lander", "Icons #10266", "Space & Icons", "pearl_gold", "light_grey",
     "Golden foil Eagle descent module and grey ascent cabin resting on a cratered lunar surface.",
     lambda: build_modular_skyline("pearl_gold", "light_grey", "dark_slate", "crown_yellow", "light_grey", 1)),
    ("space_artemis_sls", "NASA Artemis SLS Rocket", "Icons #10341", "Space & Icons", "fox_orange", "pure_white",
     "Modern deep-space heavy rocket with signature orange core tank and twin white solid boosters.",
     lambda: build_tower_spire("fox_orange", "dark_slate", "pure_white", "rocket", 3)),
    ("icon_natural_history", "Natural History Museum", "Icons #10326", "Space & Icons", "olive_green", "pure_white",
     "Classical olive-green modular museum complete with white grand facade columns and domed skylight.",
     lambda: build_modular_skyline("olive_green", "pure_white", "dark_slate", "pearl_gold", "light_grey", 3)),
    ("icon_tudor_corner", "The Tudor Corner", "Icons #10350", "Space & Icons", "pure_white", "dark_brown",
     "Half-timbered British corner pub and tailor's shop crafted in dark oak beams and crisp white walls.",
     lambda: build_modular_skyline("pure_white", "terracotta", "dark_brown", "teal_cyan", "light_grey", 2)),
    ("icon_old_fishing_store", "Old Fishing Store", "Ideas #21310", "Space & Icons", "sand_green", "wood_brown",
     "Weathered sand-green seaside bait shop perched on rustic timber pilings with a lookout turret.",
     lambda: build_modular_skyline("sand_green", "wood_brown", "dark_green", "warm_tan", "sky_cyan", 2)),
    ("icon_home_alone", "Home Alone House", "Ideas #21330", "Space & Icons", "terracotta", "pure_white",
     "Classic red-brick suburban manor framed with crisp white shutters, snowy eaves, and festive glow.",
     lambda: build_modular_skyline("terracotta", "cherry_red", "pure_white", "frog_green", "pure_white", 3)),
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
    return "LEGENDARY", 950


def main():
    assert len(TOP_100) == 100, f"Expected exactly 100 sets, got {len(TOP_100)}"
    rarity_counts = {}
    theme_counts = {}
    total_bricks = 0

    for sid, name, subtitle, theme, box_col_key, accent_col_key, desc, fn in TOP_100:
        bricks, steps = fn()
        rarity, price = compute_rarity(len(bricks), steps)
        rarity_counts[rarity] = rarity_counts.get(rarity, 0) + 1
        theme_counts[theme] = theme_counts.get(theme, 0) + 1
        total_bricks += len(bricks)

        payload = {
            "id": sid,
            "name": name,
            "subtitle": subtitle,
            "theme": theme,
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

    # Also ensure the original 4 starter sets carry clean theme metadata
    for starter_file in ["crown_frog.json", "penguin_buddy.json", "cozy_fox.json", "twin_cherries.json"]:
        p = os.path.join(SETS_DIR, starter_file)
        if os.path.exists(p):
            with open(p, "r", encoding="utf-8") as f:
                d = json.load(f)
            d["theme"] = "Studio Originals"
            with open(p, "w", encoding="utf-8") as f:
                json.dump(d, f, indent=2)

    print(f"=== GENERATED & VALIDATED {len(TOP_100)} TOP LEGO SETS ({total_bricks} TOTAL BRICKS) ===")
    print("By Theme:", theme_counts)
    print("By Rarity:", rarity_counts)


if __name__ == "__main__":
    main()
