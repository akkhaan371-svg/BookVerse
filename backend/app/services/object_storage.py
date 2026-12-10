"""S3-compatible private ebook storage adapter.

Use a private bucket. Return short-lived presigned URLs only after an API layer
has authenticated the reader and checked BookEntitlement/free-book rights.
"""
from __future__ import annotations
import hashlib
import mimetypes
from pathlib import Path
from typing import BinaryIO

from app.core.config import get_settings

class StorageNotConfigured(RuntimeError):
    pass


def _client():
    settings = get_settings()
    required = (settings.s3_bucket, settings.s3_access_key_id, settings.s3_secret_access_key)
    if not all(required):
        raise StorageNotConfigured("S3 storage is not configured. Set S3_BUCKET, S3_ACCESS_KEY_ID and S3_SECRET_ACCESS_KEY.")
    try:
        import boto3
    except ImportError as exc:
        raise StorageNotConfigured("Install backend dependencies including boto3.") from exc
    return boto3.client(
        "s3", endpoint_url=settings.s3_endpoint_url,
        region_name=settings.s3_region,
        aws_access_key_id=settings.s3_access_key_id,
        aws_secret_access_key=settings.s3_secret_access_key,
    )


def upload_file(file_path: str | Path, object_key: str, content_type: str | None = None) -> dict:
    """Upload a local file privately and return safe metadata (never credentials)."""
    path = Path(file_path)
    if not path.is_file():
        raise FileNotFoundError(path)
    settings = get_settings()
    mime = content_type or mimetypes.guess_type(path.name)[0] or "application/octet-stream"
    digest = hashlib.sha256(path.read_bytes()).hexdigest()
    client = _client()
    client.upload_file(str(path), settings.s3_bucket, object_key,
                       ExtraArgs={"ContentType": mime, "ServerSideEncryption": "AES256"})
    return {"bucket": settings.s3_bucket, "object_key": object_key,
            "mime_type": mime, "byte_size": path.stat().st_size, "sha256": digest}


def create_download_url(object_key: str, expires_in: int | None = None) -> str:
    """Create a short-lived URL. Caller MUST authorize access before calling."""
    settings = get_settings()
    ttl = expires_in or settings.s3_presign_ttl_seconds
    if ttl < 30 or ttl > 3600:
        raise ValueError("Presigned URL expiry must be between 30 and 3600 seconds.")
    return _client().generate_presigned_url(
        "get_object", Params={"Bucket": settings.s3_bucket, "Key": object_key},
        ExpiresIn=ttl,
    )
