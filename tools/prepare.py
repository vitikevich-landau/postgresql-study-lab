"""Download and verify the lab datasets before PostgreSQL initializes."""

from contextlib import contextmanager
from dataclasses import dataclass
import hashlib
from http.client import HTTPException
import json
import os
from pathlib import Path
import sys
import tempfile
import time
from urllib.parse import quote, urlsplit
from urllib.request import Request, urlopen


ROOT = Path(__file__).resolve().parent.parent
CHUNK_SIZE = 1024 * 1024
SOCKET_TIMEOUT = 30
TRANSFER_TIMEOUT = 30 * 60
MAX_ATTEMPTS = 3


@dataclass(frozen=True)
class Dataset:
    asset: str
    path: str
    size: int
    sha256: str


@contextmanager
def atomic_file(path):
    path.parent.mkdir(parents=True, exist_ok=True)
    file = tempfile.NamedTemporaryFile(
        dir=path.parent, prefix=f".{path.name}.", suffix=".part", delete=False,
    )
    temporary = Path(file.name)
    try:
        with file:
            yield file
            file.flush()
            os.fsync(file.fileno())
        # PostgreSQL and pgAdmin read the bind-mounted inputs as container users.
        temporary.chmod(0o644)
        temporary.replace(path)
    finally:
        temporary.unlink(missing_ok=True)


def valid_cache(path, dataset):
    try:
        with path.open("rb") as file:
            if os.fstat(file.fileno()).st_size != dataset.size:
                return False
            return hashlib.file_digest(file, "sha256").hexdigest() == dataset.sha256
    except FileNotFoundError:
        return False


def download(url, output, dataset):
    digest = hashlib.sha256()
    remaining = dataset.size
    deadline = time.monotonic() + TRANSFER_TIMEOUT
    request = Request(url, headers={"User-Agent": "postgresql-study-lab"})
    with urlopen(request, timeout=SOCKET_TIMEOUT) as response:
        read_chunk = getattr(response, "read1", response.read)
        while chunk := read_chunk(min(CHUNK_SIZE, remaining + 1)):
            if time.monotonic() > deadline:
                raise TimeoutError("transfer exceeded 30 minutes")
            remaining -= len(chunk)
            if remaining < 0:
                raise ValueError(f"received more than {dataset.size} bytes")
            digest.update(chunk)
            output.write(chunk)

    if remaining:
        raise ValueError(f"received {dataset.size - remaining} of {dataset.size} bytes")
    if digest.hexdigest() != dataset.sha256:
        raise ValueError("SHA-256 checksum mismatch")


def prepare_dataset(base_url, dataset):
    path = ROOT / dataset.path
    if valid_cache(path, dataset):
        print(f"Verified cached {dataset.path}", flush=True)
        return

    url = f"{base_url}/{quote(dataset.asset, safe='')}"
    for attempt in range(1, MAX_ATTEMPTS + 1):
        print(f"Downloading {dataset.asset} ({attempt}/{MAX_ATTEMPTS})", flush=True)
        try:
            with atomic_file(path) as output:
                download(url, output, dataset)
        except (HTTPException, OSError, ValueError) as error:
            if attempt == MAX_ATTEMPTS:
                raise RuntimeError(f"could not download {dataset.asset}: {error}") from error
            print(f"{dataset.asset}: {error}. Retrying...", file=sys.stderr, flush=True)
            time.sleep(2 ** (attempt - 1))
        else:
            print(f"Verified {dataset.path}", flush=True)
            return


def pgpass_content():
    password = os.environ.get("POSTGRES_PASSWORD", "")
    if not password or any(character in password for character in "\r\n\0"):
        raise ValueError("POSTGRES_PASSWORD must be a non-empty single line")
    escaped = password.replace("\\", "\\\\").replace(":", "\\:")
    entries = [
        f"sql-postgres-{version}:5432:*:study:{escaped}\n"
        for version in (16, 18)
    ]
    return "".join(entries).encode("utf-8")


def write_pgpass(content):
    path = ROOT / "pgadmin" / "pgpass"
    try:
        unchanged = path.read_bytes() == content
    except FileNotFoundError:
        unchanged = False
    if unchanged:
        path.chmod(0o644)
        return
    with atomic_file(path) as output:
        output.write(content)


def main():
    try:
        pgpass = pgpass_content()
        manifest = json.loads((ROOT / "tools" / "datasets.json").read_text(encoding="utf-8"))
        base_url = (os.environ.get("LAB_DATA_BASE_URL") or manifest["base_url"]).rstrip("/")
        if urlsplit(base_url).scheme not in {"https", "http", "file"}:
            raise ValueError("LAB_DATA_BASE_URL must use https, http or file")
        for entry in manifest["datasets"]:
            prepare_dataset(base_url, Dataset(**entry))
        write_pgpass(pgpass)
    except (OSError, RuntimeError, ValueError) as error:
        print(f"Preparation failed: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
