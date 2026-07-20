import sys
import os
import tempfile
import subprocess
from pathlib import Path

import cv2
import numpy as np
from PyQt5.QtCore import Qt, QThread, pyqtSignal, QTimer
from PyQt5.QtGui import QPixmap, QImage, QIcon
from PyQt5.QtWidgets import (
    QApplication, QMainWindow, QWidget, QVBoxLayout, QHBoxLayout,
    QPushButton, QSlider, QLabel, QFileDialog, QListWidget, QMessageBox,
    QProgressBar, QStyle, QFrame, QGroupBox, QSplitter
)
from moviepy.video.io.VideoFileClip import VideoFileClip
from moviepy.video.io.ffmpeg_tools import ffmpeg_extract_subclip


# --------------------- Playback Thread ---------------------
class PlaybackThread(QThread):
    frame_ready = pyqtSignal(np.ndarray)
    finished = pyqtSignal()

    def __init__(self, video_path, start_frame=0, fps=30):
        super().__init__()
        self.video_path = video_path
        self.start_frame = start_frame
        self.fps = fps
        self.running = False
        self.paused = False

    def run(self):
        cap = cv2.VideoCapture(self.video_path)
        if not cap.isOpened():
            self.finished.emit()
            return
        cap.set(cv2.CAP_PROP_POS_FRAMES, self.start_frame)
        self.running = True
        while self.running:
            if not self.paused:
                ret, frame = cap.read()
                if not ret:
                    break
                # Convert BGR to RGB
                frame = cv2.cvtColor(frame, cv2.COLOR_BGR2RGB)
                self.frame_ready.emit(frame)
                # Sleep to maintain FPS
                self.msleep(int(1000 / self.fps))
            else:
                self.msleep(50)
        cap.release()
        self.finished.emit()

    def stop(self):
        self.running = False
        self.wait()


