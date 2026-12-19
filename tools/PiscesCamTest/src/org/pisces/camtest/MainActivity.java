package org.pisces.camtest;

import android.app.Activity;
import android.app.Notification;
import android.app.NotificationManager;
import android.content.Context;
import android.graphics.ImageFormat;
import android.graphics.SurfaceTexture;
import android.hardware.camera2.CameraCaptureSession;
import android.hardware.camera2.CameraCharacteristics;
import android.hardware.camera2.CameraDevice;
import android.hardware.camera2.CameraManager;
import android.hardware.camera2.CaptureRequest;
import android.hardware.camera2.params.StreamConfigurationMap;
import android.media.AudioDeviceInfo;
import android.media.AudioFormat;
import android.media.AudioManager;
import android.media.AudioTrack;
import android.media.MediaCodec;
import android.media.MediaCodecInfo;
import android.media.MediaFormat;
import android.media.Image;
import android.media.ImageReader;
import android.os.Bundle;
import android.os.Handler;
import android.os.HandlerThread;
import android.os.SystemClock;
import android.util.Log;
import android.view.Surface;

import java.util.Arrays;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.TimeUnit;

public class MainActivity extends Activity {
    private static final String TAG = "PiscesCamTest";

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        String mode = getIntent() != null ? getIntent().getStringExtra("mode") : null;
        if (mode == null) mode = "cam";
        Log.i(TAG, "start mode=" + mode);

