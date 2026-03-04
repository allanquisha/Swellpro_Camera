#!/usr/bin/env python3
"""
SharkX Camera USB Controller
Based on USB_CAM5000.ini protocol specification
Connects to camera and enables PC Camera (webcam) mode
"""

import sys
import time

try:
    import usb.core
    import usb.util
    HAS_USB = True
except ImportError:
    HAS_USB = False
    print("[!] PyUSB not installed. Install with: pip install pyusb")
    print("[!] You may also need libusb: https://github.com/libusb/libusb/releases")

try:
    import cv2
    HAS_CV2 = True
except ImportError:
    HAS_CV2 = False
    print("[!] OpenCV not installed. Install with: pip install opencv-python")

# USB Camera Configuration from USB_CAM5000.ini
USB_VENDOR_ID = 0x04fc
USB_PRODUCT_ID = 0x5380

# Camera Modes (from USB_CAM5000.ini [REGISTER] section)
class CameraMode:
    IDLE = 0
    PREVIEW = 1
    DSC = 2  # Still image capture
    VIDEOCLIP = 3
    PCCAMERA = 4  # PC Camera/Webcam mode
    PLAYBACK = 5
    UPLOAD = 6

# Vendor Commands (from USB_CAM5000.ini [VENDORCOMMAND] section)
class VendorCommand:
    # Change Camera Mode
    CHANGE_MODE_REQUEST = 0x32
    CHANGE_MODE_INDEX = 0x00
    CHANGE_MODE_VALUE = 0x00
    CHANGE_MODE_LENGTH = 0x00
    
    # Get Firmware Version
    GET_FW_VERSION_REQUEST = 0x20
    GET_FW_VERSION_INDEX = 0x01
    GET_FW_VERSION_VALUE = 0x00
    GET_FW_VERSION_LENGTH = 0x08
    
    # Check FW Idle
    CHECK_FW_IDLE_REQUEST = 0x21
    CHECK_FW_IDLE_INDEX = 0x00
    CHECK_FW_IDLE_VALUE = 0x00
    CHECK_FW_IDLE_LENGTH = 0x01
    
    # CPU Reset
    CPU_RESET_REQUEST = 0x01
    CPU_RESET_INDEX = 0x00
    CPU_RESET_VALUE = 0x00
    CPU_RESET_LENGTH = 0x00


