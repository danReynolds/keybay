#!/usr/bin/env python3
"""Compare pub archives by package contents, ignoring volatile timestamps.

Parses the gzip stream and 512-byte POSIX USTAR / PAX tar blocks directly so
that Python ``tarfile`` vs Dart ``package:tar`` parser differentials (such as
PAX ``path`` vs GNU ``LongName`` precedence, concatenated gzip streams,
trailing tar records after EOF zero blocks, or unbounded extended headers)
cannot bypass release auditing.
"""

from __future__ import annotations

import hashlib
import io
import pathlib
import sys
import zlib
from typing import BinaryIO

_MAX_MEMBERS = 10_000
_MAX_CONTENT_BYTES = 256 * 1024 * 1024
_MAX_DECOMPRESSED_BYTES = _MAX_CONTENT_BYTES + 16 * 1024 * 1024
_MAX_PAX_BYTES = 2048
_CHUNK_BYTES = 64 * 1024
_BLOCK_BYTES = 512
_ZERO_BLOCK = b"\x00" * _BLOCK_BYTES
_ALLOWED_PAX_KEYS = frozenset({"path", "size", "mtime", "uid", "gid", "uname", "gname"})


class ArchiveError(ValueError):
    """The archive is malformed or contains an unsafe member."""


def _field(sink: BinaryIO, value: bytes) -> None:
    sink.write(len(value).to_bytes(8, "big"))
    sink.write(value)


class _SingleGzipStream:
    """Reads exactly one bounded RFC 1952 gzip member; rejects trailing bytes."""

    def __init__(self, raw: BinaryIO) -> None:
        self._raw = raw
        self._decomp = zlib.decompressobj(16 + zlib.MAX_WBITS)
        self._buf = bytearray()
        self._eof = False
        self._total = 0

    def _fill(self, needed: int) -> None:
        while len(self._buf) < needed and not self._eof:
            if self._decomp.eof:
                if self._decomp.unused_data or self._raw.read(1):
                    raise ArchiveError("trailing data after gzip stream EOF")
                self._eof = True
                break
            chunk = self._raw.read(_CHUNK_BYTES)
            if not chunk:
                tail = self._decomp.flush()
                if tail:
                    self._total += len(tail)
                    if self._total > _MAX_DECOMPRESSED_BYTES:
                        raise ArchiveError("decompressed archive exceeds safety limit")
                    self._buf.extend(tail)
                if not self._decomp.eof:
                    raise ArchiveError("truncated gzip stream")
                self._eof = True
                break
            try:
                out = self._decomp.decompress(chunk, _MAX_DECOMPRESSED_BYTES - self._total + 1)
            except zlib.error as error:
                raise ArchiveError(f"invalid gzip stream: {error}") from error
            self._total += len(out)
            if self._total > _MAX_DECOMPRESSED_BYTES:
                raise ArchiveError("decompressed archive exceeds safety limit")
            self._buf.extend(out)
            if self._decomp.unconsumed_tail:
                raise ArchiveError("decompressed archive exceeds safety limit")
            if self._decomp.eof:
                if self._decomp.unused_data or self._raw.read(1):
                    raise ArchiveError("trailing data after gzip stream EOF")
                self._eof = True

    def read_exact(self, n: int) -> bytes:
        self._fill(n)
        if len(self._buf) < n:
            raise ArchiveError("unexpected EOF in tar stream")
        data = bytes(self._buf[:n])
        del self._buf[:n]
        return data

    def read_block_or_eof(self) -> bytes | None:
        self._fill(_BLOCK_BYTES)
        if not self._buf:
            return None
        if len(self._buf) < _BLOCK_BYTES:
            raise ArchiveError("truncated 512-byte tar block")
        data = bytes(self._buf[:_BLOCK_BYTES])
        del self._buf[:_BLOCK_BYTES]
        return data


def _parse_octal(field: bytes, label: str) -> int:
    raw = field.rstrip(b"\x00 ")
    if not raw:
        return 0
    if raw[0] & 0x80:
        raise ArchiveError(f"unsupported base-256 numeric {label}")
    raw = raw.lstrip(b" ")
    if not raw or any(b < ord("0") or b > ord("7") for b in raw):
        raise ArchiveError(f"invalid octal {label}: {field!r}")
    return int(raw, 8)


def _parse_strict_decimal(raw: bytes, label: str, *, allow_zero: bool = True) -> int:
    if not raw or any(b < ord("0") or b > ord("9") for b in raw):
        raise ArchiveError(f"invalid decimal {label}")
    if len(raw) > 1 and raw[0] == ord("0"):
        raise ArchiveError(f"leading zero in decimal {label}")
    value = int(raw, 10)
    if not allow_zero and value == 0:
        raise ArchiveError(f"zero {label} is not allowed")
    return value


