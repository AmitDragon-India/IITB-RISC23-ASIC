
# ============================================================
# IITB-RISC-23 SoC - OpenLane configuration
# ============================================================

set ::env(DESIGN_NAME) risc23_soc

set project_root [file normalize \
    "$::env(DESIGN_DIR)/../.."]

# ------------------------------------------------------------
# Technology
# ------------------------------------------------------------

set ::env(PDK) sky130A
set ::env(STD_CELL_LIBRARY) sky130_fd_sc_hd

# ------------------------------------------------------------
# Synthesizable RTL files
# ------------------------------------------------------------

set ::env(VERILOG_FILES) [list \
    $project_root/rtl/if_stage_sram.sv \
    $project_root/rtl/IF_ID_Pipeline.sv \
    $project_root/rtl/ID_Stage.sv \
    $project_root/rtl/ID_RF_Pipeline.sv \
    $project_root/rtl/RF_Stage.sv \
    $project_root/rtl/Reg_File.sv \
    $project_root/rtl/RF_EX_Pipeline.sv \
    $project_root/rtl/EX_Stage.sv \
    $project_root/rtl/Forwarding_Unit.sv \
    $project_root/rtl/Load_Use_Hazard_Unit.sv \
    $project_root/rtl/EX_MEM_Pipeline.sv \
    $project_root/rtl/MEM_Stage.sv \
    $project_root/rtl/MEM_WB_Pipeline.sv \
    $project_root/rtl/WB_Stage.sv \
    $project_root/rtl/cpu_core_dual_sram.sv \
    $project_root/rtl/risc23_subsystem.sv \
    $project_root/rtl/qspi_controller.sv \
    $project_root/rtl/boot_controller.sv \
    $project_root/rtl/risc23_soc.sv \
]

# ------------------------------------------------------------
# SRAM black-box interface
# ------------------------------------------------------------

set ::env(VERILOG_FILES_BLACKBOX) [list \
    $project_root/config/sram_blackbox.v \
]

# ------------------------------------------------------------
# SRAM physical and timing views
# ------------------------------------------------------------

set sram_name sram_1rw1r_32_256_8_sky130

set sram_dir \
    "$::env(PDK_ROOT)/$::env(PDK)/libs.ref/sky130_sram_macros"

set ::env(EXTRA_LEFS) [list \
    $project_root/reference/historical_sram/lef/${sram_name}_lp1.lef \
]

set ::env(EXTRA_GDS_FILES) [list \
    $project_root/reference/historical_sram/gds/$sram_name.gds \
]

# Use corrected project-local Liberty
set ::env(EXTRA_LIBS) [list \
    $project_root/config/lib/${sram_name}_TT_1p8V_25C.lib \
]

# ------------------------------------------------------------
# Clock and timing constraints
# ------------------------------------------------------------

set ::env(CLOCK_PORT) clk
set ::env(CLOCK_PERIOD) 20.0

set ::env(BASE_SDC_FILE) \
    $project_root/constraints/risc23_soc.sdc

# ------------------------------------------------------------
# Floorplanning
# ------------------------------------------------------------

set ::env(FP_SIZING) absolute

set ::env(DIE_AREA) "0 0 960 640"

set ::env(CORE_AREA) "10 10 950 630"

# ------------------------------------------------------------
# Manual SRAM placement
# ------------------------------------------------------------

set ::env(MACRO_PLACEMENT_CFG) \
    $::env(DESIGN_DIR)/macro_placement.cfg

# ------------------------------------------------------------
# Power distribution
# ------------------------------------------------------------

set ::env(VDD_NETS) [list VPWR]
set ::env(GND_NETS) [list VGND]

set ::env(FP_PDN_MACRO_HOOKS) \
    "u_subsystem.u_imem VPWR VGND vdd gnd, \
     u_subsystem.u_dmem VPWR VGND vdd gnd"
