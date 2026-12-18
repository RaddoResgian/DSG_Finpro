# In Vivado Tcl Console: source {C:/path/F1_Pmod_JA/create_project.tcl}
set root [file dirname [file normalize [info script]]]
create_project f1_pmod_ja [file join $root vivado_project] -part xc7z010clg400-1 -force
set_property target_language VHDL [current_project]
foreach name {race_pkg keypad_scan random_lfsr reaction_timer race_history race_game display_text pmod_clp f1_pmod_top} {
    set f [file join $root rtl ${name}.vhd]
    add_files -norecurse $f
    set_property file_type VHDL [get_files $f]
}
add_files -fileset constrs_1 -norecurse [file join $root constraints zybo_z7_10.xdc]
foreach f [glob [file join $root sim *.vhd]] {
    add_files -fileset sim_1 -norecurse $f
    set_property file_type VHDL [get_files $f]
}
set_property top f1_pmod_top [get_filesets sources_1]
set_property top tb_race_game [get_filesets sim_1]
set_property xsim.simulate.runtime all [get_filesets sim_1]
update_compile_order -fileset sources_1
update_compile_order -fileset sim_1
puts "Created F1 Pmod JA project. Run behavioral simulation, then synthesis."