def _verify_header_checksum(block: bytes) -> None:
    expected = _parse_octal(block[148:156], "checksum")
    computed = sum(block[:148]) + (8 * 0x20) + sum(block[156:])
    if computed != expected:
        raise ArchiveError("invalid tar header checksum")


def _parse_pax(payload: bytes) -> dict[str, str]:
    headers: dict[str, str] = {}
    offset = 0
    total = len(payload)
    while offset < total:
        space = payload.find(b" ", offset)
        if space <= offset:
            raise ArchiveError("malformed PAX header length")
        record_len = _parse_strict_decimal(
            payload[offset:space], "PAX record length", allow_zero=False
        )
        if record_len < 4 or offset + record_len > total:
            raise ArchiveError("PAX record length out of bounds")
        record = payload[space + 1 : offset + record_len]
        if not record.endswith(b"\n"):
            raise ArchiveError("PAX record missing newline")
        record = record[:-1]
        eq = record.find(b"=")
        if eq <= 0:
            raise ArchiveError("malformed PAX key/value")
        try:
            key = record[:eq].decode("utf-8")
            value = record[eq + 1 :].decode("utf-8")
        except UnicodeDecodeError as error:
            raise ArchiveError("non-UTF-8 PAX header") from error
        if key not in _ALLOWED_PAX_KEYS:
            raise ArchiveError(f"disallowed PAX header key: {key!r}")
        if key in headers:
            raise ArchiveError(f"duplicate PAX header key: {key!r}")
        headers[key] = value
        offset += record_len
    return headers


def _ustar_name(block: bytes) -> str:
    raw_name = block[0:100].split(b"\x00", 1)[0]
    raw_prefix = block[345:500].split(b"\x00", 1)[0]
    raw = (raw_prefix + b"/" + raw_name) if raw_prefix else raw_name
    try:
        return raw.decode("utf-8")
    except UnicodeDecodeError as error:
        raise ArchiveError("non-UTF-8 archive member path") from error


