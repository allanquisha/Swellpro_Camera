#!/usr/bin/env python3
"""
SharkX Drone Camera Finder and Viewer
Discovers and connects to drone cameras via USB or network
"""

import socket
import subprocess
import sys
from typing import List, Tuple
import time

# Try to import optional libraries
try:
    import cv2
    HAS_OPENCV = True
except ImportError:
    HAS_OPENCV = False
    print("OpenCV not installed. USB camera viewing will be limited.")

try:
    import serial.tools.list_ports
    HAS_SERIAL = True
except ImportError:
    HAS_SERIAL = False
    print("pyserial not installed. COM port detection will be limited.")


class CameraFinder:
    """Find and connect to SharkX drone cameras"""
    
    # Known camera identifiers
    USB_VENDOR_ID = 0x04fc
    USB_PRODUCT_ID = 0x5380
    
    # Common ports for camera streaming
    COMMON_RTSP_PORTS = [554, 8554]
    COMMON_HTTP_PORTS = [80, 8080, 8000, 8888]
    COMMON_UDP_PORTS = [5600, 5000, 5004, 8000]
    
    # Common IP ranges for drones/cameras
    COMMON_IP_RANGES = [
        "192.168.1.{}",
        "192.168.0.{}",
        "192.168.2.{}",
        "192.168.42.{}",
        "192.168.43.{}",
        "10.0.0.{}",
    ]
    
    def __init__(self):
        self.found_cameras = []
    
    def scan_usb_cameras(self) -> List[dict]:
        """Scan for USB cameras"""
        print("\n[*] Scanning for USB cameras...")
        usb_cameras = []
        
        if HAS_OPENCV:
            # Try OpenCV camera enumeration (0-10)
            for index in range(10):
                cap = cv2.VideoCapture(index)
                if cap.isOpened():
                    ret, frame = cap.read()
                    if ret:
                        usb_cameras.append({
                            'type': 'USB',
                            'index': index,
                            'method': 'opencv',
                            'device': f'Camera {index}'
                        })
                        print(f"  [+] Found USB camera at index {index}")
                    cap.release()
        
        # Check for SharkX specific USB device
        try:
            import usb.core
            dev = usb.core.find(idVendor=self.USB_VENDOR_ID, idProduct=self.USB_PRODUCT_ID)
            if dev:
                usb_cameras.append({
                    'type': 'USB',
                    'vendor_id': hex(self.USB_VENDOR_ID),
                    'product_id': hex(self.USB_PRODUCT_ID),
                    'method': 'pyusb',
                    'device': 'SharkX Camera'
                })
                print(f"  [+] Found SharkX USB camera (VID: {hex(self.USB_VENDOR_ID)}, PID: {hex(self.USB_PRODUCT_ID)})")
        except Exception as e:
            pass
        
        return usb_cameras
    
    def scan_com_ports(self) -> List[dict]:
        """Scan for cameras on COM/serial ports"""
        print("\n[*] Scanning COM ports...")
        com_ports = []
        
        if HAS_SERIAL:
            ports = serial.tools.list_ports.comports()
            for port in ports:
                com_ports.append({
                    'type': 'COM',
                    'port': port.device,
                    'description': port.description,
                    'hwid': port.hwid
                })
                print(f"  [+] Found COM port: {port.device} - {port.description}")
        else:
            print("  [!] pyserial not installed. Install with: pip install pyserial")
        
        return com_ports
    
    def is_port_open(self, ip: str, port: int, timeout: float = 0.5) -> bool:
        """Check if a port is open on the given IP"""
        try:
            sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
            sock.settimeout(timeout)
            result = sock.connect_ex((ip, port))
            sock.close()
            return result == 0
        except:
            return False
    
    def scan_network_cameras(self, ip_range: List[str] = None, quick_scan: bool = True) -> List[dict]:
        """Scan network for camera endpoints"""
        print("\n[*] Scanning network for cameras...")
        print("    This may take a few minutes...")
        
        network_cameras = []
        
        if ip_range is None:
            ip_range = self.COMMON_IP_RANGES
        
        # Determine scan range
        scan_range = range(1, 11) if quick_scan else range(1, 255)
        
        for ip_pattern in ip_range:
            for i in scan_range:
                ip = ip_pattern.format(i)
                
                # Check RTSP ports
                for port in self.COMMON_RTSP_PORTS:
                    if self.is_port_open(ip, port, timeout=0.3):
                        network_cameras.append({
                            'type': 'Network',
                            'ip': ip,
                            'port': port,
                            'protocol': 'RTSP',
                            'url': f'rtsp://{ip}:{port}/stream'
                        })
                        print(f"  [+] Found RTSP camera at {ip}:{port}")
                
                # Check HTTP ports
                for port in self.COMMON_HTTP_PORTS:
                    if self.is_port_open(ip, port, timeout=0.3):
                        network_cameras.append({
                            'type': 'Network',
                            'ip': ip,
                            'port': port,
                            'protocol': 'HTTP',
                            'url': f'http://{ip}:{port}'
                        })
                        print(f"  [+] Found HTTP service at {ip}:{port}")
        
        return network_cameras
    
    def test_udp_stream(self, port: int = 5600) -> dict:
        """Test for UDP video stream on a specific port"""
        print(f"\n[*] Listening for UDP stream on port {port}...")
        try:
            sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
            sock.settimeout(5.0)
            sock.bind(('', port))
            
            print(f"  [*] Waiting for data on UDP port {port}...")
            data, addr = sock.recvfrom(65536)
            sock.close()
            
            if data:
                print(f"  [+] Received UDP stream from {addr[0]}:{addr[1]}")
                return {
                    'type': 'UDP',
                    'ip': addr[0],
                    'port': port,
                    'source_port': addr[1]
                }
        except socket.timeout:
            print(f"  [-] No UDP stream detected on port {port}")
            sock.close()
        except Exception as e:
            print(f"  [!] Error: {e}")
        
        return None
    
    def view_usb_camera(self, camera_index: int = 0):
        """View USB camera stream"""
        if not HAS_OPENCV:
            print("[!] OpenCV required for viewing. Install with: pip install opencv-python")
            return
        
        print(f"\n[*] Opening USB camera {camera_index}...")
        print("    Press 'q' to quit")
        
        cap = cv2.VideoCapture(camera_index)
        
        if not cap.isOpened():
            print(f"[!] Could not open camera {camera_index}")
            return
        
        while True:
            ret, frame = cap.read()
            if not ret:
                print("[!] Failed to grab frame")
                break
            
            cv2.imshow(f'SharkX Camera {camera_index}', frame)
            
            if cv2.waitKey(1) & 0xFF == ord('q'):
                break
        
        cap.release()
        cv2.destroyAllWindows()
    
    def view_rtsp_stream(self, url: str):
        """View RTSP camera stream"""
        if not HAS_OPENCV:
            print("[!] OpenCV required for viewing. Install with: pip install opencv-python")
            return
        
        print(f"\n[*] Opening RTSP stream: {url}")
        print("    Press 'q' to quit")
        
        cap = cv2.VideoCapture(url)
        
        if not cap.isOpened():
            print(f"[!] Could not open stream: {url}")
            return
        
        while True:
            ret, frame = cap.read()
            if not ret:
                print("[!] Failed to grab frame")
                break
            
            cv2.imshow('SharkX Camera Stream', frame)
            
            if cv2.waitKey(1) & 0xFF == ord('q'):
                break
        
        cap.release()
        cv2.destroyAllWindows()
    
    def generate_connection_urls(self, cameras: List[dict]) -> List[str]:
        """Generate possible connection URLs from found cameras"""
        urls = []
        
        for cam in cameras:
            if cam.get('protocol') == 'RTSP':
                urls.append(cam['url'])
                # Try common RTSP stream paths
                ip_port = f"{cam['ip']}:{cam['port']}"
                urls.extend([
                    f"rtsp://{ip_port}/live",
                    f"rtsp://{ip_port}/stream",
                    f"rtsp://{ip_port}/video",
                    f"rtsp://{ip_port}/h264",
                    f"rtsp://{ip_port}/cam/realmonitor?channel=1&subtype=0",
                ])
            elif cam.get('protocol') == 'HTTP':
                urls.append(cam['url'])
                # Try common mjpeg stream paths
                urls.extend([
                    f"{cam['url']}/video",
                    f"{cam['url']}/stream",
                    f"{cam['url']}/mjpeg",
                    f"{cam['url']}/video.mjpg",
                ])
        
        return urls


