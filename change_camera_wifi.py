#!/usr/bin/env python3
"""
Change Camera WiFi Settings via PTP Protocol
Sets SSID and password to match your drone remote
"""

import sys
import struct

try:
    import usb.core
    import usb.util
except ImportError:
    print("[!] PyUSB not installed. Install with: pip install pyusb")
    sys.exit(1)

# USB Camera Configuration
USB_VENDOR_ID = 0x04fc
USB_PRODUCT_ID = 0x5380

# PTP Device Property Codes (from debug log analysis)
# These are custom properties for this camera
PTP_DPC_WIFI_SSID = 0xD001  # Custom property for WiFi SSID
PTP_DPC_WIFI_PASSWORD = 0xD002  # Custom property for WiFi password

class PTCameraConfig:
    """Configure camera via PTP protocol"""
    
    def __init__(self):
        self.dev = None
        
    def find_camera(self):
        """Find and connect to the camera"""
        print(f"[*] Looking for camera (VID: {hex(USB_VENDOR_ID)}, PID: {hex(USB_PRODUCT_ID)})...")
        
        self.dev = usb.core.find(idVendor=USB_VENDOR_ID, idProduct=USB_PRODUCT_ID)
        
        if self.dev is None:
            print("[!] Camera not found!")
            return False
        
        print(f"[+] Camera found!")
        
        # Detach kernel driver if necessary
        if self.dev.is_kernel_driver_active(0):
            try:
                self.dev.detach_kernel_driver(0)
            except:
                pass
        
        # Set configuration
        try:
            self.dev.set_configuration()
        except usb.core.USBError as e:
            print(f"[!] Could not set configuration: {e}")
            return False
        
        return True
    
    def send_ptp_command(self, opcode, params=None):
        """Send PTP command"""
        if params is None:
            params = []
        
        # PTP command packet structure
        # This is simplified - real PTP has more complex packet format
        try:
            result = self.dev.ctrl_transfer(
                bmRequestType=0x21,  # Host to device, class, interface
                bRequest=opcode & 0xFF,
                wValue=(opcode >> 8) & 0xFFFF,
                wIndex=0,
                data_or_wLength=params if params else []
            )
            return result
        except usb.core.USBError as e:
            print(f"[!] PTP command failed: {e}")
            return None
    
    def read_wifi_settings(self):
        """Try to read current WiFi settings"""
        print("\n[*] Attempting to read current WiFi settings...")
        print("    Note: This may not work - depends on camera firmware")
        
        # Try vendor command to get WiFi SSID
        try:
            # Vendor read command
            result = self.dev.ctrl_transfer(
                bmRequestType=0xC0,  # Device to host, vendor, device
                bRequest=0x90,  # Arbitrary vendor command for reading settings
                wValue=0,
                wIndex=0,
                data_or_wLength=256
            )
            if result:
                ssid = bytes(result).decode('utf-8', errors='ignore').strip('\x00')
                print(f"[*] Current SSID might be: {ssid}")
                return ssid
        except Exception as e:
            print(f"[!] Could not read: {e}")
        
        return None
    
    def write_wifi_settings(self, ssid, password):
        """Attempt to write WiFi settings"""
        print(f"\n[*] Attempting to set WiFi:")
        print(f"    SSID: {ssid}")
        print(f"    Password: {password}")
        print()
        
        # Prepare SSID data
        ssid_bytes = ssid.encode('utf-8') + b'\x00'
        pwd_bytes = password.encode('utf-8') + b'\x00'
        
        # Try different vendor commands
        commands = [
            (0x91, ssid_bytes, "Set SSID (cmd 0x91)"),
            (0x92, pwd_bytes, "Set Password (cmd 0x92)"),
            (0x50, ssid_bytes, "Set SSID (cmd 0x50)"),
            (0x51, pwd_bytes, "Set Password (cmd 0x51)"),
        ]
        
        success_count = 0
        for cmd, data, desc in commands:
            try:
                print(f"[*] Trying: {desc}...")
                result = self.dev.ctrl_transfer(
                    bmRequestType=0x40,  # Host to device, vendor, device
                    bRequest=cmd,
                    wValue=0,
                    wIndex=0,
                    data_or_wLength=data
                )
                print(f"    Result: {result} bytes written")
                success_count += 1
            except usb.core.USBError as e:
                print(f"    Failed: {e}")
        
        if success_count > 0:
            print(f"\n[+] Sent {success_count} commands successfully")
            print("[!] Camera may need to be power cycled for changes to take effect")
            return True
        else:
            print("\n[!] All commands failed")
            return False


def main():
    print("=" * 60)
    print("Camera WiFi Configuration Tool")
    print("=" * 60)
    print()
    
    # Get new WiFi settings
    new_ssid = input("Enter new WiFi SSID [swp-012525]: ").strip() or "swp-012525"
    new_password = input("Enter WiFi password [12345678]: ").strip() or "12345678"
    
    print()
    confirm = input(f"Set WiFi to SSID='{new_ssid}' Password='{new_password}'? (y/n): ")
    if confirm.lower() != 'y':
        print("Cancelled.")
        return 1
    
    # Connect to camera
    config = PTCameraConfig()
    if not config.find_camera():
        print("\n[!] Could not connect to camera")
        print("\nTroubleshooting:")
        print("  1. Check camera is powered ON and connected via USB")
        print("  2. Install WinUSB driver using Zadig if needed")
        print("  3. Make sure no other software is using the camera")
        return 1
    
    # Try to read current settings
    config.read_wifi_settings()
    
    # Try to write new settings
    success = config.write_wifi_settings(new_ssid, new_password)
    
    print("\n" + "=" * 60)
    if success:
        print("Configuration commands sent!")
        print("\nNext steps:")
        print("  1. Power OFF the camera completely")
        print("  2. Wait 10 seconds")
        print("  3. Power ON the camera")
        print("  4. Camera should now connect to WiFi: " + new_ssid)
    else:
        print("Could not configure WiFi via USB")
        print("\nAlternative options:")
        print("  1. Use the drone's mobile app to change WiFi settings")
        print("  2. Create PC hotspot with SSID 'SBC_DB7887' (camera's current setting)")
        print("  3. Try USB webcam mode instead (no WiFi needed)")
    print("=" * 60)
    
    return 0 if success else 1


if __name__ == "__main__":
    try:
        sys.exit(main())
    except KeyboardInterrupt:
        print("\n\n[*] Cancelled by user")
        sys.exit(0)
