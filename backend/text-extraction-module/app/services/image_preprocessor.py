from __future__ import annotations

import io
from dataclasses import dataclass, field

from PIL import Image, ImageFilter, ImageOps, ImageStat

# Register HEIC/HEIF opener (iPhone photos & Live Photos) if pillow-heif is installed
try:
    import pillow_heif

    pillow_heif.register_heif_opener()
    HEIF_SUPPORTED = True
except ImportError:
    HEIF_SUPPORTED = False


SUPPORTED_IMAGE_EXTENSIONS = {
    ".jpg",
    ".jpeg",
    ".png",
    ".webp",
    ".bmp",
    ".tif",
    ".tiff",
    ".gif",
    ".heic",
    ".heif",
}


@dataclass
class ImageClarityMetrics:
    global_sharpness: float
    blurry_tile_count: int
    evaluated_tile_count: int
    has_blurry_regions: bool
    mean_brightness: float = 128.0
    min_tile_brightness: float = 128.0
    max_tile_brightness: float = 128.0
    shadow_tile_count: int = 0
    dark_pixel_ratio: float = 0.0
    has_shadow_or_uneven_lighting: bool = False
    is_too_dark: bool = False
    is_overexposed: bool = False
    warnings: list[str] = field(default_factory=list)


@dataclass
class NormalizedImage:
    png_bytes: bytes
    width: int
    height: int
    original_format: str
    was_upscaled: bool = False
    clarity: ImageClarityMetrics = field(
        default_factory=lambda: ImageClarityMetrics(
            global_sharpness=0.0,
            blurry_tile_count=0,
            evaluated_tile_count=0,
            has_blurry_regions=False,
        )
    )


def _laplacian_variance(gray_img: Image.Image) -> float:
    """Computes edge sharpness variance using OpenCV Laplacian if available,
    falling back to Pillow's built-in 3x3 Laplacian kernel so it always works.
    """
    try:
        import cv2
        import numpy as np

        arr = np.array(gray_img, dtype=np.uint8)
        return float(cv2.Laplacian(arr, cv2.CV_64F).var())
    except ImportError:
        lap_kernel = ImageFilter.Kernel(
            size=(3, 3),
            kernel=(0, 1, 0, 1, -4, 1, 0, 1, 0),
            scale=1,
            offset=128,
        )
        edges = gray_img.filter(lap_kernel)
        return float(ImageStat.Stat(edges).var[0])


