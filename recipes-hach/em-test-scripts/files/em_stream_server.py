#!/usr/bin/env python3
"""
em_stream_server.py — EM Test Stream Server

Runs on the SOM (target). Streams 1024-byte test packets over TCP to the
PC-side validator for EMC compliance testing (immunity + emissions).

Packet layout (1024 bytes):
  [0:4]    — sequence number, uint32 big-endian, wraps at 2^32
  [4:1020] — 1016-byte payload, all 0xA5
  [1020:1024] — CRC32 of bytes [0:1020], uint32 big-endian

Usage:
  python3 em_stream_server.py
  python3 em_stream_server.py --port 9900

stdlib only — no external dependencies required.
"""

import argparse
import signal
import socket
import struct
import sys
import time
import zlib

# ── Constants ────────────────────────────────────────────────────────────────
PACKET_SIZE   = 1024
SEQ_LEN       = 4
PAYLOAD_LEN   = 1016
CRC_LEN       = 4
LOG_INTERVAL  = 5          # seconds between progress logs
LISTEN_PORT   = 9900

_PAYLOAD = bytes([0xA5] * PAYLOAD_LEN)


# ── Helpers ──────────────────────────────────────────────────────────────────
def build_packet(seq: int) -> bytes:
    """Build a single 1024-byte test packet."""
    header = struct.pack('>I', seq & 0xFFFFFFFF)
    body   = header + _PAYLOAD
    crc    = zlib.crc32(body) & 0xFFFFFFFF
    return body + struct.pack('>I', crc)


def get_local_ips() -> list:
    """Return candidate IPv4 addresses this server is reachable at."""
    ips = set()
    # UDP connect trick — reveals IP for each likely route
    for probe in ('192.168.7.1', '10.255.255.255'):
        try:
            with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as s:
                s.connect((probe, 1))  # no packets sent
                ips.add(s.getsockname()[0])
        except OSError:
            pass
    # Also try gethostbyname in case DNS/hosts resolves the hostname
    try:
        addr = socket.gethostbyname(socket.gethostname())
        if not addr.startswith('127.'):
            ips.add(addr)
    except OSError:
        pass
    return sorted(ips)


def ts() -> str:
    return time.strftime('%H:%M:%S')


# ── Server ───────────────────────────────────────────────────────────────────
def run_server(port: int) -> None:
    server = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    server.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    server.bind(('0.0.0.0', port))
    server.listen(1)

    ips = get_local_ips()
    print(f"[{ts()}] EM Stream Server started on port {port}")
    if ips:
        print(f"          Reachable at: {', '.join(f'{ip}:{port}' for ip in ips)}")
    print(f"          Packet: {PACKET_SIZE}B  [seq(4) | 0xA5x{PAYLOAD_LEN}({PAYLOAD_LEN}B) | CRC32(4)]")
    print(f"          Waiting for client...")
    sys.stdout.flush()

    _running = [True]

    def _on_signal(sig, _frame):
        print(f"\n[{ts()}] Signal {sig} received — shutting down.")
        _running[0] = False
        server.close()
        sys.stdout.flush()

    signal.signal(signal.SIGINT,  _on_signal)
    signal.signal(signal.SIGTERM, _on_signal)

    while _running[0]:
        try:
            conn, addr = server.accept()
        except OSError:
            break

        conn.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
        print(f"[{ts()}] Client connected: {addr[0]}:{addr[1]}")
        sys.stdout.flush()

        seq             = 0
        total_sent      = 0
        interval_start  = time.monotonic()
        interval_count  = 0

        try:
            while _running[0]:
                conn.sendall(build_packet(seq))
                seq            = (seq + 1) & 0xFFFFFFFF
                total_sent    += 1
                interval_count += 1

                elapsed = time.monotonic() - interval_start
                if elapsed >= LOG_INTERVAL:
                    rate = (interval_count * PACKET_SIZE) / elapsed / 1_000_000
                    print(f"[{ts()}] Sent {total_sent:>10,} pkts total | "
                          f"Rate: {rate:5.1f} MB/s | Seq: {seq}")
                    sys.stdout.flush()
                    interval_start = time.monotonic()
                    interval_count = 0

        except (OSError, BrokenPipeError, ConnectionResetError) as exc:
            print(f"[{ts()}] Client disconnected: {exc}")
        finally:
            conn.close()
            print(f"[{ts()}] Session ended. Total sent: {total_sent:,} packets "
                  f"({total_sent * PACKET_SIZE / 1_000_000:.1f} MB)")
            sys.stdout.flush()

    print(f"[{ts()}] Server stopped.")


# ── Entry point ───────────────────────────────────────────────────────────────
def main() -> None:
    parser = argparse.ArgumentParser(
        description='EM Stream Server — streams test packets over TCP for EMC compliance testing.',
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog=(
            'Examples:\n'
            '  python3 em_stream_server.py\n'
            '  python3 em_stream_server.py --port 9900\n'
        ),
    )
    parser.add_argument(
        '--port', type=int, default=LISTEN_PORT,
        help=f'TCP port to listen on (default: {LISTEN_PORT})',
    )
    args = parser.parse_args()
    run_server(args.port)


if __name__ == '__main__':
    main()
