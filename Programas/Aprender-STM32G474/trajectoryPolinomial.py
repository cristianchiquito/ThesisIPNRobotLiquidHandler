import numpy as np
import matplotlib.pyplot as plt

# ==========================================
# 1. DEFINE YOUR CONSTRAINTS
# ==========================================
theta_i = 0.0          # Starting position (e.g., 0 ticks)
theta_f = 40960.0      # Final position (e.g., 10 turns = 40960 ticks)
t_s = 0.5              # Start time (seconds)
t_f = 2.5              # Final time (seconds)

# ==========================================
# 2. CALCULATE TRAJECTORY
# ==========================================
T = t_f - t_s          # Total duration of the movement
delta_theta = theta_f - theta_i

# Create an array of time values from 0 to 3 seconds
time = np.linspace(0, 3, 1000)

position = np.zeros_like(time)
velocity = np.zeros_like(time)
acceleration = np.zeros_like(time)

for i, t in enumerate(time):
    if t < t_s:
        # Before movement starts: stay at initial position
        position[i] = theta_i
        velocity[i] = 0.0
        acceleration[i] = 0.0
        
    elif t > t_f:
        # After movement ends: stay at final position
        position[i] = theta_f
        velocity[i] = 0.0
        acceleration[i] = 0.0
        
    else:
        # During movement: calculate cubic polynomial
        tau = t - t_s
        
        # Position: theta(t)
        position[i] = theta_i + (3 * delta_theta / T**2) * tau**2 - (2 * delta_theta / T**3) * tau**3
        
        # Velocity: v(t) = derivative of position
        velocity[i] = (6 * delta_theta / T**2) * tau - (6 * delta_theta / T**3) * tau**2
        
        # Acceleration: a(t) = derivative of velocity
        acceleration[i] = (6 * delta_theta / T**2) - (12 * delta_theta / T**3) * tau

# ==========================================
# 3. GRAPH THE RESULTS
# ==========================================
fig, (ax1, ax2, ax3) = plt.subplots(3, 1, figsize=(10, 10), sharex=True)

# Position Plot
ax1.plot(time, position, 'b', linewidth=2)
ax1.set_ylabel('Position (Ticks)', fontsize=12)
ax1.set_title('Cubic Trajectory Generation', fontsize=14)
ax1.grid(True, linestyle=":", alpha=0.7)

# Velocity Plot
ax2.plot(time, velocity, 'g', linewidth=2)
ax2.set_ylabel('Velocity (Ticks/sec)', fontsize=12)
ax2.grid(True, linestyle=":", alpha=0.7)

# Acceleration Plot
ax3.plot(time, acceleration, 'r', linewidth=2)
ax3.set_xlabel('Time (Seconds)', fontsize=12)
ax3.set_ylabel('Acceleration (Ticks/sec²)', fontsize=12)
ax3.grid(True, linestyle=":", alpha=0.7)

plt.tight_layout()
plt.show()
