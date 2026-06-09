#!/usr/bin/env python3
"""
em_storage_test.py — EM Test Mass Storage Exerciser

Runs on the SOM (target). Writes 1024-byte test packets to a USB mass storage
device, reads them back, and validates every packet for CRC integrity, sequence
correctness, and payload pattern.  Intended for EMC compliance testing —
immunity (verify no bit errors under RF injection) and emissions (maximum USB
bus activity in both read and write directions).

Two files are created on the USB device:

  em_test_data.bin  — fixed-size binary ring buffer; written then read back
                      every cycle so real USB I/O occurs continuously.
  em_test_meta.log  — human-readable running log: error counts, rates,
                      per-error details, and a final PASS/FAIL summary.

Packet layout (1024 bytes, identical to em_stream_server.py):
  [0:4]       — sequence number, uint32 big-endian, wraps at 2^32
  [4:1020]    — 1016-byte payload, all 0xA5
  [1020:1024] — CRC32 of bytes [0:1020], uint32 big-endian

Page-cache bypass:
  After each write + fsync, posix_fadvise(FADV_DONTNEED) evicts the just-written
  pages from the OS page cache so the subsequent read actually goes to the USB
  device rather than being satisfied from RAM.

Usage:
  python3 em_storage_test.py
  python3 em_storage_test.py --mount /mnt/usb --file-size 64 --batch 64
  python3 em_storage_test.py --duration 3600

stdlib only — no external dependencies required.
"""

import argparse
import os
import signal
import struct
import sys
import time
import zlib
from datetime import datetime, timezone

# ── Constants ────────────────────────────────────────────────────────────────
PACKET_SIZE          = 1024
SEQ_LEN              = 4
PAYLOAD_LEN          = 1016
CRC_LEN              = 4
LOG_INTERVAL         = 5           # seconds between metadata log entries
DEFAULT_MOUNT        = '/mnt/usb'
DATA_FILENAME        = 'em_test_data.bin'
META_FILENAME        = 'em_test_meta.log'
DEFAULT_FILE_SIZE_MB = 64
DEFAULT_BATCH        = 64          # packets per write-then-read cycle

_PAYLOAD = bytes([0xA5] * PAYLOAD_LEN)


# ── Helpers ──────────────────────────────────────────────────────────────────
def build_packet(seq: int) -> bytes:
    """Build a single 1024-byte test packet."""
    header = struct.pack('>I', seq & 0xFFFFFFFF)
    body   = header + _PAYLOAD
    crc    = zlib.crc32(body) & 0xFFFFFFFF
    return body + struct.pack('>I', crc)


def validate_packet(pkt: bytes) -> tuple:
    """
    Validate one packet.
    Returns (seq, crc_fail, pattern_fail, bad_offset, exp_crc, got_crc).
    """
    seq      = struct.unpack_from('>I', pkt, 0)[0]
    body     = pkt[:1020]
    exp_crc  = zlib.crc32(body) & 0xFFFFFFFF
    got_crc  = struct.unpack_from('>I', pkt, 1020)[0]
    crc_fail = 0 if exp_crc == got_crc else 1

    pattern_fail = 0
    bad_offset   = -1
    for i, b in enumerate(pkt[4:1020]):
        if b != 0xA5:
            pattern_fail = 1
            bad_offset   = i
            break

    return seq, crc_fail, pattern_fail, bad_offset, exp_crc, got_crc


def ts() -> str:
    return time.strftime('%H:%M:%S')


def now_iso() -> str:
    dt = datetime.now(timezone.utc)
    return dt.strftime('%Y-%m-%dT%H:%M:%S.') + f'{dt.microsecond // 1000:03d}Z'


def format_duration(secs: float) -> str:
    h, rem = divmod(int(secs), 3600)
    m, s   = divmod(rem, 60)
    return f'{h:02d}:{m:02d}:{s:02d}'


