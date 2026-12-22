import cv2
import numpy as np
import os
import sys
import time
import argparse
import shutil

# Characters ordered from darkest (sparse) to brightest (dense)
ASCII_CHARS = np.array(list(" .:-=+*#%@"))
RESET_COLOR = "\033[0m"

def get_target_size(orig_width: int, orig_height: int, manual_width: int = None, stretch: bool = False):
    """Calculates the (width, height) in characters based on terminal size."""
    term_cols, term_rows = shutil.get_terminal_size((100, 30))
    
    # Leave 1 row at the bottom so the terminal doesn't auto-scroll
    max_h = max(1, term_rows - 1)
    max_w = term_cols

    if stretch and manual_width is None:
        return max_w, max_h

    # Terminal characters are ~2x taller than they are wide
    char_aspect = 0.55
    aspect_ratio = orig_height / orig_width

    if manual_width is not None:
        w = manual_width
        h = max(1, int(w * aspect_ratio * char_aspect))
        return w, h

    # Fit nicely inside the terminal without cropping or distorting
    w = max_w
    h = int(w * aspect_ratio * char_aspect)
    
    if h > max_h:
        h = max_h
        w = max(1, int(h / (aspect_ratio * char_aspect)))

    return w, h


def frame_to_ascii(frame: np.ndarray, manual_width: int = None, color: bool = False, stretch: bool = False) -> str:
    height, orig_width = frame.shape[:2]
    width, new_height = get_target_size(orig_width, height, manual_width, stretch)

    resized = cv2.resize(frame, (width, new_height), interpolation=cv2.INTER_AREA)
    gray = cv2.cvtColor(resized, cv2.COLOR_BGR2GRAY)

    indices = (gray.astype(np.float32) / 255.0 * (len(ASCII_CHARS) - 1)).astype(np.int32)
    ascii_matrix = ASCII_CHARS[indices]

    if not color:
        return "\n".join("".join(row) for row in ascii_matrix)

    b, g, r = resized[:, :, 0], resized[:, :, 1], resized[:, :, 2]
    lines = []
    for y in range(new_height):
        line = "".join(
            f"\033[38;2;{r_val};{g_val};{b_val}m{char}"
            for r_val, g_val, b_val, char in zip(r[y], g[y], b[y], ascii_matrix[y])
        )
        lines.append(line + RESET_COLOR)

    return "\n".join(lines)


def process_image(path: str, width: int, color: bool, stretch: bool):
    img = cv2.imread(path)
    if img is None:
        print(f"Error: Could not load image at '{path}'")
        return
    print(frame_to_ascii(img, width, color, stretch))


def process_video(path: str, width: int, color: bool, stretch: bool, loop: bool):
    cap = cv2.VideoCapture(path)
    if not cap.isOpened():
        print(f"Error: Could not open video at '{path}'")
        return

    fps = cap.get(cv2.CAP_PROP_FPS) or 30.0
    frame_delay = 1.0 / fps

    if os.name == 'nt':
        os.system('')

    os.system('cls' if os.name == 'nt' else 'clear')

    try:
        while True:
            start_time = time.perf_counter()
            ret, frame = cap.read()
            if not ret:
                if loop:
                    cap.set(cv2.CAP_PROP_POS_FRAMES, 0)
                    continue
                break

            ascii_frame = frame_to_ascii(frame, width, color, stretch)
            sys.stdout.write("\033[H" + ascii_frame)
            sys.stdout.flush()

            elapsed = time.perf_counter() - start_time
            sleep_time = frame_delay - elapsed
            if sleep_time > 0:
                time.sleep(sleep_time)

    except KeyboardInterrupt:
        pass
    finally:
        cap.release()
        print(f"{RESET_COLOR}\nPlayback finished.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Convert PNG/Images and Videos to ASCII art.")
    parser.add_argument("path", help="Path to the image or video file")
    parser.add_argument("-w", "--width", type=int, default=None, help="Manual width (default: auto-fit terminal)")
    parser.add_argument("-c", "--color", action="store_true", help="Enable 24-bit ANSI true-color output")
    parser.add_argument("-s", "--stretch", action="store_true", help="Stretch to fill 100%% of terminal width and height")
    parser.add_argument("-l", "--loop", action="store_true", help="Loop video playback indefinitely")
    args = parser.parse_args()

    video_exts = ('.mp4', '.avi', '.mov', '.mkv', '.webm', '.gif')
    if args.path.lower().endswith(video_exts):
        process_video(args.path, args.width, args.color, args.stretch, args.loop)
    else:
        process_image(args.path, args.width, args.color, args.stretch)
