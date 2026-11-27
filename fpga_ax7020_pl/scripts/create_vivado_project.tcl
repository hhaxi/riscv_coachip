set script_dir [file dirname [file normalize [info script]]]
set origin_dir [file normalize [file join $script_dir ".."]]
set repo_dir [file normalize [file join $origin_dir ".."]]
set generated_cpu [file join $origin_dir "rtl" "generated" "riscv_fpga.v"]
set program_hex [file join $origin_dir "mem" "program.hex"]

proc path_is_ascii {path} {
    return [expr {[string length $path] == [string bytelength $path]}]
}

proc copy_stage_file {src dst_dir dst_name} {
    if {![file exists $src]} {
        error "Missing source file for staging: $src"
    }
    set dst [file join $dst_dir $dst_name]
    file copy -force $src $dst
    return $dst
}

source [file join $script_dir "prepare_sources.tcl"]

if {![file exists $generated_cpu]} {
    error "Missing $generated_cpu after prepare_sources.tcl"
}
if {![file exists $program_hex]} {
    error "Missing $program_hex after prepare_sources.tcl"
}

if {[info exists ::env(AX7020_FPGA_BUILD_ROOT)] && $::env(AX7020_FPGA_BUILD_ROOT) ne ""} {
    set build_root [file normalize $::env(AX7020_FPGA_BUILD_ROOT)]
} elseif {[path_is_ascii $origin_dir]} {
    set build_root [file normalize [file join $origin_dir "build"]]
} else {
    set build_root [file normalize "E:/fpga_techfiles/riscv/fpga_ax7020_pl/build"]
}

set stage_dir [file join $build_root "stage"]
set project_dir [file join $build_root "vivado"]
file mkdir $stage_dir
file mkdir $project_dir

set staged_top [copy_stage_file [file join $origin_dir "rtl" "fpga_top.v"] $stage_dir "fpga_top.v"]
set staged_sram [copy_stage_file [file join $origin_dir "rtl" "fpga_sram_compat.v"] $stage_dir "fpga_sram_compat.v"]
set staged_video_clock [copy_stage_file [file join $origin_dir "rtl" "video_clock_gen.v"] $stage_dir "video_clock_gen.v"]
set staged_video_timing [copy_stage_file [file join $origin_dir "rtl" "video_timing_640x480.v"] $stage_dir "video_timing_640x480.v"]
set staged_color_bar [copy_stage_file [file join $origin_dir "rtl" "color_bar.v"] $stage_dir "color_bar.v"]
set staged_square_frame_sync [copy_stage_file [file join $origin_dir "rtl" "square_frame_sync.v"] $stage_dir "square_frame_sync.v"]
set staged_square_renderer [copy_stage_file [file join $origin_dir "rtl" "square_renderer.v"] $stage_dir "square_renderer.v"]
set staged_tile_write_cdc [copy_stage_file [file join $origin_dir "rtl" "tile_write_cdc.v"] $stage_dir "tile_write_cdc.v"]
set staged_tile_renderer [copy_stage_file [file join $origin_dir "rtl" "tile_renderer.v"] $stage_dir "tile_renderer.v"]
set staged_tmds_encoder [copy_stage_file [file join $origin_dir "rtl" "tmds_encoder.v"] $stage_dir "tmds_encoder.v"]
set staged_tmds_serializer [copy_stage_file [file join $origin_dir "rtl" "tmds_serializer.v"] $stage_dir "tmds_serializer.v"]
set staged_hdmi_colorbar [copy_stage_file [file join $origin_dir "rtl" "hdmi_colorbar.v"] $stage_dir "hdmi_colorbar.v"]
set staged_hdmi_square_demo [copy_stage_file [file join $origin_dir "rtl" "hdmi_square_demo.v"] $stage_dir "hdmi_square_demo.v"]
set staged_cpu [copy_stage_file $generated_cpu $stage_dir "riscv_fpga.v"]
set staged_hex [copy_stage_file $program_hex $stage_dir "program.hex"]
set staged_xdc [copy_stage_file [file join $origin_dir "constraints" "ax7020_pl.xdc"] $stage_dir "ax7020_pl.xdc"]
set staged_msg_tcl [copy_stage_file [file join $script_dir "synth_msg_config.tcl"] $stage_dir "synth_msg_config.tcl"]

create_project ax7020_riscv_pl $project_dir -part xc7z020clg400-2 -force

add_files -fileset sources_1 $staged_top
add_files -fileset sources_1 $staged_sram
add_files -fileset sources_1 $staged_video_clock
add_files -fileset sources_1 $staged_video_timing
add_files -fileset sources_1 $staged_color_bar
add_files -fileset sources_1 $staged_square_frame_sync
add_files -fileset sources_1 $staged_square_renderer
add_files -fileset sources_1 $staged_tile_write_cdc
add_files -fileset sources_1 $staged_tile_renderer
add_files -fileset sources_1 $staged_tmds_encoder
add_files -fileset sources_1 $staged_tmds_serializer
add_files -fileset sources_1 $staged_hdmi_colorbar
add_files -fileset sources_1 $staged_hdmi_square_demo
add_files -fileset sources_1 $staged_cpu

add_files -fileset sources_1 $staged_hex

add_files -fileset constrs_1 $staged_xdc

set_property top fpga_top [current_fileset]
set_property verilog_define {XILINX_FPGA} [current_fileset]
set_property STEPS.SYNTH_DESIGN.TCL.PRE $staged_msg_tcl [get_runs synth_1]
update_compile_order -fileset sources_1
update_compile_order -fileset sim_1

puts "Created pure PL AX7020 project at $project_dir"
puts "Staged Vivado sources at $stage_dir"
puts "Top: fpga_top"
puts "Part: xc7z020clg400-2"
