set root [file normalize [file dirname [info script]]/..]
create_project flight_stick $root/vivado -part xc7a100tcsg324-1 -force
add_files [glob $root/src/*.v]
add_files -fileset constrs_1 $root/constr/nexys_a7.xdc
set_property top top [current_fileset]
update_compile_order -fileset sources_1
