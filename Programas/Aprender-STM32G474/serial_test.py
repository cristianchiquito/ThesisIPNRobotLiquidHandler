import serial
import struct

PORT = '/dev/ttyACM1'  
BAUD_RATE = 115200     

# Standard Modbus RTU CRC-16 Calculator
def calculate_modbus_crc(data):
    crc = 0xFFFF
    for byte in data:
        crc ^= byte
        for _ in range(8):
            if crc & 0x0001:
                crc >>= 1
                crc ^= 0xA001
            else:
                crc >>= 1
    return crc

try:
    ser = serial.Serial(PORT, BAUD_RATE, timeout=1)
    print(f"✅ Connected to {PORT} at {BAUD_RATE} baud.")
    print("Format: Distance, Duration (e.g. 409600, 5000)")

    while True:
        user_input = input("Enter command: ")
        
        if ',' in user_input:
            parts = user_input.split(',')
            target = int(parts[0].strip())
            duration = int(parts[1].strip())
            
            # --- CONSTRUCT THE BINARY MODBUS FRAME ---
            
            # 1. Pack the Data (Big-Endian format ">")
            # b = 1 byte (signed char), i = 4 bytes (standard integer)
            # We will simulate a standard frame: 
            # [SlaveID(1)] + [FunctionCode(1)] + [Target(4)] + [Duration(4)]
            frame_without_crc = struct.pack(">bbii", 1, 16, target, duration)
            
            # 2. Calculate the CRC of those 10 bytes
            crc_val = calculate_modbus_crc(frame_without_crc)
            
            # 3. Pack the CRC (Modbus requires CRC to be Little-Endian "<")
            # H = 2 bytes (unsigned short)
            crc_bytes = struct.pack("<H", crc_val) 
            
            # 4. Combine them into the final payload
            final_frame = frame_without_crc + crc_bytes
            
            # --- SEND THE FRAME ---
            ser.write(final_frame)
            #ser.write(b'\x01\x10\x00\x00\x05\xDC\x00\x00\x13\x88\xDE\xAD')
            
            # Print exactly what we sent in Hex format so you can verify it in the STM32 debugger
            hex_str = ' '.join([f"{b:02X}" for b in final_frame])
            print(f"➔ Sent Binary Frame: {hex_str}")
            print(f"   (Data: {len(frame_without_crc)} bytes, CRC: {len(crc_bytes)} bytes)\n")
            
        else:
            print("⚠️ Please use a comma. Example: 409600, 5000\n")
            
except KeyboardInterrupt:
    pass
finally:
    if 'ser' in locals() and ser.is_open:
        ser.close()
