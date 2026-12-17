"""Offline simplified no-drag ballistic calculator; not used by the hitscan demo."""
import math


class AdvancedBallistics:
    def __init__(self, gravity=9.81):
        if not math.isfinite(gravity) or gravity <= 0:
            raise ValueError("Gravity must be positive and finite")
        self.gravity = gravity

    def calculate_trajectory(self, muzzle_velocity, zero_range, wind_speed_mps, distance_m, angle_deg):
        values = [muzzle_velocity, zero_range, wind_speed_mps, distance_m, angle_deg]
        if not all(math.isfinite(value) for value in values):
            raise ValueError("All inputs must be finite")
        if muzzle_velocity <= 0 or zero_range < 0 or distance_m < 0 or abs(angle_deg) >= 89:
            raise ValueError("Invalid velocity, distance, zero range, or angle")
        horizontal_velocity = muzzle_velocity * math.cos(math.radians(angle_deg))
        time_of_flight = distance_m / horizontal_velocity
        drop = 0.5 * self.gravity * time_of_flight ** 2
        # Approximate bore elevation that intersects the sight line at zero_range.
        zero_correction = 0.5 * self.gravity * zero_range * distance_m / horizontal_velocity ** 2
        return {"distance": distance_m, "drop_m": round(drop - zero_correction, 2),
                "wind_drift_m": round(wind_speed_mps * time_of_flight, 2),
                "flight_time_s": round(time_of_flight, 3)}