class SharkXCamera:
    """Controller for SharkX USB Camera"""
    
    def __init__(self):
        self.dev = None
        self.endpoint_in = None
        self.endpoint_out = None
        
    def find_camera(self):
        """Find and connect to the camera"""
        print(f"[*] Looking for camera (VID: {hex(USB_VENDOR_ID)}, PID: {hex(USB_PRODUCT_ID)})...")
        
        self.dev = usb.core.find(idVendor=USB_VENDOR_ID, idProduct=USB_PRODUCT_ID)
        
        if self.dev is None:
            print("[!] Camera not found!")
            print("\nTroubleshooting:")
            print("  1. Check camera is powered on")
            print("  2. Check USB cable is connected")
            print("  3. Try a different USB port")
            print("  4. On Windows, you may need Zadig to install WinUSB driver:")
            print("     https://zadig.akeo.ie/")
            return False
        
        print(f"[+] Camera found!")
        print(f"    Manufacturer: {usb.util.get_string(self.dev, self.dev.iManufacturer)}")
        print(f"    Product: {usb.util.get_string(self.dev, self.dev.iProduct)}")
        
        # Detach kernel driver if necessary (Linux)
        if self.dev.is_kernel_driver_active(0):
            try:
                self.dev.detach_kernel_driver(0)
                print("[+] Detached kernel driver")
            except usb.core.USBError as e:
                print(f"[!] Could not detach kernel driver: {e}")
        
        # Set configuration
        try:
            self.dev.set_configuration()
            print("[+] Configuration set")
        except usb.core.USBError as e:
            print(f"[!] Could not set configuration: {e}")
            return False
        
        # Get endpoints
        cfg = self.dev.get_active_configuration()
        intf = cfg[(0, 0)]
        
        self.endpoint_out = usb.util.find_descriptor(
            intf,
            custom_match=lambda e: usb.util.endpoint_direction(e.bEndpointAddress) == usb.util.ENDPOINT_OUT
        )
        
        self.endpoint_in = usb.util.find_descriptor(
            intf,
            custom_match=lambda e: usb.util.endpoint_direction(e.bEndpointAddress) == usb.util.ENDPOINT_IN
        )
        
        if self.endpoint_in and self.endpoint_out:
            print(f"[+] Bulk endpoints found: IN={hex(self.endpoint_in.bEndpointAddress)}, OUT={hex(self.endpoint_out.bEndpointAddress)}")
        
        return True
    
    def send_vendor_command(self, request, index, value, data_or_length=None):
        """Send a USB vendor command to the camera"""
        try:
            if isinstance(data_or_length, int):
                # Read operation
                result = self.dev.ctrl_transfer(
                    bmRequestType=usb.util.CTRL_IN | usb.util.CTRL_TYPE_VENDOR | usb.util.CTRL_RECIPIENT_DEVICE,
                    bRequest=request,
                    wValue=value,
                    wIndex=index,
                    data_or_wLength=data_or_length
                )
                return result
            else:
                # Write operation
                result = self.dev.ctrl_transfer(
                    bmRequestType=usb.util.CTRL_OUT | usb.util.CTRL_TYPE_VENDOR | usb.util.CTRL_RECIPIENT_DEVICE,
                    bRequest=request,
                    wValue=value,
                    wIndex=index,
                    data_or_wLength=data_or_length if data_or_length else []
                )
                return result
        except usb.core.USBError as e:
            print(f"[!] USB Error during vendor command: {e}")
            return None
    
    def get_firmware_version(self):
        """Get camera firmware version"""
        print("[*] Getting firmware version...")
        result = self.send_vendor_command(
            VendorCommand.GET_FW_VERSION_REQUEST,
            VendorCommand.GET_FW_VERSION_INDEX,
            VendorCommand.GET_FW_VERSION_VALUE,
            VendorCommand.GET_FW_VERSION_LENGTH
        )
        
        if result:
            version_str = ''.join([chr(x) if 32 <= x < 127 else '.' for x in result])
            print(f"[+] Firmware version: {version_str}")
            return result
        return None
    
    def check_idle(self):
        """Check if camera firmware is idle"""
        result = self.send_vendor_command(
            VendorCommand.CHECK_FW_IDLE_REQUEST,
            VendorCommand.CHECK_FW_IDLE_INDEX,
            VendorCommand.CHECK_FW_IDLE_VALUE,
            VendorCommand.CHECK_FW_IDLE_LENGTH
        )
        
        if result and len(result) > 0:
            is_idle = result[0] == 0
            print(f"[*] Camera idle status: {'IDLE' if is_idle else 'BUSY'}")
            return is_idle
        return False
    
    def set_camera_mode(self, mode):
        """Change camera mode"""
        mode_names = {
            0: "IDLE",
            1: "PREVIEW",
            2: "DSC",
            3: "VIDEOCLIP",
            4: "PC CAMERA",
            5: "PLAYBACK",
            6: "UPLOAD"
        }
        
        print(f"[*] Setting camera mode to: {mode_names.get(mode, 'UNKNOWN')} ({mode})")
        
        # The mode value is passed in wValue parameter
        result = self.send_vendor_command(
            VendorCommand.CHANGE_MODE_REQUEST,
            VendorCommand.CHANGE_MODE_INDEX,
            mode,  # Mode number in wValue
            VendorCommand.CHANGE_MODE_LENGTH
        )
        
        if result is not None:
            print(f"[+] Camera mode changed successfully")
            time.sleep(0.5)  # Give camera time to switch modes
            return True
        else:
            print(f"[!] Failed to change camera mode")
            return False
    
    def enable_pc_camera_mode(self):
        """Enable PC Camera (webcam) mode"""
        print("\n[*] Enabling PC Camera mode...")
        
        # Check if camera is idle first
        self.check_idle()
        
        # Set to PC Camera mode
        success = self.set_camera_mode(CameraMode.PCCAMERA)
        
        if success:
            print("[+] PC Camera mode enabled!")
            print("[*] Camera should now be visible as a video device")
            return True
        
        return False
    
    def read_bulk_data(self, size=65536, timeout=5000):
        """Read bulk data from camera"""
        if not self.endpoint_in:
            print("[!] No bulk IN endpoint found")
            return None
        
        try:
            data = self.endpoint_in.read(size, timeout=timeout)
            return data
        except usb.core.USBError as e:
            print(f"[!] Error reading bulk data: {e}")
            return None


