SET_PRINT_AUTO_BED_LEVELING ENABLE=1
SET_TIME_LAPSE_CAMERA ENABLE=1
;===== date: 20260128, reordered start 20261227b =====================

PRINT_START
DEFECT_DETECTION_START
SET_PRINT_STATS_INFO TOTAL_LAYER={total_layer_count} CURRENT_LAYER=0
TIMELAPSE_START
M140 S{bed_temperature_initial_layer_single}
M104 T{initial_extruder} S{nozzle_temperature[initial_extruder]} ; heat for the purge while homing (stock: 140)
M204 S10000
;===== top cover purifier =====
{if min_vitrification_temperature <= 50}
SET_PURIFIER_MODE MODE=1 DESIRE_TEMP=42 ALARM_TEMP=48 FAN_SPEED=0.6 DELAY_OFF=0 ; strong cooling
{elsif min_vitrification_temperature <= 70}
SET_PURIFIER_MODE MODE=1 DESIRE_TEMP=45 ALARM_TEMP=51 FAN_SPEED=0.6 DELAY_OFF=0 ; weak cooling
{else}
SET_PURIFIER_MODE MODE=3 DESIRE_TEMP=45 FAN_SPEED=0.6 DELAY_OFF=600 ; keep warm
{endif}
G28 X Y
DEFECT_DETECT_NOODLE_FIRST
T{initial_extruder}
G90
;===== 取放头检测 =================
SM_PRINT_CHECK_SWITCH_EXTRUDER

;===== 自动进料 & 挤出流量 & 预挤出 ======================
{if initial_extruder != 1}
SM_PRINT_EXTRUDER_PREHEAT EXTRUDER=1 TEMP=140
{endif}
SM_PRINT_AUTO_FEED EXTRUDER=0
SM_PRINT_FLOW_CALIBRATE EXTRUDER=0
{if initial_extruder != 2}
SM_PRINT_EXTRUDER_PREHEAT EXTRUDER=2 TEMP=140
{endif}
SM_PRINT_AUTO_FEED EXTRUDER=1
SM_PRINT_FLOW_CALIBRATE EXTRUDER=1
{if initial_extruder != 3}
SM_PRINT_EXTRUDER_PREHEAT EXTRUDER=3 TEMP=140
{endif}
SM_PRINT_AUTO_FEED EXTRUDER=2
SM_PRINT_FLOW_CALIBRATE EXTRUDER=2
SM_PRINT_AUTO_FEED EXTRUDER=3
SM_PRINT_FLOW_CALIBRATE EXTRUDER=3
M104 S0 T0 A0
M104 S0 T1 A0
M104 S0 T2 A0
M104 S0 T3 A0

;==== 预挤出耗材 =====
M104 T{initial_extruder} S{nozzle_temperature[initial_extruder]}
T{initial_extruder}
M109 T{initial_extruder} S{nozzle_temperature[initial_extruder]}
SM_PRINT_PREEXTRUDE_FILAMENT INDEX={initial_extruder}

;===== cool down at the side fan =====
; the bed check touches the bed: wait here until the nozzle is down to the cleaning temperature
M106 S255
M106 P2 S255
MOVE_TO_XY_IDLE_POSITION_EXTRUDER SPEED=400
G90
G0 X5 Y140 F24000
M109 T{initial_extruder} S{nozzle_temperature[initial_extruder] - 50}
M106 P2 S0
MOVE_TO_DISCARD_FILAMENT_POSITION SPEED=400
ROUGHLY_CLEAN_NOZZLE_WITH_DISCARD

;===== bed check with the camera, the nozzle carries on cooling, the fan stays on =====
M104 T{initial_extruder} S{nozzle_temperature[initial_extruder] - 90}
MOVE_TO_XY_IDLE_POSITION_EXTRUDER SPEED=400
G90
G0 X5 Y5 F24000
DEFECT_DETECTION_DETECT_BED

;===== 粗回零 =================
T{initial_extruder}
M106 S255
M106 P2 S0
MOVE_TO_DISCARD_FILAMENT_POSITION SPEED=400
M109 T{initial_extruder} S{nozzle_temperature[initial_extruder] - 90}
ROUGHLY_CLEAN_NOZZLE_WITH_DISCARD
MOVE_TO_XY_IDLE_POSITION_EXTRUDER SPEED=400
M107
G28 Z I140 J140 SAMPLES 1 ; rough, Z is homed again below (stock: 3 samples)