# ── Storage test ─────────────────────────────────────────────────────────────
def run_storage_test(mount: str, file_size_mb: int, batch: int,
                     duration: int | None) -> None:
    data_path       = os.path.join(mount, DATA_FILENAME)
    meta_path       = os.path.join(mount, META_FILENAME)
    file_size_bytes = file_size_mb * 1024 * 1024
    packets_in_file = file_size_bytes // PACKET_SIZE

    print(f'[{ts()}] EM Storage Test starting')
    print(f'          Mount:     {mount}')
    print(f'          Data file: {data_path}  ({file_size_mb} MB, {packets_in_file:,} packet slots)')
    print(f'          Meta file: {meta_path}')
    print(f'          Batch:     {batch} packets ({batch * PACKET_SIZE // 1024} KB per cycle)')
    print(f'          Packet:    {PACKET_SIZE}B  [seq(4) | 0xA5x{PAYLOAD_LEN}({PAYLOAD_LEN}B) | CRC32(4)]')
    sys.stdout.flush()

    # ── Open files ───────────────────────────────────────────────────────────
    try:
        data_f = open(data_path, 'w+b', buffering=0)   # unbuffered binary r/w
    except OSError as e:
        print(f'ERROR: Cannot open {data_path}: {e}', file=sys.stderr)
        sys.exit(1)

    try:
        meta_f = open(meta_path, 'a', buffering=1, encoding='utf-8')
    except OSError as e:
        data_f.close()
        print(f'ERROR: Cannot open {meta_path}: {e}', file=sys.stderr)
        sys.exit(1)

    meta_f.write(f'# EM storage test started {now_iso()}\n')
    meta_f.write(f'# mount={mount}  file_size={file_size_mb}MB  '
                 f'batch={batch}  packet_size={PACKET_SIZE}B\n')
    meta_f.flush()

    _stop = [False]

    def _on_signal(sig, _frame):
        print(f'\n[{ts()}] Signal {sig} received — shutting down.')
        _stop[0] = True
        sys.stdout.flush()

    signal.signal(signal.SIGINT,  _on_signal)
    signal.signal(signal.SIGTERM, _on_signal)

    # ── Counters ─────────────────────────────────────────────────────────────
    total_written   = 0    # packets successfully written
    total_read      = 0    # packets read back and validated
    crc_errors      = 0
    pattern_errors  = 0
    seq_errors      = 0
    write_bytes_int = 0    # bytes written in current log interval
    read_bytes_int  = 0    # bytes read in current log interval
    interval_start  = time.monotonic()
    start_time      = time.monotonic()
    seq             = 0    # next packet sequence number to write
    file_pos        = 0    # current write position in data file (ring buffer)

    print(f'[{ts()}] Running — Ctrl-C to stop\n')
    sys.stdout.flush()

    try:
        while not _stop[0]:
            if duration is not None and (time.monotonic() - start_time) >= duration:
                break

            # ── Build batch (honour ring-buffer boundary) ─────────────────────
            slots_remaining = packets_in_file - (file_pos // PACKET_SIZE)
            this_batch      = min(batch, slots_remaining)
            if this_batch == 0:
                file_pos   = 0
                this_batch = min(batch, packets_in_file)

            # Pre-compute the first seq number of this batch (for readback check)
            batch_start_seq = seq

            buf = bytearray(this_batch * PACKET_SIZE)
            for i in range(this_batch):
                pkt = build_packet(seq)
                buf[i * PACKET_SIZE:(i + 1) * PACKET_SIZE] = pkt
                seq = (seq + 1) & 0xFFFFFFFF

            this_bytes = this_batch * PACKET_SIZE

            # ── Write ────────────────────────────────────────────────────────
            data_f.seek(file_pos)
            data_f.write(bytes(buf))
            os.fsync(data_f.fileno())
            write_bytes_int += this_bytes
            total_written   += this_batch

            # ── Drop page cache for this region so the read goes to the device ─
            try:
                os.posix_fadvise(data_f.fileno(), file_pos, this_bytes,
                                 os.POSIX_FADV_DONTNEED)
            except (AttributeError, OSError):
                pass   # non-critical; read may be partially cached but still valid

            # ── Read back & validate ─────────────────────────────────────────
            data_f.seek(file_pos)
            readback = data_f.read(this_bytes)
            read_bytes_int += len(readback)
            total_read     += this_batch

            for i in range(this_batch):
                pkt          = readback[i * PACKET_SIZE:(i + 1) * PACKET_SIZE]
                expected_seq = (batch_start_seq + i) & 0xFFFFFFFF
                got_seq, crc_fail, pat_fail, bad_off, exp_crc, got_crc = validate_packet(pkt)

                if got_seq != expected_seq:
                    seq_errors += 1
                    meta_f.write(f'{now_iso()} SEQ_MISMATCH '
                                 f'expected={expected_seq} got={got_seq} '
                                 f'(file_pos={file_pos + i * PACKET_SIZE})\n')

                if crc_fail:
                    crc_errors += 1
                    meta_f.write(f'{now_iso()} CRC_FAIL seq={got_seq} '
                                 f'expected=0x{exp_crc:08X} got=0x{got_crc:08X} '
                                 f'(file_pos={file_pos + i * PACKET_SIZE})\n')

                if pat_fail:
                    pattern_errors += 1
                    bad_byte = pkt[4 + bad_off]
                    meta_f.write(f'{now_iso()} PATTERN_FAIL seq={got_seq} '
                                 f'offset={bad_off} expected=0xA5 '
                                 f'got=0x{bad_byte:02X} '
                                 f'(file_pos={file_pos + i * PACKET_SIZE})\n')

            file_pos += this_bytes

            # ── Periodic status (stdout + meta log) ──────────────────────────
            now = time.monotonic()
            elapsed_int = now - interval_start
            if elapsed_int >= LOG_INTERVAL:
                elapsed      = now - start_time
                w_rate       = write_bytes_int / elapsed_int / 1_000_000
                r_rate       = read_bytes_int  / elapsed_int / 1_000_000
                total_errors = crc_errors + pattern_errors + seq_errors

                sys.stdout.write(
                    f'\r[{format_duration(elapsed)}] '
                    f'Written: {total_written:>9,} pkts | '
                    f'W: {w_rate:5.1f} MB/s  R: {r_rate:5.1f} MB/s | '
                    f'Errors: {total_errors} '
                    f'(CRC:{crc_errors} Pat:{pattern_errors} Seq:{seq_errors})'
                )
                sys.stdout.flush()

                meta_f.write(
                    f'{now_iso()} elapsed={format_duration(elapsed)} '
                    f'written={total_written} read={total_read} '
                    f'crc_errors={crc_errors} pattern_errors={pattern_errors} '
                    f'seq_errors={seq_errors} '
                    f'w_rate={w_rate:.1f}MB/s r_rate={r_rate:.1f}MB/s\n'
                )
                meta_f.flush()

                write_bytes_int = 0
                read_bytes_int  = 0
                interval_start  = now

    except OSError as exc:
        print(f'\nI/O error: {exc}', file=sys.stderr)
        # Device may already be gone — best-effort log then exit
        try:
            meta_f.write(f'# INTERRUPTED {now_iso()} {exc}\n')
            meta_f.flush()
        except OSError:
            pass
    finally:
        try:
            data_f.close()
        except OSError:
            pass
        try:
            meta_f.close()
        except OSError:
            pass

    # ── Final summary ─────────────────────────────────────────────────────────
    elapsed      = time.monotonic() - start_time
    total_errors = crc_errors + pattern_errors + seq_errors
    result       = 'PASS' if total_errors == 0 else 'FAIL'

    print(f'\n')
    print('=' * 50)
    print('  EM Storage Test Summary')
    print('=' * 50)
    print(f'  Duration:        {format_duration(elapsed)}')
    print(f'  Packets written: {total_written:,}')
    print(f'  Packets read:    {total_read:,}')
    print(f'  CRC errors:      {crc_errors}')
    print(f'  Pattern errors:  {pattern_errors}')
    print(f'  Seq errors:      {seq_errors}')
    print(f'  Total errors:    {total_errors}')
    print(f'  Result:          {result}')
    print('=' * 50)
    print(f'  Data file:  {data_path}')
    print(f'  Meta log:   {meta_path}')

    # Append final result to meta log
    try:
        with open(meta_path, 'a', encoding='utf-8') as mf:
            mf.write(
                f'# FINAL {now_iso()} duration={format_duration(elapsed)} '
                f'written={total_written} read={total_read} '
                f'crc_errors={crc_errors} pattern_errors={pattern_errors} '
                f'seq_errors={seq_errors} result={result}\n'
            )
    except OSError:
        pass

    sys.exit(0 if result == 'PASS' else 1)


# ── Entry point ───────────────────────────────────────────────────────────────
def main() -> None:
    parser = argparse.ArgumentParser(
        description='EM Storage Test — write/read/verify packets on USB mass storage for EMC testing.',
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog=(
            'Examples:\n'
            '  python3 em_storage_test.py\n'
            '  python3 em_storage_test.py --mount /mnt/usb --file-size 64\n'
            '  python3 em_storage_test.py --batch 128 --duration 3600\n'
        ),
    )
    parser.add_argument(
        '--mount', default=DEFAULT_MOUNT,
        help=f'USB mass storage mount point (default: {DEFAULT_MOUNT})',
    )
    parser.add_argument(
        '--file-size', type=int, default=DEFAULT_FILE_SIZE_MB,
        metavar='MB',
        help=f'Size of data ring-buffer file in MB (default: {DEFAULT_FILE_SIZE_MB})',
    )
    parser.add_argument(
        '--batch', type=int, default=DEFAULT_BATCH,
        help=f'Packets per write-then-read cycle (default: {DEFAULT_BATCH})',
    )
    parser.add_argument(
        '--duration', type=int, default=None,
        metavar='SECS',
        help='Stop after this many seconds (default: run until Ctrl-C)',
    )
    args = parser.parse_args()

    if not os.path.isdir(args.mount):
        print(f'ERROR: Mount point {args.mount!r} not found or not a directory.',
              file=sys.stderr)
        print(f'       Is the USB stick mounted? Try: mount /dev/sda1 {args.mount}',
              file=sys.stderr)
        sys.exit(1)

    run_storage_test(args.mount, args.file_size, args.batch, args.duration)


if __name__ == '__main__':
    main()