def try_opencv_capture(camera_index=0):
    """Try to capture from camera using OpenCV"""
    print(f"\n[*] Attempting to open camera with OpenCV (index {camera_index})...")
    
    if not HAS_CV2:
        print("[!] OpenCV not available")
        return False
    
    cap = cv2.VideoCapture(camera_index)
    
    if not cap.isOpened():
        print(f"[!] Could not open camera at index {camera_index}")
        return False
    
    print("[+] Camera opened successfully!")
    print("[*] Press 'q' to quit, 's' to save a snapshot")
    
    frame_count = 0
    while True:
        ret, frame = cap.read()
        
        if not ret:
            print("[!] Failed to grab frame")
            break
        
        frame_count += 1
        
        # Display frame info
        cv2.putText(frame, f"Frame: {frame_count}", (10, 30),
                    cv2.FONT_HERSHEY_SIMPLEX, 0.7, (0, 255, 0), 2)
        cv2.putText(frame, "Press 'q' to quit, 's' to save", (10, 60),
                    cv2.FONT_HERSHEY_SIMPLEX, 0.5, (255, 255, 255), 1)
        
        cv2.imshow('SharkX Camera', frame)
        
        key = cv2.waitKey(1) & 0xFF
        if key == ord('q'):
            break
        elif key == ord('s'):
            filename = f"snapshot_{int(time.time())}.jpg"
            cv2.imwrite(filename, frame)
            print(f"[+] Saved snapshot: {filename}")
    
    cap.release()
    cv2.destroyAllWindows()
    return True


def main():
    print("=" * 60)
    print("SharkX Camera USB Controller")
    print("=" * 60)
    
    if not HAS_USB:
        print("\n[!] PyUSB is required. Install with:")
        print("    pip install pyusb")
        print("\n[!] You may also need libusb drivers:")
        print("    Windows: Use Zadig (https://zadig.akeo.ie/)")
        print("    Linux: sudo apt-get install libusb-1.0-0")
        print("    macOS: brew install libusb")
        return 1
    
    camera = SharkXCamera()
    
    # Find camera
    if not camera.find_camera():
        return 1
    
    print("\n" + "=" * 60)
    
    # Get firmware version
    camera.get_firmware_version()
    
    # Enable PC Camera mode
    if camera.enable_pc_camera_mode():
        print("\n" + "=" * 60)
        print("[*] Camera is now in PC Camera mode")
        print("\n[*] Waiting 2 seconds for camera to initialize...")
        time.sleep(2)
        
        # Try to open with OpenCV
        print("\n[*] Attempting to open camera stream...")
        
        # Try different camera indices
        for idx in range(5):
            print(f"\n[*] Trying camera index {idx}...")
            if try_opencv_capture(idx):
                break
        else:
            print("\n[!] Could not open camera with OpenCV")
            print("\nAlternatives:")
            print("  1. Try VLC: Media -> Open Capture Device -> Video device name")
            print("  2. Try Windows Camera app")
            print("  3. Check Device Manager for new video device")
            print("  4. Camera might need additional driver/software")
    else:
        print("\n[!] Failed to enable PC Camera mode")
        print("\nTroubleshooting:")
        print("  1. Try unplugging and replugging the camera")
        print("  2. Ensure no other software is using the camera")
        print("  3. Check USB cable and port")
    
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except KeyboardInterrupt:
        print("\n\n[*] Interrupted by user")
        sys.exit(0)
    except Exception as e:
        print(f"\n[!] Unexpected error: {e}")
        import traceback
        traceback.print_exc()
        sys.exit(1)