        if ("audio".equals(mode)) {
            testSpeaker();
        } else if ("native".equals(mode)) {
            testVideo(getIntent().getIntExtra("id", 0));
        } else if ("avc".equals(mode)) {
            testAvc(getIntent().getIntExtra("id", 0));
        } else if ("led".equals(mode) || "notify".equals(mode)) {
            runNotifyTest();
        } else {
            int count = getIntent() != null ? getIntent().getIntExtra("count", 10) : 10;
            int gap = getIntent() != null ? getIntent().getIntExtra("gap", 150) : 150;
            boolean frames = getIntent() == null || getIntent().getBooleanExtra("frames", true);
            runCamTest(count, gap, frames);
        }
    }

    // Quiet 0.6 s tone, with a short fade and no changes to system volume.
    private void testSpeaker() {
        new Thread(() -> {
            AudioTrack track = null;
            try {
                final int rate = 48000;
                short[] pcm = new short[rate * 3 / 5];
                for (int i = 0; i < pcm.length; i++) {
                    double fade = Math.min(1.0, Math.min(i, pcm.length - i) / 960.0);
                    pcm[i] = (short)(320 * fade * Math.sin(i * 2 * Math.PI * 550 / rate));
                }
                track = new AudioTrack(AudioManager.STREAM_MUSIC, rate,
                        AudioFormat.CHANNEL_OUT_MONO, AudioFormat.ENCODING_PCM_16BIT,
                        pcm.length * 2, AudioTrack.MODE_STATIC);
                int written = track.write(pcm, 0, pcm.length);
                track.play();
                Thread.sleep(400);
                AudioDeviceInfo route = track.getRoutedDevice();
                Log.i(TAG, "AUDIO written=" + written + " speaker="
                        + (route != null && route.getType() == AudioDeviceInfo.TYPE_BUILTIN_SPEAKER)
                        + " head=" + track.getPlaybackHeadPosition());
                Thread.sleep(350);
            } catch (Exception ex) {
                Log.e(TAG, "AUDIO failed", ex);
            } finally {
                if (track != null) track.release();
                finish();
            }
        }).start();
    }

    private void testVideo(int id) {
        android.view.SurfaceView view = new android.view.SurfaceView(this);
        setContentView(view);
        new Thread(() -> {
            android.hardware.Camera camera = null;
            android.media.MediaRecorder recorder = null;
            java.io.File clip = null;
            try {
                Thread.sleep(3000);
                camera = android.hardware.Camera.open(id);
                android.hardware.Camera.Parameters p = camera.getParameters();
                p.setPreviewSize(1024, 576);
                p.set("video-size", "1920x1080");
                p.setRecordingHint(true);
                camera.setParameters(p);
                camera.setPreviewDisplay(view.getHolder());
                camera.startPreview();
                Thread.sleep(2000);
                camera.unlock();
                recorder = new android.media.MediaRecorder();
                recorder.setCamera(camera);
                recorder.setVideoSource(android.media.MediaRecorder.VideoSource.CAMERA);
                recorder.setOutputFormat(android.media.MediaRecorder.OutputFormat.MPEG_4);
                recorder.setVideoSize(1920, 1080);
                recorder.setVideoFrameRate(30);
                recorder.setVideoEncodingBitRate(14000000);
                recorder.setVideoEncoder(android.media.MediaRecorder.VideoEncoder.H264);
                clip = java.io.File.createTempFile("pisces", ".mp4", getCacheDir());
                recorder.setOutputFile(clip.getAbsolutePath());
                recorder.prepare();
                Log.i(TAG, "native prepared");
                recorder.start();
                Log.i(TAG, "native started");
                Thread.sleep(8000);
                recorder.stop();
                Log.i(TAG, "native stopped bytes=" + clip.length());
                android.media.MediaExtractor ex = new android.media.MediaExtractor();
                try {
                    ex.setDataSource(clip.getAbsolutePath());
                    ex.selectTrack(0);
                    int samples = 0;
                    while (ex.getSampleTime() >= 0) {
                        samples++;
                        if (!ex.advance()) break;
                    }
                    Log.i(TAG, "native samples=" + samples);
                } finally { ex.release(); }
            } catch (Exception e) {
                Log.e(TAG, "native failure", e);
            } finally {
                if (recorder != null) recorder.release();
                if (camera != null) camera.release();
                if (clip != null) clip.delete();
                finish();
            }
        }).start();
    }

    // Exercise the real camera-to-encoder path. Discard the encoded data in memory.
    private void testAvc(final int id) {
        new Thread(() -> {
            MediaCodec codec = null;
            Surface surface = null;
            android.hardware.Camera camera = null;
            try {
                Thread.sleep(2500); // Wait until the activity is foreground before opening HAL1.
                int width = getIntent().getIntExtra("width", 640);
                int height = getIntent().getIntExtra("height", 480);
                MediaFormat format = MediaFormat.createVideoFormat("video/avc", width, height);
                format.setInteger(MediaFormat.KEY_COLOR_FORMAT,
                        MediaCodecInfo.CodecCapabilities.COLOR_FormatSurface);
                format.setInteger(MediaFormat.KEY_BIT_RATE, width >= 1920 ? 14000000 : 5000000);
                format.setInteger(MediaFormat.KEY_FRAME_RATE, 30);
                format.setInteger(MediaFormat.KEY_I_FRAME_INTERVAL, 1);
                codec = MediaCodec.createByCodecName("OMX.Nvidia.h264.encoder");
                codec.configure(format, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE);
                surface = codec.createInputSurface();
                codec.start();
                Log.i(TAG, "AVC started " + codec.getName());
                camera = android.hardware.Camera.open(id);
                android.hardware.Camera.Parameters p = camera.getParameters();
                p.setPreviewSize(width, height);
                p.set("video-size", width + "x" + height);
                p.setRecordingHint(true);
                camera.setParameters(p);
                // The Tegra HAL applies parameters asynchronously.
                android.hardware.Camera.Size actual = camera.getParameters().getPreviewSize();
                for (int i = 0; i < 20 && (actual.width != width || actual.height != height); i++) {
                    Thread.sleep(100);
                    actual = camera.getParameters().getPreviewSize();
                }
                Log.i(TAG, "AVC preview=" + actual.width + "x" + actual.height);
                if (actual.width != width || actual.height != height)
                    throw new IllegalStateException("preview size mismatch");
                final Surface target = surface;
                android.view.SurfaceHolder holder = (android.view.SurfaceHolder)
                        java.lang.reflect.Proxy.newProxyInstance(getClassLoader(),
                            new Class<?>[]{android.view.SurfaceHolder.class},
                            (proxy, method, args) -> {
                                if ("getSurface".equals(method.getName())) return target;
                                throw new UnsupportedOperationException(method.getName());
                            });
                camera.setPreviewDisplay(holder);
                camera.startPreview();
                int frames = 0, keys = 0, bytes = 0;
                MediaCodec.BufferInfo info = new MediaCodec.BufferInfo();
                long deadline = SystemClock.elapsedRealtime() + 8000;
                while (SystemClock.elapsedRealtime() < deadline) {
                    int index = codec.dequeueOutputBuffer(info, 100000);
                    if (index < 0) continue;
                    if (info.size > 0 && (info.flags & MediaCodec.BUFFER_FLAG_CODEC_CONFIG) == 0) {
                        frames++;
                        bytes += info.size;
                        if ((info.flags & MediaCodec.BUFFER_FLAG_KEY_FRAME) != 0) keys++;
                    }
                    codec.releaseOutputBuffer(index, false);
                }
                Log.i(TAG, "AVC camera=" + id + " frames=" + frames + " keyframes=" + keys
                        + " bytes=" + bytes);
            } catch (Exception ex) {
                Log.e(TAG, "AVC failed", ex);
            } finally {
                if (camera != null) camera.release();
                if (codec != null) codec.release();
                if (surface != null) surface.release();
                finish();
            }
        }).start();
    }

    /* ---------------- camera stress test ---------------- */

    private void runCamTest(final int count, final int gapMs, final boolean frames) {
        new Thread(new Runnable() {
            @Override
            public void run() {
                HandlerThread t = new HandlerThread("cam");
                t.start();
                Handler h = new Handler(t.getLooper());
                CameraManager cm =
                        (CameraManager) getSystemService(Context.CAMERA_SERVICE);
                try {
                    long t0 = SystemClock.elapsedRealtime();
                    String[] ids = cm.getCameraIdList();
                    Log.i(TAG, "CAMTEST start ids=" + Arrays.toString(ids)
                            + " listMs=" + (SystemClock.elapsedRealtime() - t0)
                            + " count=" + count + " gap=" + gapMs + " frames=" + frames);
                    if (frames) {
                        for (String id : ids) {
                            dumpInfo(cm, id);
                        }
                    }
                    if (ids.length == 0) throw new IllegalStateException("No cameras enumerated");
                    int failures = 0;
                    for (int i = 0; i < count; i++) {
                        String id = ids[i % ids.length];
                        StepResult r = openUseClose(cm, id, h, frames);
                        Log.i(TAG, "ITER " + i + " cam=" + id
                                + " open=" + r.openMs + "ms sess=" + r.sessMs
                                + " frame=" + r.frameMs + "ms total=" + r.totalMs
                                + "ms " + (r.ok ? "OK" : "FAIL(" + r.status + ")"));
                        if (!r.ok) {
                            failures++;
                            Thread.sleep(1000);
                            StepResult rr = openUseClose(cm, ids[0], h, false);
                            Log.i(TAG, "RECOVER after fail: " + (rr.ok ? "OK" : "FAIL(" + rr.status + ")")
                                    + " open=" + rr.openMs + "ms");
                            break;
                        }
                        if (gapMs > 0) Thread.sleep(gapMs);
                    }
                    Log.i(TAG, "CAMTEST done failures=" + failures);
                } catch (Throwable e) {
                    Log.e(TAG, "CAMTEST exception", e);
                }
                t.quitSafely();
            }
        }).start();
    }

    private void dumpInfo(CameraManager cm, String id) {
        try {
            CameraCharacteristics ch = cm.getCameraCharacteristics(id);
            StreamConfigurationMap map =
                    ch.get(CameraCharacteristics.SCALER_STREAM_CONFIGURATION_MAP);
            Integer facing = ch.get(CameraCharacteristics.LENS_FACING);
            Integer level = ch.get(CameraCharacteristics.INFO_SUPPORTED_HARDWARE_LEVEL);
            Log.i(TAG, "INFO cam=" + id + " facing=" + facing + " level=" + level
                    + " jpeg=" + sizeList(map, ImageFormat.JPEG)
                    + " yuv=" + sizeList(map, ImageFormat.YUV_420_888)
                    + " st=" + sizeList(map, SurfaceTexture.class));
        } catch (Throwable e) {
            Log.e(TAG, "INFO failed for " + id, e);
        }
    }

    private static String sizeList(StreamConfigurationMap map, int fmt) {
        try {
            android.util.Size[] s = map.getOutputSizes(fmt);
            if (s == null) return "null";
            StringBuilder b = new StringBuilder();
            for (int i = 0; i < Math.min(s.length, 8); i++) {
                if (i > 0) b.append('/');
                b.append(s[i].getWidth()).append('x').append(s[i].getHeight());
            }
            return b.toString();
        } catch (Throwable t) {
            return "err";
        }
    }

    private static String sizeList(StreamConfigurationMap map, Class<?> klass) {
        try {
            android.util.Size[] s = map.getOutputSizes(klass);
            if (s == null) return "null";
            StringBuilder b = new StringBuilder();
            for (int i = 0; i < Math.min(s.length, 8); i++) {
                if (i > 0) b.append('/');
                b.append(s[i].getWidth()).append('x').append(s[i].getHeight());
            }
            return b.toString();
        } catch (Throwable t) {
            return "err";
        }
    }

    private static class StepResult {
        boolean ok = true;
        long openMs, sessMs, frameMs, totalMs;
        String status = "OK";
    }

    private StepResult openUseClose(CameraManager cm, final String id, Handler h, boolean frames)
            throws Exception {
        final StepResult r = new StepResult();
        final long t0 = SystemClock.elapsedRealtime();
        final CountDownLatch openLatch = new CountDownLatch(1);
        final CameraDevice[] holder = new CameraDevice[1];
        final String[] err = new String[1];

        try {
            cm.openCamera(id, new CameraDevice.StateCallback() {
                @Override
                public void onOpened(CameraDevice c) {
                    holder[0] = c;
                    openLatch.countDown();
                }

                @Override
                public void onDisconnected(CameraDevice c) {
                    err[0] = "DISCONNECTED";
                    c.close();
                    openLatch.countDown();
                }

                @Override
                public void onError(CameraDevice c, int e) {
                    err[0] = "DEVICE_ERROR_" + e;
                    c.close();
                    openLatch.countDown();
                }
            }, h);
        } catch (Throwable t) {
            err[0] = "OPEN_EXCEPTION_" + t.getClass().getSimpleName() + ":" + t.getMessage();
            openLatch.countDown();
        }

        if (!openLatch.await(15, TimeUnit.SECONDS)) {
            err[0] = "OPEN_TIMEOUT";
        }
        r.openMs = SystemClock.elapsedRealtime() - t0;
        if (holder[0] == null) {
            r.ok = false;
            r.status = err[0] != null ? err[0] : "NO_DEVICE";
            r.totalMs = SystemClock.elapsedRealtime() - t0;
            return r;
        }

        ImageReader reader = null;
        CameraCaptureSession session = null;
        try {
            if (frames) {
                StreamConfigurationMap map = cm.getCameraCharacteristics(id)
                        .get(CameraCharacteristics.SCALER_STREAM_CONFIGURATION_MAP);
                android.util.Size[] jpegSizes = map.getOutputSizes(ImageFormat.JPEG);
                android.util.Size selected = jpegSizes != null && jpegSizes.length > 0
                        ? jpegSizes[0] : new android.util.Size(640, 480);

                if (jpegSizes != null && getIntent().getBooleanExtra("full", false)) {
                    for (android.util.Size candidate : jpegSizes) {
                        if (candidate.getWidth() * candidate.getHeight()
                                > selected.getWidth() * selected.getHeight()) selected = candidate;
                    }
                }
                final android.util.Size size = selected;
                reader = ImageReader.newInstance(size.getWidth(), size.getHeight(),
                        ImageFormat.JPEG, 2);
                final CountDownLatch frameLatch = new CountDownLatch(1);
                final int[] frameLen = new int[1];
                reader.setOnImageAvailableListener(new ImageReader.OnImageAvailableListener() {
                    @Override
                    public void onImageAvailable(ImageReader ir) {
                        try (Image img = ir.acquireLatestImage()) {
                            if (img == null) return;
                            java.nio.ByteBuffer buf = img.getPlanes()[0].getBuffer();
                            int start = buf.position();
                            int len = buf.remaining();
                            boolean jpeg = len > 4 && buf.get(start) == (byte) 0xff
                                    && buf.get(start + 1) == (byte) 0xd8
                                    && buf.get(buf.limit() - 2) == (byte) 0xff
                                    && buf.get(buf.limit() - 1) == (byte) 0xd9;
                            if (jpeg) {
                                byte[] data = new byte[len];
                                buf.get(data);
                                android.graphics.BitmapFactory.Options bounds =
                                        new android.graphics.BitmapFactory.Options();
                                bounds.inJustDecodeBounds = true;
                                android.graphics.BitmapFactory.decodeByteArray(data, 0, len, bounds);
                                jpeg = bounds.outWidth == size.getWidth()
                                        && bounds.outHeight == size.getHeight();
                                if (jpeg) frameLen[0] = len;
                            }
                            Log.i(TAG, "FRAME " + size.getWidth() + "x" + size.getHeight()
                                    + " bytes=" + len + " jpeg=" + jpeg);
                        } catch (Throwable t) {
                            Log.e(TAG, "frame error", t);
                        } finally {
                            frameLatch.countDown();
                        }
                    }
                }, h);

                final CountDownLatch sessLatch = new CountDownLatch(1);
                final CameraCaptureSession[] sessHolder = new CameraCaptureSession[1];
                final String[] sessErr = new String[1];
                final long ts = SystemClock.elapsedRealtime();
                holder[0].createCaptureSession(
                        Arrays.asList(reader.getSurface()),
                        new CameraCaptureSession.StateCallback() {
                            @Override
                            public void onConfigured(CameraCaptureSession s) {
                                sessHolder[0] = s;
                                sessLatch.countDown();
                            }

                            @Override
                            public void onConfigureFailed(CameraCaptureSession s) {
                                sessErr[0] = "CONFIG_FAILED";
                                sessLatch.countDown();
                            }
                        }, h);
                if (!sessLatch.await(15, TimeUnit.SECONDS)) {
                    sessErr[0] = "SESS_TIMEOUT";
                }
                r.sessMs = SystemClock.elapsedRealtime() - ts;
                session = sessHolder[0];
                if (session == null) {
                    r.ok = false;
                    r.status = sessErr[0] != null ? sessErr[0] : "NO_SESSION";
                    r.totalMs = SystemClock.elapsedRealtime() - t0;
                    return r;
                }

                CaptureRequest.Builder b =
                        holder[0].createCaptureRequest(CameraDevice.TEMPLATE_STILL_CAPTURE);
                b.addTarget(reader.getSurface());
                session.capture(b.build(), null, h);

                long tf = SystemClock.elapsedRealtime();
                if (!frameLatch.await(Math.min(30, Math.max(1, getIntent().getIntExtra("frameTimeout", 8))), TimeUnit.SECONDS)) {
                    r.ok = false;
                    r.status = "FRAME_TIMEOUT";
                    r.frameMs = SystemClock.elapsedRealtime() - tf;
                    r.totalMs = SystemClock.elapsedRealtime() - t0;
                    return r;
                }
                r.frameMs = SystemClock.elapsedRealtime() - tf;
                if (frameLen[0] == 0) {
                    r.ok = false;
                    r.status = "INVALID_JPEG";
                }
            }
        } catch (Throwable t) {
            r.ok = false;
            r.status = "USE_EXCEPTION_" + t.getClass().getSimpleName() + ":" + t.getMessage();
        } finally {
            try {
                if (session != null) session.close();
            } catch (Throwable ignored) {
            }
            try {
                holder[0].close();
            } catch (Throwable ignored) {
            }
            try {
                if (reader != null) reader.close();
            } catch (Throwable ignored) {
            }
            r.totalMs = SystemClock.elapsedRealtime() - t0;
        }
        return r;
    }

    /* ---------------- LED test ---------------- */

    private void runNotifyTest() {
        NotificationManager nm =
                (NotificationManager) getSystemService(Context.NOTIFICATION_SERVICE);
        for (int c : new int[]{0xffff0000, 0xff00ff00, 0xff0000ff, 0xffffffff}) {
            Notification n = new Notification.Builder(this)
                    .setSmallIcon(android.R.drawable.ic_dialog_info)
                    .setContentTitle("camtest led")
                    .setPriority(Notification.PRIORITY_HIGH)
                    // a silent (pre-O) notification is capped at IMPORTANCE_LOW by
                    // NotificationRecord, which is below the LED threshold
                    .setVibrate(new long[]{0, 50})
                    .setLights(c, 500, 500)
                    .build();
            nm.notify(1000 + (c & 0xff), n);
            Log.i(TAG, "LED notify color=" + Integer.toHexString(c));
            SystemClock.sleep(4000);
        }
    }
}
