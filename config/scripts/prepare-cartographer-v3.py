#!/usr/bin/env python3
"""Stage a Cartographer V3 CAN commissioning profile from an LDC1612 config."""

import argparse
import configparser
import math
from pathlib import Path
import re


HEADER = re.compile(r"(?m)^\[([^\]\n]+)\][ \t]*(?:#[^\n]*)?$")
SAVE_HEADER = "#*# <---------------------- SAVE_CONFIG ---------------------->"
SAVE_SECTION = re.compile(r"(?m)^#\*# \[([^\]\n]+)\][ \t]*$")
UUID = re.compile(r"[0-9a-f]{12}", re.IGNORECASE)
CAN_LINE = re.compile(r"(?mi)^canbus_uuid\s*:\s*([0-9a-f]{12})\b")
CAL_SOURCE = "Printer-Setup/calibration-probe.cfg"
MACRO_SOURCE = "Printer-Setup/print-macros.cfg"
CAL_OUTPUT = "Printer-Setup/calibration-cartographer-v3.cfg"
MACRO_OUTPUT = "Printer-Setup/print-macros-cartographer-v3.cfg"
PRINTER_OUTPUT = "printer-cartographer-v3.cfg"


def read(source, relative):
    return (source / relative).read_text(encoding="utf-8-sig")


def config(text):
    cfg = configparser.ConfigParser(interpolation=None, inline_comment_prefixes=("#",))
    cfg.read_string(text)
    return cfg


def replace_sections(text, replacements, header=HEADER):
    """Replace named sections while preserving unrelated options and comments."""
    matches = list(header.finditer(text))
    if not matches:
        return text
    pieces = [text[:matches[0].start()]]
    for i, match in enumerate(matches):
        end = matches[i + 1].start() if i + 1 < len(matches) else len(text)
        name = match.group(1).lower()
        pieces.append(replacements.get(name, text[match.start():end]))
    return "".join(pieces)


def coordinates(value):
    x, y = map(float, value.split(","))
    if not math.isfinite(x) or not math.isfinite(y):
        raise ValueError("Non-finite XY coordinate")
    return x, y


def fmt_xy(pair):
    return ", ".join(f"{v:.3f}" for v in pair)


def point_list(value):
    return [coordinates(line) for line in value.strip().splitlines() if line.strip()]


def geometry(hardware, old_cal, old_macros, offset):
    # Physical PEI envelope is the Voron Stealthchanger Orca preset.
    plate_limits = ((0.0, 348.0), (0.0, 336.0))
    axes = (hardware["stepper_x"], hardware["stepper_y"])
    nozzle_min = [max(0.0, axis.getfloat("position_min", fallback=0.0)) for axis in axes]
    nozzle_max = [axis.getfloat("position_max") for axis in axes]
    coil_min = [max(lo + 10, nozzle_min[i] + offset[i] + 2)
                for i, (lo, _) in enumerate(plate_limits)]
    coil_max = [min(hi - 10, nozzle_max[i] + offset[i] - 2)
                for i, (_, hi) in enumerate(plate_limits)]
    center = (nozzle_max[0] / 2, nozzle_max[1] / 2)
    if any(not coil_min[i] + 5 <= center[i] + offset[i] <= coil_max[i] - 5 for i in range(2)):
        raise ValueError("Coil cannot remain safely over PEI near the KTC home center")

    probe = old_cal["probe_eddy_current ldc1612_eddy_coil"]
    old_offset = [probe.getfloat("x_offset"), probe.getfloat("y_offset")]
    old_points = point_list(old_macros["quad_gantry_level"]["points"])
    if len(old_points) != 4:
        raise ValueError("Expected four QGL points in Z0/Z1/Z2/Z3 order")
    points = [
        tuple(min(max(point[i] + old_offset[i], coil_min[i]), coil_max[i]) - offset[i]
              for i in range(2))
        for point in old_points
    ]
    if any(max(p[i] for p in points) - min(p[i] for p in points) < 150 for i in range(2)):
        raise ValueError("Cartographer offsets leave too little span between QGL points")

    mesh = old_cal["bed_mesh"]
    mesh_min = [max(a, b) for a, b in zip(coordinates(mesh["mesh_min"]), coil_min)]
    mesh_max = [min(a, b) for a, b in zip(coordinates(mesh["mesh_max"]), coil_max)]
    if any(not mesh_min[i] < center[i] < mesh_max[i] for i in range(2)):
        raise ValueError("Cartographer mesh does not cover the center")
    return center, points, mesh_min, mesh_max


