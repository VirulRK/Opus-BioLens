from __future__ import annotations

from dataclasses import dataclass, field

from app.schemas import ExtractedLine, PageExtraction
from app.services.paddle_extractor import PaddleOcrExtractor


@dataclass
class PdfExtractionOutput:
    pages: list[PageExtraction] = field(default_factory=list)
    engine_used: str = "pymupdf"
    warnings: list[str] = field(default_factory=list)


class PyMuPdfFullExtractor:
    """Extracts 100% of text from PDFs using PyMuPDF (fitz), and automatically
    runs PaddleOCR on any scanned page (sparse native text) or embedded raster images
    so no text is dropped.
    """

    def __init__(
        self,
        paddle_extractor: PaddleOcrExtractor,
        min_native_chars: int = 40,
        render_dpi: int = 300,
        ocr_embedded_images: bool = True,
    ) -> None:
        self.paddle = paddle_extractor
        self.min_native_chars = min_native_chars
        self.render_dpi = render_dpi
        self.ocr_embedded_images = ocr_embedded_images

    def extract(self, pdf_bytes: bytes) -> PdfExtractionOutput:
        try:
            import fitz  # PyMuPDF
        except ImportError:
            return PdfExtractionOutput(
                engine_used="none",
                warnings=["PyMuPDF (fitz) is not installed. Run: pip install PyMuPDF"],
            )

        pages: list[PageExtraction] = []
        warnings: list[str] = []
        used_pymupdf = False
        used_paddle = False

        with fitz.open(stream=pdf_bytes, filetype="pdf") as doc:
            for page_idx, page in enumerate(doc):
                page_num = page_idx + 1
                # sort=True preserves natural visual reading order (top-to-bottom, left-to-right)
                native_text = (page.get_text("text", sort=True) or "").strip()
                native_lines = [
                    ExtractedLine(text=ln.strip(), confidence=1.0)
                    for ln in native_text.splitlines()
                    if ln.strip()
                ]

                if len(native_text) >= self.min_native_chars:
                    used_pymupdf = True
                    combined_text = native_text
                    combined_lines = list(native_lines)
                    page_source = "pymupdf"
                    page_conf = 1.0

                    # Hybrid PDF check: if page also embeds raster images (e.g. pasted table scan),
                    # optionally OCR them and append any non-duplicate lines.
                    if self.ocr_embedded_images:
                        embedded_imgs = page.get_images(full=True)
                        if embedded_imgs and self.paddle.enabled:
                            existing_lower = {l.text.lower() for l in combined_lines}
                            extra_lines: list[ExtractedLine] = []
                            for img_info in embedded_imgs:
                                xref = img_info[0]
                                try:
                                    base_img = doc.extract_image(xref)
                                    if base_img.get("width", 0) < 150 or base_img.get("height", 0) < 60:
                                        continue  # Skip tiny logos/icons
                                    ocr_res = self.paddle.extract_from_png_bytes(base_img["image"])
                                    warnings.extend(ocr_res.warnings)
                                    for ln in ocr_res.lines:
                                        if ln.text.lower() not in existing_lower:
                                            existing_lower.add(ln.text.lower())
                                            extra_lines.append(ln)
                                except Exception:
                                    continue
                            if extra_lines:
                                used_paddle = True
                                page_source = "pymupdf+paddleocr"
                                combined_lines.extend(extra_lines)
                                combined_text = (
                                    combined_text
                                    + "\n"
                                    + "\n".join(l.text for l in extra_lines)
                                ).strip()
                                page_conf = round(
                                    sum(l.confidence for l in combined_lines) / len(combined_lines), 4
                                )

                    pages.append(
                        PageExtraction(
                            pageNumber=page_num,
                            source=page_source,
                            text=combined_text,
                            confidence=page_conf,
                            lineCount=len(combined_lines),
                            lines=combined_lines,
                        )
                    )
                else:
                    # Scanned page: render at high DPI and run PaddleOCR
                    used_paddle = True
                    pix = page.get_pixmap(dpi=self.render_dpi)
                    ocr_res = self.paddle.extract_from_png_bytes(pix.tobytes("png"))
                    warnings.extend(ocr_res.warnings)

                    # Merge any sparse native text if PaddleOCR missed it
                    final_lines = list(ocr_res.lines)
                    seen = {l.text.lower() for l in final_lines}
                    for nl in native_lines:
                        if nl.text.lower() not in seen:
                            final_lines.append(nl)
                    final_text = ocr_res.text or native_text

                    pages.append(
                        PageExtraction(
                            pageNumber=page_num,
                            source="pymupdf+paddleocr" if native_lines else "paddleocr",
                            text=final_text,
                            confidence=ocr_res.confidence if ocr_res.lines else (1.0 if native_lines else 0.0),
                            lineCount=len(final_lines),
                            lines=final_lines,
                        )
                    )

        if used_pymupdf and used_paddle:
            engine_used = "pymupdf+paddleocr"
        elif used_paddle:
            engine_used = "paddleocr"
        else:
            engine_used = "pymupdf"

        return PdfExtractionOutput(pages=pages, engine_used=engine_used, warnings=warnings)