def main():
    print("=" * 60)
    print("SharkX Drone Camera Finder and Viewer")
    print("=" * 60)
    
    finder = CameraFinder()
    
    # Scan for cameras
    usb_cams = finder.scan_usb_cameras()
    com_ports = finder.scan_com_ports()
    
    print("\n" + "=" * 60)
    print("Quick network scan? (y/N): ", end='')
    try:
        do_network_scan = input().strip().lower() == 'y'
    except:
        do_network_scan = False
    
    network_cams = []
    if do_network_scan:
        network_cams = finder.scan_network_cameras(quick_scan=True)
    
    # Check for UDP stream
    print("\n" + "=" * 60)
    print("Listen for UDP stream? (y/N): ", end='')
    try:
        do_udp = input().strip().lower() == 'y'
    except:
        do_udp = False
    
    if do_udp:
        udp_cam = finder.test_udp_stream(5600)
        if udp_cam:
            network_cams.append(udp_cam)
    
    # Display results
    print("\n" + "=" * 60)
    print("SCAN RESULTS")
    print("=" * 60)
    
    all_cameras = usb_cams + com_ports + network_cams
    
    if not all_cameras:
        print("[!] No cameras found")
        print("\nTroubleshooting:")
        print("  1. Ensure camera is powered on and connected")
        print("  2. Check USB connection")
        print("  3. Verify camera is on the same network")
        print("  4. Try connecting to camera WiFi hotspot (usually 192.168.42.1 or 192.168.43.1)")
        print("\nInstall required libraries:")
        print("  pip install opencv-python pyserial pyusb")
        return
    
    for i, cam in enumerate(all_cameras, 1):
        print(f"\n[{i}] {cam['type']} Camera:")
        for key, value in cam.items():
            if key != 'type':
                print(f"    {key}: {value}")
    
    # Offer to view camera
    if usb_cams:
        print("\n" + "=" * 60)
        print("View USB camera? Enter camera number (or press Enter to skip): ", end='')
        try:
            choice = input().strip()
            if choice:
                cam_num = int(choice) - 1
                if 0 <= cam_num < len(usb_cams):
                    if 'index' in usb_cams[cam_num]:
                        finder.view_usb_camera(usb_cams[cam_num]['index'])
        except:
            pass
    
    # Display connection URLs for network cameras
    if network_cams:
        print("\n" + "=" * 60)
        print("POSSIBLE CONNECTION URLS:")
        print("=" * 60)
        urls = finder.generate_connection_urls(network_cams)
        for url in urls:
            print(f"  {url}")
        
        print("\n" + "=" * 60)
        print("Test RTSP URL? Enter URL (or press Enter to skip): ", end='')
        try:
            url = input().strip()
            if url:
                finder.view_rtsp_stream(url)
        except:
            pass


if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        print("\n\n[*] Scan interrupted by user")
        sys.exit(0)