QGL_MACRO = """[gcode_macro QUAD_GANTRY_LEVEL]
description: Commissioning QGL with the Cartographer scan model
rename_existing: _QUAD_GANTRY_LEVEL
gcode:
    {% if printer.configfile.settings["cartographer scan_model default"] is not defined %}
        {action_raise_error("Calibrate and SAVE_CONFIG the Cartographer default scan model first.")}
    {% elif "xyz" not in printer.toolhead.homed_axes %}
        {action_raise_error("Home XYZ using the verified Cartographer scan model first.")}
    {% endif %}
    _REQUIRE_MOTION_PREPARATION
    INITIALIZE_TOOLCHANGER
    _REQUIRE_TOOL_STATE
    _CARTOGRAPHER_REQUIRE_T0
    SAVE_GCODE_STATE NAME=STATE_QGL
    BED_MESH_CLEAR
    _QUAD_GANTRY_LEVEL
    G28 Z
    RESTORE_GCODE_STATE NAME=STATE_QGL

[gcode_macro _CARTOGRAPHER_REQUIRE_T0]
description: Verify reference tool detection during commissioning
gcode:
    {% if printer.toolchanger.tool_number|default(-1)|int != 0 or printer.toolchanger.detected_tool_number|default(-1)|int != 0 %}
        {action_raise_error("Commissioning QGL requires T0 mounted and detected.")}
    {% endif %}

"""

PRINT_GUARD = """[gcode_macro PRINT_START]
description: Block printing during Cartographer commissioning
gcode:
    {action_raise_error("Cartographer commissioning profile. Finish scan and nozzle-Z validation before enabling production printing.")}

"""


def sensor_config(can_uuid, offset, center, mesh_min, mesh_max):
    return f"""# Cartographer V3 CAN commissioning. The Cartographer plugin owns PROBE and mesh.
[mcu cartographer]
canbus_uuid: {can_uuid}
canbus_interface: can0

[cartographer]
mcu: cartographer
x_offset: {offset[0]:.3f}
y_offset: {offset[1]:.3f}
travel_speed: 80
lift_speed: 8

[cartographer scan]
mesh_height: 3
mesh_max_corner_radius: 0

[bed_mesh]
zero_reference_position: {fmt_xy(center)}
mesh_min: {fmt_xy(mesh_min)}
mesh_max: {fmt_xy(mesh_max)}
horizontal_move_z: 3
speed: 150
probe_count: 20, 20
adaptive_margin: 10
mesh_pps: 0, 0

"""


def printer_profile(original):
    regular, mark, saved = original.partition(SAVE_HEADER)
    if not mark:
        raise ValueError("Source printer.cfg has no SAVE_CONFIG block to preserve")
    source_cfg = config(regular)
    if any(s.lower().startswith(("scanner", "cartographer", "mcu cartographer"))
           for s in source_cfg.sections()):
        raise ValueError("Remove legacy probe sections from the source before staging")
    for source, target in ((CAL_SOURCE, CAL_OUTPUT), (MACRO_SOURCE, MACRO_OUTPUT)):
        old = f"[include {source}]"
        if regular.count(old) != 1 or not source_cfg.has_section(f"include {source}"):
            raise ValueError(f"Expected one active {old}")
        regular = regular.replace(old, f"[include {target}]", 1)
    regular = regular.replace("# LDC1612 owns Z home/mesh/tap; Axiscope and first-layer tests own",
                              "# Cartographer owns Z home/QGL/mesh; Axiscope and first-layer tests own")
    remove = {m.group(1).lower(): "" for m in SAVE_SECTION.finditer(saved)
              if m.group(1).lower().startswith(("probe_eddy_current ", "bed_mesh ",
                                                "cartographer ", "scanner"))
              or m.group(1).lower() in {"temperature_probe ldc1612_eddy_coil",
                                         "axis_twist_compensation", "cartographer"}}
    return ("# Staged Cartographer commissioning profile.\n" + regular
            + mark + replace_sections(saved, remove, header=SAVE_SECTION))


