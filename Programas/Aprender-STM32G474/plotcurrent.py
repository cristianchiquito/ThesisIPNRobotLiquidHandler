import csv
import matplotlib.pyplot as plt

# 1. Añadimos la velocidad al diccionario de archivos
archivos = {
    "fase_a": "fase_a",
    "fase_b": "fase_b",
    "fase_c": "fase_c",
    "id": "id",
    "iq": "iq",
    "encoder": "encoder",
    "velocidad": "velocidad",
    "iq_ref": "iq_ref",
    "vel_ref": "vel_ref"
}

# Leer y convertir binarios a CSV
for nombre, prefijo in archivos.items():
    with open(f"{prefijo}.bin", "rb") as f_in, open(f"{prefijo}.csv", "w", newline="") as f_out:
        writer = csv.writer(f_out)
        writer.writerow(["Muestra", "Valor"])
        index = 0
        while True:
            chunk = f_in.read(4)
            if not chunk:
                break
            # signed=True es crucial aquí porque la velocidad puede ser negativa
            val = int.from_bytes(chunk, byteorder="little", signed=True)
            writer.writerow([index, val])
            index += 1

print("Archivos binarios convertidos a CSV con éxito.")


# Leer y convertir binarios a CSV y TXT
for nombre, prefijo in archivos.items():
    # Abrimos el .bin para leer, y el .csv y .txt para escribir simultáneamente
    with open(f"{prefijo}.bin", "rb") as f_in, \
         open(f"{prefijo}.csv", "w", newline="") as f_out_csv, \
         open(f"{prefijo}.txt", "w") as f_out_txt:
        
        # Configurar el escritor de CSV
        writer = csv.writer(f_out_csv)
        writer.writerow(["Muestra", "Valor"])
        
        # Configurar el encabezado del TXT (separado por tabulación)
        f_out_txt.write("Muestra\tValor\n")
        
        index = 0
        while True:
            chunk = f_in.read(4)
            if not chunk:
                break
            
            # signed=True es crucial aquí porque los valores pueden ser negativos
            val = int.from_bytes(chunk, byteorder="little", signed=True)
            
            # 1. Escribir fila en el CSV
            writer.writerow([index, val])
            
            # 2. Escribir línea en el TXT (usando \t para tabular)
            f_out_txt.write(f"{index}\t{val}\n")
            
            index += 1

print("Archivos binarios convertidos a CSV y TXT con éxito.")

# 2. Añadimos la velocidad al diccionario de datos
datos = { "fase_a": [], "fase_b": [], "fase_c": [], "id": [], "iq": [], "encoder": [], "velocidad": [], "iq_ref": [], "vel_ref":[]}
muestras = []

# Extraer datos de los CSV
for nombre in datos.keys():
    with open(f"{nombre}.csv", "r") as f:
        reader = csv.DictReader(f)
        for row in reader:
            if nombre == "fase_a":
                muestras.append(int(row["Muestra"]))
            datos[nombre].append(int(row["Valor"]))

# ==========================================
# CREAR LA GRÁFICA CON 4 SUBPLOTS
# ==========================================
# 3. Cambiamos a 4 filas y aumentamos el alto (figsize) a 16
fig, (ax1, ax2, ax3, ax4) = plt.subplots(4, 1, figsize=(12, 16), sharex=True)

# Subplot 1: Corrientes de Fase (Valores crudos ADC)
ax1.set_ylim(0, 5000)
ax1.plot(muestras, datos["fase_a"], label="Fase A", color="crimson", linewidth=1.5)
ax1.plot(muestras, datos["fase_b"], label="Fase B", color="dodgerblue", linewidth=1.5)
ax1.plot(muestras, datos["fase_c"], label="Fase C", color="green", linewidth=1.5)
ax1.set_title("Corrientes de Fase Crudas (Estator)", fontsize=14)
ax1.set_ylabel("Valor ADC", fontsize=12)
ax1.grid(True, linestyle=":", alpha=0.7)
ax1.legend(loc="upper right")

# Subplot 2: Encoder Crudo
ax2.plot(muestras, datos["encoder"], label="Encoder Raw", color="black", linewidth=1.5)
ax2.set_title("Posición Angular Cruda (Encoder)", fontsize=14)
ax2.set_ylabel("Ticks (0-4095)", fontsize=12)
ax2.grid(True, linestyle=":", alpha=0.7)
ax2.legend(loc="upper right")

# Subplot 3: Transformada de Park (Id, Iq)
ax3.set_ylim(-4000, 4000) # Límite para evitar la "basura" de la RAM
ax3.plot(muestras, datos["id"], label="Id (Flujo Magnético)", color="purple", linewidth=1.5)
ax3.plot(muestras, datos["iq"], label="Iq (Torque)", color="orange", linewidth=1.5)
ax3.plot(muestras, datos["iq_ref"], label="Iq Ref (PI Target)", color="black", linewidth=2)
ax3.set_title("Corrientes en Ejes Rotatorios (Rotor) - Transformada de Park", fontsize=14)
ax3.set_ylabel("Magnitud (Ticks)", fontsize=12)
ax3.grid(True, linestyle=":", alpha=0.7)
ax3.legend(loc="upper right")

# ==========================================
# 4. NUEVO SUBPLOT: VELOCIDAD (RPM)
# ==========================================
# Convertimos los "delta ticks" calculados por el micro a RPM reales
# (Si multiplicaste por 293 dentro del ensamblador, borra la multiplicación aquí)
velocidad_rpm = datos["velocidad"]

ax4.set_ylim(-3000, 3000)
ax4.plot(muestras, velocidad_rpm, label="Velocidad", color="teal", linewidth=1.5)
ax4.plot(muestras, datos["vel_ref"], label="Vel_Ref", color="red", linewidth=1.5)
ax4.set_title("Velocidad del Motor", fontsize=14)
ax4.set_xlabel("Número de Muestra", fontsize=12) # Movido al último subplot
ax4.set_ylabel("Velocidad (RPM)", fontsize=12)
ax4.grid(True, linestyle=":", alpha=0.7)
ax4.legend(loc="upper right")

# Ajustar y mostrar
plt.tight_layout()
plt.show()
