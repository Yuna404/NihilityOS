#!/usr/bin/env python3
"""Draws the black hole of the boot screen: render.py OUTPUT_FOLDER (needs numpy and pillow).

Only used to change the drawing. The result is kept in frames/, so computers do not compute it.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

WIDTH, HEIGHT, FINE = 800, 480, 2
FRAMES = 60  # one loop, 25 per second
INNER, OUTER = 2.7, 9.5  # the disk, in sizes of the black hole
CAMERA, TILT, ROLL = 34.0, np.radians(9), np.radians(-16)
VIEW = 0.51

# From the hot inside to the cold outside, the colors of the logo.
COLORS = np.array([[255, 244, 246], [255, 120, 140], [255, 46, 84], [160, 43, 224], [84, 30, 190]]) / 255
STOPS = [0.0, 0.16, 0.36, 0.68, 1.0]


def trace():
    """Follows the light back from every pixel, and notes where it crosses the disk."""
    w, h = WIDTH * FINE, HEIGHT * FINE
    x = (np.arange(w) - w / 2 + 0.5) / w * VIEW * 1.25
    y = -(np.arange(h) - h / 2 + 0.5) / w * VIEW * 1.25
    x, y = np.meshgrid(x, y)
    x, y = x * np.cos(ROLL) + y * np.sin(ROLL), -x * np.sin(ROLL) + y * np.cos(ROLL)
    forward = np.array([-np.cos(TILT), 0, -np.sin(TILT)])
    up = np.array([-np.sin(TILT), 0, np.cos(TILT)])
    side = np.array([0, 1, 0])
    ray = forward + x.reshape(-1, 1) * side + y.reshape(-1, 1) * up
    ray /= np.linalg.norm(ray, axis=1, keepdims=True)
    pos = np.tile(-forward * CAMERA, (len(ray), 1))
    spin = (np.cross(pos, ray) ** 2).sum(1)
    alive = np.arange(len(ray))
    hits = []
    for _ in range(900):
        r = np.sqrt((pos**2).sum(1))
        keep = (r > 1.02) & ~((r > CAMERA * 1.05))
        pos, ray, spin, alive, r = pos[keep], ray[keep], spin[keep], alive[keep], r[keep]
        if not len(alive):
            break
        step = np.clip(r * 0.045, 0.02, 1.2)[:, None]
        pull = lambda p: -1.5 * spin[:, None] * p / ((p**2).sum(1) ** 2.5)[:, None]
        half = ray + pull(pos) * step / 2
        new = pos + half * step
        ray = half + pull(new) * step / 2
        cross = np.flatnonzero(pos[:, 2] * new[:, 2] < 0)
        part = (pos[cross, 2] / (pos[cross, 2] - new[cross, 2]))[:, None]
        spot = pos[cross] + (new[cross] - pos[cross]) * part
        far = np.hypot(spot[:, 0], spot[:, 1])
        good = (far > INNER) & (far < OUTER)
        speed = ray[cross][good] / np.linalg.norm(ray[cross][good], axis=1, keepdims=True)
        angle = np.arctan2(spot[good, 1], spot[good, 0])
        # The side that comes towards us is brighter.
        towards = -(-np.sin(angle) * speed[:, 0] + np.cos(angle) * speed[:, 1])
        hits.append((alive[cross][good], far[good], angle, towards))
        pos = new
    return [np.concatenate(part) for part in zip(*hits)]


def blur(image, size):
    kernel = np.exp(-0.5 * (np.arange(-3 * size, 3 * size + 1) / size) ** 2)
    kernel /= kernel.sum()
    for axis in (0, 1):
        image = np.apply_along_axis(lambda line: np.convolve(line, kernel, "same"), axis, image)
    return image


def main(folder):
    pixel, far, angle, towards = trace()
    depth = (far - INNER) / (OUTER - INNER)
    color = np.stack([np.interp(depth, STOPS, COLORS[:, c]) for c in range(3)], 1)
    beta = 0.62 / np.sqrt(far)
    beam = (np.sqrt(1 - beta**2) / (1 - beta * towards)) ** 3
    edge = np.clip(depth / 0.05, 0, 1) * np.clip((1 - depth) / 0.55, 0, 1) ** 1.6
    light = beam * edge * (0.25 + 1.5 * np.exp(-3.2 * depth))

    # Gas lanes. Each one makes a whole number of turns, so the loop has no visible end.
    random = np.random.default_rng(7)
    lanes = []
    for _ in range(46):
        middle = random.uniform(0, 0.95)
        waves = int(random.integers(2, 9))
        turns = 1.6 * (INNER / (INNER + middle * (OUTER - INNER))) ** 1.5
        lanes.append((
            np.exp(-(((depth - middle) / random.uniform(0.025, 0.09)) ** 2)) * random.uniform(0.35, 0.8),
            waves * angle + random.uniform(-9, 9) * depth + random.uniform(0, 2 * np.pi),
            max(1, round(waves * turns)),
        ))

    folder.mkdir(parents=True, exist_ok=True)
    for frame in range(FRAMES):
        gas = sum(size * np.cos(wave - 2 * np.pi * turns * frame / FRAMES) for size, wave, turns in lanes)
        glow = (light * np.exp(0.75 * gas - 0.25))[:, None] * color
        image = np.stack([np.bincount(pixel, glow[:, c], WIDTH * HEIGHT * FINE**2) for c in range(3)], 1)
        image = image.reshape(HEIGHT, FINE, WIDTH, FINE, 3).mean((1, 3))
        small = image.reshape(HEIGHT // 4, 4, WIDTH // 4, 4, 3).mean((1, 3))
        halo = blur(small, 3) * 0.16 + blur(small, 11) * 0.22
        halo = np.stack([np.asarray(Image.fromarray(halo[..., c].astype("f")).resize((WIDTH, HEIGHT), 3)) for c in range(3)], 2)
        image = 1 - np.exp(-1.5 * (image + halo))
        # Nothing is left at the border, the picture melts into the black screen.
        across = np.hypot((np.arange(WIDTH) - WIDTH / 2) / (WIDTH / 2), ((np.arange(HEIGHT) - HEIGHT / 2) / (HEIGHT / 2))[:, None])
        image *= np.clip((1.0 - across) / 0.1, 0, 1)[..., None]
        noise = random.uniform(-0.5, 0.5, (HEIGHT, WIDTH, 1)) * (image.max(2, keepdims=True) > 0.002)
        picture = Image.fromarray(np.clip(image * 255 + noise + 0.5, 0, 255).astype("u1"))
        picture.save(folder / f"{frame}.webp", quality=88, method=6)


main(Path(sys.argv[1]))
