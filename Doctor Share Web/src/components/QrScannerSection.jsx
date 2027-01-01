import { useCallback, useEffect, useRef, useState } from 'react';
import jsQR from 'jsqr';
import { AlertCircle, CameraOff, Loader2, QrCode } from 'lucide-react';
import { UI_TEXT } from '../constants.js';

function stopMediaStream(stream) {
  if (!stream) return;
  stream.getTracks().forEach((track) => {
    try {
      track.stop();
    } catch {
      // Ignore already-stopped track errors.
    }
  });
}

function createBarcodeDetector() {
  if (typeof window === 'undefined' || typeof window.BarcodeDetector !== 'function') {
    return null;
  }
  try {
    return new window.BarcodeDetector({ formats: ['qr_code'] });
  } catch {
    return null;
  }
}

export function QrScannerSection({ isModalOpen, disabled = false, onScan }) {
  const [status, setStatus] = useState('idle');
  const [errorMessage, setErrorMessage] = useState('');

  const videoRef = useRef(null);
  const canvasRef = useRef(null);
  const streamRef = useRef(null);
  const rafRef = useRef(null);
  const detectorRef = useRef(null);
  const activeRef = useRef(false);
  const handledRef = useRef(false);
  const onScanRef = useRef(onScan);

  useEffect(() => {
    onScanRef.current = onScan;
  }, [onScan]);

  const stopCamera = useCallback(() => {
    activeRef.current = false;
    if (rafRef.current !== null) {
      window.cancelAnimationFrame(rafRef.current);
      rafRef.current = null;
    }
    if (streamRef.current) {
      stopMediaStream(streamRef.current);
      streamRef.current = null;
    }
    if (videoRef.current) {
      videoRef.current.srcObject = null;
    }
    setStatus('idle');
  }, []);

  useEffect(() => {
    if (!isModalOpen) {
      stopCamera();
      setErrorMessage('');
    }
  }, [isModalOpen, stopCamera]);

  useEffect(() => {
    return () => {
      activeRef.current = false;
      if (rafRef.current !== null) {
        window.cancelAnimationFrame(rafRef.current);
        rafRef.current = null;
      }
      if (streamRef.current) {
        stopMediaStream(streamRef.current);
        streamRef.current = null;
      }
    };
  }, []);

  const decodeVideoFrame = useCallback(async (videoEl) => {
    if (!videoEl || videoEl.readyState < HTMLMediaElement.HAVE_ENOUGH_DATA) {
      return '';
    }

    if (detectorRef.current) {
      try {
        const codes = await detectorRef.current.detect(videoEl);
        const match = codes.find((item) => typeof item?.rawValue === 'string' && item.rawValue.trim());
        if (match) return match.rawValue.trim();
        return '';
      } catch {
        detectorRef.current = null;
      }
    }

    const width = videoEl.videoWidth;
    const height = videoEl.videoHeight;
    if (!width || !height) return '';

    if (!canvasRef.current) {
      canvasRef.current = document.createElement('canvas');
    }
    const canvas = canvasRef.current;
    if (canvas.width !== width || canvas.height !== height) {
      canvas.width = width;
      canvas.height = height;
    }
    const ctx = canvas.getContext('2d', { willReadFrequently: true });
    if (!ctx) return '';

    ctx.drawImage(videoEl, 0, 0, width, height);
    const imageData = ctx.getImageData(0, 0, width, height);
    const result = jsQR(imageData.data, width, height, {
      inversionAttempts: 'attemptBoth',
    });
    return typeof result?.data === 'string' ? result.data.trim() : '';
  }, []);

  const startScanLoop = useCallback(() => {
    const tick = async () => {
      if (!activeRef.current || handledRef.current) return;
      const decoded = await decodeVideoFrame(videoRef.current);
      if (!activeRef.current || handledRef.current) return;

      if (decoded) {
        handledRef.current = true;
        stopCamera();
        const accepted = onScanRef.current(decoded);
        if (accepted === false) {
          setErrorMessage(UI_TEXT.QR_INVALID);
        }
        return;
      }

      rafRef.current = window.requestAnimationFrame(tick);
    };

    rafRef.current = window.requestAnimationFrame(tick);
  }, [decodeVideoFrame, stopCamera]);

  const handleStartCamera = async () => {
    if (disabled) return;
    setErrorMessage('');
    handledRef.current = false;

    if (!navigator.mediaDevices?.getUserMedia) {
      setErrorMessage(UI_TEXT.CAMERA_UNAVAILABLE);
      return;
    }

    activeRef.current = true;
    setStatus('starting');

    let stream = null;
    try {
      stream = await navigator.mediaDevices.getUserMedia({
        video: { facingMode: { ideal: 'environment' } },
        audio: false,
      });
    } catch (err) {
      activeRef.current = false;
      setStatus('idle');
      const isDenied =
        err?.name === 'NotAllowedError' || err?.name === 'PermissionDeniedError';
      setErrorMessage(isDenied ? UI_TEXT.CAMERA_DENIED : UI_TEXT.CAMERA_UNAVAILABLE);
      return;
    }

    if (!activeRef.current) {
      stopMediaStream(stream);
      return;
    }

    streamRef.current = stream;
    detectorRef.current = createBarcodeDetector();
    setStatus('scanning');
  };

  useEffect(() => {
    if (status !== 'scanning' || !streamRef.current || !videoRef.current) {
      return undefined;
    }

    let cancelled = false;
    const videoEl = videoRef.current;
    videoEl.srcObject = streamRef.current;

    videoEl
      .play()
      .then(() => {
        if (!cancelled && activeRef.current) {
          startScanLoop();
        }
      })
      .catch(() => {
        if (!cancelled) {
          stopCamera();
          setErrorMessage(UI_TEXT.CAMERA_UNAVAILABLE);
        }
      });

    return () => {
      cancelled = true;
    };
  }, [status, startScanLoop, stopCamera]);

  const isActive = status === 'starting' || status === 'scanning';

  return (
    <div className="qr-section">
      {errorMessage && (
        <div className="alert-banner alert-danger" role="alert">
          <AlertCircle size={18} strokeWidth={1.75} aria-hidden="true" />
          <span>{errorMessage}</span>
        </div>
      )}

      {isActive ? (
        <div className="qr-camera-block">
          <div className="qr-viewport">
            <video
              ref={videoRef}
              className="qr-video"
              playsInline
              muted
              autoPlay
              aria-label="QR code camera viewfinder"
            />
            <div className="qr-reticle" aria-hidden="true">
              <span className="qr-corner qr-corner-tl" />
              <span className="qr-corner qr-corner-tr" />
              <span className="qr-corner qr-corner-bl" />
              <span className="qr-corner qr-corner-br" />
            </div>
            {status === 'starting' && (
              <div className="qr-loading" aria-hidden="true">
                <Loader2 size={24} strokeWidth={2} className="spinner" />
              </div>
            )}
          </div>
          <button
            type="button"
            className="btn btn-secondary qr-stop-btn"
            onClick={stopCamera}
          >
            <CameraOff size={16} strokeWidth={1.75} aria-hidden="true" />
            <span>{UI_TEXT.STOP_CAMERA_BUTTON}</span>
          </button>
        </div>
      ) : (
        <button
          type="button"
          className="btn btn-soft qr-trigger-btn"
          onClick={handleStartCamera}
          disabled={disabled}
        >
          <QrCode size={18} strokeWidth={1.75} aria-hidden="true" />
          <span>{UI_TEXT.SCAN_QR_BUTTON}</span>
        </button>
      )}
    </div>
  );
}
