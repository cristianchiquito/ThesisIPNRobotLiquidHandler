# 0. Turn off "Are you sure?" prompts so the script is fully automatic
set confirm off

file FirstProgram/build/firmware.elf


# 2. Connect to the board
target extended-remote localhost:3333

# 3. Reset and halt
monitor reset halt

# 4. CRUCIAL: Delete all lingering watchpoints/breakpoints from previous runs!
delete

# 5. TRICK: Run the program until it reaches the 'loop' label.
tbreak loop
continue

# 6. Now that capture_done is 0, set our fresh watchpoint.
watch *(int*)&capture_done

# 7. Start the firmware and wait 10 seconds + capture time
echo Setup complete. Firmware running.\n
echo Waiting for 10-second delay and capturing 4096 samples...\n
continue

# 8. Dump everything when the watchpoint triggers
echo Capture finished! Dumping all buffers to binary files...\n

dump binary memory fase_a.bin &buffer_phase_a ((int)&buffer_phase_a + 8192)
dump binary memory fase_b.bin &buffer_phase_b ((int)&buffer_phase_b + 8192)
dump binary memory fase_c.bin &buffer_phase_c ((int)&buffer_phase_c + 8192)
dump binary memory id.bin &buffer_id ((int)&buffer_id + 8192)
dump binary memory iq.bin &buffer_iq ((int)&buffer_iq + 8192)
dump binary memory encoder.bin &buffer_encoder ((int)&buffer_encoder + 8192)
dump binary memory velocidad.bin &buffer_velocidad ((int)&buffer_velocidad + 8192)
dump binary memory iq_ref.bin &buffer_iq_ref ((int)&buffer_iq_ref + 8192)
dump binary memory vel_ref.bin &buffer_velocidad_ref ((int)&buffer_velocidad_ref + 8192)

echo Dumps completed successfully!\n
