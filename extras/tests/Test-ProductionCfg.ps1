#Requires -Version 5.1
[CmdletBinding()]
param([string]$Python = "python", [string]$Bash)
$ErrorActionPreference = "Stop"
if ($Bash) { $env:VORON_TEST_BASH = $Bash }
$env:VORON_TEST_POWERSHELL = (Get-Process -Id $PID).Path
$repoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
Push-Location $repoRoot
try {
@'
"""Offline CFG contracts; embedded to leave all existing .py files unchanged.

No printer/network access. The replay models selected G-code/transform behavior,
not firmware scheduling or mechanical clearance. Historical fixtures are kept
immutable; their two obsolete same-file invariants are explicitly superseded.
"""
import ast, copy, hashlib, importlib.util, json, os, re, shlex, shutil, subprocess, sys, tempfile, unittest
from pathlib import Path
sys.path.insert(0, str(Path('extras/tests').resolve()))
import test_portability as cfg
import test_individual_cfg as individual
import test_install_preflight as installer
import test_klipper_pty as pty
import test_render_identities as identities

FORBIDDEN_BUSY_COMMANDS = re.compile(
    r'^(?:G0|G1|G28|T[0-9]+|SELECT_TOOL|UNSELECT_TOOL|M104|M109|M140|M190|'
    r'SET_HEATER_TEMPERATURE|SET_FAN_SPEED|_EXCLUDE_OBJECT_BASE|'
    r'_PRIME_LINES_TOOL|_CLEAN_NOZZLE_PURGE|_CLEAN_NOZZLE_WIPE_PATH|'
    r'_CLEAN_NOZZLE_PARK|_QUAD_GANTRY_LEVEL|BED_MESH_CALIBRATE|'
    r'TEST_TOOL_DOCKING|SAVE_TOOL_PARAMETER)\b'
)

def assert_soft_rejected(case, output, msg_substring=None):
    lines = [line.strip() for line in output.splitlines() if line.strip() and not line.strip().startswith('#')]
    case.assertTrue(
        any(line.startswith('RESPOND TYPE=error') for line in lines),
        'Expected RESPOND TYPE=error soft-reject, got:\n' + output,
    )
    if msg_substring:
        case.assertIn(msg_substring.lower(), output.lower())
    for line in lines:
        case.assertIsNone(
            FORBIDDEN_BUSY_COMMANDS.match(line),
            'Soft-rejected macro must not emit active command: ' + line,
        )

# Keep the historical Python test file unchanged. Its sparse-tool contract
# expects inline shutdown commands; expand the new shared helper for that one
# assertion while preserving every original heater, fan and mapping check.
old_sparse_contract = cfg.PortabilityTests.test_custom_sparse_tool_mapping_and_heater_limit
def sparse_contract_with_helper(self):
    original_render = cfg.render
    def render_with_finish(name, printer, params=None):
        out = original_render(name, printer, params)
        if name in ('PRINT_END', '_CUSTOM_CANCEL_CLEANUP'):
            self.assertIn('_PRINT_FINISH_TOOL_SHUTDOWN', out)
            out += original_render('_PRINT_FINISH_TOOL_SHUTDOWN', printer)
        return out
    cfg.render = render_with_finish
    try:
        old_sparse_contract(self)
    finally:
        cfg.render = original_render
cfg.PortabilityTests.test_custom_sparse_tool_mapping_and_heater_limit = sparse_contract_with_helper

# Legacy portability checks exercise the standalone benchmark. Load it only
# for those checks; the production include graph remains optional and minimal.
for test_name in ('test_custom_sparse_tool_mapping_and_heater_limit',
                  'test_benchmark_uses_station_geometry',
                  'test_benchmark_rejects_print_pause_dryer_and_invalid_controls',
                  'test_print_and_dryer_reject_active_benchmark'):
    original = getattr(cfg.PortabilityTests,test_name)
    def with_optional_bench(self,original=original):
        before=set(cfg.CFG.sections())
        cfg.CFG.read(Path('config/Printer-Setup/tool-temp-bench.cfg'),encoding='utf-8-sig')
        try: original(self)
        finally:
            for section in set(cfg.CFG.sections())-before: cfg.CFG.remove_section(section)
    setattr(cfg.PortabilityTests,test_name,with_optional_bench)

ROOT = Path.cwd()
CLEANER_SCRIPT = ROOT / 'extras/experiments/t0-cleaner-20261015/test_nozzle_clean_v2.py'
cleaner = None
if CLEANER_SCRIPT.is_file():
    spec = importlib.util.spec_from_file_location('cleaner_checks', CLEANER_SCRIPT)
    cleaner = importlib.util.module_from_spec(spec)
    sys.modules[spec.name] = cleaner
    spec.loader.exec_module(cleaner)
    old_init = cleaner.OfflinePrinter.__init__
    def complete_cleaner_fixture(self, variables, templates):
        old_init(self, variables, templates)
        # New admission checks need actual configured heater bounds. No assertions
        # or production guards are removed to accommodate the historical fixture.
        self.printer['configfile'] = {'settings': copy.deepcopy(cfg.printer_fixture()['configfile']['settings'])}
    cleaner.OfflinePrinter.__init__ = complete_cleaner_fixture

if not pty.BASELINE.is_file():
    pty.PatchStructureTests = unittest.skip(
        'Requires machine-local Klipper gcode.py baseline backup'
    )(pty.PatchStructureTests)

for name in ('test_cfg_native_hardware_and_dock_paths_unchanged',
             'test_measured_feature_moves_and_default_heat_commands_match_backup'):
    setattr(individual.IndividualFeatureTests, name, unittest.skip(
        'Historical Oct9 same-file/cleaner contract; replaced by current preservation and cleaner checks in this runner')(
            getattr(individual.IndividualFeatureTests, name)))

# 2026-12-08 KTC hardening: maintenance/diagnostic macros soft-reject via
# RESPOND TYPE=error while printing or paused so gcode:command_error cannot
# reset the KTC toolchanger mid-print.
def current_cleaner_isolated_start_hint_and_native_pause(self):
    f = self.cleaner()
    out = f.replay('CLEAN_NOZZLE', {'MODE': 'TOUCH'})
    self.assertIn('G1', out)
    f.p['print_stats']['state'] = 'printing'
    assert_soft_rejected(self, f.render('CLEAN_NOZZLE', {'MODE': 'TOUCH'}), 'printing or paused')
    self.assertIn('STARTING=1', f.render('CLEAN_NOZZLE', {'MODE': 'TOUCH', 'STARTING': '1'}))
    f.replay('CLEAN_NOZZLE', {'MODE': 'TOUCH', 'STARTING': '1'})
    f.p['pause_resume']['is_paused'] = True
    assert_soft_rejected(self, f.render('CLEAN_NOZZLE', {'STARTING': '1'}), 'printing or paused')
individual.IndividualFeatureTests.test_cleaner_isolated_start_hint_and_native_pause = current_cleaner_isolated_start_hint_and_native_pause

def current_cleaner_project_state_and_contact_guards_win(self):
    f = self.cleaner()
    f.p['gcode_macro _PRINT_STATE'] = {'state': 'printing'}
    assert_soft_rejected(self, f.render('CLEAN_NOZZLE', {'STARTING': '1'}), 'printing or paused')
    f.p.pop('gcode_macro _PRINT_STATE')
    with self.assertRaisesRegex(ValueError, 'contact range'):
        f.render('CLEAN_NOZZLE', {'CLEAN_Z': '0.1'})
    self.assertIn('FAN=cooling0', f.replay('CLEAN_NOZZLE', {'MODE': 'TOUCH'}))
individual.IndividualFeatureTests.test_cleaner_project_state_and_contact_guards_win = current_cleaner_project_state_and_contact_guards_win

def current_motion_limits_restore_actual_runtime(self):
    f = individual.Feature('Printer-Setup/test-speed.cfg')
    for name in ('TEST_SPEED', 'TEST_Z_SPEED'):
        out = f.render(name, {'SPEED': '60', 'ACCEL': '500', 'ITERATIONS': '1'})
        self.assertIn('SET_VELOCITY_LIMIT VELOCITY=125.0 ACCEL=900.0 MINIMUM_CRUISE_RATIO=0.3', out)
        self.assertNotIn('Z_VELOCITY=', out)
        self.assertNotIn('Z_ACCEL=', out)
        self.assertNotIn('STOP_CRASH_DETECTION', out)
        with self.assertRaisesRegex(ValueError, 'configured'):
            f.render(name, {'SPEED': '999'})
        with self.assertRaisesRegex(ValueError, 'positive'):
            f.render(name, {'ITERATIONS': '0'})
        f.p['print_stats']['state'] = 'printing'
        assert_soft_rejected(self, f.render(name), 'printing or paused')
        f.p['print_stats']['state'] = 'standby'
    f.p['toolhead']['homed_axes'] = ''
    with self.assertRaisesRegex(ValueError, 'Home XYZ'):
        f.render('TEST_SPEED')
    f.p['toolhead']['homed_axes'] = 'xyz'
    f.p['quad_gantry_level'] = {'applied': False}
    with self.assertRaisesRegex(ValueError, 'QUAD_GANTRY_LEVEL'):
        f.render('TEST_Z_SPEED')
individual.IndividualFeatureTests.test_motion_limits_restore_actual_runtime = current_motion_limits_restore_actual_runtime

def current_benchmark_rejects_print_pause_dryer_and_invalid_controls(self):
    before = set(cfg.CFG.sections())
    cfg.CFG.read(Path('config/Printer-Setup/tool-temp-bench.cfg'), encoding='utf-8-sig')
    try:
        for state in ('printing', 'paused'):
            p = cfg.printer_fixture()
            p['print_stats']['state'] = state
            assert_soft_rejected(self, cfg.render('MEASURE_TOOL_HEATUP', p), 'printing or paused')
        p = cfg.printer_fixture()
        p['gcode_macro _DRYER_STATUS']['is_drying'] = 1
        with self.assertRaisesRegex(ValueError, 'dryer'):
            cfg.render('MEASURE_TOOL_HEATUP', p)
        for params in ({'TOOL': '9'}, {'TIMEOUT': '0'}, {'COOLDOWN': '2'}, {'PARK_BUCKET': '2'}):
            with self.assertRaises(ValueError):
                cfg.render('MEASURE_TOOL_HEATUP', params=params)
    finally:
        for section in set(cfg.CFG.sections()) - before:
            cfg.CFG.remove_section(section)
cfg.PortabilityTests.test_benchmark_rejects_print_pause_dryer_and_invalid_controls = current_benchmark_rejects_print_pause_dryer_and_invalid_controls

def current_print_and_dryer_reject_active_benchmark(self):
    before = set(cfg.CFG.sections())
    cfg.CFG.read(Path('config/Printer-Setup/tool-temp-bench.cfg'), encoding='utf-8-sig')
    try:
        p = fixture()
        p['gcode_macro _TOOL_HEATUP_VARS'] = {'is_running': 1}
        for name in ('PRINT_START', 'START_DRYER'):
            with self.assertRaisesRegex(ValueError, 'benchmark'):
                cfg.render(name, p, {'TOOL_TEMP': '220', 'BED_TEMP': '70'})
    finally:
        for section in set(cfg.CFG.sections()) - before:
            cfg.CFG.remove_section(section)
cfg.PortabilityTests.test_print_and_dryer_reject_active_benchmark = current_print_and_dryer_reject_active_benchmark

def fixture(z=30, offset=0):
    p = cfg.printer_fixture()
    p['toolchanger']['detected_tool_number'] = p['toolchanger']['tool_number']
    p['toolhead']['position'] = cfg.Coord(180,168,z)
    p['gcode_move'].update(gcode_position=cfg.Coord(180,168,z-offset),
                           absolute_coordinates=True, absolute_extrude=False)
    p['idle_timeout'] = {'state':'Ready'}
    p['exclude_object'] = {'objects': [{'name': 'part_1'}]}
    p['configfile']['settings']['pause_resume'] = {'recover_velocity':50}
    p['configfile']['settings']['cartographer scan_model default'] = {'z_offset': 0.0}
    p['configfile']['settings']['cartographer touch_model default'] = {'z_offset': -0.05}
    for t in range(5):
        p['tool T'+str(t)].update(gcode_z_offset=offset, gcode_x_offset=0, gcode_y_offset=0)
        p['filament_switch_sensor filament_sensor_T'+str(t)] = {'enabled':True,'filament_detected':True}
    return p

class Replay:
    def __init__(self,p):
        self.p=p; self.commands=[]; self.absolute=True; self.fail_dock=False
    def run(self,name,params=None):
        for raw in cfg.render(name,self.p,params or {}).splitlines():
            lexer=shlex.shlex(raw,posix=True); lexer.whitespace_split=True; lexer.commenters='#;'
            words=list(lexer)
            if not words: continue
            line=' '.join(words); cmd=words[0]; args=dict(w.split('=',1) for w in words[1:] if '=' in w)
            self.commands.append(line)
            if 'gcode_macro '+cmd in cfg.CFG:
                self.run(cmd,args); continue
            if cmd=='SET_GCODE_VARIABLE':
                self.p['gcode_macro '+args['MACRO']][args['VARIABLE']]=ast.literal_eval(args['VALUE'])
            elif cmd=='TURN_OFF_HEATERS':
                for key in ('heater_bed','extruder','extruder1','extruder2','extruder3','extruder4'):
                    self.p[key]['target']=0
            elif cmd=='CANCEL_PRINT_BASE': self.p['pause_resume']['is_paused']=False
            elif cmd=='PAUSE_BASE': self.p['pause_resume']['is_paused']=True
            elif cmd=='CLEAR_PAUSE': self.p['pause_resume']['is_paused']=False
            elif cmd=='SET_GCODE_OFFSET':
                self.p['gcode_move']['homing_origin']=cfg.Coord(*[float(args.get(a,0)) for a in 'XYZ'])
            elif cmd=='UNSELECT_TOOL':
                if self.fail_dock: raise ValueError('simulated dock failure')
                if args.get('RESTORE_AXIS')!='': raise AssertionError('Finish docking must not restore tool-relative Z')
                self.p['toolchanger']['tool_number']=-1
                self.p['toolchanger']['detected_tool_number']=-1
                self.p['toolhead']['position']=cfg.Coord(30,120,331)
            elif cmd in ('G90','G91'): self.absolute=cmd=='G90'
            elif cmd in ('G0','G1'):
                axes={k:float(v) for k,v in re.findall(r'([XYZ])\s*(-?\d+(?:\.\d+)?)',line)}
                pos=list(self.p['toolhead']['position']); tool=self.p['toolchanger']['tool_number']
                for axis,val in axes.items():
                    i='XYZ'.index(axis)
                    off=self.p['tool T'+str(tool)].get('gcode_'+axis.lower()+'_offset',0) if tool>=0 else 0
                    origin=self.p['gcode_move']['homing_origin'][i]
                    pos[i]=val+off+origin if self.absolute else pos[i]+val
                if not -5-1e-6<=pos[2]<=347+1e-6: raise AssertionError('Physical Z outside travel: '+line+' => '+str(pos[2]))
                self.p['toolhead']['position']=cfg.Coord(*pos)

class CurrentContracts(unittest.TestCase):
    def test_shutdown_cancels_auxiliary_callbacks_before_they_can_reheat(self):
        for macro in ('CANCEL_PRINT','PRINT_END'):
            for with_bench in (False,True):
                with self.subTest(macro=macro,with_bench=with_bench):
                    p=fixture(); p['toolhead']['homed_axes']=''
                    p['gcode_macro _PRINT_STATE']['state']='drying'
                    p['gcode_macro _DRYER_STATUS'].update(is_drying=1,time_remaining=100,total_time=100,bed_temp=70)
                    if with_bench: p['gcode_macro _TOOL_HEATUP_VARS']={'is_running':1}
                    r=Replay(p); r.run(macro)
                    self.assertEqual(r.commands[0],'TURN_OFF_HEATERS')
                    self.assertEqual(p['gcode_macro _DRYER_STATUS']['is_drying'],0)
                    self.assertIn('UPDATE_DELAYED_GCODE ID=DRYER_TIMER DURATION=0',r.commands)
                    self.assertNotIn('M140',cfg.render('_DRYER_STATUS',p))
                    if with_bench:
                        self.assertEqual(p['gcode_macro _TOOL_HEATUP_VARS']['is_running'],0)
                        self.assertIn('UPDATE_DELAYED_GCODE ID=_TOOL_HEATUP_TIMER DURATION=0',r.commands)
                    else:
                        self.assertNotIn('UPDATE_DELAYED_GCODE ID=_TOOL_HEATUP_TIMER DURATION=0',r.commands)

    def test_one_off_macros_are_unloaded_without_affecting_core_guards(self):
        # oxplow_runtime.cfg is currently active in printer.cfg for first-layer calibration;
        # speed tests and heat benchmarks remain unloaded during routine operation.
        self.assertIn('gcode_macro _OXPLOW_CHECK', cfg.CFG)
        self.assertIn((ROOT / 'config/Printer-Setup/oxplow_runtime.cfg').resolve(), cfg.FILES)
        for name in ('TEST_SPEED','TEST_Z_SPEED','MEASURE_TOOL_HEATUP',
                     'STOP_TOOL_HEATUP','BENCH_TOOL_TEMP','_TOOL_HEATUP_VARS'):
            self.assertNotIn('gcode_macro '+name,cfg.CFG)
        for name in ('test-speed.cfg','tool-temp-bench.cfg'):
            self.assertNotIn((ROOT/'config/Printer-Setup'/name).resolve(),cfg.FILES)
        p=fixture()
        cfg.render('_REQUIRE_MOTION_PREPARATION',p)
        cfg.render('CALIBRATE_MOVE_OVER_PROBE',p)
        with self.assertRaisesRegex(ValueError,'Coarse-Z requires reference'):
            cfg.render('CALIBRATE_Z_OFFSETS',p,{'TOOLS':'ALL'})
        p['gcode_macro _TOOL_HEATUP_VARS']={'is_running':1}
        with self.assertRaisesRegex(ValueError,'Preparation motion requires'):
            cfg.render('_REQUIRE_MOTION_PREPARATION',p)
        with self.assertRaisesRegex(ValueError,'competing operations'):
            cfg.render('CALIBRATE_MOVE_OVER_PROBE',p)
        with self.assertRaisesRegex(ValueError,'benchmarking'):
            cfg.render('CALIBRATE_Z_OFFSETS',p,{'TOOLS':'ALL'})

    def test_exclusion_empty_reset_matches_native_truthiness(self):
        p=fixture(); p['gcode_macro _PRINT_STATE'].update(state='printing',used_tool_count=2)
        for args in ({'RESET':'','NAME':'part'},{'RESET':'','CURRENT':'1'}):
            assert_soft_rejected(self, cfg.render('EXCLUDE_OBJECT',p,args), 'exclusion is blocked')
        for args in ({'RESET':'1','NAME':'part'},{'RESET':'0','NAME':'part'},{'RESET':''}):
            self.assertIn('_EXCLUDE_OBJECT_BASE',cfg.render('EXCLUDE_OBJECT',p,args))

    def test_pending_tool_recovery_blocks_manual_features_and_fresh_cleaner_helpers(self):
        p=fixture(); p['gcode_macro _TOOL_RECOVERY']['required']=1
        calls={'PRIME_LINES':{'INITIAL_TOOL':'0','T0_TEMP':'220'},
               '_PRIME_LINES_TOOL':{},'CLEAN_NOZZLE':{},'_CLEAN_NOZZLE_PURGE':{},
               '_CLEAN_NOZZLE_WIPE_PATH':{},'_CLEAN_NOZZLE_PARK':{},
               'START_DRYER':{'PARK':'0','CHAMBER':'0'},'_DRYER_PARK':{},
               '_CALIBRATE_SAFE_TRANSIT':{},'CALIBRATE_MOVE_OVER_PROBE':{}}
        for name,args in calls.items():
            with self.subTest(name=name), self.assertRaisesRegex(ValueError,'recovery'):
                cfg.render(name,p,args)

    def test_led_presentation_cannot_change_operation_or_paused_tool(self):
        for phase in ('idle','starting','printing','paused','drying','calibrating'):
            for macro in ('_SET_LED_STATUS_PRINTING','_SET_LED_STATUS_PAUSE',
                          '_SET_LED_STATUS_COMPLETE','_SET_LED_STATUS_DRYING',
                          '_SET_LED_STATUS_DRYING_COMPLETE'):
                p=fixture(); p['gcode_macro _PRINT_STATE'].update(state=phase,paused_tool=2)
                before=copy.deepcopy(p['gcode_macro _PRINT_STATE'])
                Replay(p).run(macro)
                self.assertEqual(p['gcode_macro _PRINT_STATE'],before,(phase,macro))

    def test_pause_lifecycle_retains_original_tool_on_repeated_hook(self):
        p=fixture(); p['gcode_macro _PRINT_STATE']['state']='printing'
        r=Replay(p); r.run('_PRINT_PAUSED')
        self.assertEqual(p['gcode_macro _PRINT_STATE']['state'],'paused')
        self.assertEqual(p['gcode_macro _PRINT_STATE']['paused_tool'],0)
        p['toolchanger']['tool_number']=2
        r.run('_PRINT_PAUSED')
        self.assertEqual(p['gcode_macro _PRINT_STATE']['paused_tool'],0)

    def test_repeated_pause_preserves_resume_temperature_and_has_no_park(self):
        p=fixture(); p['pause_resume']['is_paused']=True
        p['gcode_macro RESUME']['last_extruder_temp']={'restore':True,'temp':240}
        original=copy.deepcopy(p['gcode_macro RESUME'])
        r=Replay(p); r.run('PAUSE')
        self.assertEqual(p['gcode_macro RESUME'],original)
        self.assertFalse(any(x.startswith(('G0 ','G1 ','_TOOLHEAD_PARK','_CLIENT_RETRACT','PAUSE_BASE','SET_GCODE_VARIABLE')) for x in r.commands))

    def test_pause_with_recovery_uses_no_xyz_handler_and_normal_pause_keeps_hooks(self):
        p=fixture(); p['print_stats']['state']='printing'; p['gcode_macro _TOOL_RECOVERY']['required']=1
        r=Replay(p); r.run('PAUSE')
        self.assertTrue(p['pause_resume']['is_paused'])
        self.assertIn('PAUSE_BASE',r.commands)
        self.assertFalse(any(re.match(r'UNSELECT_TOOL|G28|_TOOLHEAD_PARK',x) or
                             (re.match(r'G[01]\s',x) and re.search(r'\s[XYZ]-?\d',x))
                             for x in r.commands))
        p=fixture(); p['print_stats']['state']='printing'
        out=cfg.render('PAUSE',p)
        self.assertLess(out.index('PAUSE_BASE'),out.index('_PRINT_PAUSED'))
        self.assertIn('_TOOLHEAD_PARK_PAUSE_CANCEL',out)
        # Outside an active print, PAUSE ignores safely without emitting PAUSE_BASE or park moves.
        p_idle=fixture()
        out_idle=cfg.render('PAUSE',p_idle)
        self.assertIn('Ignored: no active print to pause', out_idle)
        self.assertNotIn('PAUSE_BASE', out_idle)

    def test_dryer_docking_replay_preserves_clearance_for_all_tool_offsets(self):
        for z in (30,200,345,347):
            for offset in (-0.3515,0,0.1665):
                p=fixture(z,offset); p['fan_generic bed_fan']={'speed':0}
                r=Replay(p); r.run('START_DRYER',{'CHAMBER':'0','PARK':'1'})
                self.assertIn('UNSELECT_TOOL RESTORE_AXIS=',r.commands)
                self.assertEqual(p['toolchanger']['tool_number'],-1)
                self.assertGreaterEqual(p['toolhead']['position'].z,200)
                self.assertEqual(p['gcode_macro _PRINT_STATE']['state'],'drying')
                r.run('STOP_DRYER')
                self.assertEqual(p['gcode_macro _PRINT_STATE']['state'],'idle')
        p=fixture(); p['toolchanger']['tool_number']=0
        with self.assertRaisesRegex(ValueError,'empty'): cfg.render('_DRYER_PARK',p)
        p['toolchanger'].update(tool_number=-1, detected_tool_number=0)
        with self.assertRaisesRegex(ValueError,'empty'): cfg.render('_DRYER_PARK',p)
        p['toolchanger'].update(detected_tool_number=-1)
        self.assertIn('G0 X175 Y310', cfg.render('_DRYER_PARK',p))

    def test_prime_rejects_competing_operations_and_cold_extrusion_before_output(self):
        args={'INITIAL_TOOL':'0','T0_TEMP':'220'}
        for phase in ('printing','paused'):
            p=fixture(); p['gcode_macro _PRINT_STATE']['state']=phase
            assert_soft_rejected(self, cfg.render('PRIME_LINES',p,args), 'printing or paused')
        for phase in ('drying','calibrating'):
            p=fixture(); p['gcode_macro _PRINT_STATE']['state']=phase
            with self.assertRaisesRegex(ValueError,'idle/starting'): cfg.render('PRIME_LINES',p,args)
        with self.assertRaisesRegex(ValueError,'extrusion limit'):
            cfg.render('PRIME_LINES',fixture(),args|{'T0_TEMP':'150'})
        p=fixture(); p['print_stats']['state']='printing'
        with self.assertRaises(ValueError): cfg.render('_REQUIRE_MOTION_PREPARATION',p)
        p['gcode_macro _PRINT_STATE']['state']='starting'
        cfg.render('_REQUIRE_MOTION_PREPARATION',p)
        cfg.render('PRIME_LINES',p,args)

    def test_prime_next_heater_follows_actual_slot_order(self):
        p = fixture()
        p['toolchanger']['tool_numbers'] = [4, 0, 2]
        p['toolchanger']['tool_names'] = ['tool T4', 'tool T0', 'tool T2']
        out = cfg.render('PRIME_LINES', p, {
            'INITIAL_TOOL':'0', 'TOOL_TEMP':'220', 'T4_TEMP':'225', 'T2_TEMP':'230'
        })
        self.assertEqual([line.strip() for line in out.splitlines() if line.strip().startswith('_PRIME_LINES_TOOL')], [
            '_PRIME_LINES_TOOL T=4 TEMP=225 SLOT=0 COUNT=3 FINAL=0 NEXT_T=2 NEXT_TEMP=230',
            '_PRIME_LINES_TOOL T=2 TEMP=230 SLOT=1 COUNT=3 FINAL=0 NEXT_T=0 NEXT_TEMP=220',
            '_PRIME_LINES_TOOL T=0 TEMP=220 SLOT=2 COUNT=3 FINAL=1 NEXT_TEMP=0',
        ])

    def test_dryer_dock_failure_does_not_leave_a_running_dryer(self):
        p = fixture()
        p['fan_generic bed_fan'] = {'speed':0}
        replay = Replay(p)
        replay.fail_dock = True
        with self.assertRaisesRegex(ValueError, 'simulated dock failure'):
            replay.run('START_DRYER', {'CHAMBER':'0'})
        self.assertEqual(p['gcode_macro _PRINT_STATE']['state'], 'idle')
        self.assertEqual(p['gcode_macro _DRYER_STATUS']['is_drying'], 0)
        self.assertFalse(any(line.startswith('M140 ') for line in replay.commands))
        out = cfg.render('START_DRYER', p, {'PARK':'0', 'CHAMBER':'0'})
        self.assertEqual(out.count('SET_GCODE_VARIABLE MACRO=_DRYER_STATUS VARIABLE=is_drying VALUE=1'), 1)
        p['gcode_macro _DRYER_STATUS']['is_drying'] = 1
        assert_soft_rejected(self, cfg.render('START_DRYER', p), 'already running')

    def test_hardware_saved_data_readonly_and_python_unchanged(self):
        readonly_dir = ROOT / 'config/toolchanger/readonly-configs'
        for name in ('calibrate-offsets.cfg', 'crash-detection.cfg', 'homing.cfg',
                     'toolchanger-include.cfg', 'toolchanger-macros.cfg', 'toolchanger.cfg'):
            self.assertTrue((readonly_dir / name).is_file(), name)
        for section,key,expected in (('heater_bed','heater_pin','PA5'),
                                     ('heater_bed','sensor_pin','PB0'),
                                     ('temperature_sensor chamber','sensor_pin','PB1'),
                                     ('mcu cartographer','canbus_uuid','@VORON_CAN_CARTOGRAPHER@')):
            self.assertEqual(cfg.CFG[section][key].split('#')[0].strip(),expected)
        current = (ROOT / 'config/printer.cfg').read_bytes()
        self.assertNotIn(b'#*# <---------------------- SAVE_CONFIG ---------------------->', current)
        t0 = cfg.CFG['filament_switch_sensor filament_sensor_T0']
        self.assertEqual(t0['switch_pin'].split('#')[0].strip(), '^EBB0:PB8')
        for tool_name, expected_y in (('tool T0', 0.0), ('tool T1', 0.0), ('tool T2', 0.0),
                                      ('tool T3', 0.5), ('tool T4', 0.5)):
            self.assertEqual(float(cfg.CFG[tool_name]['params_park_y'].split('#')[0]), expected_y)

    def test_end_lift_full_replay_boundaries_and_tool_offsets(self):
        for z in (0.28,30,342,345,347):
            for offset in (-0.3515,0,0.1665):
                for hot in (True,False):
                    with self.subTest(z=z,offset=offset,hot=hot):
                        p=fixture(z,offset); p['extruder']['can_extrude']=hot
                        r=Replay(p); r.run('PRINT_END')
                        self.assertEqual(r.commands[0],'TURN_OFF_HEATERS')
                        self.assertGreaterEqual(p['toolhead']['position'].z,min(max(z+10,20),347))
                        self.assertEqual(p['toolchanger']['tool_number'],-1)

    def test_crash_cancel_replay_has_no_motion_or_docking(self):
        p=fixture(); p['gcode_macro _TOOL_RECOVERY'].update(required=1,tool=0)
        p['pause_resume']['is_paused']=True
        r=Replay(p); r.run('CANCEL_PRINT')
        self.assertFalse(any(re.match(r'G[01]\s|UNSELECT_TOOL|G28',x) for x in r.commands))
        self.assertIn('CANCEL_PRINT_BASE',r.commands)
        self.assertEqual(p['gcode_macro _TOOL_RECOVERY']['required'],0)
        self.assertFalse(p['pause_resume']['is_paused'])
        self.assertEqual(p['heater_bed']['target'],0)
        self.assertEqual(cfg.CFG['toolchanger']['error_gcode'].strip(),'_TOOL_CRASH_SAFE_PAUSE')

    def test_crash_print_end_skips_motion_and_clears_guard(self):
        p=fixture(); p['gcode_macro _TOOL_RECOVERY']['required']=1
        r=Replay(p); r.run('PRINT_END')
        self.assertFalse(any(re.match(r'G[01]\s|UNSELECT_TOOL|G28',x) for x in r.commands))
        self.assertEqual(p['gcode_macro _TOOL_RECOVERY']['required'],0)
        self.assertEqual(p['heater_bed']['target'],0)

    def test_normal_cancel_is_canceled_and_cold_before_dock_failure(self):
        p=fixture(); p['pause_resume']['is_paused']=True
        r=Replay(p); r.fail_dock=True
        with self.assertRaisesRegex(ValueError,'simulated dock'): r.run('CANCEL_PRINT')
        self.assertFalse(p['pause_resume']['is_paused'])
        self.assertEqual(p['extruder']['target'],0)

    def test_cancel_and_end_skip_motion_without_homing_or_ready_state(self):
        for macro in ('PRINT_END','_CUSTOM_CANCEL_CLEANUP'):
            for section,key,value in [('toolhead','homed_axes',''),('toolchanger','status','error'),('toolchanger','detected_tool_number',-1)]:
                p=fixture(); p[section][key]=value
                out=cfg.render(macro,p)
                self.assertFalse(any(re.match(r'G[01]\s|UNSELECT_TOOL|_PRINT_FINISH_PARK',x.strip()) for x in out.splitlines()))

    def test_shared_finish_motion_checks_guard_and_verified_attachment(self):
        p=fixture(); out=cfg.render('_PRINT_FINISH_DOCK_AND_PARK',p,{'MIN_Z':'40'})
        self.assertLess(out.index('M104 S0 T0'),out.index('UNSELECT_TOOL RESTORE_AXIS='))
        self.assertLess(out.index('UNSELECT_TOOL RESTORE_AXIS='),out.index('_PRINT_FINISH_PARK MIN_Z=40'))
        p['gcode_macro _TOOL_RECOVERY']['required']=1
        with self.assertRaises(ValueError): cfg.render('_PRINT_FINISH_DOCK_AND_PARK',p)
        p['gcode_macro _TOOL_RECOVERY']['required']=0
        p['toolhead']['homed_axes']=''
        with self.assertRaises(ValueError): cfg.render('_PRINT_FINISH_DOCK_AND_PARK',p)
        p=fixture(); p['toolchanger']['detected_tool_number']=-1
        with self.assertRaises(ValueError): cfg.render('_PRINT_FINISH_DOCK_AND_PARK',p)
        p['toolchanger']['tool_number']=-1
        p['toolchanger']['detected_tool_number']=0
        with self.assertRaises(ValueError): cfg.render('_PRINT_FINISH_PARK',p)

    def test_finish_restores_clearance_before_crossing_a_tall_print(self):
        for macro in ('PRINT_END','_CUSTOM_CANCEL_CLEANUP'):
            with self.subTest(macro=macro):
                r = Replay(fixture(z=345))
                r.run(macro)
                dock = r.commands.index('UNSELECT_TOOL RESTORE_AXIS=')
                self.assertEqual(r.commands[dock+1], 'M400')
                moves = [line for line in r.commands[dock+1:] if line.startswith('G0 ')]
                self.assertRegex(moves[0], r'^G0 Z347(?:\.0)? ')
                self.assertTrue(moves[1].startswith('G0 X'))
        p = fixture(z=331)
        p['toolchanger'].update(tool_number=-1, detected_tool_number=-1)
        out = cfg.render('_PRINT_FINISH_PARK', p, {'MIN_Z':'40'})
        self.assertLess(out.index('G0 X'), out.index('G0 Z40.0'))

    def test_dock_alignment_uses_known_tool_and_uncompensated_coordinates(self):
        p = fixture()
        p['toolchanger'].update(tool_number=4, detected_tool_number=4)
        p['tool T4']['params_park_y'] = 0.5
        p['toolhead']['position'] = cfg.Coord(319.5,0.5,332)
        p['gcode_move']['gcode_position'] = cfg.Coord(319.3,0.65,332.1)
        start = cfg.render('TOOL_ALIGN_START',p)
        self.assertLess(start.index('G90'), start.index('_TOOL_ALIGN_START'))
        self.assertLess(start.index('VERIFY_TOOL_DETECTED T=4'), start.index('_TOOL_ALIGN_START'))
        self.assertLess(start.index('ENTER_DOCKING_MODE'), start.index('_TOOL_ALIGN_START'))
        self.assertLess(start.index('_TOOL_ALIGN_START'), start.index('EXIT_DOCKING_MODE'))
        test = cfg.render('TOOL_ALIGN_TEST',p)
        self.assertIn("SET_TOOL_PARAMETER PARAMETER='params_park_y' VALUE=0.5",test)
        self.assertLess(test.index('VERIFY_TOOL_DETECTED T=4'), test.index('ENTER_DOCKING_MODE'))
        self.assertLess(test.index('ENTER_DOCKING_MODE'), test.index('TEST_TOOL_DOCKING'))
        self.assertLess(test.index('TEST_TOOL_DOCKING'), test.index('EXIT_DOCKING_MODE'))
        self.assertLess(test.index('EXIT_DOCKING_MODE'), test.rindex('VERIFY_TOOL_DETECTED T=4'))
        p['gcode_move']['homing_origin'] = cfg.Coord(0,0,0.1)
        test = cfg.render('TOOL_ALIGN_TEST',p)
        assert_soft_rejected(self, test, 'offset')
        self.assertNotIn('SET_TOOL_PARAMETER',test)
        p['gcode_move']['homing_origin'] = cfg.Coord(0,0,0)
        p['toolchanger']['detected_tool_number'] = 3
        done = cfg.render('TOOL_ALIGN_DONE',p)
        assert_soft_rejected(self, done, 'match')
        self.assertNotIn('SAVE_TOOL_PARAMETER',done)
        p['toolchanger']['detected_tool_number'] = 4
        done = cfg.render('TOOL_ALIGN_DONE',p)
        self.assertLess(done.index('VERIFY_TOOL_DETECTED T=4'), done.index('SAVE_TOOL_PARAMETER'))

    def test_print_start_reverifies_an_already_mounted_t0_after_homing(self):
        p=fixture()
        self.assertIn('VERIFY_TOOL_DETECTED T=0',cfg.render('_PRINT_START_SELECT_T0',p))
        p['toolchanger']['tool_number']=-1
        self.assertIn('T0',cfg.render('_PRINT_START_SELECT_T0',p))

    def test_start_admission_and_all_heater_limits(self):
        params={'TOOL':'0','TOOL_TEMP':'220','BED_TEMP':'70','T0_PURGE_TEMP':'230'}
        for phase in ('starting','printing','paused'):
            p=fixture(); p['gcode_macro _PRINT_STATE']['state']=phase
            assert_soft_rejected(self, cfg.render('PRINT_START',p,params), 'already active or paused')
        p=fixture(); p['pause_resume']['is_paused']=True
        assert_soft_rejected(self, cfg.render('PRINT_START',p,params), 'already active or paused')
        p=fixture(); p['print_stats']['state']='paused'
        assert_soft_rejected(self, cfg.render('PRINT_START',p,params), 'already active or paused')
        for change in ({'BED_TEMP':'130'},{'TOOL_TEMP':'350'},{'T4_TEMP':'350'},{'T2_TEMP':'-1'}):
            with self.assertRaises(ValueError): cfg.render('PRINT_START',fixture(),params|change)
        p=fixture(); p['print_stats']['state']='printing'
        self.assertIn('G28',cfg.render('PRINT_START',p,params))
        p=fixture(); p['filament_switch_sensor filament_sensor_T0']['filament_detected']=False
        out=cfg.render('PRINT_START',p,{'TOOL':'1','TOOL_TEMP':'220','BED_TEMP':'70'})
        self.assertIn('CLEAN_NOZZLE MODE=DEEP TEMP=150 WIPES=3 PURGE=0',out)
        self.assertIn('PRIME_LINES INITIAL_TOOL=1 T1_TEMP=220',out)
        self.assertIn('TEMPERATURE_WAIT SENSOR=heater_bed MINIMUM=69',out)
        self.assertNotIn('M190 S70',out)

    def test_print_start_uses_the_same_requested_temperatures_for_preheat_and_prime(self):
        p = fixture()
        params = {'TOOL':'3', 'TOOL_TEMP':'215', 'T3_TEMP':'235', 'T1_TEMP':'225',
                  'T4_TEMP':'240', 'BED_TEMP':'80', 'T0_PURGE_TEMP':'250'}
        out = cfg.render('PRINT_START', p, params)
        lines = [line.strip() for line in out.splitlines()]
        self.assertIn('SET_GCODE_VARIABLE MACRO=_PRINT_STATE VARIABLE=used_tool_count VALUE=3', lines)
        self.assertIn('PRIME_LINES INITIAL_TOOL=3 T1_TEMP=225 T3_TEMP=235 T4_TEMP=240', lines)
        mesh = lines.index('BED_MESH_CALIBRATE METHOD=scan ADAPTIVE=1')
        self.assertEqual([line for line in lines[:mesh] if line.startswith('M104 ')],
                         ['M104 T0 S150', 'M104 T1 S150', 'M104 T2 S0', 'M104 T3 S150', 'M104 T4 S150'])
        self.assertEqual([line for line in lines[mesh:] if line.startswith('M104 ')],
                         ['M104 T0 S0', 'M104 T1 S225', 'M104 T2 S0', 'M104 T3 S150', 'M104 T4 S150'])
        p['filament_switch_sensor filament_sensor_T4']['filament_detected'] = False
        with self.assertRaisesRegex(ValueError, 'load filament into tool T4'):
            cfg.render('PRINT_START', p, params)

    def test_print_start_without_t0_purge_metadata_uses_dry_wipe(self):
        params = {'TOOL':'2', 'T2_TEMP':'245', 'BED_TEMP':'80'}
        out = cfg.render('PRINT_START', fixture(), params)
        self.assertIn('CLEAN_NOZZLE MODE=DEEP TEMP=150 WIPES=3 PURGE=0', out)
        self.assertIn('PRIME_LINES INITIAL_TOOL=2 T2_TEMP=245', out)
        self.assertNotIn('PURGE_TEMP=', out)
        supplied = cfg.render('PRINT_START', fixture(), params|{'T0_PURGE_TEMP':'235'})
        self.assertIn('CLEAN_NOZZLE MODE=DEEP TEMP=150 WIPES=3 PURGE=40 PURGE_TEMP=235', supplied)
        for invalid in ('-1', '160', '281'):
            with self.subTest(invalid=invalid), self.assertRaisesRegex(ValueError, 'T0_PURGE_TEMP'):
                cfg.render('PRINT_START', fixture(), params|{'T0_PURGE_TEMP':invalid})

    def test_print_start_mesh_is_adaptive_with_objects_and_full_bed_without(self):
        params={'TOOL':'1','TOOL_TEMP':'225','T1_TEMP':'225','BED_TEMP':'80','MATERIAL':'PETG','T0_PURGE_TEMP':'260'}
        p=fixture(); p['exclude_object']={'objects':[{'name':'part_1'}]}
        out=cfg.render('PRINT_START',p,params)
        self.assertIn('BED_MESH_CALIBRATE METHOD=scan ADAPTIVE=1',out)
        # Orca calibration patterns (PA/flow) emit no EXCLUDE_OBJECT_DEFINE.
        p=fixture(); p['exclude_object']={'objects':[]}
        out=cfg.render('PRINT_START',p,params)
        mesh=[l.strip() for l in out.splitlines() if l.strip().startswith('BED_MESH_CALIBRATE')]
        self.assertEqual(mesh,['BED_MESH_CALIBRATE METHOD=scan'])
        self.assertIn('full-bed',out.lower())
        self.assertIn('G28',out)

    def test_soak_uses_one_duration_for_cold_warm_hot_and_manual_cases(self):
        base={'BED_TEMP':'100','MATERIAL':'ABS'}
        for extra,expected in [({'BED_START':'25'},'G4 P90000'),
                               ({'BED_START':'90'},'G4 P18000'),
                               ({'BED_START':'97'},None),
                               ({'BED_START':'25','SOAK':'120','AUTO_SOAK':'0'},'G4 P120000'),
                               ({'BED_START':'25','AUTO_SOAK':'0'},None)]:
            out=cfg.render('_PRINT_START_HEAT_SOAK',fixture(),base|extra)
            self.assertEqual(next((line.strip() for line in out.splitlines() if line.strip().startswith('G4 P')),None),expected)
        out=cfg.render('_PRINT_START_HEAT_SOAK',fixture(),{'BED_TEMP':'100','BED_START':'25'})
        self.assertIn('G4 P90000',out)
        out=cfg.render('_PRINT_START_HEAT_SOAK',fixture(),{'BED_TEMP':'70','BED_START':'25','MATERIAL':'PLA','FULL_BED':'1'})
        self.assertIn('G4 P60000',out)

    def test_resume_rechecks_original_tool_filament_and_runtime_heater(self):
        # RESUME outside a paused print soft-rejects without calling INITIALIZE_TOOLCHANGER or RESUME_BASE.
        p_idle = fixture()
        out_idle = cfg.render('RESUME', p_idle)
        assert_soft_rejected(self, out_idle, 'no paused print')
        self.assertNotIn('RESUME_BASE', out_idle)
        p=fixture(); p['pause_resume']['is_paused']=True
        p['gcode_macro _PRINT_STATE']['paused_tool']=0
        res_out = cfg.render('RESUME',p)
        self.assertIn('INITIALIZE_TOOLCHANGER', res_out)
        self.assertIn('_RESUME_AFTER_TOOL_CHECK', res_out)
        after_out = cfg.render('_RESUME_AFTER_TOOL_CHECK',p)
        self.assertIn('_RESUME_FINALIZE', after_out)
        # Missing filament soft-aborts in both _RESUME_AFTER_TOOL_CHECK and _RESUME_FINALIZE.
        p['filament_switch_sensor filament_sensor_T0']['filament_detected']=False
        out_no_fil = cfg.render('_RESUME_AFTER_TOOL_CHECK',p)
        assert_soft_rejected(self, out_no_fil, 'load filament')
        self.assertNotIn('_RESUME_FINALIZE', out_no_fil)
        out_fin_no_fil = cfg.render('_RESUME_FINALIZE',p,{'VELOCITY':'50'})
        assert_soft_rejected(self, out_fin_no_fil, 'load filament')
        self.assertNotIn('RESUME_BASE', out_fin_no_fil)
        # Disabled filament sensor is allowed.
        p['filament_switch_sensor filament_sensor_T0']['enabled']=False
        self.assertIn('_RESUME_FINALIZE', cfg.render('_RESUME_AFTER_TOOL_CHECK',p))
        # Tool identity mismatch soft-aborts without RESUME_BASE.
        p['gcode_macro _PRINT_STATE']['paused_tool']=2
        out_wrong = cfg.render('_RESUME_AFTER_TOOL_CHECK',p)
        assert_soft_rejected(self, out_wrong, 'original tool T2')
        self.assertNotIn('_RESUME_FINALIZE', out_wrong)
        # Cold extruder soft-aborts in _RESUME_FINALIZE without RESUME_BASE.
        p['gcode_macro _PRINT_STATE']['paused_tool']=0
        p['extruder']['can_extrude']=False
        out_cold = cfg.render('_RESUME_FINALIZE',p,{'VELOCITY':'50'})
        assert_soft_rejected(self, out_cold, 'not hot enough')
        self.assertNotIn('RESUME_BASE', out_cold)
        # Unknown original paused tool (-1) soft-aborts cleanly.
        p=fixture(); p['pause_resume']['is_paused']=True
        p['gcode_macro _TOOL_RECOVERY']['required']=1
        out_unknown = cfg.render('_RESUME_AFTER_TOOL_CHECK',p)
        assert_soft_rejected(self, out_unknown, 'original paused tool')
        self.assertNotIn('_RESUME_FINALIZE', out_unknown)
        # Valid recovery clears _TOOL_RECOVERY before RESUME_BASE.
        p['gcode_macro _PRINT_STATE']['paused_tool']=0
        out_ok = cfg.render('_RESUME_FINALIZE',p,{'VELOCITY':'50'})
        self.assertLess(out_ok.index('VERIFY_TOOL_DETECTED T=0'), out_ok.index('VARIABLE=required VALUE=0'))
        self.assertLess(out_ok.index('VARIABLE=required VALUE=0'), out_ok.index('RESUME_BASE'))

    def test_resume_checks_client_runout_before_restoring_heat(self):
        p = fixture()
        p['pause_resume']['is_paused'] = True
        p['gcode_macro _PRINT_STATE']['paused_tool'] = 0
        p['gcode_macro RESUME'].update(idle_state=True, last_extruder_temp={'restore':True,'temp':220})
        name = 'filament_switch_sensor client'
        p['gcode_macro _CLIENT_VARIABLE']['runout_sensor'] = name
        p[name] = {'enabled':True, 'filament_detected':False}
        for present in (True, False):
            with self.subTest(sensor_present=present):
                if not present:
                    p.pop(name)
                out = cfg.render('_RESUME_AFTER_TOOL_CHECK', p)
                assert_soft_rejected(self, out, 'filament sensor')
                self.assertNotIn('_RESUME_FINALIZE', out)
                self.assertNotIn('VARIABLE=idle_state', out)
                final = cfg.render('_RESUME_FINALIZE', p, {'VELOCITY':'50'})
                assert_soft_rejected(self, final, 'filament sensor')
                self.assertNotIn('VERIFY_TOOL_DETECTED', final)
                self.assertNotIn('RESUME_BASE', final)
        p[name] = {'enabled':False}
        out = cfg.render('_RESUME_AFTER_TOOL_CHECK', p)
        self.assertLess(out.index('M109 S220'), out.index('_RESUME_FINALIZE'))

    def test_crash_guard_autoclears_without_manual_recovery(self):
        for name in ('RECOVER_TOOL','CONFIRM_TOOL_RECOVERY','_TOOL_RECOVERY_AFTER_INIT','_TOOL_RECOVERY_CONFIRMED'):
            self.assertNotIn('gcode_macro '+name,cfg.CFG)
        p=fixture(); p['gcode_macro _TOOL_RECOVERY']['required']=1
        with self.assertRaises(ValueError): cfg.render('_REQUIRE_MOTION_PREPARATION',p)
        p['quad_gantry_level']={'applied':True}
        self.assertNotIn('VARIABLE=required VALUE=0',cfg.render('QUAD_GANTRY_LEVEL',p))
        p['gcode_macro _TOOL_RECOVERY']['required']=0
        self.assertIn('INITIALIZE_TOOLCHANGER',cfg.render('QUAD_GANTRY_LEVEL',p))
        p['toolchanger'].update(tool_number=-1,detected_tool_number=-1)
        self.assertEqual(cfg.render('_REQUIRE_TOOL_STATE',p).strip(),'')
        p['toolchanger'].update(tool_number=0,detected_tool_number=0)
        self.assertIn('VERIFY_TOOL_DETECTED T=0',cfg.render('_REQUIRE_TOOL_STATE',p))
        p['toolchanger']['detected_tool_number']=-1
        with self.assertRaises(ValueError): cfg.render('_REQUIRE_TOOL_STATE',p)
        p=fixture(); p['print_stats']['state']='standby'
        self.assertNotIn('VARIABLE=required VALUE=1',cfg.render('_TOOL_CRASH_SAFE_PAUSE',p))
        p['print_stats']['state']='printing'
        self.assertIn('VARIABLE=required VALUE=1',cfg.render('_TOOL_CRASH_SAFE_PAUSE',p))
        out=cfg.render('PRINT_START',fixture(),{'TOOL':'0','TOOL_TEMP':'220','BED_TEMP':'70','T0_PURGE_TEMP':'230'})
        self.assertLess(out.index('INITIALIZE_TOOLCHANGER'),out.index('_REQUIRE_TOOL_STATE'))
        self.assertLess(out.index('_REQUIRE_TOOL_STATE'),out.index('G28'))

    def test_axiscope_final_return_follows_safe_transit(self):
        p=fixture(); p['axiscope']={'probe_results':{str(t):{'z_offset':0.01*t} for t in range(5)}}
        p['toolchanger']['tool_numbers']=[4,0,1,2,3]
        self.assertEqual(cfg.render('CALIBRATE_ALL_Z_OFFSETS',p).strip(),
                         'CALIBRATE_Z_OFFSETS TOOLS=ALL')
        out=cfg.render('CALIBRATE_Z_OFFSETS',p,{'TOOLS':'ALL'})
        lines=[x.strip() for x in out.splitlines() if x.strip() and not x.strip().startswith('#')]
        self.assertEqual(sum(x.startswith('PROBE_ZSWITCH ') for x in lines),5)
        self.assertEqual([x for x in lines if re.fullmatch(r'T[0-4]',x)], ['T0', 'T4', 'T1', 'T2', 'T3'])
        finish=[x.strip() for x in cfg.CFG['axiscope']['finish_gcode'].splitlines() if x.strip()]
        self.assertEqual(finish[:2], ['_CALIBRATE_SAFE_TRANSIT', 'T0'])
        self.assertEqual(lines.count('AXISCOPE_FINISH_GCODE'), 1)
        self.assertLess(lines.index('AXISCOPE_FINISH_GCODE'), lines.index('_CALIBRATE_COARSE_REPORT TOOLS=0,4,1,2,3'))
        for i,x in enumerate(lines):
            if re.fullmatch(r'T[0-4]',x):
                self.assertEqual(lines[i-1],'AXISCOPE_BEFORE_PICKUP_GCODE')
                self.assertEqual(lines[i+1],'VERIFY_TOOL_DETECTED T='+x[1:])
        self.assertNotIn('_AXISCOPE_CALIBRATE_ALL_Z_OFFSETS',out)
        self.assertNotIn('G28', lines)
        p['toolhead']['homed_axes']=''
        p['toolchanger']['status']='uninitialized'
        out=cfg.render('CALIBRATE_Z_OFFSETS',p,{'TOOLS':'ALL'})
        self.assertLess(out.index('INITIALIZE_TOOLCHANGER'),out.index('G28'))
        self.assertLess(out.index('G28'),out.index('AXISCOPE_START_GCODE'))
        del p['configfile']['settings']['cartographer scan_model default']
        with self.assertRaisesRegex(ValueError, 'Cartographer.*scan model'):
            cfg.render('CALIBRATE_Z_OFFSETS',p,{'TOOLS':'ALL'})
        all_results={'TOOLS':'0,4,1,2,3'}
        cfg.render('_CALIBRATE_COARSE_REPORT',p,all_results)
        del p['axiscope']['probe_results']['4']
        with self.assertRaises(ValueError): cfg.render('_CALIBRATE_COARSE_REPORT',p,all_results)

    def test_axiscope_selected_tools_probe_t0_first_and_report_only_the_selection(self):
        p = fixture()
        p['axiscope'] = {'probe_results': {str(t): {'z_offset': 0.01*t} for t in range(5)}}
        for selection, order in [('T1', ['0', '1']), ('t4, 2,T0,T2', ['0', '4', '2'])]:
            with self.subTest(selection=selection):
                out = cfg.render('CALIBRATE_Z_OFFSETS', p, {'TOOLS': selection})
                self.assertEqual(re.findall(r'^\s*T(\d+)\s*$', out, re.MULTILINE), order)
                self.assertIn('_CALIBRATE_COARSE_REPORT TOOLS='+','.join(order), out)
                report = cfg.render('_CALIBRATE_COARSE_REPORT', p, {'TOOLS': ','.join(order)})
                self.assertEqual(re.findall(r'T(\d+) preliminary gcode_z_offset', report), order)
                self.assertNotIn('SAVE_CONFIG', out)
        assert_soft_rejected(self, cfg.render('CALIBRATE_Z_OFFSETS', p), 'choose tool numbers')
        for invalid in ('T9','T4,','T0','T1.5','T-1'):
            with self.subTest(invalid=invalid), self.assertRaises(ValueError):
                cfg.render('CALIBRATE_Z_OFFSETS', p, {'TOOLS': invalid})

    def test_exclusion_queries_resets_and_single_tool_remain_available(self):
        p=fixture()
        for count in (0,2,5):
            p['gcode_macro _PRINT_STATE'].update(state='printing',used_tool_count=count)
            assert_soft_rejected(self, cfg.render('EXCLUDE_OBJECT',p,{'NAME':'part'}), 'exclusion is blocked')
            self.assertIn('_EXCLUDE_OBJECT_BASE',cfg.render('EXCLUDE_OBJECT',p))
            self.assertIn('_EXCLUDE_OBJECT_BASE',cfg.render('EXCLUDE_OBJECT',p,{'RESET':'1','NAME':'part'}))
        p['gcode_macro _PRINT_STATE'].update(state='printing',used_tool_count=1)
        self.assertIn('_EXCLUDE_OBJECT_BASE',cfg.render('EXCLUDE_OBJECT',p,{'CURRENT':'1'}))
        p['gcode_macro _PRINT_STATE']['state']='idle'
        with self.assertRaises(ValueError): cfg.render('EXCLUDE_OBJECT',p,{'CURRENT':'1'})

    def test_shaper_global_damping_explicit_override_and_cache(self):
        p=fixture()
        tool={k:ast.literal_eval(v) for k,v in cfg.CFG['toolchanger'].items() if k.startswith('params_input_shaper_')}
        tool['tool_number']=0
        template=cfg.ENV.from_string(cfg.CFG['toolchanger']['after_change_gcode'])
        out=template.render(printer=p,tool=tool)
        self.assertIn('DAMPING_RATIO_X=0.124 DAMPING_RATIO_Y=0.08',out)
        for raw in out.splitlines():
            words=shlex.split(raw.strip())
            if words and words[0]=='SET_GCODE_VARIABLE':
                args=dict(x.split('=',1) for x in words[1:])
                p['gcode_macro '+args['MACRO']][args['VARIABLE']]=ast.literal_eval(args['VALUE'])
        self.assertNotIn('SET_INPUT_SHAPER SHAPER_TYPE_X=',template.render(printer=p,tool=tool))
        tool.update(params_input_shaper_freq_x=-1,params_input_shaper_freq_y=-1)
        self.assertNotIn('SET_INPUT_SHAPER SHAPER_TYPE_X=',template.render(printer=p,tool=tool))
        tool.update(params_input_shaper_freq_x=50,params_input_shaper_damping_ratio_x=0.15)
        out=template.render(printer=p,tool=tool)
        self.assertIn('DAMPING_RATIO_X=0.15 DAMPING_RATIO_Y=0.08',out)
        self.assertIn('VARIABLE=x_type VALUE="\'\'"',cfg.render('SET_INPUT_SHAPER',p))

    def test_calibration_and_motion_guards_do_not_admit_competing_operations(self):
        for phase in ('printing','paused','calibrating','drying'):
            p=fixture(); p['gcode_macro _PRINT_STATE']['state']=phase
            with self.assertRaises(ValueError): cfg.render('_REQUIRE_MOTION_PREPARATION',p)
        p=fixture(); p['gcode_macro _PRINT_STATE']['state']='starting'
        cfg.render('_REQUIRE_MOTION_PREPARATION',p)
        for phase in ('printing','paused','calibrating'):
            p=fixture()
            p['gcode_macro _PRINT_STATE']['state']=phase
            p['temperature_sensor chamber']={'temperature':25}
            assert_soft_rejected(self, cfg.render('START_DRYER',p,{'PARK':'0'}), 'printing or paused')

    def test_runtime_patch_files_present_and_well_formed(self):
        for rel in ('config/scripts/patches/klipper-pty-client-gate.patch',
                    'config/scripts/patches/tool_crash-active-tool-validation.patch'):
            text = (ROOT / rel).read_text(encoding='utf-8')
            self.assertIn('@@', text, rel)

    def test_ktc_soft_reject_on_maintenance_and_calibration_macros_while_busy(self):
        macros = (
            ('G32', {}),
            ('QUAD_GANTRY_LEVEL', {}),
            ('TOOL_ALIGN_START', {}),
            ('TOOL_ALIGN_TEST', {}),
            ('TOOL_ALIGN_DONE', {}),
            ('TOOL_BED_MESH_CALIBRATE', {}),
            ('CALIBRATE_MOVE_OVER_PROBE', {}),
            ('CALIBRATE_Z_OFFSETS', {'TOOLS': 'T4,T2'}),
            ('CLEAN_NOZZLE', {'MODE': 'TOUCH'}),
            ('PRIME_LINES', {'INITIAL_TOOL': '0', 'T0_TEMP': '220'}),
            ('START_DRYER', {'CHAMBER': '0', 'PARK': '0'}),
        )
        for mode in ('printing', 'paused'):
            for name, params in macros:
                with self.subTest(mode=mode, macro=name):
                    p = fixture()
                    p['fan_generic bed_fan'] = {'speed': 0}
                    p['temperature_sensor chamber'] = {'temperature': 25}
                    if mode == 'printing':
                        p['gcode_macro _PRINT_STATE']['state'] = 'printing'
                        p['print_stats']['state'] = 'printing'
                    else:
                        p['gcode_macro _PRINT_STATE']['state'] = 'paused'
                        p['pause_resume']['is_paused'] = True
                    assert_soft_rejected(self, cfg.render(name, p, params))
            replay=Replay(p)
            replay.run('CALIBRATE_ALL_Z_OFFSETS')
            assert_soft_rejected(self, '\n'.join(replay.commands))

    def test_cartographer_qgl_accepts_empty_shuttle_and_any_registered_tool(self):
        out = cfg.render('QUAD_GANTRY_LEVEL', fixture())
        self.assertEqual(out.count('_REQUIRE_TOOL_STATE'), 1)
        self.assertLess(out.index('INITIALIZE_TOOLCHANGER'), out.index('_REQUIRE_TOOL_STATE'))
        for active in (-1, 0, 1, 2, 3, 4):
            p = fixture()
            p['toolchanger'].update(status='ready', tool_number=active, detected_tool_number=active)
            verification = f'VERIFY_TOOL_DETECTED T={active}' if active >= 0 else ''
            self.assertEqual(cfg.render('_REQUIRE_TOOL_STATE', p).strip(), verification)
        p = fixture()
        p['toolchanger'].update(status='ready', tool_number=0, detected_tool_number=-1)
        with self.assertRaisesRegex(ValueError, 'disagree'):
            cfg.render('_REQUIRE_TOOL_STATE', p)
        p = fixture()
        p['toolchanger'].update(status='error', tool_number=0, detected_tool_number=0)
        with self.assertRaisesRegex(ValueError, 'disagree'):
            cfg.render('_REQUIRE_TOOL_STATE', p)
        p = fixture()
        p['toolchanger'].update(status='ready', tool_number=9, detected_tool_number=9)
        with self.assertRaisesRegex(ValueError, 'not registered'):
            cfg.render('_REQUIRE_TOOL_STATE', p)

    def test_preparation_commands_soft_reject_virtual_sd_pause_during_starting(self):
        p = fixture()
        p['gcode_macro _PRINT_STATE']['state'] = 'starting'
        p['print_stats']['state'] = 'paused'
        for macro in ('G32', 'QUAD_GANTRY_LEVEL', 'PRIME_LINES', '_PRIME_LINES_TOOL',
                      'CALIBRATE_MOVE_OVER_PROBE', 'TOOL_BED_MESH_CALIBRATE',
                      'CLEAN_NOZZLE', '_CLEAN_NOZZLE_PURGE',
                      '_CLEAN_NOZZLE_WIPE_PATH', '_CLEAN_NOZZLE_PARK'):
            with self.subTest(macro=macro):
                assert_soft_rejected(self, cfg.render(macro, p, {'STARTING':'1'}))
        p['gcode_macro _PRINT_STATE']['used_tool_count'] = 2
        assert_soft_rejected(self, cfg.render('EXCLUDE_OBJECT', p, {'NAME':'part'}), 'exclusion is blocked')

    def test_idle_timeout_while_paused_keeps_bed_and_steppers_on(self):
        template = cfg.ENV.from_string(cfg.CFG['idle_timeout']['gcode'])
        p = fixture()
        p['pause_resume']['is_paused'] = True
        out = template.render(printer=p)
        for ext in ('extruder', 'extruder1', 'extruder2', 'extruder3', 'extruder4'):
            self.assertIn(f'SET_HEATER_TEMPERATURE HEATER={ext} TARGET=0', out)
        self.assertNotIn('TURN_OFF_HEATERS', out)
        self.assertNotIn('M84', out)
        p['pause_resume']['is_paused'] = False
        out_idle = template.render(printer=p)
        self.assertIn('TURN_OFF_HEATERS', out_idle)
        self.assertIn('M84', out_idle)

    def test_nozzle_clean_station_geometry_and_breakoff_contract(self):
        clean_vars = fixture()['gcode_macro CLEAN_NOZZLE']
        self.assertEqual(clean_vars['safe_z'], 15.0)
        self.assertEqual(clean_vars['purge_plate_x'], 315.0)
        self.assertEqual(clean_vars['purge_plate_y'], 5.0)
        self.assertEqual(clean_vars['purge_plate_z'], 5.0)
        self.assertEqual(clean_vars['pad_x_left'], 278.0)
        self.assertEqual(clean_vars['pad_x_right'], 311.0)
        self.assertEqual(clean_vars['default_clean_z'], 0.2)
        p = fixture()
        p['bed_mesh'] = {'mesh_matrix': [[]]}
        p['quad_gantry_level'] = {'applied': True}
        p['toolchanger'].update(tool_number=1, detected_tool_number=1)
        with self.assertRaisesRegex(ValueError, 'T0'):
            cfg.render('CLEAN_NOZZLE', p, {'MODE': 'TOUCH'})
        p = fixture()
        p['bed_mesh'] = {'mesh_matrix': [[]]}
        p['quad_gantry_level'] = {'applied': True}
        p['fan_generic T0_part_fan'] = {'speed': 0}
        with self.assertRaisesRegex(ValueError, 'contact range'):
            cfg.render('CLEAN_NOZZLE', p, {'CLEAN_Z': '1.2'})
        deep_out = cfg.render('CLEAN_NOZZLE', p, {'MODE': 'DEEP', 'PURGE': '40', 'PURGE_TEMP': '250'})
        self.assertIn('X315.0 Y5.0', deep_out)
        self.assertIn('_CLEAN_NOZZLE_PURGE', deep_out)
        self.assertIn('_CLEAN_NOZZLE_WIPE_PATH CLEAN_Z=0.2 WIPES=2 START_REVERSE=0 BREAKOFF=1', deep_out)
        # Off-station purge call must fail before extruding; at (315, 5, 5) emits extrude + retract.
        with self.assertRaisesRegex(ValueError, 'plate purge point'):
            cfg.render('_CLEAN_NOZZLE_PURGE', p, {'EXTRUDER': 'extruder', 'PURGE': '40'})
        p['gcode_move']['gcode_position'] = cfg.Coord(315.0, 5.0, 5.0)
        purge_out = cfg.render('_CLEAN_NOZZLE_PURGE', p, {'EXTRUDER': 'extruder', 'PURGE': '40'})
        self.assertIn('VERIFY_TOOL_DETECTED T=0', purge_out)
        self.assertIn('G1 E40.0 F200', purge_out)
        self.assertIn('G1 E-0.8 F300', purge_out)
        wipe_out = cfg.render('_CLEAN_NOZZLE_WIPE_PATH', p, {'CLEAN_Z': '0.2', 'WIPES': '1', 'BREAKOFF': '1'})
        self.assertIn('X315.0 Y-5.0', wipe_out)

    def test_manual_offsets_are_cleared_before_finish_motion(self):
        for macro in ('PRINT_END','_CUSTOM_CANCEL_CLEANUP'):
            for origin_z in (-2,2):
                p=fixture(345,-0.3515)
                p['gcode_move']['homing_origin']=cfg.Coord(1,-1,origin_z)
                r=Replay(p); r.run(macro)
                self.assertLessEqual(p['toolhead']['position'].z,347)
                self.assertEqual(p['gcode_move']['homing_origin'],cfg.Coord(0,0,0))

@unittest.skipUnless(installer.BASH,'Bash is required')
class DeploymentContracts(unittest.TestCase):
    def test_calibration_phase_refuses_deployment_before_writes(self):
        h=installer.InstallerTests('test_dry_run_preserves_files_and_backups'); h.setUp()
        self.addCleanup(h.tearDown)
        for phase in ('calibrating','unknown-operation'):
            installer.Handler.state=copy.deepcopy(installer.BASE)
            installer.Handler.state['gcode_macro _PRINT_STATE']['state']=phase
            result=h.run_install()
            self.assertNotEqual(result.returncode,0)
            self.assertIn('verified idle printer',result.stderr)
            self.assertFalse(h.calls.exists())
            self.assertEqual(len(list(h.backups.iterdir())),7)

    def test_saved_calibration_drift_refuses_writes_and_explicit_mode_backs_up(self):
        h=installer.InstallerTests('test_dry_run_preserves_files_and_backups'); h.setUp()
        self.addCleanup(h.tearDown)
        live=h.config/'printer.cfg'; source=h.payload/'printer.cfg'
        source.write_bytes(source.read_bytes().rstrip() + b'\n\n' + installer.SAVED_CONFIG)
        live.write_bytes(source.read_bytes() + b'#*# pid_kp = 1\r\n')
        result=h.run_install()
        self.assertNotEqual(result.returncode,0)
        self.assertIn('SAVE_CONFIG differs',result.stderr)
        self.assertFalse(h.calls.exists())
        self.assertEqual(len(list(h.backups.iterdir())),7)
        h.env['VORON_ALLOW_CALIBRATION_REPLACE']='1'
        result=h.run_install()
        self.assertEqual(result.returncode,0,result.stderr)
        self.assertEqual(len(list(h.backups.iterdir())),8)

    def test_identical_calibration_and_invalid_optin(self):
        h=installer.InstallerTests('test_dry_run_preserves_files_and_backups'); h.setUp()
        self.addCleanup(h.tearDown)
        source = h.payload / 'printer.cfg'
        source.write_bytes(source.read_bytes().rstrip() + b'\n\n' + installer.SAVED_CONFIG)
        (h.config / 'printer.cfg').write_bytes(source.read_bytes())
        self.assertEqual(h.run_install(dry=True).returncode,0)
        h.env['VORON_ALLOW_CALIBRATION_REPLACE']='2'
        self.assertNotEqual(h.run_install().returncode,0)

@unittest.skipUnless(os.environ.get('VORON_TEST_POWERSHELL'),'PowerShell is required')
class OrcaSyncContracts(unittest.TestCase):
    def test_real_scoped_commits_include_only_current_backup(self):
        with tempfile.TemporaryDirectory(prefix='voron-orca-contract-') as temporary:
            root=Path(temporary)/'repo'; root.mkdir()
            profiles=root/'Orca Config'; profiles.mkdir()
            script=profiles/'Sync-OrcaProfiles.ps1'
            shutil.copy2(ROOT/'Orca Config/Sync-OrcaProfiles.ps1',script)
            (root/'extras/tests').mkdir(parents=True)
            shutil.copy2(ROOT/'extras/tests/check_public_privacy.py', root/'extras/tests/check_public_privacy.py')
            (root/'config').mkdir(parents=True)
            shutil.copy2(ROOT/'config/moonraker.conf', root/'config/moonraker.conf')
            dest=profiles/'Voron Stealthchanger.json'; dest.write_text('{"name":"old"}')
            unrelated=root/'unrelated.txt'; unrelated.write_text('original')
            def git(*args):
                return subprocess.run(['git','-C',str(root),*args],capture_output=True,text=True,check=True).stdout
            git('init','-b','main'); git('config','user.name','Offline test'); git('config','user.email','offline@example.invalid')
            git('add','.'); git('commit','-m','fixture')
            unrelated.write_text('staged unrelated'); git('add','unrelated.txt')
            (root/'untracked.txt').write_text('keep')
            source=Path(temporary)/'source'; machine=source/'test/machine'; machine.mkdir(parents=True)
            local_app=Path(temporary)/'localappdata'; local_app.mkdir()
            env=os.environ.copy(); env['LOCALAPPDATA']=str(local_app)
            for run in (1,2):
                (machine/dest.name).write_text(json.dumps({'name':'changed '+str(run)}))
                result=subprocess.run([os.environ['VORON_TEST_POWERSHELL'],'-NoProfile','-ExecutionPolicy','Bypass','-File',str(script),
                    '-OrcaUserRoot',str(source),'-ProfileId','test','-SkipAnalysisAliases','-Commit'],capture_output=True,text=True,env=env)
                self.assertEqual(result.returncode,0,result.stdout+result.stderr)
                changed=git('show','--pretty=format:','--name-only','HEAD')
                # Public privacy contract: backups stay local outside the repo; scoped commit holds profile + journal only.
                self.assertIn('Orca Config/Voron Stealthchanger.json',changed)
                self.assertIn('extras/Nhat-ky-chinh-sua/',changed)
                self.assertNotIn('extras/backups/',changed)
                self.assertNotIn('unrelated.txt',changed)
            backups=list((local_app/'VoronOrcaProfileBackups').iterdir())
            self.assertEqual(len(backups),2)
            for b in backups:
                self.assertTrue((b/'README.md').is_file())
            self.assertIn('M  unrelated.txt',git('status','--porcelain'))
            self.assertIn('?? untracked.txt',git('status','--porcelain'))

# Replace one historical literal-motion test with semantic coverage of the
# reviewed relative lift and post-dock helper. Keep its preset/fit assertions.
# The original .py remains unchanged; this test still runs, rather than skips.
def current_dryer_preset_and_park_contract(self):
    f=self.dryer(); f.p['temperature_sensor chamber']={'temperature':25}
    out=f.render('START_DRYER')
    for command in ('G91','G0 Z170.0 F3000','UNSELECT_TOOL RESTORE_AXIS=',
                    '_DRYER_PARK','M140 S70.0','FAN=bed_fan SPEED=0.75'):
        self.assertIn(command,out)
    f.p['toolchanger']['tool_number']=-1
    f.p['toolhead']['position']=individual.Coord(30,120,331)
    self.assertIn('G0 X175 Y310 F6000',f.render('_DRYER_PARK'))
    f=self.dryer(); f.p['temperature_sensor chamber']={'temperature':25}
    f.p['toolhead']['axis_maximum']=individual.Coord(200,200,180)
    with self.assertRaisesRegex(ValueError,'does not fit'): f.render('START_DRYER')
individual.IndividualFeatureTests.test_dryer_existing_preset_and_park_retained=current_dryer_preset_and_park_contract

suite=unittest.TestSuite()
modules = [individual, installer, pty, cfg, identities]
if cleaner is not None:
    modules.append(cleaner)
for module in modules:
    suite.addTests(unittest.defaultTestLoader.loadTestsFromModule(module))
suite.addTests(unittest.defaultTestLoader.loadTestsFromTestCase(CurrentContracts))
suite.addTests(unittest.defaultTestLoader.loadTestsFromTestCase(DeploymentContracts))
suite.addTests(unittest.defaultTestLoader.loadTestsFromTestCase(OrcaSyncContracts))
result=unittest.TextTestRunner(verbosity=2).run(suite)
sys.exit(0 if result.wasSuccessful() else 1)
'@ | & $Python -
if ($LASTEXITCODE -ne 0) { throw "Production CFG contracts failed (exit $LASTEXITCODE)." }
}
finally { Pop-Location }
