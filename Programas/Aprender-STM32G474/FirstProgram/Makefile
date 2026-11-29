# --- Toolchain Definitions ---
PREFIX  = arm-none-eabi-
AS      = $(PREFIX)as
LD      = $(PREFIX)ld
OBJCOPY = $(PREFIX)objcopy

# --- Flags ---
ASFLAGS = -mcpu=cortex-m4 -mthumb -g
LDFLAGS = -T linker.ld -Map=$(BUILD_DIR)/firmware.map

# --- Build Directory ---
BUILD_DIR = build

# --- Source and Object Files ---
# Finds all .s files in the current folder
SRCS = $(wildcard *.s)
# Transforms names like "main.s" into "build/main.o"
OBJS = $(patsubst %.s,$(BUILD_DIR)/%.o,$(SRCS))

# --- Output Files ---
ELF = $(BUILD_DIR)/firmware.elf
BIN = $(BUILD_DIR)/firmware.bin

# --- Targets ---
all: $(BIN)

# Convert ELF to Binary
$(BIN): $(ELF)
	$(OBJCOPY) -O binary $< $@

# Link object files into an ELF file
$(ELF): $(OBJS)
	$(LD) $(LDFLAGS) -o $@ $^

# Assemble source files into object files
# The "| $(BUILD_DIR)" tells Make to create the folder first if it doesn't exist
$(BUILD_DIR)/%.o: %.s | $(BUILD_DIR)
	$(AS) $(ASFLAGS) -o $@ $<

# Create the build directory
$(BUILD_DIR):
	mkdir -p $@

# Flash the microcontroller
flash: $(BIN)
	st-flash --connect-under-reset --reset write $(BIN) 0x08000000

# Clean up build files (now just deletes the whole build folder)
clean:
	rm -rf $(BUILD_DIR)

.PHONY: all flash clean