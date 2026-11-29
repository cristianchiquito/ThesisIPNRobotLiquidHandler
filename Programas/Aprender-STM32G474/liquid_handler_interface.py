import customtkinter as ctk
import serial
from tkinter import messagebox
import struct

# Set modern theme
ctk.set_appearance_mode("Dark")
ctk.set_default_color_theme("blue")

class LiquidHandlerPro(ctk.CTk):
    def __init__(self):
        super().__init__()

        # Window Setup
        self.title("Liquid Handler Control Pro")
        self.geometry("450x380")
        self.resizable(False, False)

        self.ser = None
        
        # --- CALIBRATION ---
        # Adjust this value based on your hardware's lead screw or syringe pitch.
        # Example: If 409600 pulses moved the liquid 50mm, your steps_per_mm is 8192.
        self.STEPS_PER_MM = 113.77777

        self.build_ui()

    def build_ui(self):
        # --- Header ---
        header = ctk.CTkLabel(self, text="Liquid Handler Interface", font=ctk.CTkFont(size=20, weight="bold"))
        header.pack(pady=(20, 10))

        # --- Connection Frame ---
        conn_frame = ctk.CTkFrame(self)
        conn_frame.pack(padx=20, pady=10, fill="x")

        self.port_entry = ctk.CTkEntry(conn_frame, placeholder_text="/dev/ttyACM0", width=180)
        self.port_entry.insert(0, "/dev/ttyACM0")
        self.port_entry.grid(row=0, column=0, padx=15, pady=15)

        self.connect_btn = ctk.CTkButton(conn_frame, text="Connect Hardware", command=self.connect_serial, width=150)
        self.connect_btn.grid(row=0, column=1, padx=15, pady=15)

        # --- Control Frame ---
        ctrl_frame = ctk.CTkFrame(self)
        ctrl_frame.pack(padx=20, pady=10, fill="both", expand=True)

        # Distance Input (mm)
        ctk.CTkLabel(ctrl_frame, text="Dispense Distance (mm):", font=ctk.CTkFont(size=14)).grid(row=0, column=0, padx=15, pady=(20, 10), sticky="w")
        self.distance_entry = ctk.CTkEntry(ctrl_frame, placeholder_text="e.g., 50.0", width=120)
        self.distance_entry.grid(row=0, column=1, padx=15, pady=(20, 10))

        # Duration Input (ms)
        ctk.CTkLabel(ctrl_frame, text="Action Duration (ms):", font=ctk.CTkFont(size=14)).grid(row=1, column=0, padx=15, pady=10, sticky="w")
        self.duration_entry = ctk.CTkEntry(ctrl_frame, placeholder_text="e.g., 5000", width=120)
        self.duration_entry.grid(row=1, column=1, padx=15, pady=10)

        # Execute Button
        self.send_btn = ctk.CTkButton(ctrl_frame, text="Execute Movement", command=self.send_command, 
                                      state="disabled", fg_color="gray", width=200, height=40, font=ctk.CTkFont(size=15, weight="bold"))
        self.send_btn.grid(row=2, column=0, columnspan=2, pady=(20, 15))

        # --- Status Footer ---
        self.status_label = ctk.CTkLabel(self, text="Status: Disconnected", text_color="gray")
        self.status_label.pack(side="bottom", pady=10)
        
    def calculate_modbus_crc(self, data: bytes) -> bytes:
        crc = 0xFFFF
        for pos in data:
            crc ^= pos
            for _ in range(8):
                if (crc & 1) != 0:
                    crc >>= 1
                    crc ^= 0xA001
                else:
                    crc >>= 1
        # Return CRC as 2 bytes in little-endian format (Modbus standard for CRC)
        return crc.to_bytes(2, byteorder='little'

    def connect_serial(self):
        port = self.port_entry.get()
        try:
            self.ser = serial.Serial(port, 115200, timeout=1)
            self.status_label.configure(text=f"Status: Connected to {port}", text_color="green")
            self.send_btn.configure(state="normal", fg_color=["#3B8ED0", "#1F6AA5"]) # Reset to default blue
            self.connect_btn.configure(text="Connected", state="disabled")
        except Exception as e:
            messagebox.showerror("Connection Error", f"Could not connect to {port}.\n\nError: {e}")

def send_command(self):
        dist_str = self.distance_entry.get()
        dur_str = self.duration_entry.get()

        if not dist_str or not dur_str:
            self.update_status("Error: Missing input fields.", "red")
            return

        if not self.ser or not self.ser.is_open:
            self.update_status("Error: Serial port not connected.", "red")
            return

        try:
            # 1. Calculate values
            distance_mm = float(dist_str)
            duration_ms = int(dur_str)
            machine_steps = int(distance_mm * self.STEPS_PER_MM)

            # 2. Build Modbus Payload
            # Modbus Function 16 (0x10) - Write Multiple Registers
            slave_id = 0x01
            function_code = 0x10
            start_address = 0x0000
            num_registers = 4     # Two 32-bit integers = 4 x 16-bit registers
            byte_count = 8        # 4 registers * 2 bytes = 8 bytes of data

            # Pack the data: ">ii" means Big-Endian (standard for Modbus), two 32-bit signed integers
            data_bytes = struct.pack(">ii", machine_steps, duration_ms)

            # Build the frame (without CRC yet)
            # ">BBHHB" = 1 Byte(Slave), 1 Byte(Func), 2 Bytes(Addr), 2 Bytes(NumRegs), 1 Byte(ByteCount)
            frame_header = struct.pack(">BBHHB", slave_id, function_code, start_address, num_registers, byte_count)
            
            frame_without_crc = frame_header + data_bytes

            # 3. Calculate and append CRC
            crc_bytes = self.calculate_modbus_crc(frame_without_crc)
            final_modbus_frame = frame_without_crc + crc_bytes

            # 4. Send the binary frame
            self.ser.write(final_modbus_frame)
            
            # (Optional) Print the raw hex to terminal so you can see what is being sent
            hex_string = " ".join([f"{b:02X}" for b in final_modbus_frame])
            print(f"Sent Modbus Frame: {hex_string}")

            self.update_status(f"Sent Modbus (Steps: {machine_steps}, MS: {duration_ms})", "white")
            
        except ValueError:
            self.update_status("Error: Inputs must be numbers.", "red")
        except Exception as e:
            self.update_status(f"Send failed: {e}", "red")

    def update_status(self, message, color):
        self.status_label.configure(text=f"Status: {message}", text_color=color)

if __name__ == "__main__":
    app = LiquidHandlerPro()
    app.mainloop()