# --------------------- Main Window ---------------------
class Triminator(QMainWindow):
    def __init__(self):
        super().__init__()
        self.video_path = None
        self.clip = None
        self.fps = 30
        self.total_frames = 0
        self.duration = 0
        self.current_frame = 0
        self.in_point = 0
        self.out_point = 0
        self.segments = []  # list of (start_frame, end_frame)

        self.playback = None
        self.temp_thumb_dir = tempfile.mkdtemp()
        self.thumbnails = []

        self.init_ui()
        self.setAcceptDrops(True)

    # ---------- UI Setup ----------
    def init_ui(self):
        self.setWindowTitle("Triminator 3000 – Windows Movie Maker on Crack")
        self.setGeometry(100, 100, 1200, 750)

        central_widget = QWidget()
        self.setCentralWidget(central_widget)
        main_layout = QVBoxLayout(central_widget)

        # Top bar: Open, Export, Lossless toggle
        top_layout = QHBoxLayout()
        self.btn_open = QPushButton("Open Video")
        self.btn_open.clicked.connect(self.open_video)
        self.btn_export = QPushButton("Export Segments")
        self.btn_export.clicked.connect(self.export_segments)
        self.btn_export.setEnabled(False)
        self.chk_lossless = QPushButton("Lossless: ON")
        self.chk_lossless.setCheckable(True)
        self.chk_lossless.setChecked(True)
        self.chk_lossless.toggled.connect(lambda checked: self.chk_lossless.setText("Lossless: ON" if checked else "Lossless: OFF"))
        top_layout.addWidget(self.btn_open)
        top_layout.addWidget(self.chk_lossless)
        top_layout.addStretch()
        top_layout.addWidget(self.btn_export)
        main_layout.addLayout(top_layout)

        # Preview and timeline area
        splitter = QSplitter(Qt.Horizontal)

        # Video preview
        self.preview_label = QLabel("Drag & drop a video file or click Open")
        self.preview_label.setAlignment(Qt.AlignCenter)
        self.preview_label.setStyleSheet("background-color: black; color: white;")
        self.preview_label.setMinimumSize(640, 360)
        splitter.addWidget(self.preview_label)

        # Right panel: segments + controls
        right_panel = QWidget()
        right_layout = QVBoxLayout(right_panel)

        # Playback controls
        playback_group = QGroupBox("Playback")
        pb_layout = QHBoxLayout()
        self.btn_play = QPushButton()
        self.btn_play.setIcon(self.style().standardIcon(QStyle.SP_MediaPlay))
        self.btn_play.clicked.connect(self.toggle_play)
        self.btn_stop = QPushButton()
        self.btn_stop.setIcon(self.style().standardIcon(QStyle.SP_MediaStop))
        self.btn_stop.clicked.connect(self.stop_playback)
        self.btn_step_back = QPushButton("◀◀")
        self.btn_step_back.clicked.connect(lambda: self.jump_frames(-1))
        self.btn_step_fwd = QPushButton("▶▶")
        self.btn_step_fwd.clicked.connect(lambda: self.jump_frames(1))
        pb_layout.addWidget(self.btn_play)
        pb_layout.addWidget(self.btn_stop)
        pb_layout.addWidget(self.btn_step_back)
        pb_layout.addWidget(self.btn_step_fwd)
        playback_group.setLayout(pb_layout)
        right_layout.addWidget(playback_group)

        # Mark in/out
        mark_group = QGroupBox("Mark Cut Points")
        mark_layout = QHBoxLayout()
        self.btn_mark_in = QPushButton("Set In [I]")
        self.btn_mark_in.clicked.connect(self.set_in_point)
        self.btn_mark_out = QPushButton("Set Out [O]")
        self.btn_mark_out.clicked.connect(self.set_out_point)
        self.btn_add_segment = QPushButton("Add Segment")
        self.btn_add_segment.clicked.connect(self.add_segment)
        mark_layout.addWidget(self.btn_mark_in)
        mark_layout.addWidget(self.btn_mark_out)
        mark_layout.addWidget(self.btn_add_segment)
        mark_group.setLayout(mark_layout)
        right_layout.addWidget(mark_group)

        # Segment list
        self.segment_list = QListWidget()
        self.segment_list.setAlternatingRowColors(True)
        right_layout.addWidget(QLabel("Cuts to export:"))
        right_layout.addWidget(self.segment_list)

        btn_clear_segments = QPushButton("Clear All Segments")
        btn_clear_segments.clicked.connect(self.clear_segments)
        right_layout.addWidget(btn_clear_segments)

        splitter.addWidget(right_panel)
        splitter.setSizes([800, 400])
        main_layout.addWidget(splitter)

        # Timeline slider
        timeline_layout = QHBoxLayout()
        self.time_slider = QSlider(Qt.Horizontal)
        self.time_slider.setRange(0, 0)
        self.time_slider.sliderMoved.connect(self.slider_moved)
        self.time_slider.sliderPressed.connect(self.pause_playback)
        timeline_layout.addWidget(self.time_slider)
        self.lbl_time = QLabel("00:00:00 / 00:00:00")
        timeline_layout.addWidget(self.lbl_time)
        main_layout.addLayout(timeline_layout)

        # Progress bar for export
        self.progress = QProgressBar()
        self.progress.setVisible(False)
        main_layout.addWidget(self.progress)

        # Keyboard shortcuts
        self.shortcut_in = self.bind_key(Qt.Key_I, self.set_in_point)
        self.shortcut_out = self.bind_key(Qt.Key_O, self.set_out_point)
        self.shortcut_play = self.bind_key(Qt.Key_Space, self.toggle_play)

    def bind_key(self, key, callback):
        from PyQt5.QtWidgets import QShortcut
        from PyQt5.QtGui import QKeySequence
        sc = QShortcut(QKeySequence(key), self)
        sc.activated.connect(callback)
        return sc

    # ---------- Drag & Drop ----------
    def dragEnterEvent(self, event):
        if event.mimeData().hasUrls():
            event.accept()
        else:
            event.ignore()

    def dropEvent(self, event):
        files = [u.toLocalFile() for u in event.mimeData().urls()]
        if files:
            self.load_video(files[0])

    # ---------- Video Loading ----------
    def open_video(self):
        path, _ = QFileDialog.getOpenFileName(
            self, "Open Video", "",
            "Video Files (*.mp4 *.avi *.mov *.mkv *.flv *.wmv);;All Files (*)"
        )
        if path:
            self.load_video(path)

    def load_video(self, path):
        self.stop_playback()
        self.video_path = path
        try:
            self.clip = VideoFileClip(path)
            self.fps = self.clip.fps
            self.duration = self.clip.duration
            self.total_frames = int(self.clip.reader.nframes)
        except Exception as e:
            QMessageBox.critical(self, "Error", f"Failed to load video:\n{e}")
            return

        self.time_slider.setRange(0, self.total_frames - 1)
        self.time_slider.setValue(0)
        self.current_frame = 0
        self.in_point = 0
        self.out_point = self.total_frames - 1
        self.segments.clear()
        self.segment_list.clear()
        self.btn_export.setEnabled(True)
        self.show_frame(0)
        self.update_time_label()
        self.generate_thumbnails_async()

    # ---------- Frame Display ----------
    def show_frame(self, frame_num):
        if self.clip is None:
            return
        frame_num = max(0, min(frame_num, self.total_frames - 1))
        self.current_frame = frame_num
        try:
            frame = self.clip.get_frame(frame_num / self.fps)
            # Convert to QPixmap
            h, w, ch = frame.shape
            bytes_per_line = ch * w
            qimg = QImage(frame.data, w, h, bytes_per_line, QImage.Format_RGB888)
            pix = QPixmap.fromImage(qimg).scaled(
                self.preview_label.width(), self.preview_label.height(),
                Qt.KeepAspectRatio, Qt.SmoothTransformation
            )
            self.preview_label.setPixmap(pix)
            self.time_slider.setValue(frame_num)
            self.update_time_label()
        except Exception:
            pass

    def update_time_label(self):
        if self.clip is None:
            return
        cur = self.current_frame / self.fps
        total = self.duration
        self.lbl_time.setText(f"{self.sec_to_time(cur)} / {self.sec_to_time(total)}")

    def sec_to_time(self, sec):
        h = int(sec // 3600)
        m = int((sec % 3600) // 60)
        s = int(sec % 60)
        return f"{h:02d}:{m:02d}:{s:02d}"

    # ---------- Slider & Navigation ----------
    def slider_moved(self, value):
        self.show_frame(value)

    def jump_frames(self, delta):
        new_frame = self.current_frame + delta
        if 0 <= new_frame < self.total_frames:
            self.show_frame(new_frame)

    # ---------- Playback Control ----------
    def toggle_play(self):
        if self.playback and self.playback.isRunning() and not self.playback.paused:
            self.pause_playback()
        else:
            self.start_playback()

    def start_playback(self):
        if self.clip is None:
            return
        if self.playback and self.playback.isRunning():
            self.playback.paused = False
            self.btn_play.setIcon(self.style().standardIcon(QStyle.SP_MediaPause))
            return
        self.stop_playback()
        self.playback = PlaybackThread(self.video_path, self.current_frame, self.fps)
        self.playback.frame_ready.connect(self.on_playback_frame)
        self.playback.finished.connect(self.on_playback_finished)
        self.playback.start()
        self.btn_play.setIcon(self.style().standardIcon(QStyle.SP_MediaPause))

    def pause_playback(self):
        if self.playback and self.playback.isRunning():
            self.playback.paused = True
            self.btn_play.setIcon(self.style().standardIcon(QStyle.SP_MediaPlay))

    def stop_playback(self):
        if self.playback and self.playback.isRunning():
            self.playback.stop()
            self.playback = None
        self.btn_play.setIcon(self.style().standardIcon(QStyle.SP_MediaPlay))

    def on_playback_frame(self, frame):
        h, w, ch = frame.shape
        bytes_per_line = ch * w
        qimg = QImage(frame.data, w, h, bytes_per_line, QImage.Format_RGB888)
        pix = QPixmap.fromImage(qimg).scaled(
            self.preview_label.width(), self.preview_label.height(),
            Qt.KeepAspectRatio, Qt.SmoothTransformation
        )
        self.preview_label.setPixmap(pix)
        # Update slider position by counting frames (inaccurate but close)
        if self.clip and self.fps > 0:
            self.current_frame = int(self.clip.reader.pos) if hasattr(self.clip.reader, 'pos') else self.current_frame
        self.time_slider.setValue(self.current_frame)
        self.update_time_label()

    def on_playback_finished(self):
        self.btn_play.setIcon(self.style().standardIcon(QStyle.SP_MediaPlay))
        self.playback = None

    # ---------- In/Out Points & Segments ----------
    def set_in_point(self):
        self.in_point = self.current_frame
        self.btn_mark_in.setText(f"In: {self.sec_to_time(self.in_point/self.fps)}")

    def set_out_point(self):
        self.out_point = self.current_frame
        self.btn_mark_out.setText(f"Out: {self.sec_to_time(self.out_point/self.fps)}")

    def add_segment(self):
        if self.in_point >= self.out_point:
            QMessageBox.warning(self, "Invalid", "Out point must be greater than In point.")
            return
        self.segments.append((self.in_point, self.out_point))
        start_t = self.sec_to_time(self.in_point / self.fps)
        end_t = self.sec_to_time(self.out_point / self.fps)
        self.segment_list.addItem(f"Segment {len(self.segments)}: {start_t} → {end_t}")

    def clear_segments(self):
        self.segments.clear()
        self.segment_list.clear()

    # ---------- Thumbnails (optional visual aid) ----------
    def generate_thumbnails_async(self):
        # Placeholder: we could generate small thumbnails for the slider background,
        # but skipping for simplicity. MoviePy can extract frames.
        pass

    # ---------- Export ----------
    def export_segments(self):
        if not self.segments:
            QMessageBox.information(self, "No Segments", "Add at least one segment to export.")
            return
        if not self.video_path:
            return

        export_dir = QFileDialog.getExistingDirectory(self, "Select Export Folder")
        if not export_dir:
            return

        self.progress.setVisible(True)
        self.progress.setMaximum(len(self.segments))
        self.progress.setValue(0)
        QApplication.processEvents()

        lossless = self.chk_lossless.isChecked()
        base_name = Path(self.video_path).stem
        ext = Path(self.video_path).suffix

        for idx, (start_f, end_f) in enumerate(self.segments):
            start_sec = start_f / self.fps
            end_sec = end_f / self.fps
            out_path = os.path.join(export_dir, f"{base_name}_cut{idx+1}{ext}")
            try:
                if lossless and ext.lower() in ['.mp4', '.mov', '.mkv']:
                    # Use ffmpeg directly for stream copy (lossless at keyframes)
                    cmd = [
                        'ffmpeg', '-y',
                        '-i', self.video_path,
                        '-ss', str(start_sec),
                        '-to', str(end_sec),
                        '-c', 'copy',
                        out_path
                    ]
                    subprocess.run(cmd, check=True, capture_output=True)
                else:
                    ffmpeg_extract_subclip(self.video_path, start_sec, end_sec, targetname=out_path)
            except Exception as e:
                QMessageBox.warning(self, "Export Error", f"Failed on segment {idx+1}:\n{e}")
            self.progress.setValue(idx+1)
            QApplication.processEvents()

        self.progress.setVisible(False)
        QMessageBox.information(self, "Done", f"Exported {len(self.segments)} clip(s) to:\n{export_dir}")

    def closeEvent(self, event):
        self.stop_playback()
        event.accept()


# --------------------- Run ---------------------
if __name__ == "__main__":
    app = QApplication(sys.argv)
    app.setStyle('Fusion')
    window = Triminator()
    window.show()
    sys.exit(app.exec_())
    import sys, os, tempfile, subprocess
from pathlib import Path
import cv2, numpy as np
from PyQt5.QtCore import Qt, QThread, pyqtSignal
from PyQt5.QtGui import QPixmap, QImage
from PyQt5.QtWidgets import (
    QApplication, QMainWindow, QWidget, QVBoxLayout, QHBoxLayout,
    QPushButton, QSlider, QLabel, QFileDialog, QListWidget, QMessageBox,
    QProgressBar, QStyle, QFrame, QGroupBox, QSplitter, QShortcut
)
from PyQt5.QtGui import QKeySequence
from moviepy.video.io.VideoFileClip import VideoFileClip
from moviepy.video.io.ffmpeg_tools import ffmpeg_extract_subclip

# --------------- Make sure ffmpeg is found ---------------
# Look for ffmpeg.exe in the same folder as this script
script_dir = Path(__file__).parent if '__file__' in dir() else Path.cwd()
ffmpeg_path = script_dir / 'ffmpeg.exe'
if ffmpeg_path.exists():
    os.environ["PATH"] = str(ffmpeg_path.parent) + os.pathsep + os.environ.get("PATH", "")
    # Also tell moviepy to use this ffmpeg
    from moviepy.config import change_settings
    change_settings({"FFMPEG_BINARY": str(ffmpeg_path)})

# --------------------- Playback Thread ---------------------
class PlaybackThread(QThread):
    frame_ready = pyqtSignal(np.ndarray)
    finished = pyqtSignal()

    def __init__(self, video_path, start_frame=0, fps=30):
        super().__init__()
        self.video_path = video_path
        self.start_frame = start_frame
        self.fps = fps
        self.running = False
        self.paused = False

    def run(self):
        cap = cv2.VideoCapture(self.video_path)
        if not cap.isOpened():
            self.finished.emit()
            return
        cap.set(cv2.CAP_PROP_POS_FRAMES, self.start_frame)
        self.running = True
        while self.running:
            if not self.paused:
                ret, frame = cap.read()
                if not ret:
                    break
                frame = cv2.cvtColor(frame, cv2.COLOR_BGR2RGB)
                self.frame_ready.emit(frame)
                self.msleep(int(1000 / self.fps))
            else:
                self.msleep(50)
        cap.release()
        self.finished.emit()

    def stop(self):
        self.running = False
        self.wait()

# --------------------- Main Window ---------------------
class Triminator(QMainWindow):
    def __init__(self):
        super().__init__()
        self.video_path = None
        self.clip = None
        self.fps = 30
        self.total_frames = 0
        self.duration = 0
        self.current_frame = 0
        self.in_point = 0
        self.out_point = 0
        self.segments = []
        self.playback = None
        self.init_ui()
        self.setAcceptDrops(True)

    def init_ui(self):
        self.setWindowTitle("Triminator 3000 – Windows Movie Maker on Crack")
        self.setGeometry(100, 100, 1200, 750)
        central_widget = QWidget()
        self.setCentralWidget(central_widget)
        main_layout = QVBoxLayout(central_widget)

        top_layout = QHBoxLayout()
        self.btn_open = QPushButton("Open Video")
        self.btn_open.clicked.connect(self.open_video)
        self.btn_export = QPushButton("Export Segments")
        self.btn_export.clicked.connect(self.export_segments)
        self.btn_export.setEnabled(False)
        self.chk_lossless = QPushButton("Lossless: ON")
        self.chk_lossless.setCheckable(True)
        self.chk_lossless.setChecked(True)
        self.chk_lossless.toggled.connect(lambda c: self.chk_lossless.setText("Lossless: ON" if c else "Lossless: OFF"))
        top_layout.addWidget(self.btn_open)
        top_layout.addWidget(self.chk_lossless)
        top_layout.addStretch()
        top_layout.addWidget(self.btn_export)
        main_layout.addLayout(top_layout)

        splitter = QSplitter(Qt.Horizontal)
        self.preview_label = QLabel("Drag & drop a video file or click Open")
        self.preview_label.setAlignment(Qt.AlignCenter)
        self.preview_label.setStyleSheet("background-color: black; color: white;")
        self.preview_label.setMinimumSize(640, 360)
        splitter.addWidget(self.preview_label)

        right_panel = QWidget()
        right_layout = QVBoxLayout(right_panel)

        playback_group = QGroupBox("Playback")
        pb_layout = QHBoxLayout()
        self.btn_play = QPushButton()
        self.btn_play.setIcon(self.style().standardIcon(QStyle.SP_MediaPlay))
        self.btn_play.clicked.connect(self.toggle_play)
        self.btn_stop = QPushButton()
        self.btn_stop.setIcon(self.style().standardIcon(QStyle.SP_MediaStop))
        self.btn_stop.clicked.connect(self.stop_playback)
        self.btn_step_back = QPushButton("◀◀")
        self.btn_step_back.clicked.connect(lambda: self.jump_frames(-1))
        self.btn_step_fwd = QPushButton("▶▶")
        self.btn_step_fwd.clicked.connect(lambda: self.jump_frames(1))
        pb_layout.addWidget(self.btn_play)
        pb_layout.addWidget(self.btn_stop)
        pb_layout.addWidget(self.btn_step_back)
        pb_layout.addWidget(self.btn_step_fwd)
        playback_group.setLayout(pb_layout)
        right_layout.addWidget(playback_group)

        mark_group = QGroupBox("Mark Cut Points")
        mark_layout = QHBoxLayout()
        self.btn_mark_in = QPushButton("Set In [I]")
        self.btn_mark_in.clicked.connect(self.set_in_point)
        self.btn_mark_out = QPushButton("Set Out [O]")
        self.btn_mark_out.clicked.connect(self.set_out_point)
        self.btn_add_segment = QPushButton("Add Segment")
        self.btn_add_segment.clicked.connect(self.add_segment)
        mark_layout.addWidget(self.btn_mark_in)
        mark_layout.addWidget(self.btn_mark_out)
        mark_layout.addWidget(self.btn_add_segment)
        mark_group.setLayout(mark_layout)
        right_layout.addWidget(mark_group)

        self.segment_list = QListWidget()
        self.segment_list.setAlternatingRowColors(True)
        right_layout.addWidget(QLabel("Cuts to export:"))
        right_layout.addWidget(self.segment_list)
        btn_clear_segments = QPushButton("Clear All Segments")
        btn_clear_segments.clicked.connect(self.clear_segments)
        right_layout.addWidget(btn_clear_segments)

        splitter.addWidget(right_panel)
        splitter.setSizes([800, 400])
        main_layout.addWidget(splitter)

        timeline_layout = QHBoxLayout()
        self.time_slider = QSlider(Qt.Horizontal)
        self.time_slider.setRange(0, 0)
        self.time_slider.sliderMoved.connect(self.slider_moved)
        self.time_slider.sliderPressed.connect(self.pause_playback)
        timeline_layout.addWidget(self.time_slider)
        self.lbl_time = QLabel("00:00:00 / 00:00:00")
        timeline_layout.addWidget(self.lbl_time)
        main_layout.addLayout(timeline_layout)

        self.progress = QProgressBar()
        self.progress.setVisible(False)
        main_layout.addWidget(self.progress)

        QShortcut(QKeySequence(Qt.Key_I), self, self.set_in_point)
        QShortcut(QKeySequence(Qt.Key_O), self, self.set_out_point)
        QShortcut(QKeySequence(Qt.Key_Space), self, self.toggle_play)

    def dragEnterEvent(self, event):
        if event.mimeData().hasUrls():
            event.accept()
        else:
            event.ignore()

    def dropEvent(self, event):
        files = [u.toLocalFile() for u in event.mimeData().urls()]
        if files:
            self.load_video(files[0])

    def open_video(self):
        path, _ = QFileDialog.getOpenFileName(self, "Open Video", "", "Video Files (*.mp4 *.avi *.mov *.mkv *.flv *.wmv);;All Files (*)")
        if path:
            self.load_video(path)

    def load_video(self, path):
        self.stop_playback()
        self.video_path = path
        try:
            self.clip = VideoFileClip(path)
            self.fps = self.clip.fps
            self.duration = self.clip.duration
            self.total_frames = int(self.clip.reader.nframes)
        except Exception as e:
            QMessageBox.critical(self, "Error", f"Failed to load video:\n{e}")
            return
        self.time_slider.setRange(0, self.total_frames - 1)
        self.time_slider.setValue(0)
        self.current_frame = 0
        self.in_point = 0
        self.out_point = self.total_frames - 1
        self.segments.clear()
        self.segment_list.clear()
        self.btn_export.setEnabled(True)
        self.show_frame(0)
        self.update_time_label()

    def show_frame(self, frame_num):
        if self.clip is None:
            return
        frame_num = max(0, min(frame_num, self.total_frames - 1))
        self.current_frame = frame_num
        try:
            frame = self.clip.get_frame(frame_num / self.fps)
            h, w, ch = frame.shape
            bytes_per_line = ch * w
            qimg = QImage(frame.data, w, h, bytes_per_line, QImage.Format_RGB888)
            pix = QPixmap.fromImage(qimg).scaled(self.preview_label.width(), self.preview_label.height(), Qt.KeepAspectRatio, Qt.SmoothTransformation)
            self.preview_label.setPixmap(pix)
            self.time_slider.setValue(frame_num)
            self.update_time_label()
        except:
            pass

    def update_time_label(self):
        if self.clip is None:
            return
        cur = self.current_frame / self.fps
        total = self.duration
        self.lbl_time.setText(f"{self.sec_to_time(cur)} / {self.sec_to_time(total)}")

    def sec_to_time(self, sec):
        h = int(sec // 3600)
        m = int((sec % 3600) // 60)
        s = int(sec % 60)
        return f"{h:02d}:{m:02d}:{s:02d}"

    def slider_moved(self, value):
        self.show_frame(value)

    def jump_frames(self, delta):
        new_frame = self.current_frame + delta
        if 0 <= new_frame < self.total_frames:
            self.show_frame(new_frame)

    def toggle_play(self):
        if self.playback and self.playback.isRunning() and not self.playback.paused:
            self.pause_playback()
        else:
            self.start_playback()

    def start_playback(self):
        if self.clip is None:
            return
        if self.playback and self.playback.isRunning():
            self.playback.paused = False
            self.btn_play.setIcon(self.style().standardIcon(QStyle.SP_MediaPause))
            return
        self.stop_playback()
        self.playback = PlaybackThread(self.video_path, self.current_frame, self.fps)
        self.playback.frame_ready.connect(self.on_playback_frame)
        self.playback.finished.connect(self.on_playback_finished)
        self.playback.start()
        self.btn_play.setIcon(self.style().standardIcon(QStyle.SP_MediaPause))

    def pause_playback(self):
        if self.playback and self.playback.isRunning():
            self.playback.paused = True
            self.btn_play.setIcon(self.style().standardIcon(QStyle.SP_MediaPlay))

    def stop_playback(self):
        if self.playback and self.playback.isRunning():
            self.playback.stop()
            self.playback = None
        self.btn_play.setIcon(self.style().standardIcon(QStyle.SP_MediaPlay))

    def on_playback_frame(self, frame):
        h, w, ch = frame.shape
        bytes_per_line = ch * w
        qimg = QImage(frame.data, w, h, bytes_per_line, QImage.Format_RGB888)
        pix = QPixmap.fromImage(qimg).scaled(self.preview_label.width(), self.preview_label.height(), Qt.KeepAspectRatio, Qt.SmoothTransformation)
        self.preview_label.setPixmap(pix)
        if self.clip and hasattr(self.clip.reader, 'pos'):
            self.current_frame = int(self.clip.reader.pos)
        self.time_slider.setValue(self.current_frame)
        self.update_time_label()

    def on_playback_finished(self):
        self.btn_play.setIcon(self.style().standardIcon(QStyle.SP_MediaPlay))
        self.playback = None

    def set_in_point(self):
        self.in_point = self.current_frame
        self.btn_mark_in.setText(f"In: {self.sec_to_time(self.in_point/self.fps)}")

    def set_out_point(self):
        self.out_point = self.current_frame
        self.btn_mark_out.setText(f"Out: {self.sec_to_time(self.out_point/self.fps)}")

    def add_segment(self):
        if self.in_point >= self.out_point:
            QMessageBox.warning(self, "Invalid", "Out point must be greater than In point.")
            return
        self.segments.append((self.in_point, self.out_point))
        start_t = self.sec_to_time(self.in_point / self.fps)
        end_t = self.sec_to_time(self.out_point / self.fps)
        self.segment_list.addItem(f"Segment {len(self.segments)}: {start_t} → {end_t}")

    def clear_segments(self):
        self.segments.clear()
        self.segment_list.clear()

    def export_segments(self):
        if not self.segments:
            QMessageBox.information(self, "No Segments", "Add at least one segment to export.")
            return
        if not self.video_path:
            return
        export_dir = QFileDialog.getExistingDirectory(self, "Select Export Folder")
        if not export_dir:
            return
        self.progress.setVisible(True)
        self.progress.setMaximum(len(self.segments))
        self.progress.setValue(0)
        QApplication.processEvents()

        lossless = self.chk_lossless.isChecked()
        base_name = Path(self.video_path).stem
        ext = Path(self.video_path).suffix

        for idx, (start_f, end_f) in enumerate(self.segments):
            start_sec = start_f / self.fps
            end_sec = end_f / self.fps
            out_path = os.path.join(export_dir, f"{base_name}_cut{idx+1}{ext}")
            try:
                if lossless and ext.lower() in ['.mp4', '.mov', '.mkv']:
                    cmd = ['ffmpeg', '-y', '-i', self.video_path, '-ss', str(start_sec), '-to', str(end_sec), '-c', 'copy', out_path]
                    subprocess.run(cmd, check=True, capture_output=True)
                else:
                    ffmpeg_extract_subclip(self.video_path, start_sec, end_sec, targetname=out_path)
            except Exception as e:
                QMessageBox.warning(self, "Export Error", f"Failed on segment {idx+1}:\n{e}")
            self.progress.setValue(idx+1)
            QApplication.processEvents()

        self.progress.setVisible(False)
        QMessage
        
