package require openlane

if {[catch {

    prep -design /work/openlane/risc23_soc \
         -tag $::env(GOLDEN_RUN_TAG)

    run_synthesis

} message]} {

    puts stderr "SYNTHESIS FAILED: $message"
    exit 1
}

puts "===== SYNTHESIS STAGE COMPLETED ====="

exit 0
