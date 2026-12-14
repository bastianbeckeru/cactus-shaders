"""Generate shaders/textures/water_noise.png: a tileable 256x256 water ripple texture.

R and G store the x and y slope of a band-limited random height field (0.5 = flat), so the
shader reads a smooth surface gradient with one texture lookup. Run: python3 tools/gen_water_noise.py
"""
import pathlib
import numpy as np
from PIL import Image

N = 256
rng = np.random.default_rng(7)

# Random phases with a spectrum that keeps wavelengths between ~10 and ~64 pixels.
k = np.fft.fftfreq(N) * N
kx, ky = np.meshgrid(k, k)
kr = np.hypot(kx, ky)
band = np.exp(-((np.log(np.maximum(kr, 1e-6)) - np.log(9.0)) ** 2) / (2 * 0.45 ** 2))
band[kr < 3] = 0.0
spectrum = band * np.exp(2j * np.pi * rng.random((N, N)))
height = np.real(np.fft.ifft2(spectrum))

# Slope of the height field, computed in frequency space so it tiles exactly.
H = np.fft.fft2(height)
gx = np.real(np.fft.ifft2(H * 2j * np.pi * kx / N))
gy = np.real(np.fft.ifft2(H * 2j * np.pi * ky / N))
scale = 0.5 / np.percentile(np.abs(np.concatenate([gx.ravel(), gy.ravel()])), 99.5)

rgb = np.zeros((N, N, 3), np.uint8)
rgb[..., 0] = np.clip((gx * scale + 0.5) * 255 + 0.5, 0, 255)
rgb[..., 1] = np.clip((gy * scale + 0.5) * 255 + 0.5, 0, 255)
rgb[..., 2] = 128
out = pathlib.Path(__file__).resolve().parent.parent / "shaders/textures/water_noise.png"
Image.fromarray(rgb, "RGB").save(out)
print("wrote", out)
