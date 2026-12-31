import { useEffect, useRef, useState } from 'react';
import {
  Download,
  RotateCcw,
  X,
  ZoomIn,
  ZoomOut,
} from 'lucide-react';
import { LIMITS, UI_TEXT } from '../constants.js';

function getFocusableElements(container) {
  if (!container) return [];
  return Array.from(
    container.querySelectorAll(
      'button:not([disabled]), [href], input:not([disabled]), textarea:not([disabled]), iframe, [tabindex]:not([tabindex="-1"])'
    )
  );
}

export function DocumentViewerModal({ documentState, onClose, onDownload }) {
  const [zoom, setZoom] = useState(LIMITS.DEFAULT_IMAGE_ZOOM);
  const panelRef = useRef(null);
  const closeBtnRef = useRef(null);
  const onCloseRef = useRef(onClose);
  const isOpen = Boolean(documentState);

  useEffect(() => {
    onCloseRef.current = onClose;
  }, [onClose]);

  useEffect(() => {
    setZoom(LIMITS.DEFAULT_IMAGE_ZOOM);
  }, [documentState?.objectUrl]);

  useEffect(() => {
    if (!isOpen) return undefined;
    const previousFocus = document.activeElement;
    closeBtnRef.current?.focus();

    return () => {
      if (previousFocus instanceof HTMLElement) {
        previousFocus.focus();
      }
    };
  }, [isOpen]);

  useEffect(() => {
    if (!isOpen) return undefined;

    const handleKeyDown = (event) => {
      if (event.key === 'Escape') {
        event.preventDefault();
        onCloseRef.current();
        return;
      }
      if (event.key === 'Tab') {
        const focusable = getFocusableElements(panelRef.current);
        if (focusable.length === 0) return;
        const first = focusable[0];
        const last = focusable[focusable.length - 1];
        if (event.shiftKey && document.activeElement === first) {
          event.preventDefault();
          last.focus();
        } else if (!event.shiftKey && document.activeElement === last) {
          event.preventDefault();
          first.focus();
        }
      }
    };

    window.addEventListener('keydown', handleKeyDown);
    return () => window.removeEventListener('keydown', handleKeyDown);
  }, [isOpen]);

  if (!documentState) return null;

  const isPdf =
    documentState.contentType?.toLowerCase().includes('pdf') ||
    documentState.fileName?.toLowerCase().endsWith('.pdf');
  const isImage = documentState.contentType?.toLowerCase().startsWith('image/');

  const zoomPercent = Math.round(zoom * 100);

  return (
    <div
      className="modal-backdrop"
      role="presentation"
      onClick={(event) => {
        if (event.target === event.currentTarget) onClose();
      }}
    >
      <div
        ref={panelRef}
        className="modal-panel modal-panel-viewer"
        role="dialog"
        aria-modal="true"
        aria-labelledby="viewer-modal-title"
      >
        <div className="modal-header">
          <h2 id="viewer-modal-title" className="modal-title">
            {documentState.fileName || UI_TEXT.ORIGINAL_DOCUMENT}
          </h2>
          <button
            ref={closeBtnRef}
            type="button"
            className="btn btn-secondary btn-icon"
            onClick={onClose}
            aria-label={UI_TEXT.CLOSE}
          >
            <X size={18} strokeWidth={1.75} aria-hidden="true" />
          </button>
        </div>

        <div className="viewer-toolbar">
          {isImage ? (
            <div className="viewer-zoom-controls">
              <button
                type="button"
                className="btn btn-secondary btn-icon"
                onClick={() =>
                  setZoom((prev) =>
                    Math.max(LIMITS.IMAGE_ZOOM_MIN, Number((prev - LIMITS.IMAGE_ZOOM_STEP).toFixed(2)))
                  )
                }
                disabled={zoom <= LIMITS.IMAGE_ZOOM_MIN}
                aria-label={UI_TEXT.VIEWER_ZOOM_OUT}
              >
                <ZoomOut size={16} strokeWidth={1.75} aria-hidden="true" />
              </button>
              <span className="pill pill-muted tabular">{zoomPercent}%</span>
              <button
                type="button"
                className="btn btn-secondary btn-icon"
                onClick={() =>
                  setZoom((prev) =>
                    Math.min(LIMITS.IMAGE_ZOOM_MAX, Number((prev + LIMITS.IMAGE_ZOOM_STEP).toFixed(2)))
                  )
                }
                disabled={zoom >= LIMITS.IMAGE_ZOOM_MAX}
                aria-label={UI_TEXT.VIEWER_ZOOM_IN}
              >
                <ZoomIn size={16} strokeWidth={1.75} aria-hidden="true" />
              </button>
              <button
                type="button"
                className="btn btn-secondary btn-icon"
                onClick={() => setZoom(LIMITS.DEFAULT_IMAGE_ZOOM)}
                aria-label={UI_TEXT.VIEWER_ZOOM_RESET}
              >
                <RotateCcw size={16} strokeWidth={1.75} aria-hidden="true" />
              </button>
            </div>
          ) : (
            <span className="pill pill-brand">{UI_TEXT.ORIGINAL_DOCUMENT}</span>
          )}

          <button
            type="button"
            className="btn btn-primary"
            onClick={() =>
              onDownload({
                grantId: documentState.grantId,
                reportId: documentState.reportId,
                fileName: documentState.fileName,
              })
            }
          >
            <Download size={16} strokeWidth={1.75} aria-hidden="true" />
            <span>{UI_TEXT.DOWNLOAD}</span>
          </button>
        </div>

        <div className="viewer-stage">
          {isPdf ? (
            <iframe
              className="viewer-iframe"
              title={documentState.fileName || UI_TEXT.ORIGINAL_DOCUMENT}
              src={documentState.objectUrl}
            />
          ) : isImage ? (
            <div
              className="viewer-image-wrap"
              style={{ transform: `scale(${zoom})` }}
            >
              <img
                className="viewer-image"
                src={documentState.objectUrl}
                alt={documentState.fileName || UI_TEXT.ORIGINAL_DOCUMENT}
              />
            </div>
          ) : (
            <iframe
              className="viewer-iframe"
              title={documentState.fileName || UI_TEXT.ORIGINAL_DOCUMENT}
              src={documentState.objectUrl}
            />
          )}
        </div>
      </div>
    </div>
  );
}