def analyze_image_clarity(
    rgb_img: Image.Image,
    min_global_sharpness: float = 45.0,
    min_tile_sharpness: float = 28.0,
) -> ImageClarityMetrics:
    """Evaluates global sharpness, 3x3 regional blur, heavy shadows, uneven lighting,
    and dark occlusion so PaddleOCR cannot silently skip shadowed text regions.
    """
    gray = rgb_img.convert("L")
    w, h = gray.size
    if max(w, h) > 1200:
        scale = 1200.0 / max(w, h)
        gray = gray.resize((max(1, int(w * scale)), max(1, int(h * scale))), Image.Resampling.BILINEAR)
        w, h = gray.size

    global_sharp = round(_laplacian_variance(gray), 2)
    mean_brightness = round(float(ImageStat.Stat(gray).mean[0]), 2)
    is_too_dark = mean_brightness < 85.0
    is_overexposed = mean_brightness > 246.0

    # Compute fraction of dark pixels (< 45 luminance) in the image.
    # Clean paper reports have ~3-8% dark ink; shadows push this above 12%.
    hist = gray.histogram()
    total_px = max(1, sum(hist))
    dark_px = sum(hist[:45])
    dark_pixel_ratio = round(dark_px / total_px, 4)

    # 3x3 regional grid check for BOTH localized blur AND localized shadow/darkness
    blurry_tiles = 0
    evaluated_tiles = 0
    tile_means: list[float] = []
    shadow_locations: list[str] = []
    row_names = ("top", "middle", "bottom")
    col_names = ("left", "center", "right")

    tile_w = max(1, w // 3)
    tile_h = max(1, h // 3)
    for row in range(3):
        for col in range(3):
            x0, y0 = col * tile_w, row * tile_h
            x1 = w if col == 2 else (col + 1) * tile_w
            y1 = h if row == 2 else (row + 1) * tile_h
            tile = gray.crop((x0, y0, x1, y1))
            stat = ImageStat.Stat(tile)
            t_mean = float(stat.mean[0])
            t_std = float(stat.stddev[0])
            tile_means.append(t_mean)

            # Regional shadow check (catches dark corners/edges that hide text)
            if t_mean < 68.0:
                shadow_locations.append(f"{row_names[row]}-{col_names[col]}")

            # Regional blur check on content-bearing tiles
            if t_std >= 8.0:
                evaluated_tiles += 1
                if _laplacian_variance(tile) < min_tile_sharpness:
                    blurry_tiles += 1

    min_tile_b = round(min(tile_means), 2) if tile_means else mean_brightness
    max_tile_b = round(max(tile_means), 2) if tile_means else mean_brightness
    brightness_drop = round(max_tile_b - min_tile_b, 2)
    brightness_ratio = (min_tile_b / max_tile_b) if max_tile_b > 1.0 else 1.0

    # Relative shadow check: any tile significantly darker than the brightest paper region
    relative_shadow_tiles = sum(
        1 for m in tile_means if max_tile_b > 95.0 and m < (max_tile_b * 0.62) and (max_tile_b - m) >= 45.0
    )
    shadow_tile_count = max(len(shadow_locations), relative_shadow_tiles)

    warnings: list[str] = []
    has_blurry_regions = False
    has_shadow_or_uneven = False

    if global_sharp < min_global_sharpness:
        has_blurry_regions = True
        warnings.append(
            f"Image appears blurry or out of focus (sharpness={global_sharp} < {min_global_sharpness})."
        )
    elif blurry_tiles >= 2 or (evaluated_tiles > 0 and (blurry_tiles / evaluated_tiles) >= 0.34):
        has_blurry_regions = True
        warnings.append(
            f"Localized blur detected in {blurry_tiles} of {evaluated_tiles} content regions."
        )

    if shadow_tile_count >= 1 or dark_pixel_ratio >= 0.12 or (brightness_drop >= 55.0 and brightness_ratio < 0.65):
        has_shadow_or_uneven = True
        loc_note = f" ({', '.join(shadow_locations[:3])})" if shadow_locations else ""
        warnings.append(
            f"Shadow or uneven lighting detected{loc_note} "
            f"(darkest region={min_tile_b}, brightest={max_tile_b}, dark area={int(dark_pixel_ratio * 100)}%). "
            "Text in shadowed areas may be silently missed by OCR."
        )

    if is_too_dark:
        warnings.append(f"Overall image lighting is too dim (brightness={mean_brightness}) — retake in bright, even light.")
    if is_overexposed:
        warnings.append("Image appears washed out or blank (extreme brightness/glare).")

    return ImageClarityMetrics(
        global_sharpness=global_sharp,
        blurry_tile_count=blurry_tiles,
        evaluated_tile_count=evaluated_tiles,
        has_blurry_regions=has_blurry_regions,
        mean_brightness=mean_brightness,
        min_tile_brightness=min_tile_b,
        max_tile_brightness=max_tile_b,
        shadow_tile_count=shadow_tile_count,
        dark_pixel_ratio=dark_pixel_ratio,
        has_shadow_or_uneven_lighting=has_shadow_or_uneven,
        is_too_dark=is_too_dark,
        is_overexposed=is_overexposed,
        warnings=warnings,
    )


def normalize_photo_for_ocr(
    image_bytes: bytes,
    min_width_px: int = 1200,
    min_global_sharpness: float = 45.0,
    min_tile_sharpness: float = 28.0,
) -> NormalizedImage:
    """Loads any major photo format (JPG, PNG, WEBP, HEIC/HEIF, BMP, TIFF, GIF),
    fixes EXIF camera orientation, evaluates clarity/blur/shadows, converts to RGB,
    and gently upscales small images so PaddleOCR does not drop small lab text.
    """
    with Image.open(io.BytesIO(image_bytes)) as img:
        orig_fmt = (img.format or "UNKNOWN").upper()
        try:
            img.seek(0)
        except Exception:
            pass

        img = ImageOps.exif_transpose(img)

        if img.mode in ("RGBA", "LA") or (img.mode == "P" and "transparency" in img.info):
            bg = Image.new("RGB", img.size, (255, 255, 255))
            rgba = img.convert("RGBA")
            bg.paste(rgba, mask=rgba.split()[-1])
            img = bg
        else:
            img = img.convert("RGB")

        clarity = analyze_image_clarity(
            img,
            min_global_sharpness=min_global_sharpness,
            min_tile_sharpness=min_tile_sharpness,
        )

        w, h = img.size
        was_upscaled = False
        if w > 0 and w < min_width_px:
            scale = min(2.5, min_width_px / float(w))
            new_size = (int(w * scale), int(h * scale))
            img = img.resize(new_size, Image.Resampling.LANCZOS)
            w, h = img.size
            was_upscaled = True

        buf = io.BytesIO()
        img.save(buf, format="PNG")
        return NormalizedImage(
            png_bytes=buf.getvalue(),
            width=w,
            height=h,
            original_format=orig_fmt,
            was_upscaled=was_upscaled,
            clarity=clarity,
        )
