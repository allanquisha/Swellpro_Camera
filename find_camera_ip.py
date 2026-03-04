#!/usr/bin/env python3
"""
SharkX Camera Network Scanner
Find the camera on your network for VLC streaming
"""

import socket
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor, as_completed

# Common camera/drone IP addresses
COMMON_CAMERA_IPS = [
    "192.168.1.1",
    "192.168.0.1",
    "192.168.2.1",
    "192.168.42.1",   # Common for drone cameras
    "192.168.43.1",   # Common for drone cameras
    "192.168.10.1",
    "192.168.100.1",
    "192.168.144.1",
    "10.0.0.1",
    "172.16.0.1",
]

# Common streaming ports
STREAMING_PORTS = {
    554: "RTSP",
    8554: "RTSP Alt",
    80: "HTTP",
    8080: "HTTP Alt",
    8000: "HTTP/UDP",
    5600: "UDP Stream",
    5000: "UDP Stream",
    1935: "RTMР",
}

def check_port(ip, port, timeout=0.5):
    """Check if a port is open"""
    try:
        sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        sock.settimeout(timeout)
        result = sock.connect_ex((ip, port))
        sock.close()
        return result == 0
    except:
        return False

def scan_ip(ip):
    """Scan an IP for open streaming ports"""
    results = []
    for port, service in STREAMING_PORTS.items():
        if check_port(ip, port):
            results.append((ip, port, service))
    return results

def get_local_ip():
    """Get local machine IP address"""
    try:
        s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        s.connect(("8.8.8.8", 80))
        local_ip = s.getsockname()[0]
        s.close()
        return local_ip
    except:
        return "Unable to determine"

def scan_network_range(base_ip, start=1, end=255):
    """Scan a range of IPs"""
    results = []
    base = '.'.join(base_ip.split('.')[:-1])
    
    print(f"[*] Scanning {base}.{start}-{end}...")
    
    with ThreadPoolExecutor(max_workers=50) as executor:
        futures = {executor.submit(scan_ip, f"{base}.{i}"): i for i in range(start, end + 1)}
        
        for future in as_completed(futures):
            result = future.result()
            if result:
                results.extend(result)
                for ip, port, service in result:
                    print(f"[+] Found: {ip}:{port} ({service})")
    
    return results

def generate_vlc_urls(ip, port):
    """Generate possible VLC streaming URLs"""
    urls = []
    
    if port in [554, 8554]:  # RTSP
        urls.extend([
            f"rtsp://{ip}:{port}/",
            f"rtsp://{ip}:{port}/live",
            f"rtsp://{ip}:{port}/stream",
            f"rtsp://{ip}:{port}/video",
            f"rtsp://{ip}:{port}/h264",
            f"rtsp://{ip}:{port}/stream1",
            f"rtsp://{ip}:{port}/av_stream",
            f"rtsp://{ip}:{port}/ch0",
            f"rtsp://{ip}:{port}/cam/realmonitor?channel=1&subtype=0",
        ])
    
    if port in [80, 8080, 8000]:  # HTTP
        urls.extend([
            f"http://{ip}:{port}/",
            f"http://{ip}:{port}/video",
            f"http://{ip}:{port}/stream",
            f"http://{ip}:{port}/video.mjpg",
            f"http://{ip}:{port}/video.h264",
            f"http://{ip}:{port}/live",
        ])
    
    if port in [5600, 5000]:  # UDP
        urls.extend([
            f"udp://@:{port}",
            f"udp://@{ip}:{port}",
        ])
    
    return urls

def main():
    print("=" * 70)
    print("SharkX Camera Network Scanner")
    print("=" * 70)
    print()
    
    local_ip = get_local_ip()
    print(f"[*] Your computer's IP: {local_ip}")
    print()
    
    print("[*] Checking common camera IP addresses...")
    print()
    
    found_cameras = []
    
    # Check common IPs first
    for ip in COMMON_CAMERA_IPS:
        results = scan_ip(ip)
        if results:
            found_cameras.extend(results)
            for ip, port, service in results:
                print(f"[+] Found: {ip}:{port} ({service})")
    
    print()
    
    # Ask if user wants to scan local network
    if local_ip != "Unable to determine":
        try:
            print(f"[?] Scan your local network ({'.'.join(local_ip.split('.')[:-1])}.0/24)? (y/N): ", end='')
            response = input().strip().lower()
            
            if response == 'y':
                print()
                local_results = scan_network_range(local_ip, 1, 254)
                found_cameras.extend(local_results)
        except:
            pass
    
    print()
    print("=" * 70)
    print("SCAN RESULTS")
    print("=" * 70)
    print()
    
    if not found_cameras:
        print("[!] No camera found on the network")
        print()
        print("Troubleshooting:")
        print("  1. Make sure camera/drone is powered on")
        print("  2. Connect to camera's WiFi hotspot (check for SSIDs like 'SharkX', 'Drone', etc.)")
        print("  3. Camera might use a different IP - common ones:")
        for ip in COMMON_CAMERA_IPS:
            print(f"     - {ip}")
        print("  4. Check if wireless transmission module is powered")
        print("  5. Try 5.8GHz may need receiver hardware)")
        print()
        return
    
    # Display all VLC URLs
    print("[*] Camera(s) found! Try these URLs in VLC:")
    print()
    
    for ip, port, service in found_cameras:
        print(f"[{ip}:{port}] {service}")
        urls = generate_vlc_urls(ip, port)
        for url in urls:
            print(f"  • {url}")
        print()
    
    print("=" * 70)
    print("HOW TO USE WITH VLC")
    print("=" * 70)
    print()
    print("Method 1: File Menu")
    print("  1. Open VLC Media Player")
    print("  2. Media → Open Network Stream (or Ctrl+N)")
    print("  3. Paste one of the URLs above")
    print("  4. Click Play")
    print()
    print("Method 2: Command Line")
    print("  vlc <URL>")
    print()
    print("Example:")
    if found_cameras:
        ip, port, service = found_cameras[0]
        if port in [554, 8554]:
            example_url = f"rtsp://{ip}:{port}/stream"
        elif port in [5600, 5000]:
            example_url = f"udp://@:{port}"
        else:
            example_url = f"http://{ip}:{port}/video"
        print(f"  vlc {example_url}")
    print()
    
    print("=" * 70)
    print("QUICK TEST")
    print("=" * 70)
    print()
    
    # Try to open VLC automatically
    if found_cameras:
        try:
            print("[?] Try to open first URL in VLC now? (y/N): ", end='')
            response = input().strip().lower()
            
            if response == 'y':
                ip, port, service = found_cameras[0]
                urls = generate_vlc_urls(ip, port)
                if urls:
                    test_url = urls[0]
                    print(f"[*] Opening: {test_url}")
                    
                    try:
                        # Try to launch VLC
                        subprocess.Popen(['vlc', test_url], 
                                       stdout=subprocess.DEVNULL, 
                                       stderr=subprocess.DEVNULL)
                        print("[+] VLC launched!")
                    except FileNotFoundError:
                        print("[!] VLC not found in PATH")
                        print(f"[*] Manually open VLC and try: {test_url}")
        except:
            pass
    
    print()
    print("[*] If none of the URLs work:")
    print("  - Camera may need authentication (username/password)")
    print("  - Try adding credentials: rtsp://admin:admin@IP:PORT/stream")
    print("  - Check camera's manual or settings for streaming URL")
    print("  - Some cameras need to be put in streaming mode first")
    print()

if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        print("\n\n[*] Scan interrupted")
    except Exception as e:
        print(f"\n[!] Error: {e}")
        import traceback
        traceback.print_exc()