def canonical_identity(path: pathlib.Path) -> bytes:
    """Serialize every path, type, mode, and file digest in a safe archive."""
    records: dict[str, tuple[bytes, int, int, bytes]] = {}
    total_bytes = 0
    member_count = 0
    pending_pax: dict[str, str] | None = None
    try:
        with path.open("rb") as raw:
            stream = _SingleGzipStream(raw)
            while True:
                block = stream.read_block_or_eof()
                if block is None:
                    if pending_pax is not None:
                        raise ArchiveError("dangling PAX header at archive EOF")
                    break
                if block == _ZERO_BLOCK:
                    if pending_pax is not None:
                        raise ArchiveError("dangling PAX header before EOF block")
                    # Every remaining block through gzip EOF must be all-zero padding.
                    while True:
                        pad = stream.read_block_or_eof()
                        if pad is None:
                            break
                        if pad != _ZERO_BLOCK:
                            raise ArchiveError(
                                "non-zero data after tar EOF zero block"
                            )
                    break

                _verify_header_checksum(block)
                # Require POSIX USTAR magic (accepting Dart package:tar's
                # `ustar\00 ` and standard `ustar\000`) so GNU/v7 header
                # overlays on bytes 345..500 cannot create parser differentials.
                if block[257:263] != b"ustar\x00" or block[263:265] not in (
                    b"00",
                    b"0 ",
                ):
                    raise ArchiveError(
                        f"unsupported tar header magic: {block[257:265]!r}"
                    )
                typeflag = block[156:157]
                size = _parse_octal(block[124:136], "size")

                if typeflag == b"x":
                    if pending_pax is not None:
                        raise ArchiveError("consecutive PAX headers are forbidden")
                    if size == 0 or size > _MAX_PAX_BYTES:
                        raise ArchiveError(f"PAX header size out of bounds: {size}")
                    pax_payload = stream.read_exact(size)
                    rem = size % _BLOCK_BYTES
                    if rem:
                        pad = stream.read_exact(_BLOCK_BYTES - rem)
                        if any(pad):
                            raise ArchiveError("non-zero padding in PAX header")
                    pending_pax = _parse_pax(pax_payload)
                    continue

                # Allow only regular files ('0') and directories ('5').
                # Reject GNU LongName ('L'), LongLink ('K'), sparse ('S'),
                # global PAX ('g'), symlinks ('2'), hardlinks ('1'), and
                # legacy AREGTYPE ('\0') so tar parsers cannot disagree.
                if typeflag not in (b"0", b"5"):
                    raise ArchiveError(f"unsupported tar typeflag: {typeflag!r}")

                if member_count >= _MAX_MEMBERS:
                    raise ArchiveError(
                        f"too many archive members: more than {_MAX_MEMBERS}"
                    )
                member_count += 1

                pax = pending_pax or {}
                pending_pax = None
                name = pax.get("path") if "path" in pax else _ustar_name(block)
                if "size" in pax:
                    pax_size = _parse_strict_decimal(
                        pax["size"].encode("utf-8"), "PAX size"
                    )
                    if size not in (0, pax_size):
                        raise ArchiveError(
                            f"PAX size ({pax_size}) conflicts with header size ({size})"
                        )
                    size = pax_size
                mode = _parse_octal(block[100:108], "mode") & 0o7777

                # Normalize trailing slash only on directories (package:tar/pub style).
                if typeflag == b"5" and name.endswith("/"):
                    name = name[:-1]

                parts = name.split("/")
                if (
                    not name
                    or name.startswith("/")
                    or "\\" in name
                    or "\x00" in name
                    or any(part in ("", ".", "..") for part in parts)
                ):
                    raise ArchiveError(f"unsafe archive path: {name!r}")
                if name in records:
                    raise ArchiveError(f"duplicate archive member: {name!r}")

                if typeflag == b"5":
                    if size != 0:
                        raise ArchiveError(
                            f"directory member carries data: {name!r}"
                        )
                    records[name] = (b"directory", mode, 0, b"")
                    continue

                total_bytes += size
                if total_bytes > _MAX_CONTENT_BYTES:
                    raise ArchiveError("archive contents exceed the safety limit")
                file_digest = hashlib.sha256()
                remaining = size
                while remaining > 0:
                    take = min(remaining, _CHUNK_BYTES)
                    file_digest.update(stream.read_exact(take))
                    remaining -= take
                rem = size % _BLOCK_BYTES
                if rem:
                    pad = stream.read_exact(_BLOCK_BYTES - rem)
                    if any(pad):
                        raise ArchiveError(
                            f"non-zero padding after member: {name!r}"
                        )
                records[name] = (b"file", mode, size, file_digest.digest())
    except ArchiveError:
        raise
    except (OSError, EOFError) as error:
        raise ArchiveError(f"could not read {path}: {error}") from error
    identity = io.BytesIO()
    for name in sorted(records):
        kind, mode, size, content_digest = records[name]
        _field(identity, kind)
        _field(identity, name.encode("utf-8"))
        _field(identity, mode.to_bytes(2, "big"))
        if kind == b"directory":
            _field(identity, b"")
        else:
            _field(identity, size.to_bytes(8, "big"))
            _field(identity, content_digest)
    return identity.getvalue()


def canonical_digest(path: pathlib.Path) -> str:
    """Hash the canonical package-content identity for a safe pub archive."""
    return hashlib.sha256(canonical_identity(path)).hexdigest()


def main() -> int:
    if len(sys.argv) == 3 and sys.argv[1] == "--digest":
        try:
            print(canonical_digest(pathlib.Path(sys.argv[2])))
        except ArchiveError as error:
            print(f"pub archive digest failed: {error}", file=sys.stderr)
            return 1
        return 0
    if len(sys.argv) == 4 and sys.argv[1] == "--identity":
        output = pathlib.Path(sys.argv[3])
        try:
            identity = canonical_identity(pathlib.Path(sys.argv[2]))
            with output.open("xb") as sink:
                sink.write(identity)
        except (ArchiveError, OSError) as error:
            print(f"pub archive identity failed: {error}", file=sys.stderr)
            return 1
        return 0
    if len(sys.argv) != 3:
        print(
            "usage: compare_pub_archives.py EXPECTED.tar.gz HOSTED.tar.gz\n"
            "       compare_pub_archives.py --digest ARCHIVE.tar.gz\n"
            "       compare_pub_archives.py --identity ARCHIVE.tar.gz OUTPUT",
            file=sys.stderr,
        )
        return 2
    expected = pathlib.Path(sys.argv[1])
    hosted = pathlib.Path(sys.argv[2])
    try:
        expected_digest = canonical_digest(expected)
        hosted_digest = canonical_digest(hosted)
    except ArchiveError as error:
        print(f"pub archive comparison failed: {error}", file=sys.stderr)
        return 1
    if expected_digest != hosted_digest:
        print(
            "hosted pub archive does not match the tagged package contents",
            file=sys.stderr,
        )
        print(f"expected: {expected_digest}", file=sys.stderr)
        print(f"hosted:   {hosted_digest}", file=sys.stderr)
        return 1
    print(f"hosted pub archive matches tagged contents: {expected_digest}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