;===== 检测钢板 =================
M107
M104 S{nozzle_temperature[initial_extruder] - 50} ; heat for the cleaning during the plate check
DETECT_BED_PLATE

;===== 深度清洁喷嘴 =================
M106 S255
G90
G0 Z5 F10000
MOVE_TO_DISCARD_FILAMENT_POSITION SPEED=400
M109 S{nozzle_temperature[initial_extruder] - 50}
ROUGHLY_CLEAN_NOZZLE
MOVE_TO_XY_IDLE_POSITION_EXTRUDER SPEED=400
FINELY_CLEAN_NOZZLE_STAGE_1
; cool down at the side fan before the second cleaning, so that nothing oozes between it and the final Z homing
M104 S{nozzle_temperature[initial_extruder] - 90}
M106 P2 S255
G90
G0 Z5 F10000
MOVE_TO_XY_IDLE_POSITION_EXTRUDER SPEED=400
G0 X5 Y140 F24000
M109 S{nozzle_temperature[initial_extruder] - 90}
M106 P2 S0
MOVE_TO_DISCARD_FILAMENT_POSITION SPEED=400
ROUGHLY_CLEAN_NOZZLE
MOVE_TO_XY_IDLE_POSITION_EXTRUDER SPEED=400
FINELY_CLEAN_NOZZLE_STAGE_2

;===== 精回零 =================
M106 S255
M109 S{nozzle_temperature[initial_extruder] - 90}
; a bed that is up to 5 degrees too warm is fine, M190 would wait for it to cool down
{if bed_temperature_initial_layer_single > 0}
TEMPERATURE_WAIT SENSOR=heater_bed MINIMUM={bed_temperature_initial_layer_single - 1} MAXIMUM={bed_temperature_initial_layer_single + 5}
{endif}
M107 P2
G90
G0 Z5 F10000
WAIT_CHAMBER_TEMP TIMEOUT=180
M107
{if curr_bed_type=="High Temp Plate"}
G28 Z Z_OFFSET -0.07
{else}
G28 Z
{endif}


;===== 热床调平 =================
M107
{if curr_bed_type=="High Temp Plate"}
; Always pass `ADAPTIVE_MARGIN=0` because Orca has already handled `adaptive_bed_mesh_margin` internally
; Make sure to set ADAPTIVE to 0 otherwise Klipper will use its own adaptive bed mesh logic
BED_MESH_CALIBRATE mesh_min={adaptive_bed_mesh_min[0]},{adaptive_bed_mesh_min[1]} mesh_max={adaptive_bed_mesh_max[0]},{adaptive_bed_mesh_max[1]} ALGORITHM=[bed_mesh_algo] PROBE_COUNT={bed_mesh_probe_count[0]},{bed_mesh_probe_count[1]} ADAPTIVE=0 ADAPTIVE_MARGIN=0 Z_OFFSET=-0.07 PRELEVEL_SCAN=0 PREHEAT_DURATION={if bed_temperature_initial_layer_single > 70}60{else}0{endif}
{else}
; Always pass `ADAPTIVE_MARGIN=0` because Orca has already handled `adaptive_bed_mesh_margin` internally
; Make sure to set ADAPTIVE to 0 otherwise Klipper will use its own adaptive bed mesh logic
BED_MESH_CALIBRATE mesh_min={adaptive_bed_mesh_min[0]},{adaptive_bed_mesh_min[1]} mesh_max={adaptive_bed_mesh_max[0]},{adaptive_bed_mesh_max[1]} ALGORITHM=[bed_mesh_algo] PROBE_COUNT={bed_mesh_probe_count[0]},{bed_mesh_probe_count[1]} ADAPTIVE=0 ADAPTIVE_MARGIN=0 PRELEVEL_SCAN=0 PREHEAT_DURATION={if bed_temperature_initial_layer_single > 70}60{else}0{endif}
{endif}


;===== 画起始线 =================
G90
G1 Z1.5
G0 X85 Y1 Z2 F18000
M109 S{nozzle_temperature_initial_layer[initial_extruder]}
G1 Z0.2
M83
{if nozzle_diameter[initial_extruder] > 0.3 && filament_type[initial_extruder] != "TPU" && filament_type[initial_extruder] != "TPE"}
G1 X185 E15 F720
{else}
G1 X185 E15 F360
{endif}
G1 Z1.5

G90
M106 S0