def prepare(source, output, can_uuid, offset):
    if not UUID.fullmatch(can_uuid) or not all(math.isfinite(v) for v in offset):
        raise ValueError("Provide a 12-digit hex CAN UUID and finite, signed XY offsets")
    if output.exists():
        raise ValueError("Choose a new staging directory")
    hardware_text = read(source, "Printer-Setup/hardware.cfg")
    hardware = config(hardware_text)
    z = hardware["stepper_z"]
    if z["endstop_pin"] != "probe:z_virtual_endstop" or z.getfloat("homing_retract_dist") != 0:
        raise ValueError("Existing Z virtual endstop or retract configuration is incompatible")
    identity_sources = [hardware_text] + [read(source, f"toolchanger/tools/T{i}.cfg") for i in range(5)]
    if any(can_uuid.lower() in [v.lower() for v in CAN_LINE.findall(text)] for text in identity_sources):
        raise ValueError("Cartographer CAN UUID duplicates a configured MCU")
    calibration = read(source, CAL_SOURCE)
    macros = read(source, MACRO_SOURCE)
    old_cal, old_macros = config(calibration), config(macros)
    for name in ("gcode_macro BED_MESH_CALIBRATE", "gcode_macro QUAD_GANTRY_LEVEL",
                 "gcode_macro PRINT_START", "gcode_macro _REQUIRE_TOOL_STATE",
                 "gcode_macro _REQUIRE_MOTION_PREPARATION"):
        if not old_macros.has_section(name):
            raise ValueError(f"Expected commissioning input section [{name}]")
    center, points, mesh_min, mesh_max = geometry(hardware, old_cal, old_macros, offset)

    # Keep the independent Axiscope / PF2 tool calibration sections.
    discard = ("probe_eddy_current ldc1612_eddy_coil", "temperature_probe ldc1612_eddy_coil",
               "gcode_macro ldc_tap_home", "gcode_macro _ldc_apply_tap_z", "bed_mesh",
               "axis_twist_compensation")
    shared = replace_sections(calibration, dict.fromkeys(discard, ""))
    shared = shared[shared.index("[gcode_macro CALIBRATION_STATUS]"):]
    shared = shared.replace("LDC1612 on Manta I2C provides Z home and bed mesh after new calibration",
                            "Cartographer V3 CAN provides Z home and mesh after scan calibration")
    shared = shared.replace("LDC1612 is fixed to the shuttle", "Cartographer is fixed to the shuttle")
    shared = shared.replace("LDC1612 bed geometry", "bed probe geometry")

    qgl = old_macros["quad_gantry_level"]
    gantry = "\n".join(f"    {fmt_xy(point)}" for point in point_list(qgl["gantry_corners"]))
    qgl_points = "\n".join(f"    {fmt_xy(point)}" for point in points)
    qgl_config = f"""[quad_gantry_level]
gantry_corners:
{gantry}
points:
{qgl_points}
speed: 120
horizontal_move_z: 3
retries: {qgl.getint("retries")}
retry_tolerance: {qgl.getfloat("retry_tolerance")}
max_adjust: 2

"""
    rendered_macros = replace_sections(macros, {
        "gcode_macro bed_mesh_calibrate": "",
        "gcode_macro quad_gantry_level": QGL_MACRO,
        "quad_gantry_level": qgl_config,
        "gcode_macro print_start": PRINT_GUARD,
    })
    rendered_macros = rendered_macros.replace(
        "# PRINT-MACROS.CFG - production print lifecycle for KTC-Easy and LDC1612.",
        "# Cartographer commissioning macros for the existing KTC-Easy workflow.",
    ).replace("# The T0 cleaning path assumes the LDC1612 on the shuttle.",
              "# The T0 cleaning path assumes the bed probe is on the shuttle.")
    files = {
        PRINTER_OUTPUT: printer_profile(read(source, "printer.cfg")),
        CAL_OUTPUT: sensor_config(can_uuid.lower(), offset, center, mesh_min, mesh_max) + shared,
        MACRO_OUTPUT: rendered_macros,
    }
    for text in files.values():
        config(text)
        if re.search(r"(?mi)^\s*\[(?:probe_eddy_current |temperature_probe ldc1612|scanner\]|bed_mesh ldc1612|axis_twist_compensation\])", text):
            raise ValueError("Unexpected retained probe backend or old calibration")
    output.mkdir(parents=True)
    for relative, text in files.items():
        target = output / relative
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(text, encoding="utf-8", newline="\n")
    print("Staged Cartographer profile. Review motion geometry before activation.")
    for i, point in enumerate(points):
        print(f"Z{i}: nozzle {fmt_xy(point)}; coil {fmt_xy(tuple(a+b for a, b in zip(point, offset)))}")
    print(f"Mesh coil bounds: {fmt_xy(mesh_min)} to {fmt_xy(mesh_max)}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, required=True, help="Current config tree or offline source snapshot")
    parser.add_argument("--output", type=Path, required=True, help="New private staging directory")
    parser.add_argument("--can-uuid", required=True)
    parser.add_argument("--x-offset", type=float, required=True)
    parser.add_argument("--y-offset", type=float, required=True)
    args = parser.parse_args()
    try:
        prepare(args.source, args.output, args.can_uuid, (args.x_offset, args.y_offset))
    except (OSError, KeyError, ValueError, configparser.Error) as exc:
        parser.exit(1, f"Cartographer staging failed: {exc}\n")


if __name__ == "__main__":
    main()
